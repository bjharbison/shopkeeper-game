#!/usr/bin/env bash
# Regenerates game/data/lines.json (what the game speaks) from
# tools/voice_lines.csv (the source). Run after editing the CSV.
# Usage: GODOT_BIN=/path/to/godot bash tools/gen_lines.sh
set -euo pipefail
GODOT="${GODOT_BIN:-godot}"
ROOT="$(cd "$(dirname "$0")/.." && pwd)"
"$GODOT" --headless --path "$ROOT/game" --script res://scripts/dev/gen_lines.gd
