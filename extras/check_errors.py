"""Show what two common failures look like in a Daytona sandbox."""
import time

from daytona import Daytona
from daytona.v0 import CreateSandboxFromSnapshotParams

REPO = "https://github.com/payammasood-ship-it/testmu-embody-daytona-demo"

daytona = Daytona()
sandbox = daytona.v0.create(CreateSandboxFromSnapshotParams(snapshot="playwright-noble"))
print("sandbox", sandbox.id)


def attempt(title, cmd, cwd=None, timeout=None):
    print(f"\n== {title}")
    t = time.monotonic()
    try:
        r = sandbox.process.exec(cmd, cwd=cwd, timeout=timeout)
        print(f"exit {r.exit_code}  {r.result.strip()}")
    except Exception as e:
        print(f"{type(e).__name__}: {e}")
    print(f"took {time.monotonic() - t:.1f} s")


try:
    attempt("clone", f"git clone {REPO} demo", timeout=600)
    attempt("npm ci, no timeout passed", "npm ci", cwd="demo")
    attempt("a 20 second command, no timeout passed", "sleep 20 && echo finished")
    attempt("a site that may not be on the essential services list",
            "curl -sS -m 20 -o /dev/null -w '%{http_code}' https://brewly-demo.vercel.app", timeout=60)
finally:
    sandbox.delete()
    print("\ndeleted", sandbox.id)
