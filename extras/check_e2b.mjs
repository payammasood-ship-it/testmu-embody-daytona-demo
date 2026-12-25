// check_e2b.mjs: what is inside the sandbox? Run this before recording.
import { Sandbox } from 'e2b'

const template = process.env.E2B_TEMPLATE || 'base'
const sandbox = await Sandbox.create(template)
try {
  const info = await sandbox.getInfo()
  console.log(`template ${template}: ${info.cpuCount} vCPU, ${info.memoryMB} MiB`)
  for (const cmd of ['node -v', 'npm -v', 'git --version', 'free -m | head -2']) {
    const r = await sandbox.commands.run(`${cmd} 2>&1 || true`)
    console.log(`${cmd}: ${r.stdout.trim() || 'NOT FOUND'}`)
  }
  const v = (await sandbox.commands.run('node -v || true')).stdout.trim()
  const [major, minor] = v.replace('v', '').split('.').map(Number)
  const ok = (major === 22 && minor >= 12) || major === 24 || major >= 26
  console.log(ok ? 'OK: this Node version can run Vitest 5.1.2' : 'STOP: Vitest 5.1.2 needs Node 22.12+, 24 or 26+')
} finally {
  await sandbox.kill()
  console.log('killed')
}
