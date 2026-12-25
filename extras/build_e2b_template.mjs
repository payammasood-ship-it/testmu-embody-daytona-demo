// build_e2b_template.mjs: only needed if check_e2b.mjs says STOP.
// Node 24 at the same size as E2B's base, so the price per second is the same.
import { Template, defaultBuildLogger } from 'e2b'

await Template.build(Template().fromNodeImage('24'), 'vitest-node24', {
  cpuCount: 2,
  memoryMB: 512,
  onBuildLogs: defaultBuildLogger(),
})
