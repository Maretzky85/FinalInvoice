class_name Rifts
## Black hole bonus missions (data/missions/rift.json, "kind": "rift"): when one is open, where, and what it pays. The flying is play/gravity.gd.
## Ten days are a round; in each round one rift opens for 3-4 days. All from the profile's seed and day.
## Game.p.flags.rifts = {from: day of the first round, done: {mission id: times cleared}, shut: id of the rift last closed by clearing it}
const ROUND := 10
const AFTER := 3              ## story missions before the first one
const FEE := {"earth": 1.7, "moon": 1.1, "mars": 1.1, "ledger": 1.25}      ## compared to a contract's base fee; with the wrecks this makes about 1.3 times a contract

static func _state() -> Dictionary:
	if Game.p.is_empty(): return {}
	if not Game.p.has("flags"): Game.p.flags = {}
	var f: Dictionary = Game.p.flags
	if not f.get("rifts") is Dictionary:
		if Game.p.get("done", []).size() < AFTER: return {}
		f.rifts = {"from": int(Game.p.day), "done": {}, "shut": ""}
	return f.rifts

static func missions() -> Array: return DB.all("missions").filter(func(m): return m.get("kind", "") == "rift")

static func cleared(id: String) -> int: return int(_state().get("done", {}).get(id, 0))

## New ones in order, then whichever was cleared least.
static func _next() -> Dictionary:
	var best := {}
	for m in missions(): if best.is_empty() or cleared(m.id) < cleared(best.id): best = m
	return best

## The rifts a pilot can fly into today: [] or one {id, mission, system, pos, days_left, name, hint, danger, reward_part}.
static func open() -> Array:
	var s := _state()
	if s.is_empty(): return []
	var day := maxi(0, int(Game.p.day) - int(s.get("from", 1)))
	var n := day / ROUND
	var id := "rift_open_%d" % n
	var rng := RandomNumberGenerator.new()
	rng.seed = hash("rift|%d|%d" % [int(Game.p.get("seed", 0)), n])
	var start := rng.randi_range(0, ROUND - 4) if n > 0 else 0
	var span := rng.randi_range(3, 4) if n > 0 else 4
	var left := start + span - day % ROUND
	var regs: Array = DB.all("regions").map(func(r): return r.id).filter(func(r): return r in Game.p.regions)
	var sys: String = regs[-1] if rng.randf() < 0.6 else regs[rng.randi() % regs.size()]
	var a := rng.randf() * TAU
	var at := Vector2(0.5, 0.5) + Vector2.from_angle(a) * rng.randf_range(0.26, 0.38)
	if day % ROUND < start or left <= 0 or s.get("shut", "") == id: return []
	var m := _next()
	if m.is_empty(): return []
	var lv := cleared(m.id)
	return [{"id": id, "mission": m.id, "system": sys, "pos": [snappedf(at.x, 0.001), snappedf(at.y, 0.001)], "days_left": left, "name": title(m, lv), "hint": m.get("hint", ""),
		"danger": _danger(m, lv), "reward_part": m.get("gift", "") if lv == 0 else ""}]

static func title(m: Dictionary, lv: int) -> String: return str(m.name) if lv == 0 else "%s, %s Notice" % [m.name, ["", "Second", "Third", "Fourth"][lv] if lv < 4 else "Final"]
static func _danger(m: Dictionary, lv: int) -> int: return clampi(int(m.get("danger", 3)) + lv, 1, 5)

## The mission behind an open rift, ready for Game.start_mission. {} when it has closed.
static func enter(id: String) -> Dictionary:
	for r in open(): if r.id == id: return build(r.mission, r.system, cleared(r.mission), int(id.get_slice("_", 2)))
	return {}

## Scaled to the pilot, like the Founder: data is written for a pilot of the Moon (Contracts.DPS, TOUGH, WAGE).
static func build(mission: String, system: String, lv := 0, sd := 0) -> Dictionary:
	var m: Dictionary = DB.item("missions", mission).duplicate(true)
	if m.is_empty(): return m
	var s := Contracts.strength()
	var hp := clampf(s.dps / Contracts.DPS.moon, 0.28, 8.0) * 1.15 * (1.0 + 0.18 * mini(lv, 4))
	var top := system
	for r in DB.all("regions"): if r.id in Game.p.regions: top = r.id
	for e in m.events: if e.has("spawn") or e.has("boss"): e.hp = float(e.get("hp", 1.0)) * hp
	m.region = system
	m.loot_region = top
	m.client = ""
	m.level = lv
	m.name = title(m, lv)
	m.danger = _danger(m, lv)
	m.tune = {"dmg": clampf(s.tough / Contracts.TOUGH.moon, 0.62, 3.2) * (1.2 + 0.4 * Game.power()) * float(m.get("ease", 1.0)) * (1.0 + 0.08 * mini(lv, 4)), "pay": float(Contracts.WAGE[top]) / Contracts.WAGE.moon}
	m.reward = int(Contracts.PAY[top] * FEE.get(top, 1.2) * (0.7 + 0.22 * m.danger) / 10.0) * 10
	if lv == 0: m.part = {"id": m.gift, "lvl": clampi(1 + int(Game.power() * 4.0), 1, 4), "clause": "", "found": true}
	else:
		m.erase("brief")
		var rng := RandomNumberGenerator.new()
		rng.seed = hash("%s|%d|%d" % [mission, lv, sd])
		m.riders = Contracts.pick_riders(rng, "rift", mini(lv, 2) + 1).filter(func(r): return r != "blackout").slice(0, mini(lv, 2))      # the torch would hide the holes
	return m

## Called by Game.finish_mission. Dying leaves the rift open; the days still pass.
static func settle(def: Dictionary, r: Dictionary) -> void:
	var s := _state()
	if s.is_empty() and def.get("kind", "") == "rift":
		s = {"from": int(Game.p.day), "done": {}, "shut": ""}
		Game.p.flags.rifts = s
	if s.is_empty() or def.get("kind", "") != "rift" or not r.win: return
	if not s.get("done") is Dictionary: s.done = {}
	s.done[def.id] = int(s.done.get(def.id, 0)) + 1
	s.shut = "rift_open_%d" % (maxi(0, int(Game.p.day) - 1 - int(s.get("from", 1))) / ROUND)       # the day has already moved on
	if int(s.done[def.id]) == 1: r.note = "The rift has closed behind you. It kept the change. Another one will open; they always do."
