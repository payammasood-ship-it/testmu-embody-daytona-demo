// check_e2b_idle.mjs: run the tests, skip the kill, time how long the sandbox lives.
// No timeoutMs on create, so E2B's own default applies. Takes about 5 minutes.
import { Sandbox } from 'e2b'

const RATE = 0.00003025 // $ per second, 2 vCPU + 0.5 GiB
const REPO = 'https://github.com/payammasood-ship-it/testmu-embody-daytona-demo'
const secs = (from) => ((Date.now() - from) / 1000).toFixed(0)

const sandbox = await Sandbox.create(process.env.E2B_TEMPLATE || 'base')
const start = Date.now()
const id = sandbox.sandboxId
const run = (cmd) => sandbox.commands.run(cmd, { timeoutMs: 240_000 })
try {
  await run(`git clone --depth 1 ${REPO} demo && cd demo && npm ci`)
  console.log((await run('cd demo && npx vitest run --reporter=dot')).stdout)
  console.log(`tests done after ${secs(start)} s. No kill call. Waiting...`)

  while (Date.now() - start < 12 * 60_000) {
    await new Promise((r) => setTimeout(r, 5_000))
    // getInfo only reads the state. It does not extend the timeout.
    const info = await Sandbox.getInfo(id).catch((err) => {
      if (err.name.includes('NotFound')) return null
      throw err
    })
    if (!info || info.state !== 'running') {
      const s = (Date.now() - start) / 1000
      console.log(`sandbox gone after ${s.toFixed(0)} s, about $${(s * RATE).toFixed(5)}`)
      process.exit(0)
    }
    if (Math.round((Date.now() - start) / 5000) % 6 === 0) console.log(`still running after ${secs(start)} s`)
  }
  console.log('still running after 12 minutes')
} finally {
  await Sandbox.kill(id).catch(() => {})
}
