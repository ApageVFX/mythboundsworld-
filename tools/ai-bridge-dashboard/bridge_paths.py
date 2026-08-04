"""Shared paths and runtime setup for the local Matrix dashboard."""

from __future__ import annotations

from pathlib import Path


REPO_ROOT = Path(__file__).resolve().parents[2]
BRIDGE_ROOT = REPO_ROOT / "work-ai-bridge" / "v2"
BOARD_PATH = REPO_ROOT / "docs" / "AI_SPRINT_BOARD.md"
SCREENSHOT_DIR = REPO_ROOT.parents[1] / "07_Screenshots" / "design_review_for_claude"
SCRIPT_V2 = REPO_ROOT / "scripts" / "ai_bridge_v2.ps1"
STATE_PATH = BRIDGE_ROOT / "dashboard_state.json"
CHAT_PATH = BRIDGE_ROOT / "matrix_chat.jsonl"
INDEX_FILE = Path(__file__).resolve().with_name("index.html")


def ensure_runtime() -> None:
    for rel in [
        "tasks/pending",
        "tasks/running",
        "tasks/blocked",
        "tasks/done",
        "prompts",
        "outbox",
        "context",
        "logs",
    ]:
        (BRIDGE_ROOT / rel).mkdir(parents=True, exist_ok=True)
