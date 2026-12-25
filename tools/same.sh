#!/bin/bash
# Flies the same seeded missions with this code and with another checkout, and compares the flights step by step.
# For refactoring: every line must say "same". usage: tools/same.sh OTHER_CHECKOUT [this checkout twice: tools/same.sh .]
here="$(dirname "$(readlink -f "$0")")/.."; other="$(readlink -f "$1")"; tmp=$(mktemp -d)
flights=("all=earth kit=1" "all=moon kit=2" "all=mars kit=3" "all=ledger kit=5"
	"contract=escort:moon:3 kit=2|contract=courier:earth:2 kit=1|contract=salvage:mars:3 kit=3|contract=duel:ledger:4 kit=4"
	"contract=raze:mars:4 kit=3|contract=chase:moon:3 kit=2|contract=hunt:earth:2 kit=1|contract=founder kit=4"
	"rift=1 kit=2|rift=2 kit=2|rift=3 kit=3|rift=4 kit=4|rift=5 kit=4"
	"contract=overtime:mars kit=4|contract=patrol:earth:2 kit=1|contract=patrol:moon:3 kit=2")
fly() { # checkout, name, flights
	IFS='|' read -ra q <<< "$3"
	for f in "${q[@]}"; do XDG_DATA_HOME=$tmp/$2 timeout 100 godot --headless --path "$1" res://tools/demo.tscn -- $f speed=60 seed=11 lag=0.35 2>&1 | grep -E "TRACE|SCRIPT ERROR|DEMO DONE" ; done > "$tmp/$2.txt"; }
i=0
for f in "${flights[@]}"; do fly "$here" "a$i" "$f" & fly "$other" "b$i" "$f" & i=$((i + 1)); done; wait
bad=0
for ((k = 0; k < i; k++)); do
	if cmp -s "$tmp/a$k.txt" "$tmp/b$k.txt" && ! grep -q SCRIPT "$tmp/a$k.txt"; then echo "same: ${flights[$k]} ($(grep -c TRACE "$tmp/a$k.txt") flights)"
	else echo "DIFFERENT: ${flights[$k]}"; diff "$tmp/a$k.txt" "$tmp/b$k.txt" | head -8; bad=1; fi
done
rm -rf "$tmp"; exit $bad
