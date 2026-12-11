#!/usr/bin/env bash
# Runs the whole headless test suite. Exit 0 = green.
# Usage: GODOT_BIN=/path/to/godot bash tools/run_tests.sh
set -euo pipefail
GODOT="${GODOT_BIN:-godot}"
ROOT="$(cd "$(dirname "$0")/.." && pwd)"
"$GODOT" --headless --path "$ROOT/game" --import >/dev/null 2>&1 || true
"$GODOT" --headless --path "$ROOT/game" --script res://test/run_tests.gd
