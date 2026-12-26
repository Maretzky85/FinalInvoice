#!/bin/bash
# Does every script parse? Seconds instead of minutes: run it before any flight.
cd "$(dirname "$(readlink -f "$0")")/.." || exit 1
bad=$(timeout 60 godot --headless --path . --import 2>&1 | grep -E "SCRIPT ERROR|gd:[0-9]" | grep -v "gd:0)" | sort -u | head -20)
[ -z "$bad" ] && echo "parses" || { echo "$bad"; exit 1; }
