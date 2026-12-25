#!/bin/bash
# tools/ship_shots.sh <output dir> [ships/<id> pods/<id> ...]   (off-screen, needs xvfb-run)
cd "$(dirname "$0")/.." || exit 1
mkdir -p "$1"
timeout 120 xvfb-run -a -s "-screen 0 1500x750x24" godot --path . --windowed --resolution 1500x750 -s tools/ship_shots.gd -- "$@" 2>&1 | grep -v -i "vulkan\|^$"
