class_name OvertimeJob
extends Job
## The endless shift: harder every time, now and then in another world, until you drop.
var n := 0
var best := 0
var worlds := {}                ## region -> [terrain, scene]
var base := {}                  ## difficulty before the shifts change it
var power := {}
var wait := 0.0                 ## when the last shift ran out of enemies to send; 0 = still running

func start() -> void:
	base = m.diff.duplicate()
	power = Contracts.strength()
	best = int(Game.p.flags.get("overtime_best", {}).get("time", 0))
	_take_shift(Contracts.shift(0, duty.rng, power))
	duty.region = m.def.region

func begin() -> void: _build_worlds()

func hold() -> bool:
	_next_shift()
	return true

## Every shift ends with a better briefcase; every fifth holds something legendary.
func boss_dead(b: Boss) -> void:
	m.pickups.add("repair", b.pos + Vector2(1, 0))
	if n % 5 == 4: Game.p.flags.dry = 99
	m.pickups.drop(b.pos, 0.25 + 0.15 * n)

func close(r: Dictionary) -> void:
	r.shift = n + 1
	r.job = ["Shifts started", str(n + 1)]

func clock() -> Array: return ["%d:%02d" % [int(m.clock) / 60, int(m.clock) % 60], false, "SHIFT %d%s" % [n + 1, "" if best <= 0 else ("   NEW RECORD" if m.clock > best else "   BEST %d:%02d" % [best / 60, best % 60])]]

func _build_worlds() -> void:
	worlds[duty.region] = [m.terrain, m.def.scene]
	for reg in Game.p.regions:
		var pool: Dictionary = DB.item("pools", reg)
		for g in ["duty.small", "medium", "large", "ground"]:
			for id in pool.get(g, []):
				Kit.model(DB.item("enemies", id).model).free()
				if DB.item("enemies", id).has("turret"): Kit.model(DB.item("enemies", id).turret).free()
		for id in pool.get("mini", []):
			for q in [DB.item("bosses", id)] + DB.item("bosses", id).get("parts", []): if q.has("model"): Kit.model(q.model).free()
		if worlds.has(reg): continue
		var sc: String = pool.scenes[duty.rng.randi() % pool.scenes.size()]
		var tr: Terrain = load("res://terrain/%s.gd" % DB.item("regions", reg).get("terrain", reg)).new()
		m.add_child(tr)
		tr.setup(sc, duty.rng.randi())
		tr.visible = false
		worlds[reg] = [tr, sc]

func _take_shift(s: Dictionary) -> void:
	if worlds.is_empty(): m.def.scene = s.scene
	m.def.region = s.region
	m.def.events = s.events
	m.diff = base.duplicate()
	m.diff.dmg = float(base.dmg) * float(s.dmg)
	m.diff.fire = float(base.fire) * float(s.fire)
	m.tally.wage = float(s.pay)

func _next_shift() -> void:
	if wait == 0.0: wait = m.clock          # the last ones get six seconds to leave by themselves
	if m.enemies.any(func(e): return not e.dead) and m.clock - wait < 6.0 - 1.5 / 60.0: return
	wait = 0.0
	n += 1
	for e in m.enemies: if not e.dead: e.leave()
	_take_shift(Contracts.shift(n, duty.rng, power))
	for e in m.def.events: if e.has("spawn"): m.tally.total += int(e.get("n", 1))
	m.t = 0.0
	m.idx = 0
	m.spawner.elites = 0
	m.surprise = Surprise.new()
	m.surprise.plan(m, true)
	if m.def.region != duty.region or worlds.size() == 1:
		duty.region = m.def.region
		var w: Array = worlds[duty.region]
		if m.terrain != w[0]:
			var sp := m.terrain.speed
			m.terrain.visible = false
			m.terrain = w[0]
			m.terrain.visible = true
			m.terrain.speed = sp + 0.4
			m.def.scene = w[1]
			m.stage.look(w[1])
			Gfx.mission(m)
		m.white(1.0, Color.WHITE)
		Sfx.play("glitch")
	Sfx.play_music(DB.item("regions", duty.region).get("music", "earth"))
	Sfx.play("combo_up")
	m.hud.banner("SHIFT %d: %s" % [n + 1, str(DB.item("regions", duty.region).name)], 2.6, Color("ffd23a"))
	var p := m.player
	p.heal(p.hull_max * 0.12)
	if not p.special.w.is_empty(): p.special.reload()
