#!/usr/bin/env bash
# Appends to tools/assets.csv and tools/voice_lines.csv the rows that the data in
# game/data/ (items, customers, themes) needs and they lack, then regenerates
# game/data/lines.json. Never edits or removes a row. Prints SYNC assets=+N voice=+M.
# Adding an item: add a row to game/data/items.json (and its theme), run this.
# Usage: GODOT_BIN=/path/to/godot bash tools/sync_manifests.sh
set -euo pipefail
GODOT="${GODOT_BIN:-godot}"
ROOT="$(cd "$(dirname "$0")/.." && pwd)"
"$GODOT" --headless --path "$ROOT/game" --import >/dev/null 2>&1 || true
status=0
out="$("$GODOT" --headless --path "$ROOT/game" --script res://scripts/dev/sync_manifests.gd 2>&1)" || status=$?
printf '%s\n' "$out" | grep -E "^SYNC|sync_manifests|WARNING|ERROR" || true
[ "$status" -eq 0 ] || exit "$status"
GODOT_BIN="$GODOT" bash "$ROOT/tools/gen_lines.sh" >/dev/null
