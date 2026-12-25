class_name Duty
extends HudPart
## The fine print of a contract: riders (data/riders), the goal of each kind of job, the endless shift, and their display.
## The mission calls the hooks below; anything a story mission needs does not depend on this. New rider effect: add a key to "fx" and use fx() here.
const SMALL := {"earth": 6.0, "moon": 9.0, "mars": 13.0, "ledger": 17.0}      # damage of a small bullet
const HP := {"earth": 1.0, "moon": 3.7, "mars": 6.0, "ledger": 14.0}           # for enemies marked "scaled" (data/enemies/secret.json)
const LOAN := {"earth": ["side_drone", 3], "moon": ["side_missile", 3], "mars": ["side_gatling", 4], "ledger": ["side_rocket", 5]}
const VIP_HP := 190.0            ## the convoy ship, in small bullets
var kind := ""
var riders := []
var effects := {}
var region := "earth"
var rng := RandomNumberGenerator.new()
var hits := 0
var goal_t := 0.0               ## seconds since the start, for the opening card
var pulse := 0.0
# riders
var fuel := 0.0
var tank := 0.0
var ammo_cost := 0.0
var home_t := 0.0
var dark: ColorRect
# jobs
var vip: Node3D
var vip_pos := Vector2(0, 16)
var vip_hp := 1.0
var vip_max := 1.0
var vip_t := 0.0
var vip_flash := 0.0
var vip_last := -1.0
var vip_said := 0
var rams := {}
var got := 0                    ## crates, marked targets, wagons
var seen := 0
var quota := 0
var limit := 0.0
var early := 0.0
var failed := false
var trains := []
var thieves := {}               ## magpie -> crates in its claws
# endless
var shift_n := 0
var worlds := {}                ## region -> [terrain, scene]
var base_diff := {}
var power := {}
var shift_wait := 0.0
var shift_def := {}

static func wanted(d: Dictionary) -> bool: return d.has("kind") and not d.get("story", false)

func start(mission: Mission) -> void:
	m = mission
	m.def = m.def.duplicate(true)
	kind = m.def.kind
	region = m.def.get("region", "earth")
	riders = m.def.get("riders", []).map(func(id): return DB.item("riders", id)).filter(func(r): return not r.is_empty())
	for r in riders: effects.merge(r.fx)
	rng.seed = randi()
	var tune: Dictionary = m.def.get("tune", {})
	m.diff.dmg = float(m.diff.dmg) * float(tune.get("dmg", 1.0))
	m.tally.wage = float(tune.get("pay", 1.0))
	m.diff.hp = float(m.diff.hp) * fx("foe_hp", 1.0)
	m.diff.fire = float(m.diff.fire) * fx("foe_fire", 1.0)
	quota = int(m.def.get("quota", 0))
	limit = float(m.def.get("limit", 0.0))
	if kind == "overtime":
		base_diff = m.diff.duplicate()
		power = Contracts.strength()
		_take_shift(Contracts.shift(0, rng, power))
		region = m.def.region

func fx(k: String, def = 0.0): return effects.get(k, def)
func has(k: String) -> bool: return effects.has(k)
func small() -> float: return float(SMALL.get(region, 6.0)) * float(m.diff.dmg)

# ---------- set-up hooks ----------
func loadout(lo: Dictionary) -> Dictionary:
	if not has("union"): return lo
	lo = lo.duplicate()
	for sl in ["left", "right"]:
		if lo.get(sl) == null: lo[sl] = {"id": LOAN[region][0], "lvl": LOAN[region][1]}
	return lo

func begin() -> void:
	var p := m.player
	if has("no_shield"):
		p.sh = {}
		p.shield = 0.0
	if has("power"): p.power *= float(fx("power"))
	if has("union"):
		var sides := p.guns.list.filter(func(g): return g.sl in ["left", "right"])
		if sides.is_empty():      # a ship without sidekick mounts: the front gun crosses the picket line
			for g in p.guns.list: g.w.rate = float(g.w.rate) * 0.7
		else:
			p.guns.list = sides
			for g in p.guns.list:
				g.w.rate = float(g.w.rate) * float(fx("union"))
				g.w.energy = float(g.w.energy) / float(fx("union")) * 1.3
	if has("fuel"):
		tank = float(fx("fuel"))
		fuel = tank
	if has("dark"): _dark()
	if kind == "escort":
		vip = Kit.model("secret/convoy")
		m.add_child(vip)
		vip_max = VIP_HP * small() * (1.6 if region == "mars" else 1.0) * float({4: 1.3, 5: 1.5}.get(int(m.def.get("danger", 2)), 1.0))
		vip_hp = vip_max
		vip.position = Vector3(0, 0, 18)
	if kind == "salvage": Kit.model("secret/salvage").free()
	if kind == "overtime": _build_worlds()

## Everything but a torch beam and whatever glows by itself disappears.
func _dark() -> void:
	dark = ColorRect.new()
	dark.set_anchors_and_offsets_preset(PRESET_FULL_RECT)
	dark.mouse_filter = MOUSE_FILTER_IGNORE
	var s := Shader.new()
	s.code = "shader_type canvas_item;
uniform sampler2D scr : hint_screen_texture, filter_nearest;
uniform vec2 at = vec2(0.5, 0.8); uniform float aspect = 1.78; uniform float on = 0.0; uniform float flash = 0.0;
void fragment() {
	vec3 c = texture(scr, SCREEN_UV).rgb;
	vec2 d = (SCREEN_UV - at) * vec2(aspect, 1.0);
	float lamp = smoothstep(0.24, 0.05, length(d));
	float up = -d.y; float beam = smoothstep(0.0, 0.08, up) * smoothstep(0.95, 0.25, up) * smoothstep(0.20 * up + 0.07, 0.10 * up, abs(d.x));
	float hi = max(c.r, max(c.g, c.b)); float lo = min(c.r, min(c.g, c.b));
	float lit = smoothstep(0.62, 0.9, hi) * smoothstep(0.12, 0.45, hi - lo + step(0.92, lo));
	float k = clamp(max(max(lamp, beam * 0.95), lit) + flash, 0.0, 1.0);
	COLOR = vec4(c * mix(1.0, mix(0.085, 1.0, k), on), 1.0);
}"
	var sm := ShaderMaterial.new()
	sm.shader = s
	dark.material = sm

# ---------- in flight ----------
func step(dt: float) -> void:
	goal_t += dt
	pulse = maxf(0.0, pulse - dt * 3.0)
	var p := m.player
	var playing: bool = m.state == "play" and not p.dead
	if has("fuel") and playing:
		fuel = maxf(0.0, fuel - dt * (0.45 if not m.bosses.is_empty() else 1.0))
		if fuel <= 0.0: p.hurt(p.hull_max * 0.05 * dt + p.shield * dt, p.pos, true)
	if has("ammo") and playing and p.input.fire and p.fury_t <= 0.0: ammo_cost = minf(1.0, ammo_cost + dt * float(fx("ammo")))
	if has("fury") and playing and p.fury >= 100.0: p.use_fury()
	home_t -= dt
	if dark: _light()
	match kind:
		"escort": _escort(dt, playing)
		"salvage": _magpies(dt)
		"chase": _trains(dt)
		"raze":
			if playing and m.t > limit and not failed and early == 0.0:
				failed = got < quota
				m.wrap_up("PERMIT EXPIRED" if failed else "CONTRACT FULFILLED", Color("ff9a3a") if failed else Color("7dffb0"))
	modulate.a = move_toward(modulate.a, 0.3 if _under() and goal_t > 7.0 else 1.0, dt * 5.0)
	queue_redraw()

func _under() -> bool:
	return Rect2(0, 230, 380, 330).has_point(_scr(m.v3(m.player.pos))) and not m.player.dead

func _scr(q: Vector3) -> Vector2:
	return m.stage.cam.unproject_position(q) * size / Vector2(get_viewport().get_visible_rect().size)

func _light() -> void:
	if dark.get_parent() == null:       # below the displays, above the world
		m.hud.get_parent().add_child(dark)
		m.hud.get_parent().move_child(dark, 0)
	var s := _scr(m.v3(m.player.pos)) / size
	dark.material.set_shader_parameter("at", s)
	dark.material.set_shader_parameter("aspect", size.x / maxf(1.0, size.y))
	dark.material.set_shader_parameter("on", clampf((goal_t - 1.6) * 1.5, 0.0, 1.0))
	dark.material.set_shader_parameter("flash", clampf(m.stage.trauma * 0.5 - 0.12, 0.0, 0.5) + m.hud.fl)

func event(e: Dictionary) -> void:
	match e.duty:
		"convoy": vip_t = 0.0
		"train": _train(e)

## Every ordinary enemy passes here once.
func spawned(e: Enemy, ev: Dictionary) -> void:
	if e.def.get("scaled", false):
		var q := float(HP[region])
		e.hp_max *= q
		e.hp = e.hp_max
		e.def = e.def.duplicate(true)
		e.def.pay = float(e.def.pay) * float(Contracts.WAGE[region])
		for g in e.def.get("guns", []): g.dmg = float(g.get("dmg", 6)) * float(SMALL[region]) / 6.0
		e.guns = e.def.get("guns", [])
	if ev.get("mark", false):
		e.set_meta("mark", true)
		seen += 1
	if kind == "escort" and not e.ground: e.prey = randf() < 0.45
	if e.def.get("thief", false): thieves[e] = 0
	if has("gild") and not (e.def.get("scaled", false) and e.guns.is_empty()): e.gilded = true      # not the scenery
	if has("tempo") and not e.ground: e.tempo = float(fx("tempo"))
	if has("big"):
		var k := float(fx("big"))
		e.scale *= k
		e.r *= sqrt(k) if k > 1.0 else k * 1.15
		e.reach *= k
		e.extra = e.extra.map(func(c): return [c[0] * k, c[1] * k, c[2] * k])
		e.guns = e.guns.map(func(g):
			var h: Dictionary = g.duplicate()
			h.size = float(g.get("size", 0.36)) * (1.35 if k > 1.0 else 0.85)
			return h)

func killed(e: Enemy) -> void:
	var part := e.boss != null or e is Boss
	if has("fuel"): fuel = minf(tank, fuel + (4.0 if part else [0.9, 2.4, 5.0][clampi(int(e.size_n()) - 1, 0, 2)]))
	if has("fury"): m.player.add_fury((1.2 + e.size_n() * 1.1) * float(fx("fury")))
	if part: return
	if e.gilded: m.pickups.add("coin", e.pos, int(float(e.def.get("pay", 10)) * m.tally.wage * 0.8))
	if has("boom") and not e.def.has("blast"):
		var rad := float(fx("boom"))
		m.chain(e, e.pos, rad, maxf(e.hp_max, small() * 2.0))
		m.fx.p(Fx.FIRE, m.v3(e.pos, 0.3), Vector3.ZERO, rad * 0.4, rad * 0.9, 0.35, Color("ffb35a"))
		if e.pos.distance_to(m.player.pos) < rad * 0.85: m.player.hurt(small() * 1.6, e.pos)
	if has("revenge") and not e.off and e.pos.distance_to(m.player.pos) > 6.0 and e.pos.y < m.player.pos.y:
		var at := e.pos
		m.pending.append([0.22, func():
			if m.state == "play": m.bullets.shoot(at, (m.player.pos - at).angle(), 7.5, small(), 0.42, Color("ff7ad0"))])
	if e.has_meta("mark"):
		got += 1
		pulse = 1.0
		m.comic("DEMOLISHED", e.pos, 0.6, Color("ffd23a"))
		if got >= quota and early == 0.0 and m.state == "play":
			early = maxf(0.001, limit - m.t)
			m.wrap_up("DEMOLISHED ON SCHEDULE", Color("7dffb0"))
	if e.def.has("salvage"):
		for i in int(e.def.salvage): m.pickups.add("secret/salvage", e.pos + Vector2(randf_range(-1, 1), randf_range(-1, 1)))
	if thieves.has(e):
		for i in int(thieves[e]): m.pickups.add("secret/salvage", e.pos)
		if thieves[e] > 0: m.comic("REFUND!", e.pos, 0.9, Color("7dffb0"))
		thieves.erase(e)
	if e.has_meta("car"): _car_lost(e)

## The player was hit (not by a steady beam).
func hit() -> void:
	hits += 1
	if has("deposit") and hits * float(fx("deposit")) <= 0.81: m.comic("-%d%% DEPOSIT" % int(float(fx("deposit")) * 100), m.player.pos + Vector2(0, 2.5), 0.7, Color("ff5a6a"))

## One of the player's shots left through the top of the screen.
func missed(b) -> void:
	if not has("boomerang") or home_t > 0.0 or absf(b.pos.x) > 15.0 or m.state != "play": return
	home_t = randf_range(0.35, 0.8)
	var from := Vector2(b.pos.x, -14.0)
	m.bullets.shoot(from, (m.player.pos + Vector2(randf_range(-4, 4), 0) - from).angle(), 9.5, small(), 0.38, Color("ffd23a"), 10)

## true = the pickup was ours.
func take(c: Dictionary) -> bool:
	if c.kind == "secret/salvage":
		got += 1
		pulse = 1.0
		m.tally.earn(6.0 * float(Contracts.WAGE[region]))
		m.comic("%d / %d" % [got, quota] if got <= quota else "BONUS CRATE", c.pos, 0.8, Color("7dffb0") if got >= quota else Color("ffb35a"))
		if got == quota: m.hud.banner("QUOTA FILLED. KEEP GOING.", 2.2, Color("7dffb0"))
		Sfx.play("crate", 0.0, 1.0 + minf(0.4, got * 0.02))
		return true
	if c.kind == "repair" and vip and vip_hp > 0.0:
		vip_hp = minf(vip_max, vip_hp + vip_max * 0.12)
		m.comic("+BARGE", vip_pos, 0.8, Color("7dffb0"))
	return false

func spawned_boss(b: Boss) -> void:
	if kind == "duel": b.set_meta("rival", true)

func boss_dead(b: Boss) -> void:
	if kind == "duel" and randf() < 0.15 + 0.13 * int(m.def.get("danger", 1)): m.pickups.add("case", b.pos)
	if kind == "overtime": m.pickups.add("repair", b.pos + Vector2(1, 0))
	if kind == "founder": m.pickups.add("case", b.pos)

## true = the mission may not end yet.
func hold() -> bool:
	if kind == "overtime":
		_next_shift()
		return true
	return kind == "chase" and not trains.is_empty()

## Adds this job's results. fee = share of the contract fee, cuts = extra invoice lines as fractions of the fee.
func close(r: Dictionary) -> void:
	r.cuts = []
	match kind:
		"escort":
			r.fee = 0.0 if vip_hp <= 0.0 else 0.5 + 0.5 * vip_hp / vip_max
			r.job = ["Convoy ship delivered", "%d%% of it" % int(ceil(100.0 * maxf(0.0, vip_hp) / vip_max))]
		"salvage":
			r.fee = clampf(float(got) / maxf(1.0, quota), 0.0, 1.0)
			r.job = ["Crates recovered", "%d of %d" % [got, quota]]
			if got > quota: r.cuts.append(["%d surplus crates" % (got - quota), minf(0.4, 0.025 * (got - quota))])
		"raze":
			r.fee = clampf(float(got) / maxf(1.0, quota), 0.0, 1.0)
			r.job = ["Property devalued", "%d of %d" % [got, quota]]
			if early > 1.0: r.cuts.append(["Finished %d s early" % int(early), minf(0.5, early * 0.012)])
		"chase":
			var u := float(got) / maxf(1.0, seen)
			r.fee = clampf(0.2 + 0.8 * u / 0.7, 0.0, 1.0)
			r.job = ["Wagons derailed", "%d of %d" % [got, seen]]
			if got == seen and seen > 0: r.cuts.append(["Entire train, no survivors", 0.25])
		"duel", "hunt", "founder": r.fee = 1.0
		"overtime":
			r.shift = shift_n + 1
			r.job = ["Shifts started", str(shift_n + 1)]
	if has("deposit") and hits > 0: r.cuts.append(["Deposit withheld (%d hit%s)" % [hits, "" if hits == 1 else "s"], -minf(0.8, hits * float(fx("deposit")))])
	if ammo_cost > 0.0: r.cuts.append(["Ammunition, itemised", -ammo_cost])

# ---------- escort ----------
func _escort(dt: float, playing: bool) -> void:
	if vip == null or not vip.visible: return
	vip_t += dt
	vip_flash -= dt
	if m.state == "outro" and m.st > 1.6: vip_pos.y -= dt * 26.0 * (m.st - 1.6)
	else:
		var goal := Vector2(sin(vip_t * 0.33) * 7.0, 0.6 + sin(vip_t * 0.5) * 0.8)
		vip_pos = vip_pos.lerp(goal, 1.0 - exp(-dt * (0.9 if vip_t < 4.0 else 2.0)))
	vip.rotation.z = lerpf(vip.rotation.z, -cos(vip_t * 0.33) * 0.12, dt * 3.0)
	vip.position = m.v3(vip_pos, -2.4)       # below the ships, so that nobody hides behind the pig
	Kit.animate(vip, dt)
	if vip_hp < vip_max * 0.6 and randf() < dt * (20.0 if vip_hp < vip_max * 0.3 else 8.0):
		m.fx.p(Fx.SMOKE, vip.position + Fx.rnd3() * 1.5, Vector3(0, 2, 5), 0.4, 1.5, 1.1, Color(0.1, 0.08, 0.12, 0.7))
	if not playing: return
	var keep: Array[Bullets.B] = []
	for b in m.bullets.foe:
		if absf(b.pos.x - vip_pos.x) < 2.6 and _on_vip(b.pos, b.r):
			_vip_hurt(b.dmg, b.pos)
		else: keep.append(b)
	m.bullets.foe = keep
	for e in m.enemies:
		if e.dead or e.off or e.ground or e.boss != null or e is Boss or not _on_vip(e.pos, e.r * 0.8) or m.clock - float(rams.get(e, -9.0)) < 0.7: continue
		rams[e] = m.clock
		_vip_hurt(small() * (2.0 if e.size_n() < 1.5 else 3.0), e.pos)
		if e.size_n() < 1.5: e.hurt(e.hp_max * 3.0, e.pos)

func _on_vip(p: Vector2, r: float) -> bool:
	for c in [-2.6, 0.0, 2.4]:
		if p.distance_to(vip_pos + Vector2(0, c)) < r + 1.45: return true
	return false

func _vip_hurt(d: float, at: Vector2) -> void:
	if vip_hp <= 0.0 or vip_t - vip_last < 0.2: return       # a short grace, so dense regions are not worse
	vip_last = vip_t
	vip_hp -= minf(d, small() * 2.0)
	m.fx.sparks(m.v3(at, 0.8), 5, 9.0, Color("7dffb0"))
	Sfx.play("hit_metal", -9.0)
	if vip_flash < -0.4:
		vip_flash = 0.1
		pulse = 1.0
	var u := vip_hp / vip_max
	var lines := [[0.7, "Ow! That was the canteen."], [0.45, "We have lost the pool table. Morale is going with it."], [0.2, "Three days! I had THREE DAYS!"]]
	if vip_said < 3 and u < lines[vip_said][0]:
		m.say(lines[vip_said][1], "skipper")
		vip_said += 1
	if vip_hp <= 0.0:
		failed = true
		vip.visible = false
		for k in 7: m.fx.explode(vip.position + Fx.rnd3() * 2.5, randf_range(2.5, 5.0))
		m.fx.debris(vip.position, 6.0, Color("5a7890"))
		Sfx.play("boom_huge")
		m.shake(1.2)
		m.slow(0.3, 0.7)
		for k in 16: m.pickups.add("coin", vip_pos + Vector2(randf_range(-2, 2), randf_range(-3, 3)), int(3 * Contracts.WAGE[region]))
		m.say("Well. That is the end of the pension plan. And of the pension.", "handler")
		m.wrap_up("CLIENT LOST", Color("ff5a6a"), "lose")

# ---------- salvage ----------
func _magpies(dt: float) -> void:
	for e in thieves.keys():
		if e.dead:
			thieves.erase(e)
			continue
		var want := Vector2(e.pos.x + e.side * 6.0, -30.0)
		if int(thieves[e]) == 0 and e.t < 14.0:
			var bd := 1e9
			for c in m.pickups.list:
				if c.kind == "secret/salvage" and c.pos.distance_to(e.pos) < bd:
					bd = c.pos.distance_to(e.pos)
					want = c.pos
			if bd > 1e8: want = Vector2(e.home.x * 0.5 + sin(e.t * 1.3 + e.seed_t) * 5.0, -5.0)
			elif bd < 1.4:
				for c in m.pickups.list:
					if c.kind == "secret/salvage" and c.pos.distance_to(e.pos) < 1.4:
						c.node.queue_free()
						m.pickups.list.erase(c)
						thieves[e] = 1
						m.comic("MINE!", e.pos, 0.8, Color("ff9a3a"))
						break
		var v: Vector2 = (want - e.pos).limit_length(1.0) * (10.5 if int(thieves[e]) == 0 else 7.0)
		e.at = e.at.lerp(v, 1.0 - exp(-dt * 4.0))
		e.pos += e.at * dt
		if e.body: e.body.rotation.y = lerp_angle(e.body.rotation.y, PI / 2.0 - e.at.angle(), dt * 7.0)
		if e.pos.y < -18.0 and e.t > 3.0: e.leave()

# ---------- bullion train ----------
func _train(ev: Dictionary) -> void:
	var cars := []
	for i in int(ev.n):
		var d: Dictionary = DB.item("enemies", "secret_loco" if ev.loco and i == 0 else ("secret_guard" if i % 2 else "secret_wagon"))
		var e := Enemy.new()
		m.add_child(e)
		e.setup(m, d, Vector2(0, -24 + i * 3.7), float(ev.hp))
		spawned(e, {})
		e.set_meta("car", true)
		m.enemies.append(e)
		m.tally.total += 1
		cars.append(e)
	seen += cars.size()
	trains.append({"cars": cars, "t": 0.0, "stay": float(ev.stay) + (6.0 if ev.loco else 0.0), "y": -24.0, "v": 0.0})
	Sfx.play("boss_enter", -6.0, 1.3)
	m.hud.banner("END OF THE LINE" if ev.loco else "ALL ABOARD", 1.8, Color("ffd23a"))

func _trains(dt: float) -> void:
	for q in trains:
		q.t += dt
		q.cars = q.cars.filter(func(e): return not e.dead)
		if q.cars.is_empty(): continue
		var n: int = q.cars.size()
		if q.t < q.stay: q.y = lerpf(q.y, minf(-8.0, 0.5 - 3.7 * (n - 1)), 1.0 - exp(-dt * 1.4))
		else:
			if q.v == 0.0: m.say(["The train is leaving. Wave.", "Doors closing."].pick_random(), "handler")
			q.v += dt * 9.0
			q.y -= q.v * dt
		for i in n:
			var e: Enemy = q.cars[i]
			var ph: float = q.t * 0.62 - i * 0.42
			var y: float = q.y + i * 3.7 + (e.get_meta("slack", 0.0) as float)
			e.pos = Vector2(sin(ph) * 7.5, y)
			e.set_meta("slack", 0.0)
			e.position = m.v3(e.pos)
			if e.body: e.body.rotation.y = lerp_angle(e.body.rotation.y, clampf(-cos(ph) * 0.45, -0.6, 0.6), dt * 8.0)
			if randf() < dt * 26.0: m.fx.p(Fx.SPARK, m.v3(e.pos + Vector2(1.1 if randf() < 0.5 else -1.1, 1.6), -0.4), Vector3(randf_range(-1, 1), 0, 13), 0.11, 0.03, 0.3, Color("ff8a2a", 0.8))
			if y < -19.0 and q.t > q.stay: e.leave()
	trains = trains.filter(func(q): return not q.cars.is_empty())

func _car_lost(e: Enemy) -> void:
	got += 1
	pulse = 1.0
	for q in trains:
		var i: int = q.cars.find(e)
		if i < 0: continue
		var tail: Array = q.cars.slice(i + 1).filter(func(x): return not x.dead)
		q.cars = q.cars.slice(0, i)
		if tail.is_empty(): return
		m.comic("DERAILED!", e.pos, 1.3, Color("ffd23a"))
		for k in tail.size():
			var x: Enemy = tail[k]
			x.home = x.pos
			x.mv = {"type": "sine", "speed": 3.6, "amp": 0.0, "freq": 1.0}
			if e.def.id == "secret_loco": m.pending.append([0.3 + 0.28 * k, func(): x.hurt(x.hp_max * 5.0, x.pos)])

# ---------- the endless shift ----------
func _build_worlds() -> void:
	worlds[region] = [m.terrain, m.def.scene]
	for reg in Game.p.regions:
		var pool: Dictionary = DB.item("pools", reg)
		for g in ["small", "medium", "large", "ground"]:
			for id in pool.get(g, []):
				Kit.model(DB.item("enemies", id).model).free()
				if DB.item("enemies", id).has("turret"): Kit.model(DB.item("enemies", id).turret).free()
		for id in pool.get("mini", []):
			for q in [DB.item("bosses", id)] + DB.item("bosses", id).get("parts", []): if q.has("model"): Kit.model(q.model).free()
		if worlds.has(reg): continue
		var sc: String = pool.scenes[rng.randi() % pool.scenes.size()]
		var tr: Terrain = load("res://terrain/%s.gd" % DB.item("regions", reg).get("terrain", reg)).new()
		m.add_child(tr)
		tr.setup(sc, rng.randi())
		tr.visible = false
		worlds[reg] = [tr, sc]

func _take_shift(s: Dictionary) -> void:
	shift_def = s
	if worlds.is_empty(): m.def.scene = s.scene
	m.def.region = s.region
	m.def.events = s.events
	m.diff = base_diff.duplicate()
	m.diff.dmg = float(base_diff.dmg) * float(s.dmg)
	m.diff.fire = float(base_diff.fire) * float(s.fire)
	m.tally.wage = float(s.pay)

func _next_shift() -> void:
	shift_wait += 1.0 / 60.0
	if m.enemies.any(func(e): return not e.dead) and shift_wait < 6.0: return
	shift_wait = 0.0
	shift_n += 1
	for e in m.enemies: if not e.dead: e.leave()
	_take_shift(Contracts.shift(shift_n, rng, power))
	for e in m.def.events: if e.has("spawn"): m.tally.total += int(e.get("n", 1))
	m.t = 0.0
	m.idx = 0
	if m.def.region != region or worlds.size() == 1:
		region = m.def.region
		var w: Array = worlds[region]
		if m.terrain != w[0]:
			var sp := m.terrain.speed
			m.terrain.visible = false
			m.terrain = w[0]
			m.terrain.visible = true
			m.terrain.speed = sp + 0.4
			m.def.scene = w[1]
			m.stage.look(w[1])
		m.white(1.0, Color.WHITE)
		Sfx.play("glitch")
	Sfx.play_music(DB.item("regions", region).get("music", "earth"))
	Sfx.play("combo_up")
	m.hud.banner("SHIFT %d: %s" % [shift_n + 1, str(DB.item("regions", region).name)], 2.6, Color("ffd23a"))
	var p := m.player
	p.heal(p.hull_max * 0.12)
	if not p.special.w.is_empty(): p.special.reload()

# ---------- display ----------
func paint(p: Player, W: float, H: float, blink: bool) -> void:
	if m.state == "dead" or m.state == "done": return
	var warn := m.hud.warn_t > 0.0
	# marked targets
	if kind == "raze":
		for e in m.enemies:
			if e.dead or e.off or not e.has_meta("mark"): continue
			var s := _scr(e.position + Vector3.UP)
			var r: float = 34.0 + e.r * 12.0 + 3.0 * sin(m.clock * 8.0)
			for k in 4: draw_arc(s, r, k * TAU / 4 + 0.35, k * TAU / 4 + 1.2, 8, INK, 8.0, true)
			for k in 4: draw_arc(s, r, k * TAU / 4 + 0.35, k * TAU / 4 + 1.2, 8, Color("ffd23a"), 4.0, true)
	if vip and vip.visible and vip_t > 1.0:
		var s := _scr(vip.position + Vector3(0, 0, -4.4))
		bar(Rect2(s.x - 70, s.y - 12, 140, 10), vip_hp / vip_max, Color("7dffb0") if vip_hp > vip_max * 0.35 or blink else Color("ff5a6a"))
	if kind == "duel" and not m.bosses.is_empty() and m.bosses[0] is Rival:
		var b: Rival = m.bosses[0]
		var w := minf(980.0, W - 720.0)
		if b.sh_max > 0.0: bar(Rect2((W - w) / 2, 94, w, 10), b.sh / b.sh_max, CY)
	# goal panel, left
	var y := 456.0                  # below the streak levels of the normal HUD
	var g := _goal()
	if not g.is_empty():
		var col: Color = g[2]
		panel(Rect2(EDGE + 24, y, 300, 92), col)
		txt(Vector2(EDGE + 48, y + 32), g[0], 24, col)
		var k := 1.0 + 0.18 * pulse
		draw_set_transform(Vector2(EDGE + 48, y + 76), 0.0, Vector2(k, k))
		txt(Vector2.ZERO, g[1], 40, Color.WHITE)
		draw_set_transform(Vector2.ZERO)
		if g[3] >= 0.0: bar(Rect2(EDGE + 176, y + 54, 124, 14), g[3], col)
		y += 104.0
	for r in riders:
		var c := Color(r.color)
		var note := ""
		var u := -1.0
		if r.fx.has("fuel"):
			u = fuel / tank
			note = "EMPTY!" if fuel <= 0.0 else ""
			if u < 0.25 and blink: c = Color("ff4a4a")
		elif r.fx.has("deposit"): note = "+%d%%" % int(round(100.0 * maxf(0.0, float(r.pay) - hits * float(r.fx.deposit))))
		elif r.fx.has("ammo"): note = "+%d%%" % int(round(100.0 * (float(r.pay) - ammo_cost)))
		draw_rect(Rect2(EDGE + 24, y, 6, 28), c)
		txt(Vector2(EDGE + 40, y + 24), str(r.name).to_upper(), 22, c, F, HORIZONTAL_ALIGNMENT_LEFT, -1, 8)
		var w := F.get_string_size(str(r.name).to_upper(), 0, -1, 22).x
		if note != "": txt(Vector2(EDGE + 54 + w, y + 24), note, 22, Color.WHITE, F, HORIZONTAL_ALIGNMENT_LEFT, -1, 8)
		if u >= 0.0: bar(Rect2(EDGE + 44, y + 34, 200, 12), u, c)
		y += 54.0 if u >= 0.0 else 36.0
	# clock, top centre
	var clk := ""
	var hot := false
	if kind == "raze" and m.state == "play":
		var left := maxf(0.0, limit - m.t)
		clk = "%d:%02d" % [int(ceil(left)) / 60, int(ceil(left)) % 60]
		hot = left < 15.0
	elif kind == "overtime": clk = "%d:%02d" % [int(m.clock) / 60, int(m.clock) % 60]
	if clk != "" and not warn:
		var cy := 74.0 if m.bosses.is_empty() else 176.0
		txt(Vector2(0, cy), clk, 68, Color("ff4a4a") if hot and blink else Color("ffd23a"), F, HORIZONTAL_ALIGNMENT_CENTER, W, 16)
		if kind == "overtime": txt(Vector2(0, cy + 32), "SHIFT %d" % (shift_n + 1), 26, Color.WHITE, F, HORIZONTAL_ALIGNMENT_CENTER, W)
	# opening card with the fine print
	var t0 := goal_t - 1.7
	var dur := 3.0 + 1.6 * riders.size()
	if t0 > 0.0 and t0 < dur and m.state in ["play", "intro"]:
		var a := clampf(minf(t0 * 5.0, (dur - t0) * 4.0), 0.0, 1.0)
		var rows := [["YOUR JOB", str(m.def.get("goal", "")), Color("28e6ff"), ""]]
		for r in riders: rows.append([str(r.name).to_upper(), str(r.desc), Color(r.color), "+%d%%" % int(round(float(r.pay) * 100))])
		var cw := minf(1040.0, W - 700.0)
		var cy := H * 0.42
		for i in rows.size():
			var q: Array = rows[i]
			var u := ease(clampf((t0 - 0.16 * i) * 4.0, 0.0, 1.0), 0.25)
			var lines := T.get_multiline_string_size(q[1], HORIZONTAL_ALIGNMENT_LEFT, cw - 80, 28).y
			var h := 62.0 + lines
			var x := (W - cw) / 2 + (1.0 - u) * (W if i % 2 else -W)
			draw_set_transform(Vector2(x, cy), 0.0, Vector2.ONE)
			var keep := modulate
			panel(Rect2(0, 0, cw, h), Color(q[2], a))
			txt(Vector2(36, 40), q[0], 34, Color(q[2], a), F, HORIZONTAL_ALIGNMENT_LEFT, -1, int(10 * a))
			if q[3] != "": txt(Vector2(cw - 260, 40), "FEE " + q[3], 34, Color(Color("ffd23a"), a), F, HORIZONTAL_ALIGNMENT_RIGHT, 224, int(10 * a))
			draw_multiline_string(T, Vector2(36, 74), q[1], HORIZONTAL_ALIGNMENT_LEFT, cw - 80, 28, -1, Color(1, 1, 1, a))
			modulate = keep
			cy += h + 14.0
		draw_set_transform(Vector2.ZERO)

## [title, big text, colour, bar 0..1 or -1]
func _goal() -> Array:
	var green := Color("7dffb0")
	var gold := Color("ffb35a")
	match kind:
		"escort": return ["CONVOY SHIP", "%d%%" % int(ceil(100.0 * maxf(0.0, vip_hp) / vip_max)), green if vip_hp > vip_max * 0.35 else Color("ff5a6a"), vip_hp / vip_max] if vip else []
		"salvage": return ["CRATES", "%d / %d" % [got, quota], green if got >= quota else gold, float(got) / maxf(1.0, quota)]
		"raze": return ["DEMOLISHED", "%d / %d" % [got, quota], green if got >= quota else gold, float(got) / maxf(1.0, quota)]
		"chase": return ["WAGONS", "%d / %d" % [got, seen], Color("ffd23a"), float(got) / maxf(1.0, seen)] if seen > 0 else []
	return []
