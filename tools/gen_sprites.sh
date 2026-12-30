#!/usr/bin/env bash
# Paint the item pictures drawn in game/scripts/dev/sprite_art.gd to
# game/assets/sprites/item_<id>.png. Spec: docs/specs/M2-4a.md.
# Usage: GODOT_BIN=/path/to/godot bash tools/gen_sprites.sh [--only=a,b] [--force]
#        [--out=DIR] [--sheet=/abs/sheet.png]
#        GODOT_BIN=/path/to/godot bash tools/gen_sprites.sh --backgrounds [--force]
#        GODOT_BIN=/path/to/godot bash tools/gen_sprites.sh --customers [--only=3,7] [--force]
#        GODOT_BIN=/path/to/godot bash tools/gen_sprites.sh --extras [--only=coin|shopkeeper] [--force]
#        GODOT_BIN=/path/to/godot bash tools/gen_sprites.sh --icon [--force]
#        GODOT_BIN=/path/to/godot bash tools/gen_sprites.sh --variants [--only=donut] [--force]
#        GODOT_BIN=/path/to/godot bash tools/gen_sprites.sh --shapes [--only=star] [--force]
#        GODOT_BIN=/path/to/godot bash tools/gen_sprites.sh --props [--only=crate] [--force]
#   --props paints bin_shelf.png, crate.png, card_restock.png and swatch_<color>.png (docs/specs/M3-4.md).
#   --variants paints item_<id>_<color>.png, --shapes shape_<shape>.png (docs/specs/M3-3.md).
#   --icon paints the launcher icon to game/assets/icon/ (docs/specs/M5-2b.md).
#   --extras paints game/assets/sprites/coin.png and shopkeeper.png (docs/specs/M1-4b.md).
#   --customers paints game/assets/sprites/customer_<id>.png (docs/specs/M2-5.md).
#   --backgrounds paints each shop's wall, awning and floor to
#   game/assets/backgrounds/<slug>.png (docs/specs/M2-4b.md).
#   Files that exist are kept unless --force is given: never use --force over
#   painted art that was dropped in; redraw single items with --only.
# Needs xvfb-run (a real renderer; --headless cannot draw).
set -uo pipefail
GODOT="${GODOT_BIN:-godot}"
ROOT="$(cd "$(dirname "$0")/.." && pwd)"
"$GODOT" --headless --path "$ROOT/game" --import >/dev/null 2>&1 || true
out="$(xvfb-run -a -s "-screen 0 640x640x24" "$GODOT" --path "$ROOT/game" --rendering-driver opengl3 \
  --resolution 640x640 --script res://scripts/dev/gen_sprites.gd -- "$@" 2>&1)"
echo "$out" | grep -E "^SPRITES|SCRIPT ERROR|Parse Error|ERROR: .*(gd|olygon)|riangulation" || echo "SPRITES fail no result line"
"$GODOT" --headless --path "$ROOT/game" --import >/dev/null 2>&1 || true
echo "$out" | grep -q "^SPRITES wrote="
