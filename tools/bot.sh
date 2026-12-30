#!/usr/bin/env bash
# Play one whole session headless with the bot player and print its result line.
# Spec: docs/specs/M0-6.md.
# Usage: GODOT_BIN=/path/to/godot bash tools/bot.sh [--bot-seed=N] [--bot-pace=S]
#        [--bot-mistakes=R] [--bot-speed=X] [--bot-max-seconds=S] [--mode=drag|tap_tap]
#        [--theme=fruit_stand|bakery|toy_shop|pet_shop|corner_shop] [--bot-log-speech] [--skills=find,count]
#        [--activities=restock] [--plan=serve:2,restock:4,serve:1]
# With --bot-log-speech a SPEECH line (every slug the shop said) follows the result line.
# Exit 0 only when the line is "BOT ok ...".
set -uo pipefail
GODOT="${GODOT_BIN:-godot}"
ROOT="$(cd "$(dirname "$0")/.." && pwd)"
out="$("$GODOT" --headless --path "$ROOT/game" -- --bot "$@" 2>&1)"
code=$?
line="$(echo "$out" | grep -E '^BOT ' | tail -1)"
if [ -z "$line" ]; then
  echo "BOT fail reason=no_result_line exit=$code"
  echo "$out" | grep -E "SCRIPT ERROR|Parse Error|ERROR" | head -5
  exit 1
fi
echo "$line"
speech="$(echo "$out" | grep -E '^SPEECH ' | tail -1)"
[ -n "$speech" ] && echo "$speech"
case "$line" in
  "BOT ok "*) exit 0 ;;
  *) exit 1 ;;
esac
