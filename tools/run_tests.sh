#!/usr/bin/env bash
# Runs the whole headless test suite. Exit 0 = green.
# Usage: GODOT_BIN=/path/to/godot bash tools/run_tests.sh
set -euo pipefail
GODOT="${GODOT_BIN:-godot}"
ROOT="$(cd "$(dirname "$0")/.." && pwd)"
"$GODOT" --headless --path "$ROOT/game" --import >/dev/null 2>&1 || true
"$GODOT" --headless --path "$ROOT/game" --script res://test/run_tests.gd
# The bot plays one whole session in every listed shop, and one in the corner
# shop with tap-then-tap (docs/specs/M0-6.md, M2-4a.md).
for theme in fruit_stand bakery toy_shop pet_shop; do
  GODOT_BIN="$GODOT" bash "$ROOT/tools/bot.sh" --theme="$theme" --bot-seed=1
done
GODOT_BIN="$GODOT" bash "$ROOT/tools/bot.sh" --theme=corner_shop --bot-seed=2 --mode=tap_tap
# A packed build must find every picture, sound and data file the project finds
# (an exported build once drew nothing but placeholders; tools/pack_check.sh).
GODOT_BIN="$GODOT" bash "$ROOT/tools/pack_check.sh"
