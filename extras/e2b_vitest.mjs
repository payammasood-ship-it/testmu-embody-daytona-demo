// e2b_vitest.mjs: one Vitest run in an E2B sandbox, timed and priced
import { Sandbox, CommandExitError } from 'e2b'

const RATE = 0.00003025 // same size as E2B base, 2 vCPU + 0.5 GiB, $ per second (e2b.dev/pricing, 25 Dec 2026)
const REPO = 'https://github.com/payammasood-ship-it/testmu-embody-daytona-demo'

const t0 = Date.now()
const sandbox = await Sandbox.create('vitest-node24', { timeoutMs: 10 * 60_000 })
const tReady = Date.now()
console.log(`create ${((tReady - t0) / 1000).toFixed(1)} s`)

const run = (cmd) => sandbox.commands.run(cmd, { timeoutMs: 300_000 })
try {
  await run(`git clone --depth 1 ${REPO} demo`)
  await run('cd demo && npm ci')
  const r = await run('cd demo && npx vitest run --reporter=dot')
  console.log(r.stdout)
} catch (err) {
  if (!(err instanceof CommandExitError)) throw err
  console.log(err.stdout, err.stderr) // a failing test still prints its report
  process.exitCode = 1
} finally {
  await sandbox.kill()
  const held = (Date.now() - tReady) / 1000
  console.log(`held ${held.toFixed(1)} s, $${(held * RATE).toFixed(6)} at the base rate`)
}
