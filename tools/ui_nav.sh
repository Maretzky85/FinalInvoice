#!/bin/sh
# tools/ui_nav.sh [monkey steps] : headless menu navigation test; prints every SCRIPT ERROR and FAIL.
cd "$(dirname "$0")/.." || exit 1
export XDG_DATA_HOME="${TMPDIR:-/tmp}/final-invoice-ui-test"
timeout 300 godot --headless --path . --audio-driver Dummy res://tools/ui_nav.tscn -- "$@" 2>&1 | sed '/^all done/q' | grep -E "FAIL|ERROR|rror:|at:|\[[0-9]\]|nav |screens" | head -60
