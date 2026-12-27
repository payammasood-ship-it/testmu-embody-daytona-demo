#!/usr/bin/env bash
# Runs INSIDE the microVM, as root. fc_boot.sh copies it to /root.
#   bash fc_guest.sh        installs git and Node.js 22, clones this repo into /root/demo
#   bash fc_guest.sh time   after setup: times npm ci and the WebKit install once, then the tests five times
set -euo pipefail
REPO="https://github.com/payammasood-ship-it/testmu-embody-daytona-demo"
export DEBIAN_FRONTEND=noninteractive

setup() {
  local node_arch file base="https://nodejs.org/dist/latest-v22.x"
  grep PRETTY_NAME /etc/os-release
  # Keep the image's own config files, so apt never stops to ask about /etc/sysctl.conf
  echo 'Dpkg::Options { "--force-confdef"; "--force-confold"; };' > /etc/apt/apt.conf.d/90keep-config
  # Firecracker's image ships without its package records, so installs never refresh the
  # library list (ldconfig) and Playwright reports installed libraries as missing. Refresh it each time.
  echo 'DPkg::Post-Invoke { "ldconfig"; };' >> /etc/apt/apt.conf.d/90keep-config
  # And no package questions, also in the commands you type after this script
  echo 'debconf debconf/frontend select Noninteractive' | debconf-set-selections
  apt-get update -q
  apt-get install -y -q git xz-utils curl ca-certificates
  node_arch="$([ "$(uname -m)" = aarch64 ] && echo arm64 || echo x64)"
  # The newest Node.js 22 file name and its checksum come from nodejs.org
  curl -fsSL "$base/SHASUMS256.txt" -o /root/SHASUMS256.txt
  file="$(grep -oE "node-v22[0-9.]+-linux-$node_arch\.tar\.xz" /root/SHASUMS256.txt | head -1)"
  curl -fsSL "$base/$file" -o "/root/$file"
  (cd /root && grep " $file\$" SHASUMS256.txt | sha256sum -c -)
  tar -xJ -C /usr/local --strip-components=1 -f "/root/$file"
  echo "Node.js $(node -v)"
  [ -d /root/demo ] || git clone -q --depth 1 "$REPO" /root/demo
  echo "Ready: cd /root/demo"
}

step() {
  local label="$1" s e; shift
  s="$(date +%s%N)"
  "$@" >"/root/$label.log" 2>&1 || { echo "$label FAILED"; tail -20 "/root/$label.log"; exit 1; }
  e="$(date +%s%N)"
  echo "$label $(( (e - s) / 1000000 ))"
}

case "${1:-setup}" in
  setup) setup ;;
  time)
    cd /root/demo
    step npm_ci npm ci
    step webkit_install npx playwright install --with-deps webkit
    for _ in 1 2 3 4 5; do
      step tests npx playwright test --project=webkit --reporter=line
      grep -E '[0-9]+ passed' /root/tests.log
    done ;;
  *) sed -n '2,4p' "$0"; exit 1 ;;
esac
