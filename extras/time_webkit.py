"""Time the WebKit job in a fresh Daytona sandbox, five times.

Each run: create the sandbox, clone, npm ci, run the webkit project, delete.
The clock stops when the Playwright command returns. Vitest is left out so the
job matches the one timed on the Mac.
"""
import statistics
import time
from datetime import datetime, timezone

from daytona import Daytona
from daytona.v0 import CreateSandboxFromSnapshotParams

RUNS = 5
REPO = "https://github.com/payammasood-ship-it/testmu-embody-daytona-demo"
STEPS = [
    ("clone", f"git clone {REPO} demo", None),
    ("npm ci", "npm ci", "demo"),
    ("webkit", "npx playwright test --project=webkit --reporter=line", "demo"),
]

daytona = Daytona()
creates, totals = [], []

for n in range(1, RUNS + 1):
    print(f"run {n} started {datetime.now(timezone.utc).isoformat(timespec='seconds')}")
    start = time.monotonic()
    sandbox = daytona.v0.create(CreateSandboxFromSnapshotParams(snapshot="playwright-noble"))
    try:
        created = time.monotonic() - start
        print(f"  create  {created:.1f} s  {sandbox.id}")
        for label, cmd, cwd in STEPS:
            t = time.monotonic()
            r = sandbox.process.exec(cmd, cwd=cwd, timeout=600)
            print(f"  {label:<7} {time.monotonic() - t:.1f} s  exit {r.exit_code}")
            if r.exit_code != 0:
                raise SystemExit(f"run {n} failed at {label}:\n{r.result}")
        total = time.monotonic() - start
        print("  " + r.result.strip().splitlines()[-1].strip())
        print(f"  total   {total:.1f} s")
        creates.append(created)
        totals.append(total)
    finally:
        sandbox.delete()

for label, v in (("create", creates), ("total, including create", totals)):
    print(f"{label}: median {statistics.median(v):.1f} s (min {min(v):.1f}, max {max(v):.1f}), {len(v)} runs")
