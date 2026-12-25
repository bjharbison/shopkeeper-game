#!/usr/bin/env bash
# Runs the whole headless test suite. Exit 0 = green.
# Usage: GODOT_BIN=/path/to/godot bash tools/run_tests.sh
set -euo pipefail
GODOT="${GODOT_BIN:-godot}"
ROOT="$(cd "$(dirname "$0")/.." && pwd)"
LOG="$(mktemp)"
trap 'rm -f "$LOG"' EXIT

# A script error inside a test section stops that section, but Godot carries on
# with the next one, so the suite could end "0 failed" with checks never run
# (M3-14, seen 2026-12-24). Every step's output is kept and any SCRIPT ERROR
# makes the run red, as does a suite that never prints its summary line.
guarded() {
  local name="$1"; shift
  : > "$LOG"
  "$@" 2>&1 | tee "$LOG"
  if grep -q "SCRIPT ERROR" "$LOG"; then
    echo "RED: $name hit a script error (see SCRIPT ERROR above); a section stopped early" >&2
    exit 1
  fi
}

"$GODOT" --headless --path "$ROOT/game" --import >/dev/null 2>&1 || true
guarded "test suite" "$GODOT" --headless --path "$ROOT/game" --script res://test/run_tests.gd
if ! grep -Eq "^== [0-9]+ passed, 0 failed ==$" "$LOG"; then
  echo "RED: the test suite did not reach its summary line" >&2
  exit 1
fi
# The bot plays one whole session in every listed shop, and one in the corner
# shop with tap-then-tap (docs/specs/M0-6.md, M2-4a.md).
for theme in fruit_stand bakery toy_shop pet_shop; do
  guarded "bot $theme" env GODOT_BIN="$GODOT" bash "$ROOT/tools/bot.sh" --theme="$theme" --bot-seed=1
done
guarded "bot corner_shop" env GODOT_BIN="$GODOT" bash "$ROOT/tools/bot.sh" --theme=corner_shop --bot-seed=2 --mode=tap_tap
# A packed build must find every picture, sound and data file the project finds
# (an exported build once drew nothing but placeholders; tools/pack_check.sh).
guarded "pack check" env GODOT_BIN="$GODOT" bash "$ROOT/tools/pack_check.sh"
