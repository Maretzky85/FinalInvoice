#!/bin/sh
# Tests sending notes against tools/fake_server.py (about ten seconds).
cd "$(dirname "$0")/.." || exit 1
D=$(mktemp -d); P=$((20000 + $$ % 20000))
python3 tools/fake_server.py "$P" & F=$!
sleep 1
XDG_DATA_HOME="$D" timeout 60 godot --headless --path . --audio-driver Dummy res://tools/courier.tscn -- "$P" > "$D/log" 2>&1
grep -E "FAIL|ERROR|gd:|a part|all done" "$D/log"
grep -qE "ERROR|FAIL" "$D/log" || grep "courier ok" "$D/log" || echo "courier FAILED: no result"
kill $F; rm -rf "$D"
