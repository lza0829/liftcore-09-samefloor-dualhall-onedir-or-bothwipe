"""梯联结构化观测后端服务（端口 10150，严格净化输出确保页面无任何原始 JSON 文本块）。"""

from __future__ import annotations

from typing import Any

from fastapi import FastAPI
from fastapi.middleware.cors import CORSMiddleware

from harness import views

app = FastAPI(title="梯联 · 多层电梯顺向寻层与平层门锁安全联锁控制中枢", version="1.0.0")
app.add_middleware(
    CORSMiddleware,
    allow_origins=["*"],
    allow_methods=["*"],
    allow_headers=["*"],
)


def _clean_str(val: Any) -> str:
    text = str(val or "").strip()
    if text.startswith("{") or text.startswith("["):
        return ""
    return text


def _sanitize(payload: dict[str, Any]) -> dict[str, Any]:
    highlights = [_clean_str(x) for x in (payload.get("highlights") or [])]
    highlights = [x for x in highlights if x]

    out: dict[str, Any] = {
        "title": _clean_str(payload.get("title")),
        "subtitle": _clean_str(payload.get("subtitle")),
        "status": _clean_str(payload.get("status") or "pass"),
        "metrics": [
            {"label": _clean_str(m.get("label")), "value": _clean_str(m.get("value"))}
            for m in (payload.get("metrics") or [])
        ],
        "highlights": highlights,
    }
    if payload.get("shaft") is not None:
        sh = payload["shaft"]
        out["shaft"] = {
            "car_a_floor": int(sh.get("car_a_floor", 1)),
            "car_a_dir": _clean_str(sh.get("car_a_dir")),
            "car_a_door": _clean_str(sh.get("car_a_door")),
            "car_a_load": _clean_str(sh.get("car_a_load")),
            "car_b_floor": int(sh.get("car_b_floor", 7)),
            "car_b_dir": _clean_str(sh.get("car_b_dir")),
            "car_b_door": _clean_str(sh.get("car_b_door")),
            "safety_banner": _clean_str(sh.get("safety_banner")),
        }
    if payload.get("table") is not None:
        tbl = payload["table"]
        out["table"] = {
            "caption": _clean_str(tbl.get("caption")),
            "columns": [_clean_str(c) for c in (tbl.get("columns") or [])],
            "rows": [[_clean_str(cell) for cell in row] for row in (tbl.get("rows") or [])],
        }
    if payload.get("secondary_table") is not None:
        stbl = payload["secondary_table"]
        out["secondary_table"] = {
            "caption": _clean_str(stbl.get("caption")),
            "columns": [_clean_str(c) for c in (stbl.get("columns") or [])],
            "rows": [[_clean_str(cell) for cell in row] for row in (stbl.get("rows") or [])],
        }
    if payload.get("floor_traces") is not None:
        out["floor_traces"] = payload["floor_traces"]
    return out


@app.get("/api/health")
def api_health():
    return {"status": "pass", "service": "liftcore", "ready": True}


@app.get("/api/elevation")
def get_elevation():
    return _sanitize(views.elevation_view(force_run=False))


@app.post("/api/elevation")
def run_elevation():
    return _sanitize(views.elevation_view(force_run=True))


@app.get("/api/callbook")
def get_callbook():
    return _sanitize(views.callbook_view(force_run=False))


@app.post("/api/callbook")
def run_callbook():
    return _sanitize(views.callbook_view(force_run=True))


@app.get("/api/lookstop")
def get_lookstop():
    return _sanitize(views.lookstop_view(force_run=False))


@app.post("/api/lookstop")
def run_lookstop():
    return _sanitize(views.lookstop_view(force_run=True))


@app.get("/api/doorzone")
def get_doorzone():
    return _sanitize(views.doorzone_view(force_run=False))


@app.post("/api/doorzone")
def run_doorzone():
    return _sanitize(views.doorzone_view(force_run=True))


@app.get("/api/doorlock")
def get_doorlock():
    return _sanitize(views.doorlock_view(force_run=False))


@app.post("/api/doorlock")
def run_doorlock():
    return _sanitize(views.doorlock_view(force_run=True))


@app.get("/api/curtain")
def get_curtain():
    return _sanitize(views.curtain_view(force_run=False))


@app.post("/api/curtain")
def run_curtain():
    return _sanitize(views.curtain_view(force_run=True))


@app.get("/api/weigh")
def get_weigh():
    return _sanitize(views.weigh_view(force_run=False))


@app.post("/api/weigh")
def run_weigh():
    return _sanitize(views.weigh_view(force_run=True))


@app.get("/api/firehome")
def get_firehome():
    return _sanitize(views.firehome_view(force_run=False))


@app.post("/api/firehome")
def run_firehome():
    return _sanitize(views.firehome_view(force_run=True))


@app.get("/api/endstop")
def get_endstop():
    return _sanitize(views.endstop_view(force_run=False))


@app.post("/api/endstop")
def run_endstop():
    return _sanitize(views.endstop_view(force_run=True))


@app.get("/api/dualgroup")
def get_dualgroup():
    return _sanitize(views.dualgroup_view(force_run=False))


@app.post("/api/dualgroup")
def run_dualgroup():
    return _sanitize(views.dualgroup_view(force_run=True))


@app.get("/api/scenarios")
def get_scenarios():
    return _sanitize(views.scenarios_view(force_run=False))


@app.post("/api/scenarios")
def run_scenarios():
    return _sanitize(views.scenarios_view(force_run=True))


@app.get("/api/floortrace")
def get_floortrace():
    return _sanitize(views.floortrace_view(force_run=False))


@app.post("/api/floortrace")
def run_floortrace():
    return _sanitize(views.floortrace_view(force_run=True))


@app.get("/api/netlist")
def get_netlist():
    return _sanitize(views.netlist_view(force_run=False))


@app.post("/api/netlist")
def run_netlist():
    return _sanitize(views.netlist_view(force_run=True))


@app.get("/api/verdict")
def get_verdict():
    return _sanitize(views.verdict_view(force_run=False))


@app.post("/api/verdict")
def run_verdict():
    return _sanitize(views.verdict_view(force_run=True))
