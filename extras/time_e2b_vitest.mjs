// time_e2b_vitest.mjs: five timed runs, then median, min and max
import { Sandbox } from 'e2b'

const REPO = 'https://github.com/payammasood-ship-it/testmu-embody-daytona-demo'
const template = process.env.E2B_TEMPLATE || 'base'
const rows = []

for (let i = 1; i <= 5; i++) {
  const t0 = Date.now()
  const sandbox = await Sandbox.create(template, { timeoutMs: 10 * 60_000 })
  const tReady = Date.now()
  const run = (cmd) => sandbox.commands.run(cmd, { timeoutMs: 300_000 })
  let tests = 'FAILED'
  try {
    await run(`git clone --depth 1 ${REPO} demo`)
    await run('cd demo && npm ci')
    const r = await run('cd demo && NO_COLOR=1 npx vitest run --reporter=dot')
    tests = r.stdout.match(/Tests\s+(.+)/)?.[1] ?? 'no summary'
  } finally {
    await sandbox.kill()
  }
  const row = { create: (tReady - t0) / 1000, held: (Date.now() - tReady) / 1000 }
  rows.push(row)
  console.log(`run ${i}: ${new Date(t0).toISOString()}  create ${row.create.toFixed(1)} s  held ${row.held.toFixed(1)} s  ${tests}`)
}

const stats = (key) => {
  const v = rows.map((r) => r[key]).sort((a, b) => a - b)
  return { median: v[2], min: v[0], max: v[4] }
}
for (const key of ['create', 'held']) {
  const s = stats(key)
  console.log(`${key}: median ${s.median.toFixed(1)} s (${s.min.toFixed(1)} to ${s.max.toFixed(1)})`)
}
console.log(`median held at the base rate: $${(stats('held').median * 0.00003025).toFixed(6)}`)
