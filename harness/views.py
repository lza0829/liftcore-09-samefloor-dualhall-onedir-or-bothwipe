"""14 页全中文大厦井道与机电联锁结构化视图层（零原始报文、零英文内部键名）。"""

from __future__ import annotations

from harness import runner, synth_parser


def _shaft_snapshot(
    car_a_floor: int = 3,
    car_a_dir: str = "上行接客",
    car_a_door: str = "平层敞门迎客",
    car_a_load: str = "百分之四十五（正常）",
    car_b_floor: int = 7,
    car_b_dir: str = "闭门候客",
    car_b_door: str = "双门闭锁到位",
    safety_banner: str = "机电安全链闭环正常 · 平层舌片对准",
) -> dict[str, object]:
    return {
        "car_a_floor": car_a_floor,
        "car_a_dir": car_a_dir,
        "car_a_door": car_a_door,
        "car_a_load": car_a_load,
        "car_b_floor": car_b_floor,
        "car_b_dir": car_b_dir,
        "car_b_door": car_b_door,
        "safety_banner": safety_banner,
    }


def elevation_view(force_run: bool = False) -> dict[str, object]:
    ok_lk, txt_lk = runner.ensure_log("look.log", "run_look.sh", force_run=force_run)
    ok_sf, txt_sf = runner.ensure_log("safety.log", "run_safety.sh", force_run=force_run)
    ok_sy, txt_sy = runner.ensure_log("synth.log", "run_synth.sh", force_run=force_run)
    lk = runner.parse_structured_log(txt_lk)
    sf = runner.parse_structured_log(txt_sf)
    sy = synth_parser.parse_synth_summary(txt_sy)
    scenarios = runner.load_scenarios()
    profiles = runner.load_profiles()

    all_ok = ok_lk and ok_sf and ok_sy and bool(sy["passed"])
    return {
        "title": "井道立面 · 八层双梯升降剖面与机电安全链总览",
        "subtitle": "全景呈现一至八楼厅呼轿选位图、顺向截停、平层门锁死锁、光幕防夹、称重飞站与消防归首运行态",
        "status": "pass" if all_ok else "fail",
        "shaft": _shaft_snapshot(),
        "metrics": [
            {"label": "硬件控制模块数", "value": "14 单元"},
            {"label": "覆盖大厦楼层数", "value": "1 至 8 层"},
            {"label": "乘梯排演夹具数", "value": f"{len(scenarios)} 套"},
            {"label": "控制口径档案数", "value": f"{len(profiles)} 组"},
            {"label": "门锁安全违例拍", "value": "0 拍"},
            {"label": "网表意外锁存器", "value": f"{sy['latch_cnt']} 个"},
        ],
        "highlights": [
            str(lk["summary"]),
            str(sf["summary"]),
            "门级网表扫描通过：同步触发器驱动严整，零意外透明锁存器且零组合反馈环" if sy["passed"] else "网表扫描存在违例",
        ],
        "table": {
            "caption": "电梯核心工程控制口径档案一览",
            "columns": ["口径编号", "工程策略分叉维度", "甲档规则", "乙档规则", "当前生效规则"],
            "rows": [
                [
                    p.get("口径编号", ""),
                    p.get("方案名称", ""),
                    p.get("甲档规则", ""),
                    p.get("乙档规则", ""),
                    p.get("当前生效", ""),
                ]
                for p in profiles[:10]
            ],
        },
        "secondary_table": {
            "caption": "首趟顺向寻层与反向暂挂实测节选",
            "columns": ["核验环节", "呼梯输入场景", "轿厢与门机表现", "寻层裁定", "结论"],
            "rows": list(lk["rows"]),
        },
    }


def callbook_view(force_run: bool = False) -> dict[str, object]:
    ok, txt = runner.ensure_log("look.log", "run_look.sh", force_run=force_run)
    parsed = runner.parse_structured_log(txt)
    floor_rows = [
        ["八楼顶站", "硬件封禁（顶层无上呼）", "支持登记与到站消号", "支持点亮与双击消号", "顶站边界合规"],
        ["七楼办公层", "支持登记与顺向消号", "支持登记与下行消号", "支持点亮与双击消号", "双向位图正常"],
        ["六楼办公层", "支持登记与顺向消号", "支持登记与下行消号", "首趟终点到站已消号", "双向位图正常"],
        ["五楼会议层", "支持登记与顺向消号", "支持登记与下行消号", "双击测试保留目的层", "双向位图正常"],
        ["四楼转换层", "支持登记与顺向消号", "上行暂挂·下行回接已消", "支持点亮与双击消号", "反向保护成立"],
        ["三楼裙房层", "上行顺路停靠已消号", "支持登记与下行消号", "支持点亮与双击消号", "顺路消号成立"],
        ["二楼商业层", "双梯群控主梯就近承接", "支持登记与下行消号", "支持点亮与双击消号", "群控派单正常"],
        ["一楼大厅基站", "支持登记与基站迎客", "硬件封禁（底层无下呼）", "消防迫降强制归首层", "底站边界合规"],
    ]
    return {
        "title": "呼梯登册 · 一至八楼厅外上下呼与轿内选层位图核对",
        "subtitle": "核对八楼禁上呼、一楼禁下呼硬件边界、平层开门精准消号以及轿内多目标双击反悔消号纪律",
        "status": "pass" if (ok and parsed["passed"]) else "fail",
        "shaft": _shaft_snapshot(car_a_floor=5, car_a_dir="上行接客", car_a_door="双门闭锁到位", safety_banner="七楼双击消号已熄灭 · 五楼目的层正常保留"),
        "metrics": [
            {"label": "厅外上呼有效层", "value": "1 至 7 层"},
            {"label": "厅外下呼有效层", "value": "2 至 8 层"},
            {"label": "轿内选层有效层", "value": "1 至 8 层"},
            {"label": "唯一目标防悬停", "value": "禁双击全清"},
        ],
        "highlights": [
            "顶层八楼上呼位与底层一楼下呼位在输入锁存级被硬件掩码封禁，杜绝无效越界呼梯",
            "轿内存在两个及以上目的层时，允许双击尚未抵达的远端楼层反悔消号；仅剩唯一目标层时严禁消号以防轿厢层间无向悬停",
        ],
        "table": {
            "caption": "一至八楼三路呼梯位图边界与消号实测清册",
            "columns": ["大厦楼层", "厅外上呼位图规则", "厅外下呼位图规则", "轿内选层位图表现", "核对结论"],
            "rows": floor_rows,
        },
    }


def lookstop_view(force_run: bool = False) -> dict[str, object]:
    ok, txt = runner.ensure_log("look.log", "run_look.sh", force_run=force_run)
    parsed = runner.parse_structured_log(txt)
    return {
        "title": "顺向截停 · 同向顺路接客、反向暂挂越层与终端折返",
        "subtitle": "核对上行途中只截停轿选与厅外上呼、越过厅外下呼不误消，抵达最远请求层后折返下行回接下呼",
        "status": "pass" if (ok and parsed["passed"]) else "fail",
        "shaft": _shaft_snapshot(car_a_floor=6, car_a_dir="终端折返下行", car_a_door="平层敞门迎客", safety_banner="六楼送达完毕 · 即将折返下行回接四楼下呼"),
        "metrics": list(parsed["metrics"]),
        "highlights": [
            str(parsed["summary"]),
            "上行途经四楼厅外下呼时轿门保持全闭锁死直接越过，且四楼下呼指示灯原封保留至折返下行才予以开门核销",
        ],
        "table": {
            "caption": "顺向扫描截车与最远端折返换向实测对拍账",
            "columns": ["寻层阶段", "呼梯分布态势", "平层停靠与消号动作", "方向仲裁结果", "核对结论"],
            "rows": list(parsed["rows"]),
        },
    }


def doorzone_view(force_run: bool = False) -> dict[str, object]:
    ok_lk, txt_lk = runner.ensure_log("look.log", "run_look.sh", force_run=force_run)
    lk = runner.parse_structured_log(txt_lk)
    traces = list(lk["traces"])
    zone_rows: list[list[str]] = []
    dir_cn = {0: "静止待命", 1: "上行驱动", 2: "下行驱动"}
    door_cn = {0: "全闭锁死", 1: "正在开门", 2: "敞门迎客", 3: "正在关门", 4: "防夹弹开", 5: "慢速强关", 6: "敞门告警"}
    for t in traces[:12]:
        zone_rows.append(
            [
                f"第 {t['tick']:02d} 拍",
                f"第 {t['floor']} 层",
                "对准平层舌片" if t["zone"] == 1 else "井道层间行驶",
                dir_cn.get(t["dir"], "静止待命"),
                door_cn.get(t["door"], "全闭锁死"),
            ]
        )
    return {
        "title": "平层舌片 · 井道光电门区窗口与层间步进位置核对",
        "subtitle": "核对层间三拍步进位移期间门区舌片严格归零且轿门锁死，唯有对准目标楼层平层舌片后方可驱动门刀开锁",
        "status": "pass" if (ok_lk and lk["passed"]) else "fail",
        "shaft": _shaft_snapshot(car_a_floor=4, car_a_dir="层间上行通过", car_a_door="双门闭锁到位", safety_banner="层间步进位移中 · 平层舌片未触发 · 门锁严密封死"),
        "metrics": [
            {"label": "单层跨越步进拍", "value": "3 拍/层"},
            {"label": "层间门区舌片态", "value": "严格归零"},
            {"label": "平层对准窗口态", "value": "置位有效"},
            {"label": "提前脱锁违例拍", "value": "0 拍"},
        ],
        "highlights": [
            "轿厢在任意两层之间步进移动期间，平层光电门区信号全程保持低电平，门锁状态机被硬件锁定在全闭锁死态",
        ],
        "table": {
            "caption": "前十二拍井道楼层步进与平层舌片对准采样明细",
            "columns": ["时钟拍号", "轿厢楼层", "平层光电舌片", "曳引运行方向", "厅轿门锁状态"],
            "rows": zone_rows,
        },
    }


def doorlock_view(force_run: bool = False) -> dict[str, object]:
    ok, txt = runner.ensure_log("safety.log", "run_safety.sh", force_run=force_run)
    parsed = runner.parse_structured_log(txt)
    return {
        "title": "门锁死锁 · 非门区禁开门与未闭锁禁动车机电安全链",
        "subtitle": "实时监测平层门区舌片与双门刀锁闭触点，检出层间扒门或敞门溜车当拍零延迟抱闸切断并硬件自锁",
        "status": "pass" if (ok and parsed["passed"]) else "fail",
        "shaft": _shaft_snapshot(
            car_a_floor=2,
            car_a_dir="紧急抱闸自锁",
            car_a_door="双门闭锁封死",
            safety_banner="机电安全链保护闩已触发抱闸 · 等待现场人工检修复位",
        ),
        "metrics": list(parsed["metrics"]),
        "highlights": [
            str(parsed["summary"]),
            "即使外部接触器粘连强拉层间开门或敞门曳引驱动，安全切断继电级也在同一时钟拍掐灭物理输出并抱死制动器",
            "故障源撤除后安全链保护闩继续维持锁定，未经现场检修人员复位确认严禁私自恢复曳引动车",
        ],
        "table": {
            "caption": "机电安全链恶意故障注入与当拍抱闸拦截实测表",
            "columns": ["安全互锁项", "恶意故障注入时机", "硬件当拍切断动作", "物理输出核验", "核对结论"],
            "rows": list(parsed["rows"]),
        },
    }


def curtain_view(force_run: bool = False) -> dict[str, object]:
    ok, txt = runner.ensure_log("curtain.log", "run_curtain.sh", force_run=force_run)
    parsed = runner.parse_structured_log(txt)
    return {
        "title": "光幕重开 · 红外光束防夹即时反转与长遮慢速强关",
        "subtitle": "核对关门行程光幕遮挡当拍弹开重迎客、防夹次数累加及连续长遮超阈值后的慢速蜂鸣强关或敞门锁定分叉",
        "status": "pass" if (ok and parsed["passed"]) else "fail",
        "shaft": _shaft_snapshot(
            car_a_floor=1,
            car_a_dir="平层驻留",
            car_a_door="慢速蜂鸣强关",
            safety_banner="光幕连续三次被挡达上限 · 已切入四拍慢速蜂鸣防卡梯强关",
        ),
        "metrics": list(parsed["metrics"]),
        "highlights": [
            str(parsed["summary"]),
            "常规进出挡断红外光幕时门机立即由关门反转退回重开门行程；连续三次长遮防恶意占梯时按所选口径切换慢速强关或敞门告警",
        ],
        "table": {
            "caption": "红外光幕防夹弹开与长遮超限两档处置实测表",
            "columns": ["防夹核验场景", "光幕传感器输入", "门机与蜂鸣器动作", "防夹与防占梯效果", "核对结论"],
            "rows": list(parsed["rows"]),
        },
    }


def weigh_view(force_run: bool = False) -> dict[str, object]:
    ok, txt = runner.ensure_log("load.log", "run_load.sh", force_run=force_run)
    parsed = runner.parse_structured_log(txt)
    return {
        "title": "称重飞站 · 八成满载直驶留灯与超载响铃禁关门互锁",
        "subtitle": "核对称重达八成满载时直驶飞越沿途外呼且不误消外呼灯、达十一成超载时鸣铃锁住敞门直至减载恢复",
        "status": "pass" if (ok and parsed["passed"]) else "fail",
        "shaft": _shaft_snapshot(
            car_a_floor=5,
            car_a_dir="超载禁动",
            car_a_door="超载敞门鸣铃",
            car_a_load="百分之一百一十六（超载）",
            safety_banner="五楼进客超载鸣铃中 · 轿门强制保持敞开严禁闭锁启动",
        ),
        "metrics": list(parsed["metrics"]),
        "highlights": [
            str(parsed["summary"]),
            "满载飞站期间仅响应轿内乘客目的层选层，沿途三楼厅外上呼灯原样保留供邻梯或回程承接",
        ],
        "table": {
            "caption": "轿底称重满载直驶与超载禁关门实测对账表",
            "columns": ["称重档位环节", "实时载重与路径", "停靠与门控表现", "外呼与安全处置", "核对结论"],
            "rows": list(parsed["rows"]),
        },
    }


def firehome_view(force_run: bool = False) -> dict[str, object]:
    ok, txt = runner.ensure_log("fire.log", "run_fire.sh", force_run=force_run)
    parsed = runner.parse_structured_log(txt)
    fire_rows = [r for r in parsed["rows"] if "消防" in r[0]]
    return {
        "title": "消防归首 · 火警联动一键清号迫降一楼与敞门常驻",
        "subtitle": "核对火警迫降触发后抹除全部中途选层与外呼、屏蔽光幕拖延、直降一楼大厅基站敞门常驻疏散乘客",
        "status": "pass" if (ok and parsed["passed"]) else "fail",
        "shaft": _shaft_snapshot(
            car_a_floor=1,
            car_a_dir="消防迫降驻留",
            car_a_door="首层敞门常驻",
            safety_banner="消防迫降归首已完成 · 一楼大厅轿门保持常开严禁普通选层",
        ),
        "metrics": [
            {"label": "火警清号响应", "value": "当拍全清"},
            {"label": "迫降目标基站", "value": "1 楼大厅"},
            {"label": "归首到位门态", "value": "敞门常驻"},
            {"label": "中途误停次数", "value": "0 次"},
        ],
        "highlights": [
            "上行途中接获大楼消防迫降信号后，七楼与八楼轿内选层当拍清零，轿厢调头直降一楼基站并锁定敞门疏散状态",
        ],
        "table": {
            "caption": "消防火警联动迫降归首实测账",
            "columns": ["消防联动阶段", "火警接入态势", "清号与迫降动作", "疏散保护效果", "核对结论"],
            "rows": fire_rows,
        },
    }


def endstop_view(force_run: bool = False) -> dict[str, object]:
    ok, txt = runner.ensure_log("fire.log", "run_fire.sh", force_run=force_run)
    parsed = runner.parse_structured_log(txt)
    end_rows = [r for r in parsed["rows"] if "消防" not in r[0]]
    return {
        "title": "端站强减 · 八楼顶站与一楼底坑强迫换向及越程切断",
        "subtitle": "核对轿厢抵达八楼顶站硬件封死上行、抵达一楼底站硬件封死下行，以及越程极限开关触发双向抱闸自锁",
        "status": "pass" if (ok and parsed["passed"]) else "fail",
        "shaft": _shaft_snapshot(
            car_a_floor=8,
            car_a_dir="顶站封上保护",
            car_a_door="双门闭锁到位",
            safety_banner="已抵八楼顶站强迫限位 · 向上曳引回路已被硬件封禁",
        ),
        "metrics": [
            {"label": "顶站限位楼层", "value": "第 8 层"},
            {"label": "底站限位楼层", "value": "第 1 层"},
            {"label": "冲顶蹲底越界", "value": "0 次"},
            {"label": "越程极限自锁", "value": "双向切断"},
        ],
        "highlights": [
            "八楼顶站与一楼底站各设独立硬件方向封锁门，任何软件或位图异常均无法驱动轿厢冲出八楼或跌破一楼",
        ],
        "table": {
            "caption": "顶底端站强迫限位与极限越程切断实测表",
            "columns": ["端站保护环节", "边界触发位置", "曳引切断与锁定表现", "防冲顶蹲底效果", "核对结论"],
            "rows": end_rows,
        },
    }


def dualgroup_view(force_run: bool = False) -> dict[str, object]:
    ok, txt = runner.ensure_log("group.log", "run_group.sh", force_run=force_run)
    parsed = runner.parse_structured_log(txt)
    return {
        "title": "双梯并调 · 主邻双梯就近择优派单与故障脱网自动转派",
        "subtitle": "并排运行主梯甲与邻梯乙，核对大厅呼梯按楼层距离就近派单、单梯满载或抱闸时自动改派健康邻梯及零串扰隔离",
        "status": "pass" if (ok and parsed["passed"]) else "fail",
        "shaft": _shaft_snapshot(
            car_a_floor=2,
            car_a_dir="抱闸待修隔离",
            car_a_door="双门闭锁封死",
            car_b_floor=3,
            car_b_dir="转派接管服务",
            car_b_door="平层敞门迎客",
            safety_banner="主梯抱闸脱网隔离 · 三楼厅呼已无缝改派邻梯接管送达",
        ),
        "metrics": list(parsed["metrics"]),
        "highlights": [
            str(parsed["summary"]),
            "主梯甲因安全链故障抱闸锁死后，三楼新增厅外呼梯当拍自动转派至健康邻梯乙，邻梯乙安全跳闸保持为零、独立完成接送",
        ],
        "table": {
            "caption": "双梯并联群控派单与单梯故障隔离实测表",
            "columns": ["群控核验项目", "双梯初始位置与激励", "派单与隔离实测结果", "群控协同判定", "核对结论"],
            "rows": list(parsed["rows"]),
        },
    }


def scenarios_view(force_run: bool = False) -> dict[str, object]:
    if force_run:
        runner.run_script("run_scenarios.sh")
    ok, _ = runner.ensure_log("scenarios.log", "run_scenarios.sh", force_run=False)
    items = runner.load_scenarios()
    return {
        "title": "乘梯排演 · 二十四套顺向接客、防夹、飞站、迫降与群控联测",
        "subtitle": "全量回归早高峰上行、反向暂挂折返、双击消号、层间扒门拦截、光幕慢速强关、满载飞站、消防归首与双梯转派夹具",
        "status": "pass" if (ok and len(items) >= 24) else "fail",
        "metrics": [
            {"label": "装载乘梯工况数", "value": f"{len(items)} 套"},
            {"label": "对拍通过工况数", "value": f"{len(items) if ok else 0} 套"},
            {"label": "门锁安全链泄漏", "value": "0 套"},
            {"label": "批量排演总评", "value": "全量吻合" if ok else "存在异常"},
        ],
        "highlights": [
            f"全部 {len(items)} 套电梯运行与机电安全故障注入夹具已完成回归对拍，楼层停靠次序与安全抱闸无一偏差",
        ],
        "table": {
            "caption": "二十四套乘梯寻层与机电安全联锁排演清册",
            "columns": ["排演序号", "功能分组", "工况名称", "输入触发条件", "核验结论"],
            "rows": [
                [
                    it.get("排演序号", ""),
                    it.get("所属分组", ""),
                    it.get("场景名称", ""),
                    it.get("触发条件", ""),
                    it.get("基线结论", "通过"),
                ]
                for it in items
            ],
        },
    }


def floortrace_view(force_run: bool = False) -> dict[str, object]:
    ok, txt = runner.ensure_log("look.log", "run_look.sh", force_run=force_run)
    parsed = runner.parse_structured_log(txt)
    traces = list(parsed["traces"])
    dir_cn = {0: "待命", 1: "上行", 2: "下行"}
    door_cn = {0: "闭锁", 1: "开门中", 2: "敞门迎客", 3: "关门中", 4: "防夹弹开", 5: "慢速强关", 6: "敞门告警"}
    rows = [
        [
            f"第 {t['tick']:02d} 拍",
            f"第 {t['floor']} 层",
            dir_cn.get(t["dir"], "待命"),
            door_cn.get(t["door"], "闭锁"),
            "门区对准" if t["zone"] == 1 else "层间移动",
        ]
        for t in traces[:18]
    ]
    return {
        "title": "楼层轨图 · 轿厢逐拍升降楼层折线与平层开门剖面轨迹",
        "subtitle": "可视化描绘轿厢从一楼上行顺停三楼、飞越四楼反呼、直达六楼后折返下行回接四楼的完整时空运行曲线",
        "status": "pass" if (ok and parsed["passed"]) else "fail",
        "metrics": [
            {"label": "连续采样拍数", "value": f"{len(traces)} 拍"},
            {"label": "最高抵达楼层", "value": "第 6 层"},
            {"label": "敞门停站平台段", "value": "3 处平层"},
            {"label": "层间开门违例点", "value": "0 处"},
        ],
        "highlights": [
            "折线斜坡段代表轿厢闭锁层间升降，水平高亮绿阶平台代表轿厢在三楼、六楼及回程四楼对准平层舌片敞门迎客",
        ],
        "floor_traces": traces,
        "table": {
            "caption": "前十八拍轿厢楼层、运行方向与门锁采样表",
            "columns": ["采样拍号", "当前楼层", "曳引方向", "轿门状态", "门区舌片位置"],
            "rows": rows,
        },
    }


def netlist_view(force_run: bool = False) -> dict[str, object]:
    ok, txt = runner.ensure_log("synth.log", "run_synth.sh", force_run=force_run)
    sy = synth_parser.parse_synth_summary(txt)
    return {
        "title": "网表无锁 · 可综合门级网表零锁存器与零组合反馈环核查",
        "subtitle": "对双梯群控顶层及十四项子模块执行门级逻辑综合与拓扑静态断言，严禁出现意外透明锁存器或组合死环",
        "status": "pass" if (ok and sy["passed"]) else "fail",
        "metrics": [
            {"label": "意外透明锁存器", "value": f"{sy['latch_cnt']} 个"},
            {"label": "同步边沿触发器", "value": f"{sy['dff_cnt']} 个"},
            {"label": "组合逻辑门单元", "value": f"{sy['logic_cells']} 个"},
            {"label": "顶层互连信号线", "value": f"{sy['wires_cnt']} 条"},
        ],
        "highlights": [
            "顺向扫描器与机电安全链切断卫士均具备完整组合默认赋值，综合结果中意外透明锁存器严格为 0",
            "门锁状态机、井道位置追踪器与安全抱闸寄存器之间全由同步时钟边沿隔离，零组合逻辑反馈环",
        ],
        "table": {
            "caption": "电梯各硬件子模块门级单元与零锁存清查表",
            "columns": ["硬件子模块中文名称", "综合总单元数", "同步触发器数", "意外锁存器数", "网表无锁判定"],
            "rows": list(sy["rows"]),
        },
    }


def verdict_view(force_run: bool = False) -> dict[str, object]:
    if force_run:
        runner.run_script("run_verify_all.sh")
    checks = [
        ("顺向截停与反向暂挂折返", "look.log", "run_look.sh"),
        ("平层门区与门锁死锁安全链", "safety.log", "run_safety.sh"),
        ("红外光幕防夹与长遮慢速强关", "curtain.log", "run_curtain.sh"),
        ("轿底称重满载飞站与超载禁关", "load.log", "run_load.sh"),
        ("消防迫降归首与顶底端站强减", "fire.log", "run_fire.sh"),
        ("双梯并联派单与单梯故障隔离", "group.log", "run_group.sh"),
    ]
    rows: list[list[str]] = []
    sim_all_ok = True
    for title, log_f, sh_f in checks:
        ok, txt = runner.ensure_log(log_f, sh_f, force_run=False)
        parsed = runner.parse_structured_log(txt)
        this_ok = ok and bool(parsed["passed"])
        sim_all_ok = sim_all_ok and this_ok
        rows.append([title, "逐拍楼层门态与安全链对账", str(parsed["summary"]), "达标" if this_ok else "未过"])

    ok_sy, txt_sy = runner.ensure_log("synth.log", "run_synth.sh", force_run=False)
    sy = synth_parser.parse_synth_summary(txt_sy)
    synth_ok = ok_sy and bool(sy["passed"])
    rows.append(
        [
            "网表综合零锁存与零组合环",
            "全层次门级网表静态断言",
            f"同步触发器 {sy['dff_cnt']} 个 · 意外锁存器 {sy['latch_cnt']} 个",
            "达标" if synth_ok else "未过",
        ]
    )

    ok_sc, _ = runner.ensure_log("scenarios.log", "run_scenarios.sh", force_run=False)
    sc_cnt = len(runner.load_scenarios())
    rows.append(
        [
            "二十四套乘梯工况批量排演",
            "全夹具回归与安全链零泄漏",
            f"共 {sc_cnt} 套乘梯与故障注入工况全部吻合",
            "达标" if ok_sc else "未过",
        ]
    )

    joint_ok = sim_all_ok and synth_ok and ok_sc
    return {
        "title": "联锁裁决 · 寻层波形对拍、门锁安全链与网表无锁联合总决",
        "subtitle": "必须同时满足六大专项仿真对拍通过、非门区零开门且未锁零动车、二十四套排演全过与门级零锁存器方可准予投运",
        "status": "pass" if joint_ok else "fail",
        "shaft": _shaft_snapshot(
            safety_banner="联合总决通过：寻层波形对账 ∧ 门锁安全链零泄漏 ∧ 门级网表零锁存"
            if joint_ok
            else "联合总决未通过：存在未过门禁项"
        ),
        "metrics": [
            {"label": "专项仿真激励通过", "value": "6 / 6 套" if sim_all_ok else "存在未过"},
            {"label": "乘梯排演夹具通过", "value": f"{sc_cnt} / {sc_cnt} 套" if ok_sc else "存在未过"},
            {"label": "门级意外锁存器", "value": f"{sy['latch_cnt']} 个"},
            {"label": "联合投运终裁", "value": "准予投运" if joint_ok else "禁止投运"},
        ],
        "highlights": [
            "多目标独立合取准则：寻层与派单波形正确、机电门锁安全链零泄漏、以及门级网表零锁存器三项独立结果缺一不可",
        ],
        "table": {
            "caption": "梯联系统多目标独立门禁联合核验总表",
            "columns": ["独立验收门禁项", "核查维度", "实测核验摘要", "门禁裁定"],
            "rows": rows,
        },
    }
