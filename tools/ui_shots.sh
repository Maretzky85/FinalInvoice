#!/bin/sh
# tools/ui_shots.sh <output dir> [filter|all] [late] ; SIZE=1280x800 for the Steam Deck shape. Runs on a virtual screen with its own user:// folder.
cd "$(dirname "$0")/.." || exit 1
export XDG_DATA_HOME="${TMPDIR:-/tmp}/final-invoice-ui-test"
# everything after "all done" is Kit's static model cache complaining at exit
timeout 170 xvfb-run -a -s "-screen 0 ${SIZE:-1920x1080}x24" godot --path . --audio-driver Dummy --resolution "${SIZE:-1920x1080}" res://tools/ui_shots.tscn -- "$@" 2>&1 \
 | sed '/^all done/q' | grep -vE "V-Sync|use_vsync" | grep -E "shot|ERROR|rror|at:|WARN|\[[0-9]\]" | head -60
