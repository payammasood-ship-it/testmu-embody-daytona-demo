#!/usr/bin/env bash
# What is inside a Docker Sandbox, and is it enough for this repo?
# Run on your computer, in the repo folder: bash extras/check_docker.sh <sandbox-name>
set -u
NAME="${1:?Usage: bash extras/check_docker.sh <sandbox-name>}"
sbx exec "$NAME" bash -lc '
. /etc/os-release; echo "OS:     $PRETTY_NAME"
echo "Kernel: $(uname -sr) $(uname -m)"
echo "CPUs:   $(nproc)   Memory: $(free -m | awk "/^Mem/{print \$2}") MB"
for t in node npm git claude; do
  command -v $t >/dev/null && echo "$t: $($t --version | head -1)" || echo "$t: NOT FOUND"
done
sudo -n true 2>/dev/null && echo "sudo:   no password needed" || echo "sudo:   ASKS FOR A PASSWORD"
if command -v node >/dev/null; then
  node -e "const [a,b]=process.versions.node.split(\".\").map(Number);
    const ok=(a===22&&b>=12)||a===24||a>=26;
    console.log(ok?\"OK: this Node version can run Vitest 5.1.2\":\"STOP: Vitest 5.1.2 needs Node 22.12 or newer, 24, or 26 and up\")"
fi'
