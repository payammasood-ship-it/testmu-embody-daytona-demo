// check_e2b_fail.mjs: a failing test, without and with the catch
import { Sandbox, CommandExitError } from 'e2b'

const REPO = 'https://github.com/payammasood-ship-it/testmu-embody-daytona-demo'
const sandbox = await Sandbox.create(process.env.E2B_TEMPLATE || 'base', { timeoutMs: 10 * 60_000 })
const run = (cmd) => sandbox.commands.run(cmd, { timeoutMs: 300_000 })
try {
  await run(`git clone --depth 1 ${REPO} demo && cd demo && npm ci`)
  // Break one test on purpose: the right total is 3600
  await run(`cd demo && sed -i 's/toBe(3600)/toBe(9999)/' unit/cart.test.js`)
  const test = 'cd demo && NO_COLOR=1 npx vitest run --reporter=dot'

  console.log('\n--- 1. WITHOUT THE CATCH: the raw error ---\n')
  await run(test).catch((err) => console.log(err))

  console.log('\n--- 2. WITH THE CATCH: Vitest\'s own report ---\n')
  await run(test).catch((err) => {
    if (!(err instanceof CommandExitError)) throw err
    console.log(err.stdout, err.stderr)
  })
} finally {
  await sandbox.kill()
  console.log('killed')
}
