#!/usr/bin/env python3
"""Static guardrails for self-contained game contributions."""
from pathlib import Path
import re
import sys

ROOT = Path(__file__).resolve().parent.parent
GAMES = ROOT / "games"
errors = []
required = [
    "property bool active",
    "property var board",
    "property bool storageUnavailable",
    "function reset(",
    "function handleKey(",
    "signal recordsRequested()",
    "signal runFinished(int primary, int secondary)",
    "Core.GameSurface",
]
forbidden = {
    r"#[0-9a-fA-F]{3,8}\b": "raw colors; use GameSurface theme colors",
    r"font\.(?:family|pixelSize|pointSize)\s*:": "custom fonts; use GameSurface",
    r"\b(?:OverlayWindow|PanelWindow|FileView|Process|XMLHttpRequest)\b": "window, file, process, or network integration; keep it in core",
    r"Qt\.openUrlExternally|Quickshell\.exec|Math\.random\s*\(": "unreviewed side effect or nondeterministic randomness",
    r"import\s+Quickshell\.Io": "game-local I/O; scores belong to the host",
}

model_forbidden = {
    r"Math\.random\s*\(": "nondeterministic randomness; use a seeded generator",
    r"Date\.now\s*\(": "wall-clock reads; pass time in from Game.qml",
}

for directory in sorted(GAMES.iterdir()):
    if not directory.is_dir():
        continue
    game_id = directory.name
    game_file = directory / "Game.qml"
    for required_file in [game_file, directory / "Model.js", directory / "Board.qml", ROOT / "tests" / f"{game_id}.test.cjs"]:
        if not required_file.exists():
            errors.append(f"{game_id}: missing {required_file.relative_to(ROOT)}")
    if not game_file.exists():
        continue

    source = game_file.read_text()
    for token in required:
        if token not in source:
            errors.append(f"{game_id}: Game.qml must contain `{token}`")
    for model_file in directory.glob("*.js"):
        text = model_file.read_text()
        for pattern, reason in model_forbidden.items():
            if re.search(pattern, text):
                errors.append(f"{game_id}/{model_file.name}: {reason} (matched {pattern})")
    for qml_file in directory.glob("*.qml"):
        text = qml_file.read_text()
        for pattern, reason in forbidden.items():
            if re.search(pattern, text):
                errors.append(f"{game_id}/{qml_file.name}: {reason} (matched {pattern})")
        for timer in re.finditer(r"\bTimer\s*\{(.*?)(?=^\})", text, re.MULTILINE | re.DOTALL):
            if "root.active" not in timer.group(1):
                errors.append(f"{game_id}/{qml_file.name}: every Timer must be gated by root.active")

if errors:
    print("Game contribution guardrails failed:", file=sys.stderr)
    for error in errors:
        print(f"  - {error}", file=sys.stderr)
    sys.exit(1)
print("Game contribution guardrails passed")
