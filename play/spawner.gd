class_name Spawner
extends RefCounted
## Turns spawn events into enemies: who, in which formation, from which side, when.
var m: Mission
var elites := 0
var due := randf_range(0.2, 0.55)      ## share of the mission after which the first elite comes, so there is always one

## {"spawn": id, n, form, x, gap, y, side, move{}, guns[], hp}
func spawn(e: Dictionary) -> void:
	var d := _variant(DB.item("enemies", e.spawn), e)
	if d.is_empty(): return
	var side: String = e.get("side", "")
	if e.get("flank", false): _warn(e, side)
	if d.get("move", {}).get("type", "") == "strafe" and side == "": side = "left" if float(e.get("x", 0.0)) <= 0.0 else "right"
	for i in int(e.get("n", 1)):
		var spot := _spot(e, d, side, i)
		if spot.delay <= 0.0: _make(e, d, spot.pos)
		else: m.pending.append([spot.delay, func(): _make(e, d, spot.pos)])

## The enemy as described in the data, with the changes this event asks for.
func _variant(d: Dictionary, e: Dictionary) -> Dictionary:
	if d.is_empty() or not (e.has("move") or e.has("guns")): return d
	d = d.duplicate()
	if e.has("move"):
		var mv: Dictionary = d.get("move", {}).duplicate() if not e.move.has("type") else {}
		mv.merge(e.move, true)
		d.move = mv
	if e.has("guns"): d.guns = e.guns
	return d

## Attacks from the sides and from behind are announced at the edge of the screen.
func _warn(e: Dictionary, side: String) -> void:
	for s in (["left", "right"] if side == "cross" else [side]): m.alerts.append({"side": s, "at": float(e.get("x", 0.0)) if s == "back" else float(e.get("y", -6.0)), "t": 0.0})
	Sfx.play("flank_warn", -7.0, 0.84 if side == "back" else 1.0)
	if side == "back": m.teach("back")

## Where and when number i of the group comes in: {pos, delay}.
func _spot(e: Dictionary, d: Dictionary, side: String, i: int) -> Dictionary:
	var n := int(e.get("n", 1))
	var cx := float(e.get("x", 0.0))
	var gap := float(e.get("gap", 0.0))
	var r := float(d.get("r", 1.0))
	var form: String = e.get("form", "line")
	var p := _formation(form, i, n, cx, gap, maxf(r * 2.4, 2.4))
	var delay := i * gap
	if form == "col" and gap <= 0.0: delay = i * 0.45
	if e.get("flank", false): delay = Flanks.WARN + i * 0.42
	var from := side
	if side == "cross": from = "left" if i % 2 else "right"
	if side == "back": p = Vector2(clampf(cx + (0.9 if i % 2 else -0.9), -13.5, 13.5), 13.0 + r)
	elif from in ["left", "right"]:
		p = Vector2(-20.0 if from == "left" else 20.0, float(e.get("y", d.get("move", {}).get("y", -7))))
		if delay == 0.0: delay = i * 0.5
	elif not (d.get("ground", false) and form == "rand"): p.x = clampf(p.x, -14.0, 14.0)
	return {"pos": p, "delay": delay}

## Place number i of n in a formation that enters from the front; w = room for one.
static func _formation(form: String, i: int, n: int, cx: float, gap: float, w: float) -> Vector2:
	var u := i - (n - 1) / 2.0
	var row := i / 2
	var side := -1.0 if i % 2 else 1.0
	match form:
		"v": return Vector2(cx + u * w, -20.0 - absf(u) * w * 0.7)
		"arc": return Vector2(cx + u * w, -20.0 - (n * n / 4.0 - u * u) * 0.5)
		"col": return Vector2(cx, -20.0)
		"rand": return Vector2(randf_range(-12.5, 12.5), -20.0 - randf() * (8.0 if gap == 0.0 else 0.0))
		"pair": return Vector2(side * maxf(3.0, absf(cx) if cx != 0.0 else 8.0), -20.0 - row * w)
		"sides": return Vector2(side * (12.5 - row * w), -20.0 - row * 1.5)
		"wall": return Vector2(lerpf(-13.0, 13.0, 0.5 if n == 1 else float(i) / (n - 1)), -20.0)
	return Vector2(cx + u * w, -20.0)

func _make(e: Dictionary, d: Dictionary, p: Vector2) -> void:
	var en := Enemy.new()
	m.add_child(en)
	en.setup(m, d, p, float(e.get("hp", 1.0)))
	m.enemies.append(en)
	en.unpaid = e.get("unpaid", false)
	if m.duty: m.duty.spawned(en, e)
	if e.has("guest"): m.surprise.joined(en)
	if e.has("patrol"): m.scan.joined(en)
	en.unplanned = e.has("guest") or e.has("extra") or e.has("patrol")
	if e.get("elite", false) or (not e.has("mark") and not e.has("guest") and not e.has("patrol") and _promote(en, d)): en.make_elite()

## One elite in every mission but the very first, sometimes a second one.
func _promote(en: Enemy, d: Dictionary) -> bool:
	var ev: Array = m.def.get("events", [])
	var most := 1 if not ev.is_empty() and ev[-1].has("boss") else 2          # the boss is enough work
	if m.school or en.unpaid or not m.bosses.is_empty() or elites >= most or m.clock < 20.0 or d.get("ground", false) or d.get("size", "s") != "m": return false
	if m.def.get("id", "") == "earth_1": return false
	if elites == 0 and not ev.is_empty() and m.t > float(ev[-1].t) * due: return true
	return randf() < 0.05
