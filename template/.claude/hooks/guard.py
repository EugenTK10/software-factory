#!/usr/bin/env python3
"""PreToolUse guard for the software factory.

Reads the hook JSON on stdin. Exit 2 blocks the tool call (stderr goes back to
Claude); a JSON "ask" decision forces a human confirmation; exit 0 allows.
"""
import json
import os
import re
import subprocess
import sys
from pathlib import Path

SECRET_PATTERNS = [r"(^|/)\.env(\..*)?$", r"\.pem$", r"\.key$", r"(^|/)secrets?(/|$)", r"id_rsa"]
ASK_PATHS = [r"^\.github/workflows/", r"^infra/", r"^\.claude/"]
BASH_BLOCK = [
    (r"\bgit\s+push\b.*(\s--force\b|\s-f\b|--force-with-lease)", "force-push is not allowed"),
    (r"\bgit\s+push\b.*\s(\S+:)?(main|master)\b", "pushing to main is not allowed; open a PR"),
    (r"\bazd\s+(deploy|provision|up|down)\b", "deploys run only from CI after a human merge"),
    (r"\bgit\s+(commit|add)\b.*\s(-a\b|-A\b|--all\b)", "stage specific paths only"),
]


def block(reason: str) -> None:
    print(f"factory guard: {reason}", file=sys.stderr)
    sys.exit(2)


def ask(reason: str) -> None:
    print(json.dumps({"hookSpecificOutput": {
        "hookEventName": "PreToolUse",
        "permissionDecision": "ask",
        "permissionDecisionReason": f"factory guard: {reason}",
    }}))
    sys.exit(0)


def current_branch() -> str:
    root = os.environ.get("CLAUDE_PROJECT_DIR", os.getcwd())
    out = subprocess.run(["git", "-C", root, "branch", "--show-current"],
                         check=False, capture_output=True, text=True)
    return out.stdout.strip()


def check_path(raw: str) -> None:
    root = Path(os.environ.get("CLAUDE_PROJECT_DIR", os.getcwd())).resolve()
    path = (root / raw).resolve() if not os.path.isabs(raw) else Path(raw).resolve()
    try:
        rel = path.relative_to(root).as_posix()
    except ValueError:
        block(f"{raw} is outside the project")
    if any(re.search(p, rel) for p in SECRET_PATTERNS):
        block(f"{rel} looks like a secret file")
    if any(re.search(p, rel) for p in ASK_PATHS):
        ask(f"{rel} is infra/CI/factory config; confirm this change")


def main() -> None:
    event = json.load(sys.stdin)
    tool = event.get("tool_name", "")
    args = event.get("tool_input", {}) or {}
    if tool in ("Edit", "Write", "MultiEdit", "NotebookEdit"):
        check_path(args.get("file_path") or args.get("notebook_path") or "")
    elif tool == "Bash":
        cmd = args.get("command", "")
        for pattern, reason in BASH_BLOCK:
            if re.search(pattern, cmd):
                block(reason)
        if re.search(r"\bgit\s+push\b", cmd) and current_branch() in ("main", "master"):
            block("you are on main; push only from a factory/<ticket> branch")
    sys.exit(0)


if __name__ == "__main__":
    main()
