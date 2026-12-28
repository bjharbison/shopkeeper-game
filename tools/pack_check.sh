#!/usr/bin/env bash
# Does a packed build find its pictures, sounds and data? Exit 0 = yes.
#
# Packs the game the way an export does (no export templates needed), runs the
# pack with no project folder beside it, and compares the game's own ASSETS line
# (`-- --asset-check`) in the project and in the pack. They must be the same, the
# data must come from the files, and the bot must finish a session from the pack.
# Nothing is written inside the repo: the project is copied to a temp folder.
#
# Usage: GODOT_BIN=/path/to/godot bash tools/pack_check.sh
# The include filter below is the one every export preset must carry
# (docs/ARCHITECTURE.md debt D8, docs/specs/M5-2.md).
set -uo pipefail
GODOT="${GODOT_BIN:-godot}"
ROOT="$(cd "$(dirname "$0")/.." && pwd)"
INCLUDE_FILTER="data/*.json,config.cfg"
WORK="$(mktemp -d)"
trap 'rm -rf "$WORK"' EXIT

"$GODOT" --headless --path "$ROOT/game" --import >/dev/null 2>&1 || true
want="$("$GODOT" --headless --path "$ROOT/game" -- --asset-check 2>/dev/null | grep -E '^ASSETS ' | tail -1)"
if [ -z "$want" ]; then
  echo "PACK fail reason=no_assets_line_from_project"
  exit 1
fi

cp -r "$ROOT/game" "$WORK/game"
cat > "$WORK/game/export_presets.cfg" <<PRESET
[preset.0]

name="PackCheck"
platform="Linux"
runnable=true
advanced_options=false
dedicated_server=false
custom_features=""
export_filter="all_resources"
include_filter="$INCLUDE_FILTER"
exclude_filter="test/*,addons/*"
export_path=""
encryption_include_filters=""
encryption_exclude_filters=""
encrypt_pck=false
encrypt_directory=false
script_export_mode=2

[preset.0.options]

binary_format/embed_pck=false
binary_format/architecture="x86_64"
PRESET

mkdir -p "$WORK/out" "$WORK/empty"
"$GODOT" --headless --path "$WORK/game" --export-pack "PackCheck" "$WORK/out/shop.pck" >"$WORK/export.log" 2>&1
if [ ! -s "$WORK/out/shop.pck" ]; then
  echo "PACK fail reason=no_pack"
  grep -E "ERROR|error" "$WORK/export.log" | head -5
  exit 1
fi

cd "$WORK/empty"
got="$("$GODOT" --headless --main-pack "$WORK/out/shop.pck" -- --asset-check 2>/dev/null | grep -E '^ASSETS ' | tail -1)"
if [ "$got" != "$want" ]; then
  echo "PACK fail reason=pack_differs_from_project"
  echo "  project: $want"
  echo "  pack:    ${got:-<no line>}"
  exit 1
fi
case "$got" in
  *"data=files"*"config=yes"*) ;;
  *) echo "PACK fail reason=data_files_not_packed"; echo "  pack: $got"; exit 1 ;;
esac

bot="$("$GODOT" --headless --main-pack "$WORK/out/shop.pck" -- --bot --theme=fruit_stand --bot-seed=1 2>&1)"
line="$(echo "$bot" | grep -E '^BOT ' | tail -1)"
case "$line" in
  "BOT ok "*) ;;
  *) echo "PACK fail reason=bot_did_not_finish_from_pack"; echo "  ${line:-<no result line>}"; exit 1 ;;
esac
if echo "$bot" | grep -q "AssetLibrary: no file for"; then
  echo "PACK fail reason=placeholder_drawn_in_pack"
  echo "$bot" | grep "AssetLibrary: no file for" | head -3
  exit 1
fi

echo "PACK ok ${got#ASSETS }"
