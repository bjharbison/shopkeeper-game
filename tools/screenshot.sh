#!/usr/bin/env bash
# Render a named game state (a fixture) to a PNG. Spec: docs/specs/M0-5.md.
# Usage: GODOT_BIN=/path/to/godot bash tools/screenshot.sh NAME [WIDTHxHEIGHT] [OUT_DIR]
#        GODOT_BIN=/path/to/godot bash tools/screenshot.sh --all [OUT_DIR]
#        GODOT_BIN=/path/to/godot bash tools/screenshot.sh --list
#   NAME          a fixture: title, shop_order, shop_drag, closing, ... (--list prints them)
#   WIDTHxHEIGHT  picture size, default 1920x1080 (1280x800 is a 16:10 tablet)
#   OUT_DIR       default docs/screenshots/; the file is OUT_DIR/NAME_WIDTHxHEIGHT.png
#   --all         every fixture at 1920x1080, 1280x800 (16:10) and 1024x768 (4:3)
# Needs xvfb-run (a real renderer; --headless cannot draw). Exit 0 = every picture written.
set -uo pipefail
GODOT="${GODOT_BIN:-godot}"
ROOT="$(cd "$(dirname "$0")/.." && pwd)"

names() {
  "$GODOT" --headless --path "$ROOT/game" -- --fixtures 2>/dev/null | sed -n 's/^FIXTURES //p'
}

shot() { # NAME SIZE OUT_DIR
  local name="$1" size="$2" out="$3"
  local w="${size%x*}" h="${size#*x}"
  mkdir -p "$out"
  out="$(cd "$out" && pwd)"
  local log
  log="$(xvfb-run -a -s "-screen 0 ${w}x${h}x24" "$GODOT" --path "$ROOT/game" \
    --rendering-driver opengl3 --resolution "${w}x${h}" \
    -- --screenshot="$out/${name}_${w}x${h}.png" --fixture="$name" 2>&1)"
  local code=$?
  echo "$log" | grep -E "^SCREENSHOT|SCRIPT ERROR|Parse Error|ERROR: .*\.gd" || echo "SCREENSHOT fail no result line for $name (exit $code)"
  return $code
}

# Make sure new assets and scripts are imported before the first render.
"$GODOT" --headless --path "$ROOT/game" --import >/dev/null 2>&1 || true

case "${1:-}" in
  ""|-h|--help)
    sed -n '2,10p' "$0"; exit 2 ;;
  --list)
    names | tr ' ' '\n' ;;
  --all)
    out="${2:-$ROOT/docs/screenshots}"
    fail=0
    for name in $(names); do
      for size in 1920x1080 1280x800 1024x768; do
        shot "$name" "$size" "$out" || fail=1
      done
    done
    exit $fail ;;
  *)
    shot "$1" "${2:-1920x1080}" "${3:-$ROOT/docs/screenshots}" ;;
esac
