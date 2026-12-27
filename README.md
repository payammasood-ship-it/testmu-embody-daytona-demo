# testmu-embody-daytona-demo

One Playwright WebKit project, run two ways: in a Daytona sandbox on Linux, and on a Mac leased from TestMu Embody Agent Cloud.

The app is a small store that runs on http://localhost:3000. Playwright starts it through the `webServer` block in `playwright.config.ts`, on whichever machine runs the tests, so the tests never open an outside site.

- `unit/`: 8 Vitest tests
- `e2e/`: 4 Playwright tests, `chromium` and `webkit` projects
- Playwright is pinned to 1.66.0 to match the Docker image tag in `snapshot.py`

## In a Daytona sandbox (Linux)

```bash
python3 -m venv .venv && source .venv/bin/activate
pip install -r requirements.txt
export DAYTONA_API_KEY=...   # from app.daytona.io/dashboard/keys
python snapshot.py           # once
python run_webkit.py
```

`extras/time_webkit.py` times five runs. `extras/check_errors.py` shows two common failures.

## What a run costs

```bash
python cost.py               # the arithmetic, no account needed
python run_webkit_safe.py    # the same job, deleted even when a command throws
python extras/check_idle.py  # about 16 minutes: shows when a forgotten sandbox stops
python extras/mac_price.py   # read only: Mac prices for your organization
```

Rates were read from daytona.io/pricing and daytona.com/pricing on 24 December 2026. Check them before you rely on the output.

## The same unit tests priced on E2B and TestMu Embody

```bash
python3 extras/cost_e2b.py       # the arithmetic, no account needed
npm i --no-save e2b@2.68.0       # needs Node 22.19 or newer
export E2B_API_KEY=e2b_...
node extras/check_e2b.mjs        # what is inside E2B's default sandbox
node extras/build_e2b_template.mjs  # once: Node 24, same size and price
node extras/e2b_vitest.mjs       # one Vitest run, timed and priced
```

`extras/time_e2b_vitest.mjs` times five runs. `extras/check_e2b_fail.mjs` shows a failing test with and without the catch. `extras/check_e2b_idle.mjs` shows how long a sandbox lives without a kill call. E2B's default sandbox has Node 20 and Vitest 5 needs 22.12 or newer, so build the template first. Before the other scripts, run `export E2B_TEMPLATE=vitest-node24`.

Rates were read from e2b.dev/pricing and testmuai.com/embody/ on 25 December 2026.

## In a Docker Sandbox (Linux microVM on your computer)

Needs the `sbx` CLI: https://docs.docker.com/sandboxes-cli/install/

```bash
sbx login
sbx policy init balanced
sbx run --name demo-tests claude     # in this folder
```

Then ask Claude Code, inside the sandbox:

> Install Node.js 24 from nodejs.org in this sandbox. Run npm ci, then npx vitest run --reporter=dot and show me the summary. Then run npx playwright install --with-deps chromium and npx playwright test --project=chromium --reporter=line, and show me the summary.

The default Claude sandbox had no Node.js on 26 December 2026, and Vitest 5 needs 22.12 or newer.

If a download is blocked, `sbx policy log demo-tests` names the host, and `sbx policy allow network <host>` lets it through. Playwright 1.66.0 downloads Chromium from cdn.playwright.dev.

`extras/check_docker.sh` prints what is inside the sandbox. `extras/time_docker.sh` times five runs of each job. Both run on your computer and take the sandbox name.

## In a Firecracker microVM

Needs a Linux host with `/dev/kvm`. On an Apple silicon Mac (M3 or newer, macOS 15 or newer), a Linux VM with nested virtualization gives you one:

```bash
brew install lima
limactl start --name=fc-host --vm-type=vz --nested-virt --cpus=4 --memory=6 --mount-none --containerd=none template:ubuntu-24.04
limactl shell --workdir / fc-host
```

On the Linux host:

```bash
sudo apt-get update && sudo apt-get install -y git jq acl curl wget squashfs-tools nftables
sudo mkdir -p /srv/microvm && sudo chown "$USER" /srv/microvm
sudo git clone https://github.com/payammasood-ship-it/testmu-embody-daytona-demo /srv/demo-repo
cd /srv/demo-repo/extras
sudo setfacl -m u:${USER}:rw /dev/kvm
bash fc_boot.sh check
bash fc_boot.sh files
bash fc_boot.sh fire      # terminal 1, leave it open
bash fc_boot.sh start     # terminal 2
bash fc_boot.sh ssh       # terminal 2
```

Inside the microVM:

```bash
bash fc_guest.sh
cd demo && npm ci
npx playwright install --with-deps webkit
npx playwright test --project=webkit --reporter=line
```

Type `reboot` inside the microVM to stop it, then run `bash fc_boot.sh clean` on the host.

The commands follow Firecracker's [getting-started guide](https://github.com/firecracker-microvm/firecracker/blob/main/docs/getting-started.md) with three changes for the browser: an 8 GB disk (the guide uses 1 GB), 2048 MiB of memory (the guide uses 1024), and [2 MB huge pages](https://github.com/firecracker-microvm/firecracker/blob/main/docs/hugepages.md) for that memory (the guide leaves them off). `extras/fc_time.sh` times five boots, each from a clean disk, then npm ci and the WebKit install once and the tests five times. This setup is for demos. For production, Firecracker's docs say to use the jailer.

## On a TestMu Embody Mac

```bash
claude mcp add --transport http embody https://embody-mcp.lambdatest.com/mcp
```

Then ask Claude Code:

> Use TestMu Embody. Lease a macOS machine for 15 minutes, named webkit-job. Clone https://github.com/payammasood-ship-it/testmu-embody-daytona-demo into demo, then run npm ci and npx playwright install webkit with an exec timeout of 600 seconds. Run npx playwright test --project=webkit --reporter=line, show me the summary, then release the machine.
