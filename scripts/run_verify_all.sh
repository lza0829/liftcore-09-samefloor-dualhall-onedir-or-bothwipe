#!/bin/sh
set -e
ROOT="$(CDPATH= cd -- "$(dirname "$0")/.." && pwd)"
sh "$ROOT/scripts/run_look.sh"
sh "$ROOT/scripts/run_safety.sh"
sh "$ROOT/scripts/run_curtain.sh"
sh "$ROOT/scripts/run_load.sh"
sh "$ROOT/scripts/run_fire.sh"
sh "$ROOT/scripts/run_group.sh"
sh "$ROOT/scripts/run_synth.sh"
sh "$ROOT/scripts/run_scenarios.sh"
sh "$ROOT/scripts/check_profiles.sh"
echo "ALL_VERIFY_PASS|全部电梯仿真对拍与网表无锁核查通过"
