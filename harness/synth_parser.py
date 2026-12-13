"""门级综合报告结构化中文解析器。"""

from __future__ import annotations

import re

MODULE_CN_MAP = {
    "dual_lift_group_top": "双梯并联群控与隔离顶层",
    "liftcore_single": "单梯数字逻辑与安全链核心",
    "call_bitmap_reg": "厅呼与轿选双向位图寄存器",
    "look_dir_scanner": "顺向截车与折返换向扫描器",
    "shaft_pos_tracker": "井道步进寻址与平层舌片器",
    "limit_endstop_guard": "顶底端站强迫换向切断卫士",
    "load_weigh_unit": "轿底称重飞站与超载裁决器",
    "curtain_reopen_ctrl": "红外光幕防夹与慢速强关器",
    "door_lock_fsm": "厅轿双门刀机械门锁状态机",
    "fire_homing_ctrl": "消防火警迫降归首控制器",
    "idle_park_timer": "空闲超时待命与返首计时器",
    "safety_chain_monitor": "独立机电安全链抱闸监视器",
    "lift_telemetry": "停靠越层与安全跳闸计数器",
}


def parse_synth_summary(log_text: str) -> dict[str, object]:
    passed = "SYNTH_PASS" in log_text
    latch_cnt = 0
    dff_cnt = 0
    logic_cells = 0
    wires_cnt = 0
    cur_mod = ""
    mod_stats: dict[str, dict[str, int]] = {}

    for raw in log_text.splitlines():
        line = raw.strip()
        m_head = re.match(r"^===\s+([A-Za-z0-9_]+)\s+===$", line)
        if m_head:
            cur_mod = m_head.group(1)
            mod_stats.setdefault(cur_mod, {"cells": 0, "dff": 0, "latch": 0})
            continue
        m_wires = re.match(r"^Number of wires:\s+(\d+)", line)
        if m_wires and cur_mod == "dual_lift_group_top":
            wires_cnt = int(m_wires.group(1))
            continue
        m_cells = re.match(r"^Number of cells:\s+(\d+)", line)
        if m_cells and cur_mod:
            mod_stats.setdefault(cur_mod, {"cells": 0, "dff": 0, "latch": 0})["cells"] = int(m_cells.group(1))
            continue
        m_item = re.match(r"^(\$[A-Za-z0-9_]+)\s+(\d+)$", line)
        if m_item and cur_mod:
            cname, cnum = m_item.group(1).upper(), int(m_item.group(2))
            if "DLATCH" in cname or "LATCH" in cname:
                latch_cnt += cnum
                mod_stats[cur_mod]["latch"] += cnum
            elif "DFF" in cname:
                dff_cnt += cnum
                mod_stats[cur_mod]["dff"] += cnum
            else:
                logic_cells += cnum

    rows: list[list[str]] = []
    for eng_name, cn_name in MODULE_CN_MAP.items():
        st = mod_stats.get(eng_name, {"cells": 0, "dff": 0, "latch": 0})
        if st["cells"] == 0 and eng_name != "dual_lift_group_top":
            continue
        verdict = "零锁存合格" if st["latch"] == 0 else "检出锁存违例"
        rows.append(
            [
                cn_name,
                f"{st['cells']} 个",
                f"{st['dff']} 个",
                f"{st['latch']} 个",
                verdict,
            ]
        )

    return {
        "passed": passed and latch_cnt == 0,
        "latch_cnt": latch_cnt,
        "dff_cnt": dff_cnt,
        "logic_cells": logic_cells,
        "wires_cnt": wires_cnt,
        "rows": rows,
    }
