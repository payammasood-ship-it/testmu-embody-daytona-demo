"""Show what two common failures look like in a Daytona sandbox."""
from daytona import Daytona
from daytona.v0 import CreateSandboxFromSnapshotParams

REPO = "https://github.com/payammasood-ship-it/testmu-embody-daytona-demo"

daytona = Daytona()
sandbox = daytona.v0.create(CreateSandboxFromSnapshotParams(snapshot="playwright-noble"))


def run(cmd, cwd=None):
    return sandbox.process.exec(cmd, cwd=cwd, timeout=600)


try:
    print("setting up...")
    run(f"git clone {REPO} demo")
    run("npm ci", cwd="demo")

    print("\n== 1. Playwright 1.65.0 in the repo, 1.66.0 in the image")
    run("npm install -D @playwright/test@1.65.0", cwd="demo")
    r = run("npx playwright test --project=webkit --reporter=line -x", cwd="demo")
    print("exit", r.exit_code)
    print("\n".join(l.strip() for l in r.result.splitlines()
                    if "Executable" in l or l.strip().endswith("failed")))

    print("\n== 2. A site that isn't on the essential services list")
    r = run("curl -sS -m 20 -o /dev/null https://brewly-demo.vercel.app")
    print("exit", r.exit_code)
    print(r.result.strip())
finally:
    sandbox.delete()
    print("\ndeleted", sandbox.id)
