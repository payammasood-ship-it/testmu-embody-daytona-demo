#!/usr/bin/env bash
# Times five boots, each from a clean disk, then the test job inside the last microVM.
# Run on the Linux host after the demo microVM has stopped:  bash fc_time.sh
# boot = InstanceStart call to the first SSH command that works.
# npm ci and the WebKit install are timed once, the tests five times, all inside the guest.
set -euo pipefail
HERE="$(cd "$(dirname "$0")" && pwd)"
FC_DIR="${FC_DIR:-/srv/microvm}"; RUNS="${RUNS:-5}"
OUT="$FC_DIR/times.txt"; SOCK=/tmp/firecracker.socket
if pgrep -x -r R,S,D firecracker >/dev/null; then echo "STOP: a microVM is still running. Type reboot inside it first."; exit 1; fi
cd "$FC_DIR"; [ -f rootfs.base ] || { echo "STOP: run fc_boot.sh files first"; exit 1; }
: > "$OUT"
date; echo "$(uname -sr) $(uname -m) | $(./firecracker --version | head -1)"

for i in $(seq "$RUNS"); do
  sudo rm -f run.img; cp --sparse=always rootfs.base run.img
  sudo rm -f "$SOCK"
  bash "$HERE/fc_boot.sh" fire </dev/null >"$FC_DIR/console.log" 2>&1 &
  for _ in $(seq 50); do [ -S "$SOCK" ] && break; sleep 0.1; done
  ROOTFS=./run.img bash "$HERE/fc_boot.sh" configure >/dev/null
  boot="$(bash "$HERE/fc_boot.sh" go | awk '/Start call to SSH/ {print $5}')"
  echo "boot $boot" | tee -a "$OUT"
  if [ "$i" = "$RUNS" ]; then
    echo "Installing git and Node.js, then timing the test job. This is the long part."
    bash "$HERE/fc_boot.sh" ssh "bash /root/fc_guest.sh" </dev/null >"$FC_DIR/setup.log" 2>&1 \
      || { echo "setup failed"; tail -20 "$FC_DIR/setup.log"; exit 1; }
    bash "$HERE/fc_boot.sh" ssh "bash /root/fc_guest.sh time" </dev/null | tee -a "$OUT"
  fi
  bash "$HERE/fc_boot.sh" ssh reboot >/dev/null 2>&1 || true
  for _ in $(seq 100); do pgrep -x -r R,S,D firecracker >/dev/null || break; sleep 0.2; done
done

echo; echo "Milliseconds"
for k in boot npm_ci webkit_install tests; do
  awk -v k="$k" '$1 == k {print $2}' "$OUT" | sort -n \
    | awk -v k="$k" '{a[NR]=$1} END {printf "%-15s n=%d  median %7d   min %7d   max %7d\n", k, NR, a[int((NR+1)/2)], a[1], a[NR]}'
done
