#!/bin/bash
# playtest.sh <scenario> [out_dir] [visual]   Runs a scripted playthrough; stops at the first script error.
GAME="$(cd "$(dirname "$0")/../../game" && pwd)"; S=${1:-logic}; OUT=${2:-/tmp}; LOG=$(mktemp); LIMIT=${LIMIT:-80}
if [ -n "$3" ]; then CMD=(xvfb-run -a -s "-screen 0 ${RES:-1600x900}x24" godot --path "$GAME" --resolution "${RES:-1600x900}"); else CMD=(godot --headless --path "$GAME"); fi
timeout "$LIMIT" "${CMD[@]}" --fixed-fps 60 --audio-driver Dummy res://scenes/dev/playtest.tscn -- "scenario=$S" "dir=$OUT" ${AT:+"at=$AT"} >"$LOG" 2>&1 & P=$!
while kill -0 $P 2>/dev/null; do sleep .5; if grep -q "SCRIPT ERROR" "$LOG"; then sleep 1; kill $P 2>/dev/null; break; fi; done
wait $P 2>/dev/null; R=$?; grep -q "SCRIPT ERROR" "$LOG" && R=1
grep -vE "^$|^Godot|^Vulkan|libdecor|WARNING|at: (glTF|_)" "$LOG" | cut -c1-320 | awk '!s[$0]++' | head -200; rm -f "$LOG"
exit $R
