#!/usr/bin/env bash
# Times five full runs, each in a new microVM with a clean disk. Run on the Linux host
# after the demo microVM has stopped:  bash fc_time.sh
# boot = InstanceStart call to the first SSH command that works. The rest is timed inside the guest.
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
  bash "$HERE/fc_boot.sh" ssh "bash /root/fc_guest.sh" >"$FC_DIR/setup.log" 2>&1 \
    || { echo "run $i: setup failed"; tail -20 "$FC_DIR/setup.log"; exit 1; }
  { echo "boot $boot"; bash "$HERE/fc_boot.sh" ssh "bash /root/fc_guest.sh time"; } | sed "s/^/run$i /" | tee -a "$OUT"
  bash "$HERE/fc_boot.sh" ssh reboot >/dev/null 2>&1 || true
  for _ in $(seq 100); do pgrep -x -r R,S,D firecracker >/dev/null || break; sleep 0.2; done
done

echo; echo "Milliseconds over $RUNS runs"
for k in boot npm_ci webkit_install tests; do
  awk -v k="$k" '$2 == k {print $3}' "$OUT" | sort -n \
    | awk -v k="$k" '{a[NR]=$1} END {printf "%-15s median %7d   min %7d   max %7d\n", k, a[int((NR+1)/2)], a[1], a[NR]}'
done
