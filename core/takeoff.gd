class_name Takeoff
## Turns a flight on offer into the one that is flown: the pilot's own small print is signed, buffs are used up, the passenger comes along.
## Every way into a flight goes through here, the lab's too. Only two do not: Dev.walk() flies story missions as written, because it measures them, and orientation has nothing to prepare.
## The result can be flown again: again(). What the takeoff does to the profile (refunds, saving) is in Game.start_mission.

## late: start just before the first boss, where there is one.
static func of(offer: Dictionary, late := false) -> Dictionary:
	var def := Encounters.prepare(Pact.sign_job(offer))
	return cut(def) if late else def

## The same flight once more, exactly as it was prepared the first time, from the start or from the boss.
static func again(flown: Dictionary, late: bool) -> Dictionary:
	var def: Dictionary = flown.get("whole", flown)
	return cut(def) if late else def

## When a late start begins, 0 = there is no boss to start at.
static func boss_time(def: Dictionary) -> float:
	var t: Array = def.get("events", []).filter(func(e): return e.has("boss")).map(func(e): return float(e.t))
	return maxf(0.0, t.min() - 6.0) if not t.is_empty() else 0.0

## The flight without everything before its first boss. whole = all of it, for again().
static func cut(def: Dictionary) -> Dictionary:
	var from := boss_time(def)
	if from <= 0.0: return def
	var out := def.duplicate(true)
	out.whole = def
	out.events = out.events.filter(func(e): return float(e.t) >= from)
	for e in out.events: e.t = float(e.t) - from
	return out
