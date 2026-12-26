#!/usr/bin/env bash
# Times five runs of each test job inside a Docker Sandbox, from the host's clock.
# Run on your computer, in the repo folder, after the tests have passed once:
#   bash extras/time_docker.sh <sandbox-name>
# Needs sbx and perl (macOS has perl). Works with the bash 3.2 that macOS ships.
set -u
NAME="${1:?Usage: bash extras/time_docker.sh <sandbox-name>}"
RUNS="${RUNS:-5}"
now() { perl -MTime::HiRes=time -e 'printf "%.3f", time'; }

DIR=$(sbx exec "$NAME" bash -lc "for d in '$PWD' /home/agent/workspace; do [ -f \"\$d/playwright.config.ts\" ] && echo \"\$d\" && break; done" | tr -d '\r')
[ -n "$DIR" ] || { echo "STOP: can't find this repo inside the sandbox $NAME"; exit 1; }

job() { # label, expected text, command
  local times="" i start end out
  for i in $(seq 1 "$RUNS"); do
    start=$(now)
    out=$(sbx exec "$NAME" bash -lc "cd '$DIR' && $3" 2>&1)
    end=$(now)
    if ! echo "$out" | grep -q "$2"; then
      echo "$1 run $i: did not show \"$2\". Output:"; echo "$out" | tail -20; exit 1
    fi
    t=$(perl -e "printf '%.1f', $end - $start")
    echo "$1 run $i: $t s"
    times="$times $t"
  done
  perl -e '($l,@t)=@ARGV; @t=sort{$a<=>$b}@t; $n=@t; $m=$n%2?$t[$n/2]:($t[$n/2-1]+$t[$n/2])/2;
    printf "%s MEDIAN %.1f s (min %.1f, max %.1f, %d runs)\n\n",$l,$m,$t[0],$t[-1],$n' "$1" $times
}

date
job "Vitest"   "8 passed" "NO_COLOR=1 npx vitest run --reporter=dot"
job "Chromium" "4 passed" "NO_COLOR=1 npx playwright test --project=chromium --reporter=line"
