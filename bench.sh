#!/usr/bin/env bash
# Measures the frame rate in the busiest scenes (about 45 seconds, opens a window).
cd "$(dirname "$(readlink -f "$0")")" || exit 1
godot --path . res://tools/bench.tscn 2>&1 | sed -n '/^Graphics/,$p' | grep -E "Graphics|average"
