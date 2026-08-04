#!/usr/bin/env python3
"""Local Matrix-style dashboard for AI Bridge v2.

This file intentionally contains only HTTP glue. Queue, routing, git and worker
logic live in small sibling modules so future agents do not have to edit a
thousand-line server when changing one behavior.
"""

from __future__ import annotations

import argparse
import datetime as dt
import json
import sys
import urllib.parse
from http.server import BaseHTTPRequestHandler, ThreadingHTTPServer

from bridge_paths import INDEX_FILE, REPO_ROOT, ensure_runtime
from bridge_runtime import (
    auto_dispatch,
    build_status,
    complete_task,
    get_board_task,
    route_chat_message,
    run_bridge_command,
    run_bridge_once,
    start_bridge_process,
    stop_process,
    write_task,
)
from bridge_store import load_state, save_state


class Handler(BaseHTTPRequestHandler):
    server_version = "MythboundsMatrixBridge/0.2"

    def _send_json(self, payload: object, status: int = 200) -> None:
        data = json.dumps(payload, ensure_ascii=False).encode("utf-8")
        self.send_response(status)
        self.send_header("Content-Type", "application/json; charset=utf-8")
        self.send_header("Content-Length", str(len(data)))
        self.end_headers()
        self.wfile.write(data)

    def _read_json(self) -> dict:
        length = int(self.headers.get("Content-Length", "0") or 0)
        if length <= 0:
            return {}
        raw = self.rfile.read(length).decode("utf-8")
        return json.loads(raw or "{}")

    def do_GET(self) -> None:  # noqa: N802
        parsed = urllib.parse.urlparse(self.path)
        if parsed.path == "/":
            if not INDEX_FILE.exists():
                self._send_json({"error": f"Missing dashboard UI: {INDEX_FILE}"}, 500)
                return
            data = INDEX_FILE.read_bytes()
            self.send_response(200)
            self.send_header("Content-Type", "text/html; charset=utf-8")
            self.send_header("Content-Length", str(len(data)))
            self.end_headers()
            self.wfile.write(data)
            return
        if parsed.path == "/api/status":
            self._send_json(build_status())
            return
        self._send_json({"error": "not found"}, 404)

    def do_POST(self) -> None:  # noqa: N802
        try:
            parsed = urllib.parse.urlparse(self.path)
            body = self._read_json()
            if parsed.path == "/api/task":
                self._handle_task(body)
                return
            if parsed.path == "/api/chat-message":
                self._handle_chat(body)
                return
            if parsed.path == "/api/queue-board":
                self._handle_queue_board(body)
                return
            if parsed.path == "/api/run-once":
                self._handle_run_once(body)
                return
            if parsed.path == "/api/start-worker":
                self._handle_start_worker(body)
                return
            if parsed.path == "/api/stop-worker":
                self._handle_stop_worker(body)
                return
            if parsed.path == "/api/bridge-command":
                mode = (body.get("mode") or "").strip()
                code, output = run_bridge_command(mode)
                self._send_json({"code": code, "output": output})
                return
            if parsed.path == "/api/complete-task":
                task_id = (body.get("id") or "").strip()
                message = (body.get("message") or "Closed from Matrix Dashboard.").strip()
                done_path = complete_task(task_id, message)
                self._send_json({"message": "task completed", "file": str(done_path)})
                return
            self._send_json({"error": "not found"}, 404)
        except Exception as exc:
            self._send_json({"error": str(exc)}, 400)

    def _handle_task(self, body: dict) -> None:
        title = (body.get("title") or "Matrix dashboard task").strip()
        text = (body.get("body") or "").strip()
        agent = (body.get("agent") or "auto").strip().lower()
        if not text:
            raise ValueError("Prompt/body is empty.")
        agents = ["claude", "qwen"] if agent == "both" else [agent]
        files = [str(write_task(f"{title} [{target}]", text, target)) for target in agents]
        processes = auto_dispatch(agents) if body.get("autoDispatch", True) else []
        self._send_json({"message": f"created {len(files)} task(s)", "files": files, "processes": processes})

    def _handle_chat(self, body: dict) -> None:
        text = (body.get("text") or "").strip()
        requested = (body.get("agent") or "auto").strip().lower()
        if not text:
            raise ValueError("Message is empty.")
        self._send_json(route_chat_message(text, requested, bool(body.get("autoDispatch", True))))

    def _handle_queue_board(self, body: dict) -> None:
        board_id = (body.get("id") or "").strip().upper()
        agent = (body.get("agent") or "auto").strip().lower()
        board = get_board_task(board_id)
        if not board:
            raise ValueError(f"Unknown board task: {board_id}")
        agents = ["claude", "qwen"] if agent == "both" else [agent]
        files = []
        for target in agents:
            title = f"{board['id']} {board['area']}: {board['goal']} [{target}]"
            text = "\n".join(
                [
                    f"Board task: {board['id']}",
                    f"Priority: {board['priority']}",
                    f"Owner: {board['owner']}",
                    f"Area: {board['area']}",
                    "",
                    "Goal:",
                    board["goal"],
                    "",
                    "Definition of Done:",
                    board["dod"],
                    "",
                    "Remember to update docs/AI_SPRINT_BOARD.md and Session log.",
                ]
            )
            files.append(str(write_task(title, text, target, board["id"])))
        processes = auto_dispatch(agents) if body.get("autoDispatch", True) else []
        self._send_json({"message": f"queued board {board_id}", "files": files, "processes": processes})

    def _handle_run_once(self, body: dict) -> None:
        agent = (body.get("agent") or "auto").strip().lower()
        if agent not in {"auto", "claude", "qwen"}:
            agent = "auto"
        code, output = run_bridge_once(agent, bool(body.get("runAgent")), bool(body.get("allowDirty")))
        self._send_json({"code": code, "output": output})

    def _handle_start_worker(self, body: dict) -> None:
        action = (body.get("action") or "").strip().lower()
        agent = (body.get("agent") or "auto").strip().lower()
        if agent not in {"auto", "claude", "qwen"}:
            agent = "auto"
        process = start_bridge_process(
            action=action,
            agent=agent,
            duration=int(body.get("duration") or 120),
            interval=int(body.get("interval") or 15),
            commit=bool(body.get("commit")),
            push=bool(body.get("push")),
        )
        self._send_json({"message": f"started {action}", "process": process})

    def _handle_stop_worker(self, body: dict) -> None:
        pid = int(body.get("pid") or 0)
        ok, message = stop_process(pid)
        state = load_state()
        for proc_info in state.get("processes", []):
            if int(proc_info.get("pid", 0) or 0) == pid:
                proc_info["running"] = False
                proc_info["stopped_at"] = dt.datetime.now().astimezone().isoformat()
        save_state(state)
        self._send_json({"ok": ok, "message": message})

    def log_message(self, fmt: str, *args: object) -> None:
        sys.stdout.write("[%s] %s\n" % (dt.datetime.now().strftime("%H:%M:%S"), fmt % args))


def main() -> int:
    parser = argparse.ArgumentParser()
    parser.add_argument("--host", default="127.0.0.1")
    parser.add_argument("--port", type=int, default=8787)
    args = parser.parse_args()
    ensure_runtime()
    server = ThreadingHTTPServer((args.host, args.port), Handler)
    url = f"http://{args.host}:{args.port}/"
    print(f"Mythbounds AI Matrix Bridge dashboard: {url}")
    print(f"Repo: {REPO_ROOT}")
    print("Ctrl+C stops the server.")
    try:
        server.serve_forever()
    except KeyboardInterrupt:
        print("\nStopping dashboard.")
    return 0


if __name__ == "__main__":
    raise SystemExit(main())
