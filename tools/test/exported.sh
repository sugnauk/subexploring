#!/bin/bash
# exported.sh <index.pck>   Starts the packed game itself, not the project: catches anything the export left out. Run before every publish.
PCK="$(realpath "${1:-build/web/index.pck}")"; LOG=$(mktemp); cd "$(mktemp -d)" || exit 1          # away from the project, so nothing can be borrowed from it
timeout 200 godot --headless --main-pack "$PCK" --fixed-fps 60 --audio-driver Dummy --quit-after 240 >"$LOG" 2>&1; R=$?
if [ $R -ne 0 ] || grep -qE "SCRIPT ERROR|Parse Error|Failed to load|Cannot open file" "$LOG"; then grep -E "ERROR|at:|Error" "$LOG" | head -30; echo "THE EXPORTED GAME DOES NOT START (exit $R)"; exit 1; fi
echo "exported game starts"
