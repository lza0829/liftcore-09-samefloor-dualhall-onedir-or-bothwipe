import React, { useEffect, useState } from "react";

const RING_UPPER = [
  { num: "01", key: "elevation", label: "井道立面", api: "/api/elevation" },
  { num: "02", key: "callbook", label: "呼梯登册", api: "/api/callbook" },
  { num: "03", key: "lookstop", label: "顺向截停", api: "/api/lookstop" },
  { num: "04", key: "doorzone", label: "平层舌片", api: "/api/doorzone" },
  { num: "05", key: "weigh", label: "称重飞站", api: "/api/weigh" },
  { num: "06", key: "firehome", label: "消防归首", api: "/api/firehome" },
  { num: "07", key: "dualgroup", label: "双梯并调", api: "/api/dualgroup" }
];

const RING_LOWER = [
  { num: "08", key: "doorlock", label: "门锁死锁", api: "/api/doorlock" },
  { num: "09", key: "curtain", label: "光幕重开", api: "/api/curtain" },
  { num: "10", key: "endstop", label: "端站强减", api: "/api/endstop" },
  { num: "11", key: "scenarios", label: "乘梯排演", api: "/api/scenarios" },
  { num: "12", key: "floortrace", label: "楼层轨图", api: "/api/floortrace" },
  { num: "13", key: "netlist", label: "网表无锁", api: "/api/netlist" },
  { num: "14", key: "verdict", label: "联锁裁决", api: "/api/verdict" }
];

const ALL_PAGES = [...RING_UPPER, ...RING_LOWER];

function formatCell(val) {
  const s = String(val ?? "");
  if (["通过", "吻合", "达标", "零锁存合格", "准予投运"].includes(s)) {
    return <span className="pill pill-jade">{s}</span>;
  }
  if (s.includes("失败") || s.includes("未过") || s.includes("违例") || s.includes("禁止")) {
    return <span className="pill pill-crimson">{s}</span>;
  }
  if (s.includes("敞门") || s.includes("强关") || s.includes("抱闸")) {
    return <span className="pill pill-amber">{s}</span>;
  }
  if (s.includes("闭锁") || s.includes("对准")) {
    return <span className="pill pill-jade">{s}</span>;
  }
  return s;
}

function ShaftTowerSvg({ shaft }) {
  const sh = shaft || {
    car_a_floor: 3,
    car_a_dir: "上行接客",
    car_a_door: "平层敞门迎客",
    car_a_load: "百分之四十五（正常）",
    car_b_floor: 7,
    car_b_dir: "闭门候客",
    car_b_door: "双门闭锁到位",
    safety_banner: "机电安全链闭环正常"
  };

  const floors = [8, 7, 6, 5, 4, 3, 2, 1];
  const rowH = 40;
  const topY = 24;
  const carAY = topY + (8 - sh.car_a_floor) * rowH + 5;
  const carBY = topY + (8 - sh.car_b_floor) * rowH + 5;
  const aOpen = String(sh.car_a_door).includes("敞门");
  const aTrip = String(sh.car_a_dir).includes("抱闸") || String(sh.car_a_dir).includes("超载");

  return (
    <aside className="shaft-tower-card">
      <div className="section-bar">
        <span>八层双井道立面剖面塔</span>
        <span style={{ fontSize: "12px", color: "#b8860b" }}>1 至 8 层</span>
      </div>
      <svg viewBox="0 0 295 360" width="100%" height="348" aria-label="八层电梯双井道剖面塔">
        <rect x="0" y="0" width="295" height="360" rx="10" fill="#efeae0" />
        <text x="108" y="16" textAnchor="middle" fontSize="11" fontWeight="700" fill="#3b2638">
          主梯甲井道
        </text>
        <text x="224" y="16" textAnchor="middle" fontSize="11" fontWeight="700" fill="#3b2638">
          邻梯乙井道
        </text>

        {/* 双井道导轨 */}
        <rect x="64" y={topY} width="88" height={rowH * 8} rx="5" fill="#2c2229" />
        <rect x="180" y={topY} width="88" height={rowH * 8} rx="5" fill="#2c2229" />
        <line x1="108" y1={topY} x2="108" y2={topY + rowH * 8} stroke="#5d4a58" strokeDasharray="4 4" />
        <line x1="224" y1={topY} x2="224" y2={topY + rowH * 8} stroke="#5d4a58" strokeDasharray="4 4" />

        {/* 八层楼板标尺与平层舌片标记 */}
        {floors.map((flr, idx) => {
          const y = topY + idx * rowH;
          return (
            <g key={flr}>
              <line x1="8" y1={y + rowH} x2="286" y2={y + rowH} stroke="#cbbba0" strokeWidth="1" />
              <text x="32" y={y + 24} textAnchor="middle" fontSize="12" fontWeight="700" fill="#3b2638">
                {flr}层
              </text>
              {/* 平层光电舌片 */}
              <rect x="58" y={y + 14} width="5" height="12" fill="#b8860b" rx="1" />
              <rect x="174" y={y + 14} width="5" height="12" fill="#b8860b" rx="1" />
            </g>
          );
        })}

        {/* 主梯甲轿厢 */}
        <rect
          x="72"
          y={carAY}
          width="72"
          height="30"
          rx="4"
          fill={aTrip ? "#b92b3a" : aOpen ? "#157a56" : "#d4a438"}
          stroke="#fff7e0"
          strokeWidth="1.5"
        />
        {aOpen ? (
          <>
            <rect x="76" y={carAY + 4} width="14" height="22" fill="#e4f5ee" rx="1" />
            <rect x="126" y={carAY + 4} width="14" height="22" fill="#e4f5ee" rx="1" />
          </>
        ) : (
          <line x1="108" y1={carAY + 4} x2="108" y2={carAY + 26} stroke="#2a1928" strokeWidth="2" />
        )}
        <text x="108" y={carAY + 19} textAnchor="middle" fontSize="10.5" fontWeight="700" fill="#ffffff">
          {aOpen ? "敞门" : aTrip ? "抱闸" : "闭锁"}
        </text>

        {/* 邻梯乙轿厢 */}
        <rect
          x="188"
          y={carBY}
          width="72"
          height="30"
          rx="4"
          fill={String(sh.car_b_door).includes("敞门") ? "#157a56" : "#7e5a7b"}
          stroke="#fff7e0"
          strokeWidth="1.5"
        />
        <text x="224" y={carBY + 19} textAnchor="middle" fontSize="10.5" fontWeight="700" fill="#ffffff">
          {String(sh.car_b_door).includes("敞门") ? "敞门" : "闭锁"}
        </text>
      </svg>

      <div className="shaft-meta-box">
        <div><strong>主梯甲：</strong>{sh.car_a_floor} 层 · {sh.car_a_dir} · {sh.car_a_door}</div>
        <div style={{ marginTop: "4px" }}><strong>轿厢称重：</strong>{sh.car_a_load}</div>
        <div style={{ marginTop: "4px" }}><strong>邻梯乙：</strong>{sh.car_b_floor} 层 · {sh.car_b_dir} · {sh.car_b_door}</div>
        <div style={{ marginTop: "6px", color: "#563551", fontWeight: 700 }}>{sh.safety_banner}</div>
      </div>
    </aside>
  );
}

function FloorProfileChart({ traces }) {
  if (!Array.isArray(traces) || traces.length === 0) return null;
  const padL = 56;
  const padT = 20;
  const stepX = 16;
  const floorH = 22;
  const width = padL + traces.length * stepX + 24;
  const height = padT + 8 * floorH + 28;

  const yOf = (flr) => padT + (8 - flr) * floorH + 8;
  const polyPoints = traces.map((t, idx) => `${padL + idx * stepX},${yOf(t.floor)}`).join(" ");

  return (
    <div className="trace-chart-card">
      <div className="section-bar">
        <span>轿厢逐拍升降时空折线图（一楼顺停三楼 → 越四楼反呼 → 六楼折返 → 回接四楼）</span>
        <span style={{ fontSize: "12px", color: "#157a56" }}>翡翠圆点：平层敞门迎客拍</span>
      </div>
      <div style={{ overflowX: "auto" }}>
        <svg viewBox={`0 0 ${width} ${height}`} width="100%" height={height}>
          {[8, 7, 6, 5, 4, 3, 2, 1].map((flr) => {
            const y = yOf(flr);
            return (
              <g key={flr}>
                <line x1={padL} y1={y} x2={width - 14} y2={y} stroke="#e5dfd2" strokeDasharray="4 4" />
                <text x="14" y={y + 4} fontSize="11" fontWeight="600" fill="#563551">
                  {flr}层
                </text>
              </g>
            );
          })}
          <polyline
            fill="none"
            stroke="#563551"
            strokeWidth="2.6"
            points={polyPoints}
          />
          {traces.map((t, idx) => {
            const cx = padL + idx * stepX;
            const cy = yOf(t.floor);
            const isOpen = t.door !== 0;
            return (
              <circle
                key={idx}
                cx={cx}
                cy={cy}
                r={isOpen ? 4.5 : 2.3}
                fill={isOpen ? "#157a56" : "#b8860b"}
              />
            );
          })}
        </svg>
      </div>
    </div>
  );
}

function LedgerTable({ table }) {
  if (!table || !Array.isArray(table.columns)) return null;
  return (
    <div className="ledger-table-card">
      <div className="section-bar">
        <span>{table.caption || "结构化对账表"}</span>
        <span style={{ fontSize: "12px", color: "#655d5e", fontWeight: 500 }}>
          共 {(table.rows || []).length} 项记录
        </span>
      </div>
      <div style={{ overflowX: "auto" }}>
        <table className="lift-table">
          <thead>
            <tr>
              {table.columns.map((col, idx) => (
                <th key={idx}>{col}</th>
              ))}
            </tr>
          </thead>
          <tbody>
            {(table.rows || []).map((r, rIdx) => (
              <tr key={rIdx}>
                {r.map((c, cIdx) => (
                  <td key={cIdx}>{formatCell(c)}</td>
                ))}
              </tr>
            ))}
          </tbody>
        </table>
      </div>
    </div>
  );
}

export default function App() {
  const [activeKey, setActiveKey] = useState("elevation");
  const [payload, setPayload] = useState(null);
  const [busy, setBusy] = useState(false);
  const [errText, setErrText] = useState("");

  const curPage = ALL_PAGES.find((p) => p.key === activeKey) || ALL_PAGES[0];

  async function fetchPage(page, rerun = false) {
    setBusy(true);
    setErrText("");
    try {
      const resp = await fetch(page.api, { method: rerun ? "POST" : "GET" });
      if (!resp.ok) {
        throw new Error(`服务返回异常（状态码 ${resp.status}）`);
      }
      const data = await resp.json();
      setPayload(data);
    } catch (e) {
      setErrText(e.message || "读取电梯核验视图失败");
    } finally {
      setBusy(false);
    }
  }

  useEffect(() => {
    fetchPage(curPage, false);
  }, [activeKey]);

  const isPass = (payload?.status || "pass") === "pass";
  const ledFloor = payload?.shaft?.car_a_floor ?? 3;

  return (
    <div className="lobby-frame">
      <header className="arch-lintel">
        <div className="lintel-brand">
          <div className="floor-led-box" aria-hidden="true">
            <span className="floor-led-num">{ledFloor}F</span>
            <span className="floor-led-tag">主梯平层</span>
          </div>
          <div>
            <h1 className="lintel-title">梯联 · 多层电梯顺向寻层与平层门锁安全联锁中枢</h1>
            <p className="lintel-sub">
              双向呼梯位图 · 顺向同路截停 · 平层舌片门锁死锁 · 光幕防夹慢速强关 · 称重飞站 · 消防归首与网表零锁存核查
            </p>
          </div>
        </div>
        <div className="lintel-controls">
          <span className={`seal-indicator ${isPass ? "" : "fail"}`}>
            {isPass ? "安全链与网表核验通过" : "存在待排查安全告警"}
          </span>
          <button
            type="button"
            className="brass-action-btn"
            disabled={busy}
            onClick={() => fetchPage(curPage, true)}
          >
            {busy ? "硬件激励运行中…" : "现场重跑本项核验"}
          </button>
        </div>
      </header>

      <nav className="cop-button-deck" aria-label="电梯操纵盘双环十四键导航">
        <div className="cop-ring-row">
          {RING_UPPER.map((item) => (
            <button
              key={item.key}
              type="button"
              className={`cop-round-btn ${activeKey === item.key ? "active" : ""}`}
              onClick={() => setActiveKey(item.key)}
            >
              <span className="cop-key-cap">{item.num}</span>
              <span>{item.label}</span>
            </button>
          ))}
        </div>
        <div className="cop-ring-row">
          {RING_LOWER.map((item) => (
            <button
              key={item.key}
              type="button"
              className={`cop-round-btn ${activeKey === item.key ? "active" : ""}`}
              onClick={() => setActiveKey(item.key)}
            >
              <span className="cop-key-cap">{item.num}</span>
              <span>{item.label}</span>
            </button>
          ))}
        </div>
      </nav>

      {errText ? (
        <div className="right-pane-banner" style={{ marginTop: "16px", borderLeftColor: "#b92b3a" }}>
          <div>
            <h2>接口通信提示</h2>
            <p>{errText}</p>
          </div>
        </div>
      ) : null}

      {payload ? (
        <div className="atrium-workspace">
          <ShaftTowerSvg shaft={payload.shaft} />

          <main className="right-column-stack">
            <section className="right-pane-banner">
              <div>
                <h2>{payload.title}</h2>
                <p>{payload.subtitle}</p>
              </div>
              <span className={`pill ${isPass ? "pill-jade" : "pill-crimson"}`}>
                {isPass ? "本项对拍吻合" : "本项检出异常"}
              </span>
            </section>

            <section className="metrics-strip-card">
              <div className="section-bar">
                <span>核心硬件联锁计量与核验摘要</span>
              </div>
              <div className={`kpi-matrix ${(payload.metrics || []).length >= 6 ? "six" : ""}`}>
                {(payload.metrics || []).map((m, idx) => (
                  <div className="kpi-cell" key={idx}>
                    <div className="kpi-name">{m.label}</div>
                    <div className="kpi-val">{m.value}</div>
                  </div>
                ))}
              </div>
              <ul className="notes-stack">
                {(payload.highlights || []).map((h, idx) => (
                  <li key={idx}>{h}</li>
                ))}
              </ul>
            </section>

            {payload.floor_traces ? <FloorProfileChart traces={payload.floor_traces} /> : null}

            <LedgerTable table={payload.table} />
            {payload.secondary_table ? <LedgerTable table={payload.secondary_table} /> : null}
          </main>
        </div>
      ) : null}
    </div>
  );
}
