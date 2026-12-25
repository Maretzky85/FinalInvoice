#!/bin/bash
# Screenshots of a mission: tools/shots.sh OUTDIR [demo arguments]. Renders few frames, so it is quick.
cd "$(dirname "$(readlink -f "$0")")/.." || exit 1
O=$1; shift; mkdir -p "$O"
timeout 100 xvfb-run -a -s "-screen 0 1920x1080x24" godot --path . --audio-driver Dummy res://tools/demo.tscn -- shots="$O" speed=30 every=3 "$@" 2>&1 | grep -E "MISSION|ERROR|WARNING|at:|\.gd:" | sort | uniq -c | sort -rn | head -30
