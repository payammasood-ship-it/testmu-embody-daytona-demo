"""Run the WebKit tests, skip the delete, and time how long Daytona keeps the sandbox running.

Takes about 16 minutes with the default auto-stop. Reading the sandbox state is
not a toolbox call, so it should not reset the idle timer. The sandbox is
deleted at the end, also on Ctrl+C.
"""
import time

from daytona import Daytona
from daytona.v0 import CreateSandboxFromSnapshotParams

REPO = "https://github.com/payammasood-ship-it/testmu-embody-daytona-demo"
LIMIT_MIN = 25


def state(s):
    return str(getattr(s.state, "value", s.state)).lower()


daytona = Daytona()
sandbox = daytona.v0.create(CreateSandboxFromSnapshotParams(snapshot="playwright-noble"))
try:
    print("sandbox", sandbox.id)
    print("auto-stop setting:", sandbox.auto_stop_interval, "minutes", flush=True)
    for cmd, cwd in [
        (f"git clone {REPO} demo", None),
        ("npm ci", "demo"),
        ("npx playwright test --project=webkit --reporter=line", "demo"),
    ]:
        r = sandbox.process.exec(cmd, cwd=cwd, timeout=600)
        if r.exit_code != 0:
            raise SystemExit(f"failed: {cmd}\n{r.result}")
    print(r.result.strip().splitlines()[-1].strip())
    print("tests done, no delete. Waiting...", flush=True)
    done = time.monotonic()
    shown = 0
    while True:
        time.sleep(10)
        sandbox.refresh_data()
        idle = (time.monotonic() - done) / 60
        if state(sandbox) not in ("started", "stopping"):
            print(f"{state(sandbox)} after {idle:.1f} idle minutes")
            break
        if idle >= LIMIT_MIN:
            print(f"still {state(sandbox)} after {LIMIT_MIN} minutes")
            break
        if int(idle) > shown:
            shown = int(idle)
            print(f"  {shown} min: {state(sandbox)}", flush=True)
finally:
    sandbox.delete()
    print("deleted", sandbox.id)
