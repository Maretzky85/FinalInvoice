class_name Stance
extends RefCounted
## Where the sidekicks and the rear gun point, one button (action "mode"). ALL ROUND: as built. FORWARD: the rear gun turns to the front, but
## leaves your back open and hits softer there. BACK: the sidekicks turn round. Only what your ship really has is offered. Every flight starts ALL ROUND.
const NAMES := {"round": "ALL ROUND", "front": "FORWARD", "back": "BACK"}
const SOFT := 0.6            ## damage of a rear gun that points forward: turning round must cost something
const NARROW := 0.35         ## its spread, folded to the front
var now := "round"
var can := ["round"]
var guns: Array              ## Guns.list
var wait := 0.0

func _init(list: Array) -> void:
	guns = list
	for g in guns: g.built = g.w
	if guns.any(func(g): return _turns(g, "front")): can.append("front")
	if guns.any(func(g): return _turns(g, "back")): can.append("back")

static func _turns(g: Dictionary, to: String) -> bool:
	return g.w.kind != "orbit" and g.w.has("shots") and ((to == "front" and g.sl == "rear") or (to == "back" and g.sl in ["left", "right"]))

func offered() -> bool: return can.size() > 1

func next() -> bool:
	if wait > 0.0 or not offered(): return false
	wait = 0.12              # a slow frame runs two steps with the same press
	now = can[(can.find(now) + 1) % can.size()]
	for g in guns:
		g.w = g.built
		if not _turns(g, now): continue
		g.w = g.built.duplicate()
		g.w.shots = g.built.shots.map(func(s): return [s[0], fold(float(s[1])), float(s[2]) * SOFT] if now == "front" else [s[0], float(s[1]) + 180.0, s[2]])
	return true

## Any angle of a rear gun, folded into a narrow fan ahead.
static func fold(deg: float) -> float:
	var a := wrapf(deg, -180.0, 180.0)
	if absf(a) > 90.0: a = signf(a) * (180.0 - absf(a))
	return a * NARROW
