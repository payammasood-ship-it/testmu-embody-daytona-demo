from daytona import Daytona
from daytona.v0 import CreateSandboxFromSnapshotParams

daytona = Daytona()
sandbox = daytona.v0.create(CreateSandboxFromSnapshotParams(snapshot="playwright-noble"))
print("sandbox", sandbox.id)

def run(cmd, cwd=None, timeout=600):
    r = sandbox.process.exec(cmd, cwd=cwd, timeout=timeout)
    print(r.exit_code, r.result)

run("git clone https://github.com/payammasood-ship-it/testmu-embody-daytona-demo demo")
run("npm ci", cwd="demo")
run("npx vitest run --reporter=dot", cwd="demo")
run("npx playwright test --project=webkit --reporter=line", cwd="demo")
sandbox.delete()
print("deleted", sandbox.id)
