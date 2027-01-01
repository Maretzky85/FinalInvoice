#!/bin/bash
# All checks, in five processes at once, and a short run of every measuring tool. Prints FAIL lines and one result per process.
cd "$(dirname "$(readlink -f "$0")")/.." || exit 1
D=$(mktemp -d)
part() { XDG_DATA_HOME="$D/$1" timeout 110 godot --headless --path . res://tools/test.tscn -- "${@:2}" 2>&1 | grep -E "TEST|FAIL|SCRIPT|gd:" | head -20; }
part a migrate flights pilot threat wishes earned takeoff tape privateer school & part b forms legends elites bounties quote new_year paints & part c scripts economy hold refunds missiles clauses rarity surprises guests luck content campaign jobs streaks rifts places bars push &
part d stance graze pact goals scan smuggler odd odd_mods hits hired shots & part e gpu padmap lab checklist trials lists compare keepers advice recipes walk looks modules crew voices &
tools/measure.py --try & wait
rm -rf "$D"
