#!/bin/sh
set -e
ROOT="$(CDPATH= cd -- "$(dirname "$0")/.." && pwd)"
OUT="$ROOT/data/runs"
mkdir -p "$OUT"
cd "$ROOT"
yosys -Q -p "
  read_verilog -I rtl rtl/call_bitmap_reg.v rtl/look_dir_scanner.v rtl/shaft_pos_tracker.v rtl/limit_endstop_guard.v rtl/load_weigh_unit.v rtl/curtain_reopen_ctrl.v rtl/door_lock_fsm.v rtl/fire_homing_ctrl.v rtl/idle_park_timer.v rtl/safety_chain_monitor.v rtl/lift_telemetry.v rtl/liftcore_single.v rtl/dual_lift_group_top.v
  hierarchy -check -top dual_lift_group_top
  proc; opt; fsm; opt; memory; opt
  check -assert
  stat
" 2>&1 | tee "$OUT/synth.log"

if grep -E '\$_DLATCH|\$dlatch' "$OUT/synth.log" >/dev/null 2>&1; then
  echo "SYNTH_FAIL|检出意外透明锁存器" | tee -a "$OUT/synth.log"
  exit 1
fi
if grep -Ei "inferred latch|latches were inferred|combinational loop" "$OUT/synth.log" >/dev/null 2>&1; then
  echo "SYNTH_FAIL|检出锁存器或组合反馈环违例" | tee -a "$OUT/synth.log"
  exit 1
fi
echo "SYNTH_PASS|网表零锁存器且零组合环路核查通过" | tee -a "$OUT/synth.log"
