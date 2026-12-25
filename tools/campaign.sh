#!/bin/bash
# Bot flies every story mission with the kit expected for that region. usage: tools/campaign.sh [extra demo args]
cd "$(dirname "$(readlink -f "$0")")/.." || exit 1
run() { timeout 110 godot --headless --path . res://tools/demo.tscn -- all=$1 kit=$2 speed=60 "${@:3}" 2>&1 | grep -E "SCRIPT|MISSION|gd:"; }
run earth 1 "$@" & run moon 2 "$@" & run mars 3 "$@" & run ledger 5 "$@" & wait
