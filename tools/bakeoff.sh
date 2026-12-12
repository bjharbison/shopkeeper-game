#!/usr/bin/env bash
# Art bake-off (backlog M1-1): render the same shop scene in three art styles.
# Usage: GODOT_BIN=/path/to/godot bash tools/bakeoff.sh OUT_DIR [WIDTHxHEIGHT] [FRAMES]
#   OUT_DIR       where <style>_f<frame>.png files go (a, b, c; frames 0..8)
#   WIDTHxHEIGHT  picture size, default 1920x1080 (try 1280x800 for a 16:10 tablet)
#   FRAMES        default 0-8; "0" renders only the still picture
# Needs xvfb-run. Renders at twice the size and scales down for smooth edges.
set -euo pipefail
GODOT="${GODOT_BIN:-godot}"
ROOT="$(cd "$(dirname "$0")/.." && pwd)"
OUT="${1:?usage: bakeoff.sh OUT_DIR [WIDTHxHEIGHT] [FRAMES]}"
SIZE="${2:-1920x1080}"
FRAMES="${3:-0-8}"
W="${SIZE%x*}"; H="${SIZE#*x}"
SS=2
BW=$((W * SS)); BH=$((H * SS))
mkdir -p "$OUT"
OUT="$(cd "$OUT" && pwd)"
for style in a b c; do
  xvfb-run -a -s "-screen 0 ${BW}x${BH}x24" "$GODOT" --path "$ROOT/game" \
    --rendering-driver opengl3 --resolution "${BW}x${BH}" res://scenes/bakeoff.tscn \
    -- --style="$style" --out="$OUT" --frames="$FRAMES" --ss="$SS" 2>&1 | grep -E "^BAKEOFF|SCRIPT ERROR|ERROR: .*(gd|shader)|Parse Error" || true
done
