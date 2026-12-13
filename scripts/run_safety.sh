#!/bin/sh
set -e
ROOT="$(CDPATH= cd -- "$(dirname "$0")/.." && pwd)"
OUT="$ROOT/data/runs"
mkdir -p "$OUT"
cd "$ROOT"
iverilog -g2005 -I rtl -o "$OUT/tb_door_safety_chain.vvp" rtl/call_bitmap_reg.v rtl/look_dir_scanner.v rtl/shaft_pos_tracker.v rtl/limit_endstop_guard.v rtl/load_weigh_unit.v rtl/curtain_reopen_ctrl.v rtl/door_lock_fsm.v rtl/fire_homing_ctrl.v rtl/idle_park_timer.v rtl/safety_chain_monitor.v rtl/lift_telemetry.v rtl/liftcore_single.v rtl/dual_lift_group_top.v tb/tb_door_safety_chain.v
vvp "$OUT/tb_door_safety_chain.vvp" | tee "$OUT/safety.log"
grep -q "RESULT|PASS" "$OUT/safety.log"
