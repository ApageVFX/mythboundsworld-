"""Bridge queue, routing, git and worker process logic for the dashboard."""

from __future__ import annotations

import datetime as dt
import os
import re
import subprocess
from pathlib import Path

from bridge_paths import BOARD_PATH, BRIDGE_ROOT, REPO_ROOT, SCREENSHOT_DIR, SCRIPT_V2, ensure_runtime
from bridge_store import append_chat, load_state, now_id, read_chat, read_json, save_state, write_json


def run_git(args: list[str]) -> tuple[int, str]:
    try:
        proc = subprocess.run(
            ["git", "-C", str(REPO_ROOT), *args],
            text=True,
            capture_output=True,
            timeout=20,
            check=False,
        )
        return proc.returncode, (proc.stdout + proc.stderr).strip()
    except Exception as exc:
        return 1, str(exc)


def slugify(value: str) -> str:
    value = value.lower()
    value = re.sub(r"[^a-z0-9]+", "-", value).strip("-")
    return (value[:56].strip("-") or "task")


def infer_agents(text: str, requested: str) -> list[str]:
    requested = (requested or "auto").lower()
    if requested == "both":
        return ["claude", "qwen"]
    if requested in {"codex", "claude", "qwen"}:
        return [requested]

    lowered = text.lower()
    codex_words = ["install", "pobierz", "zainstal", "git", "push", "commit", "build", "exe", "plik", "folder", "system", "godot", "test", "kod"]
    claude_words = ["design", "wyglad", "wygląd", "ui", "ux", "layout", "kolor", "panel", "sidebar", "formularz", "screen"]
    qwen_words = ["noc", "qwen", "spark", "duzo", "dużo", "placeholder", "dane", "lista", "masowo", "asset"]
    targets: list[str] = []
    if any(word in lowered for word in codex_words):
        targets.append("codex")
    if any(word in lowered for word in claude_words):
        targets.append("claude")
    if any(word in lowered for word in qwen_words):
        targets.append("qwen")
    return list(dict.fromkeys(targets or ["codex", "claude"]))


def process_running(pid: int) -> bool:
    if pid <= 0:
        return False
    try:
        if os.name == "nt":
            proc = subprocess.run(
                ["tasklist", "/FI", f"PID eq {pid}", "/FO", "CSV", "/NH"],
                text=True,
                capture_output=True,
                timeout=5,
                check=False,
            )
            return str(pid) in proc.stdout
        os.kill(pid, 0)
        return True
    except Exception:
        return False


def stop_process(pid: int) -> tuple[bool, str]:
    if pid <= 0:
        return False, "Invalid pid."
    if not process_running(pid):
        return True, "Process already stopped."
    try:
        if os.name == "nt":
            proc = subprocess.run(
                ["taskkill", "/PID", str(pid), "/T", "/F"],
                text=True,
                capture_output=True,
                timeout=15,
                check=False,
            )
            return proc.returncode == 0, (proc.stdout + proc.stderr).strip()
        os.kill(pid, 15)
        return True, "SIGTERM sent."
    except Exception as exc:
        return False, str(exc)


def list_tasks(folder: str) -> list[dict]:
    base = BRIDGE_ROOT / "tasks" / folder
    if not base.exists():
        return []
    tasks = []
    for path in sorted(base.glob("*.json")):
        item = read_json(path)
        item["_file"] = str(path)
        item["_folder"] = folder
        tasks.append(item)
    return tasks


def get_codex_inbox() -> list[dict]:
    inbox = []
    for task in list_tasks("pending"):
        requested = str(task.get("requested_agent", "")).lower()
        if requested == "codex" or "codex" in str(task.get("title", "")).lower():
            inbox.append(task)
    return inbox


def build_codex_prompt() -> str:
    inbox = get_codex_inbox()
    if not inbox:
        return "Sprawdz Matrix Dashboard i AI_SPRINT_BOARD, wybierz nastepny task Codexa i kontynuuj prace nad Mythbounds/CubeForge."
    newest = inbox[-1]
    return "\n".join(
        [
            "Wez najnowszy task z Matrix Dashboard i wykonaj go w tej sesji Codexa.",
            "",
            f"Task ID: {newest.get('id', '')}",
            f"Title: {newest.get('title', '')}",
            "",
            "Najpierw przeczytaj:",
            str(REPO_ROOT / "AI_COLLABORATION.md"),
            str(REPO_ROOT / "docs" / "HANDOFF_2026_07_20.md"),
            str(REPO_ROOT / "docs" / "AI_SPRINT_BOARD.md"),
            "",
            "Opis taska:",
            str(newest.get("body", "")),
            "",
            "Po pracy zaktualizuj board/logi i powiedz mi, co zrobiles.",
        ]
    )


def find_task_file(task_id: str) -> Path | None:
    needle = task_id.strip()
    if not needle:
        return None
    for folder in ["pending", "running", "blocked", "done"]:
        base = BRIDGE_ROOT / "tasks" / folder
        if not base.exists():
            continue
        exact = base / f"{needle}.json"
        if exact.exists():
            return exact
        for path in base.glob("*.json"):
            if needle in path.stem:
                return path
    return None


def complete_task(task_id: str, message: str = "Completed from Matrix Dashboard.") -> Path:
    path = find_task_file(task_id)
    if not path:
        raise ValueError(f"Task not found: {task_id}")
    task = read_json(path)
    task["status"] = "done"
    task["finished_at"] = dt.datetime.now().astimezone().isoformat()
    task["summary"] = message
    done = BRIDGE_ROOT / "tasks" / "done" / path.name
    write_json(done, task)
    if path.resolve() != done.resolve():
        path.unlink(missing_ok=True)
    return done


def parse_board() -> list[dict]:
    if not BOARD_PATH.exists():
        return []
    rows: list[dict] = []
    for line in BOARD_PATH.read_text(encoding="utf-8-sig").splitlines():
        if not re.match(r"^\|\s*S-\d+\s*\|", line):
            continue
        cells = [cell.strip() for cell in line.strip().strip("|").split("|")]
        if len(cells) < 7:
            continue
        rows.append({"id": cells[0], "priority": cells[1], "status": cells[2], "owner": cells[3], "area": cells[4], "goal": cells[5], "dod": cells[6]})
    return rows


def get_board_task(task_id: str) -> dict | None:
    task_id = task_id.strip().upper()
    for task in parse_board():
        if task["id"].upper() == task_id:
            return task
    return None


def write_task(title: str, body: str, requested_agent: str = "auto", board_id: str = "") -> Path:
    ensure_runtime()
    stamp = now_id()
    task_id = f"{stamp}_{slugify(title)}"
    path = BRIDGE_ROOT / "tasks" / "pending" / f"{task_id}.json"
    payload = {
        "id": task_id,
        "title": title,
        "body": body,
        "status": "pending",
        "created_by": "matrix_dashboard",
        "created_at": dt.datetime.now().astimezone().isoformat(),
        "repo": str(REPO_ROOT),
        "requested_agent": requested_agent,
        "board_id": board_id,
        "required_reads": ["AI_COLLABORATION.md", "docs/HANDOFF_2026_07_20.md", "docs/AI_BRIDGE_V2.md", "docs/AI_SPRINT_BOARD.md"],
        "safety": {"no_tree_sync": True, "no_direct_main_push": True, "keep_runtime_untracked": True, "update_sprint_board": True},
    }
    write_json(path, payload)
    return path


def recent_files(folder: Path, suffixes: tuple[str, ...] = (".md", ".txt", ".log"), limit: int = 10) -> list[dict]:
    if not folder.exists():
        return []
    files = [p for p in folder.rglob("*") if p.is_file() and p.suffix.lower() in suffixes]
    files.sort(key=lambda p: p.stat().st_mtime, reverse=True)
    result = []
    for path in files[:limit]:
        try:
            text = path.read_text(encoding="utf-8-sig", errors="replace")
        except Exception:
            text = ""
        result.append({"name": path.name, "path": str(path), "mtime": dt.datetime.fromtimestamp(path.stat().st_mtime).isoformat(timespec="seconds"), "preview": text[:1800]})
    return result


def build_status() -> dict:
    ensure_runtime()
    code, git_status = run_git(["status", "--short"])
    _, git_log = run_git(["log", "--oneline", "-6"])
    screenshots = []
    if SCREENSHOT_DIR.exists():
        screenshots = [{"name": p.name, "path": str(p), "size": p.stat().st_size} for p in sorted(SCREENSHOT_DIR.glob("*.png"))]
    tasks = {"pending": list_tasks("pending"), "running": list_tasks("running"), "blocked": list_tasks("blocked"), "done": list_tasks("done")[-12:]}
    verified = [task for task in parse_board() if task["status"].lower() in {"done", "needs review"}]
    for task in tasks["done"][-20:]:
        verified.append({"id": task.get("board_id") or task.get("id", ""), "priority": "", "status": task.get("status", "done"), "owner": task.get("requested_agent") or task.get("agent") or "", "area": "runtime", "goal": task.get("title", ""), "dod": task.get("summary", "")})

    state = load_state()
    processes = []
    changed = False
    for proc_info in state.get("processes", []):
        pid = int(proc_info.get("pid", 0) or 0)
        running = process_running(pid)
        if proc_info.get("running") != running:
            proc_info["running"] = running
            changed = True
        processes.append(proc_info)
    if changed:
        state["processes"] = processes
        save_state(state)

    return {
        "repo": str(REPO_ROOT),
        "bridge_root": str(BRIDGE_ROOT),
        "git": {"code": code, "status": git_status, "dirty": bool(git_status.strip()), "log": git_log, "index_lock": str(REPO_ROOT / ".git" / "index.lock") if (REPO_ROOT / ".git" / "index.lock").exists() else ""},
        "counts": {key: len(value) for key, value in tasks.items()},
        "tasks": tasks,
        "board": parse_board(),
        "screenshots": screenshots,
        "processes": processes[-12:],
        "verified": verified[-40:],
        "codex_inbox": get_codex_inbox(),
        "codex_prompt": build_codex_prompt(),
        "chat": read_chat(),
        "recent": recent_files(BRIDGE_ROOT / "outbox", limit=8) + recent_files(BRIDGE_ROOT / "logs", limit=8),
    }


def run_bridge_once(agent: str, run_agent: bool, allow_dirty: bool) -> tuple[int, str]:
    args = ["powershell", "-NoProfile", "-ExecutionPolicy", "Bypass", "-File", str(SCRIPT_V2), "-Mode", "RunOnce", "-Agent", agent]
    if run_agent:
        args.append("-RunAgent")
    if allow_dirty:
        args.append("-AllowDirty")
    proc = subprocess.run(args, cwd=str(REPO_ROOT), text=True, capture_output=True, timeout=120, check=False)
    return proc.returncode, (proc.stdout + proc.stderr).strip()


def run_bridge_command(mode: str, extra: list[str] | None = None) -> tuple[int, str]:
    allowed = {"UnblockDue", "TokenStatus", "Status", "Doctor", "Board"}
    if mode not in allowed:
        raise ValueError(f"Unsupported bridge command: {mode}")
    args = ["powershell", "-NoProfile", "-ExecutionPolicy", "Bypass", "-File", str(SCRIPT_V2), "-Mode", mode]
    if extra:
        args.extend(extra)
    proc = subprocess.run(args, cwd=str(REPO_ROOT), text=True, capture_output=True, timeout=120, check=False)
    return proc.returncode, (proc.stdout + proc.stderr).strip()


def start_bridge_process(action: str, agent: str = "auto", duration: int = 120, interval: int = 15, commit: bool = False, push: bool = False) -> dict:
    ensure_runtime()
    action = action.strip().lower()
    agent = agent if agent in {"auto", "claude", "qwen"} else "auto"
    stamp = now_id()
    log_path = BRIDGE_ROOT / "logs" / f"{stamp}_dashboard_{action}.log"
    args = ["powershell", "-NoProfile", "-ExecutionPolicy", "Bypass", "-File", str(SCRIPT_V2)]
    if action == "prompt_once":
        args.extend(["-Mode", "RunOnce", "-Agent", agent, "-AllowDirty"])
    elif action == "run_once_agent":
        args.extend(["-Mode", "RunOnce", "-Agent", agent, "-RunAgent", "-AllowDirty"])
    elif action == "timed_session":
        args.extend(["-Mode", "TimedSession", "-Agent", agent, "-DurationMinutes", str(duration), "-IntervalMinutes", str(interval), "-RunAgent", "-AllowDirty"])
        if commit:
            args.append("-CommitOnFinish")
        if push:
            args.append("-PushOnFinish")
    elif action == "night_qwen":
        args.extend(["-Mode", "NightWatch", "-Agent", "qwen", "-RunAgent", "-IntervalMinutes", str(interval)])
    else:
        raise ValueError(f"Unsupported action: {action}")

    log_file = log_path.open("w", encoding="utf-8")
    proc = subprocess.Popen(args, cwd=str(REPO_ROOT), stdout=log_file, stderr=subprocess.STDOUT, text=True)
    log_file.close()
    item = {"pid": proc.pid, "action": action, "agent": agent, "duration": duration, "interval": interval, "commit": commit, "push": push, "log": str(log_path), "started_at": dt.datetime.now().astimezone().isoformat(), "running": True}
    state = load_state()
    processes = state.get("processes", [])
    processes.append(item)
    state["processes"] = processes[-30:]
    save_state(state)
    return item


def auto_dispatch(targets: list[str]) -> list[dict]:
    processes = []
    for target in targets:
        if target in {"claude", "qwen"}:
            processes.append(start_bridge_process("run_once_agent", agent=target, duration=1, interval=1))
    return processes


def route_chat_message(text: str, requested: str, auto_dispatch_enabled: bool) -> dict:
    append_chat("user", text, requested)
    targets = infer_agents(text, requested)
    files = []
    for target in targets:
        task_body = "\n".join(
            [
                "User wrote in Matrix Dashboard:",
                "",
                text,
                "",
                "Routing rules:",
                "- Codex: system files, installs, git, builds, implementation/review.",
                "- Claude: design, UI/UX, copy, visual concepts, structured proposals.",
                "- Qwen: long/night work, mass data, placeholders, broad content expansion.",
                "",
                "Reply through bridge outbox/logs or update project files if explicitly in scope.",
            ]
        )
        files.append(str(write_task(f"Matrix chat request [{target}]", task_body, target)))
    processes = auto_dispatch(targets) if auto_dispatch_enabled else []
    response = (
        "Zapisalem wiadomosc i przekazalem ja do: "
        + ", ".join(targets)
        + ". Claude/Qwen rusza tylko gdy maja wlaczona lokalna konfiguracje. "
        + "Codex nie odpala sie sam z tokenow tej rozmowy; uzyj CODEX INBOX -> COPY PROMPT i wklej go w aktywnym czacie Codexa."
    )
    append_chat("system", response, "router", files)
    return {"message": response, "targets": targets, "files": files, "processes": processes}
