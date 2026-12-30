class_name LabRules
extends RefCounted
## The switches of the test lab. This table is the only place where one is written down: the lab, the pause menu, the flight and the file all read it. A new switch is a new line.
## start: how it is on the first day. values: value -> name, for those that are not just on and off. word: how it is called while it bends the rules (the balance walk flies without those).
const TABLE := {
	"god": {"name": "IMMORTAL", "sub": "Nothing hurts.", "start": false, "word": "immortal"},
	"fuel": {"name": "FULL TANK", "sub": "Energy, overtime, missiles and the special never run out.", "start": false, "word": "full tank"},
	"meter": {"name": "DAMAGE METER", "sub": "Real damage per second, next to what the shop promises.", "start": true},
	"pace": {"name": "SPEED OF TIME", "sub": "Time is a suggestion.", "start": 1.0, "values": {0.5: "HALF", 1.0: "NORMAL", 2.0: "DOUBLE"}, "word": "speed %s"},
	"shots": {"name": "ENEMY SHOTS", "sub": "More of them, each one weaker: how full is too full?", "start": 1.0, "values": {1.0: "x1", 1.5: "x1.5", 2.0: "x2", 3.0: "x3", 4.0: "x4"}, "word": "shots %s"},
	"late": {"name": "START JUST BEFORE THE BOSS", "sub": "Only where there is one.", "start": false},
	"level": {"name": "LEVEL OF NEW PARTS", "sub": "Modifications are at levels 3, 5 and 7, in the workshop.", "start": 7, "values": {1: "1", 2: "2", 3: "3", 4: "4", 5: "5", 6: "6", 7: "7"}}}
## Those that can be turned while flying, in this order.
const IN_FLIGHT := ["god", "fuel", "meter", "pace", "shots"]
var now := {}                ## switch -> its value

func _init() -> void: reset()

func reset() -> void: for k in TABLE: now[k] = TABLE[k].start

## Without everything that bends the rules.
func honest() -> void: for k in TABLE: if TABLE[k].has("word"): now[k] = TABLE[k].start

## Values out of a file; what is missing or makes no sense is as on the first day.
func take(d: Dictionary) -> void:
	reset()
	for k in TABLE:
		var v = d.get(k)
		if TABLE[k].start is bool:
			if v is bool: now[k] = v
		elif v is float or v is int:
			for q in TABLE[k].values: if is_equal_approx(float(q), float(v)): now[k] = q

## The next value, and after the last one the first.
func turn(k: String) -> void:
	if now[k] is bool: now[k] = not now[k]
	else:
		var all: Array = TABLE[k].values.keys()
		now[k] = all[(all.find(now[k]) + 1) % all.size()]

func label(k: String) -> String: return ("ON" if now[k] else "OFF") if now[k] is bool else str(TABLE[k].values[now[k]])
func says(k: String) -> String: return "%s: %s." % [str(TABLE[k].name).capitalize(), label(k).to_lower()]

## What bends the rules now, in words.
func bent() -> Array:
	return TABLE.keys().filter(func(k): return TABLE[k].has("word") and now[k] != TABLE[k].start).map(func(k): return TABLE[k].word if now[k] is bool else TABLE[k].word % label(k).to_lower())
