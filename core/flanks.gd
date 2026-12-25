class_name Flanks
## Enemies from every side, like in Tyrian. A share of the small flying waves of a mission enters from the left, the right, both sides or from behind.
## One place for story and contracts: Mission calls mix() on its timeline. Same mission, same result.
## Event keys: "side": left | right | cross | back, "flank": true (warning arrows first, see Mission.spawn). Hand-written events may use them too.
const WARN := 1.3
static func mix(events: Array, id: String, sides: float, back: float) -> Array:
	var rng := RandomNumberGenerator.new()
	rng.seed = hash("flank" + id)
	var out := []
	var last := -10.0
	for e in events:
		if not e.has("spawn") or e.has("side") or e.get("unpaid", false) or float(e.t) < 6.0 or float(e.t) - last < 3.0 or not _small(e):
			out.append(e)
			continue
		var roll := rng.randf()
		if roll > sides + back:
			out.append(e)
			continue
		var q: Dictionary = e.duplicate()
		q.flank = true
		q.n = mini(6, int(e.get("n", 1)))
		q.erase("form")
		if roll < back:
			q.side = "back"
			q.x = rng.randf_range(6.0, 12.0) * (1.0 if rng.randf() < 0.5 else -1.0)      # never straight below the middle
			q.move = {"type": "rise", "speed": rng.randf_range(8.0, 10.0), "y": rng.randf_range(-9.0, -5.0)}
		else:
			q.side = ["left", "right", "cross"][rng.randi() % 3]
			q.y = rng.randf_range(-9.0, -1.0)
			q.move = {"type": "flyby", "speed": rng.randf_range(8.0, 11.0), "y": q.y}
		last = float(e.t)
		out.append(q)
		var lost := int(e.get("n", 1)) - int(q.n)     # the rest of a big wave still comes from the front
		if lost > 0:
			var r: Dictionary = e.duplicate()
			r.n = lost
			out.append(r)
	return out

static func _small(e: Dictionary) -> bool:
	if e.get("move", {}).has("type"): return false
	var d: Dictionary = DB.item("enemies", e.spawn)
	return d.get("size", "s") == "s" and not d.get("ground", false) and not str(d.get("move", {}).get("type", "")).begins_with("ground") and float(d.get("r", 1.0)) < 1.6
