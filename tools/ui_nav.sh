#!/bin/sh
# tools/ui_nav.sh [monkey steps] [seed] : headless menu navigation test; prints every SCRIPT ERROR and FAIL.
cd "$(dirname "$0")/.." || exit 1
export XDG_DATA_HOME="${TMPDIR:-/tmp}/final-invoice-ui-test-$$"      # own folder: runs may go side by side
L=$(mktemp)
timeout 200 godot --headless --fixed-fps 60 --path . --audio-driver Dummy res://tools/ui_nav.tscn -- "$@" > "$L" 2>&1
sed '/^all done/q' "$L" | grep -E "FAIL|ERROR|rror:|at:|\[[0-9]\]|nav |screens|rash" | head -60
! grep -q "SCRIPT ERROR" "$L" || echo "nav FAILED: a script error ended a part early"
grep -q "^all done" "$L" || echo "nav FAILED: crashed, quit or timed out"
rm -f "$L"; rm -rf "$XDG_DATA_HOME"
