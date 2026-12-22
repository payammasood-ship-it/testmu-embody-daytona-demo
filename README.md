# testmu-embody-daytona-demo

One Playwright WebKit project, run two ways: in a Daytona sandbox on Linux, and on a Mac leased from TestMu Embody Agent Cloud.

The app is a small store that runs on http://localhost:3000. Playwright starts it through the `webServer` block in `playwright.config.ts`, on whichever machine runs the tests, so the tests never open an outside site.

- `unit/`: 8 Vitest tests
- `e2e/`: 4 Playwright tests, `webkit` project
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

## On a TestMu Embody Mac

```bash
claude mcp add --transport http embody https://embody-mcp.lambdatest.com/mcp
```

Then ask Claude Code:

> Use TestMu Embody. Lease a macOS machine for 15 minutes, named webkit-job. Clone https://github.com/payammasood-ship-it/testmu-embody-daytona-demo into demo, then run npm ci and npx playwright install webkit with an exec timeout of 600 seconds. Run npx playwright test --project=webkit --reporter=line, show me the summary, then release the machine.
