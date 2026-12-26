class_name Surprise
extends RefCounted
## At most one thing per mission that nobody ordered: an audit from all sides, a payroll convoy to rob, or a looter who takes what you dropped.
const KINDS := ["audit", "convoy", "looter"]
const QUIET := ["overtime", "ambush", "founder", "escort", "race", "rift"]       ## kinds of jobs with enough trouble of their own
const CROOKS := ["HARRY & MARV, LLC", "THE WET BANDIT", "HANS SOLO TRADER", "BIFF'S RECOVERY", "THE BURDEN BROTHERS", "CASTOR TROI-OUNCE"]
var m: Mission
var kind := ""
var at := -1.0              ## mission time of the start, < 0 = none
var on := false
var mine := []              ## enemies that belong to it
var last := Vector2.ZERO
var left := 0.0
var bag := []               ## what the looter carries: pickup entries
var coins := 0
var crook := ""

func plan(mission: Mission, shift := false) -> void:
	m = mission
	var ev: Array = m.def.get("events", [])
	if ev.size() < 8 or m.def.get("id", "") == "earth_1" or m.def.get("kind", "patrol") in QUIET and not (shift and m.def.kind == "overtime"): return
	if randf() < 0.3 and not m.def.has("surprise"): return
	kind = m.def.get("surprise", KINDS.pick_random())
	at = _moment(ev)

## A good time for something unplanned: around the middle, not on top of a boss. -1 = there is none.
static func _moment(ev: Array) -> float:
	var end := float(ev[-1].t)
	var start := randf_range(0.35, 0.65) * end
	for e in ev: if e.has("boss") and absf(float(e.t) - start) < 16.0: start = float(e.t) - 18.0
	return start if start > 25.0 else -1.0

static func moment(def: Dictionary) -> float:
	return -1.0 if def.get("events", []).size() < 8 or def.get("id", "") == "earth_1" or def.get("kind", "patrol") in QUIET else _moment(def.events)

func step(dt: float) -> void:
	if at < 0.0: return
	if m.state != "play":                                  # the job ended before the looter did: everything falls down again
		if m.state == "outro" and not bag.is_empty() and not mine.is_empty(): _scatter(mine[0].pos)
		return
	if not on:
		if m.t < at or not m.bosses.is_empty(): return
		on = true
		call("_" + kind)
		return
	left -= dt
	if kind == "looter" and not mine.is_empty(): _steal(mine[0], dt)

## Called for every enemy that was spawned with "guest".
func joined(e: Enemy) -> void:
	mine.append(e)
	if kind == "audit": return
	var k: float = Region.of(m.def.get("region", "earth")).guest * (2.0 if kind == "looter" else 1.0)
	e.hp_max *= k
	e.hp = e.hp_max
	e.gilded = kind == "convoy"
	e.scale *= 1.2
	var glow := Elite.shine(Color("ffcf4a") if kind == "convoy" else Color("ff6ad8"), Vector2.ONE * e.r * 4.4, false)
	glow.position.y = -0.8
	e.add_child(glow)

func killed(e: Enemy) -> void:
	if not e in mine: return
	last = e.pos
	if kind == "looter":
		m.tally.feat("looter")
		_give_back(e)
		return
	mine.erase(e)
	if kind == "convoy": for i in 6: m.pickups.add("coin", e.pos + Vector2(randf_range(-1, 1), randf_range(-1, 1)), int(float(Region.of(m.def.get("region", "earth")).wage) * 12.0))
	got += 1
	if got < want: return
	m.tally.feat(kind)
	at = -1.0
	m.comic({"audit": "AUDIT PASSED!", "convoy": "PAYDAY!"}[kind], e.pos + Vector2(0, -2.5), 1.3, Color("7dffb0"))
	m.pickups.drop(e.pos, 0.3)
var got := 0
var want := 0

## Contracts and the endless shift make their enemies tougher with this number.
func strength() -> float:
	for v in m.def.events: if v.has("spawn"): return float(v.get("hp", 1.0))
	return 1.0

func _announce(text: String) -> void:
	m.hud.warning(text)
	Sfx.play("warn")

# ---------- audit ----------
func _audit() -> void:
	var small: Array = m.def.events.filter(func(v): return v.has("spawn") and DB.item("enemies", v.spawn).get("size", "s") == "s" and not DB.item("enemies", v.spawn).get("ground", false))
	if small.is_empty():
		at = -1.0
		return
	_announce("SURPRISE AUDIT\nNobody move. Everybody pays")
	want = 13
	for g in [[1.6, {"side": "left", "y": -7.0, "n": 4}], [2.4, {"side": "right", "y": -4.0, "n": 4}], [4.6, {"side": "back", "x": randf_range(-6, 6), "n": 2}], [6.2, {"form": "v", "n": 3}]]:
		var e := {"spawn": small.pick_random().spawn, "hp": strength(), "guest": true, "flank": g[1].has("side")}
		e.merge(g[1])
		if e.flank: e.move = {"type": "flyby", "speed": 7.5, "y": g[1].y} if g[1].side != "back" else {"type": "rise", "speed": 7.0, "y": -5.0}
		m.later.append([g[0], m.spawn.bind(e)])

# ---------- convoy ----------
func _convoy() -> void:
	_announce("PAYROLL CONVOY\nUnescorted. Somebody will be fired, by you")
	want = 3
	var side: String = ["left", "right"].pick_random()
	for i in 3: m.later.append([2.6 + i * 1.5, m.spawn.bind({"spawn": "x_van", "hp": strength(), "n": 1, "side": side, "y": -7.0 + i * 0.6, "guest": true})])

# ---------- looter ----------
func _looter() -> void:
	crook = CROOKS.pick_random()
	_announce("%s\nPicks up what you drop. Keeps it" % crook)
	var spot := Vector2(randf_range(-5, 5), -11.0)
	m.later.append([1.6, func(): m.pickups.drop(spot, 0.3)])
	left = 18.0
	m.later.append([2.0, m.spawn.bind({"spawn": "x_looter", "hp": strength(), "n": 1, "x": randf_range(-9, 9), "guest": true})])

func _steal(e: Enemy, dt: float) -> void:
	if e.dead:
		mine.clear()
		return
	if e.stun > 0.0: return
	var goal := Vector2(sin(m.clock * 1.3) * 9.0, -7.0)
	var best := 999.0
	for c in m.pickups.list:
		if c.pos.y > m.player.pos.y + 2.0: continue
		var d: float = c.pos.distance_to(e.pos) * (0.35 if c.kind == "case" else 1.0)
		if d < best:
			best = d
			goal = c.pos
	if left < 0.0: goal = Vector2(e.pos.x + (6.0 if e.pos.x > 0.0 else -6.0), -30.0)
	var old := e.pos
	e.pos = e.pos.move_toward(goal, (9.5 if left > 0.0 else 13.0) * dt)
	var v := e.pos - old
	if v.length() > 0.01: e.body.rotation.y = lerp_angle(e.body.rotation.y, PI / 2.0 - v.angle(), minf(1.0, dt * 9.0))
	for c in m.pickups.list.filter(func(q): return q.pos.distance_to(e.pos) < 1.5):
		m.pickups.list.erase(c)
		for k in ["node", "light"]: if c.get(k) != null: c[k].hide()
		if c.kind == "coin":
			coins += int(c.val)
			for k in ["node", "light"]: if c.get(k) != null: c[k].queue_free()
		else: bag.append(c)
		if c.kind != "coin":
			m.comic("MINE NOW!", e.pos + Vector2(0, -2), 0.9, Color("ff7ad0"))
			Sfx.play("ui_deny", 0.0, 1.2)
	if left < 0.0 and e.pos.y < -17.0:
		at = -1.0
		mine.clear()
		e.leave()
		for c in bag: m.pickups._free(c)
		if m.hud: m.hud.banner("%s GOT AWAY" % crook, 2.0, Color("ff7ad0"))

func _give_back(e: Enemy) -> void:
	m.comic("FINDERS WEEPERS!", e.pos + Vector2(0, -2.5), 1.2, Color("7dffb0"))
	_scatter(e.pos)
	m.pickups.drop(e.pos, 0.4)

func _scatter(p: Vector2) -> void:
	at = -1.0
	mine.clear()
	for c in bag:
		c.pos = p
		c.age = 0.0
		c.vel = Vector2.from_angle(randf() * TAU) * 5.0
		for k in ["node", "light"]: if c.get(k) != null: c[k].show()
		m.pickups.list.append(c)
	if coins > 0: for i in 5: m.pickups.add("coin", p, coins / 5 + 1)
	bag.clear()
