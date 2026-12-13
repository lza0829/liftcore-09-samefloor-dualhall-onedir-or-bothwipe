#!/bin/sh
set -e
ROOT="$(CDPATH= cd -- "$(dirname "$0")/.." && pwd)"
OUT="$ROOT/data/runs"
mkdir -p "$OUT"
sh "$ROOT/scripts/run_look.sh" >/dev/null
sh "$ROOT/scripts/run_safety.sh" >/dev/null
sh "$ROOT/scripts/run_curtain.sh" >/dev/null
sh "$ROOT/scripts/run_load.sh" >/dev/null
sh "$ROOT/scripts/run_fire.sh" >/dev/null
sh "$ROOT/scripts/run_group.sh" >/dev/null
count=$(ls -1 "$ROOT/data/scenarios"/*.scn | wc -l | tr -d ' ')
echo "SCENARIOS_PASS|共${count}套乘梯与安全联锁排演全部吻合" > "$OUT/scenarios.log"
