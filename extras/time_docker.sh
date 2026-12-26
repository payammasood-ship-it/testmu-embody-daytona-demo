#!/usr/bin/env bash
# Times five runs of each test job from inside a Docker Sandbox.
# Timing each `sbx exec` from outside adds its start and stop time, so the clock runs inside.
# Run on your computer, in the repo folder, after the tests have passed once:
#   bash extras/time_docker.sh <sandbox-name>
set -u
NAME="${1:?Usage: bash extras/time_docker.sh <sandbox-name>}"
date
sbx exec "$NAME" bash -lc '
for d in "$1" /home/agent/workspace; do [ -f "$d/playwright.config.ts" ] && cd "$d" && break; done
[ -f playwright.config.ts ] || { echo "STOP: cannot find this repo inside the sandbox"; exit 1; }
t() {
  local label="$1" ms="" i s e; shift
  for i in 1 2 3 4 5; do
    s=$(date +%s%N)
    "$@" >/tmp/time_docker.log 2>&1 || { echo "$label run $i FAILED"; tail -20 /tmp/time_docker.log; exit 1; }
    e=$(date +%s%N)
    ms="$ms $(( (e-s)/1000000 ))"
  done
  echo "$label runs (ms):$ms"
  echo "$label MEDIAN: $(printf "%s\n" $ms | sort -n | sed -n 3p) ms"
}
t Vitest npx vitest run --reporter=dot
t Chromium npx playwright test --project=chromium --reporter=line' _ "$PWD"
