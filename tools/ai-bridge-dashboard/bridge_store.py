"""Small persistence helpers for Matrix dashboard runtime data."""

from __future__ import annotations

import datetime as dt
import json
from pathlib import Path

from bridge_paths import CHAT_PATH, STATE_PATH, ensure_runtime


def now_id() -> str:
    return dt.datetime.now().strftime("%Y%m%d_%H%M%S")


def read_json(path: Path) -> dict:
    try:
        return json.loads(path.read_text(encoding="utf-8-sig"))
    except Exception:
        return {"id": path.stem, "title": path.name, "status": "unreadable"}


def write_json(path: Path, payload: object) -> None:
    path.parent.mkdir(parents=True, exist_ok=True)
    path.write_text(json.dumps(payload, ensure_ascii=False, indent=2), encoding="utf-8")


def append_chat(role: str, text: str, agent: str = "", files: list[str] | None = None) -> dict:
    ensure_runtime()
    item = {
        "id": now_id(),
        "created_at": dt.datetime.now().astimezone().isoformat(),
        "role": role,
        "agent": agent,
        "text": text,
        "files": files or [],
    }
    with CHAT_PATH.open("a", encoding="utf-8") as handle:
        handle.write(json.dumps(item, ensure_ascii=False) + "\n")
    return item


def read_chat(limit: int = 80) -> list[dict]:
    if not CHAT_PATH.exists():
        return []
    rows: list[dict] = []
    for line in CHAT_PATH.read_text(encoding="utf-8-sig", errors="replace").splitlines():
        if not line.strip():
            continue
        try:
            rows.append(json.loads(line))
        except Exception:
            rows.append({"role": "system", "text": line, "created_at": ""})
    return rows[-limit:]


def load_state() -> dict:
    if not STATE_PATH.exists():
        return {"processes": []}
    try:
        return json.loads(STATE_PATH.read_text(encoding="utf-8-sig"))
    except Exception:
        return {"processes": []}


def save_state(state: dict) -> None:
    ensure_runtime()
    write_json(STATE_PATH, state)
