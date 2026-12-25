class_name Player
extends Node3D
## The ship: movement, energy, shield, all weapon kinds, combo-fed fury. Weapon field semantics: data/weapons/README.md
var m: Mission
var ship := {}
var loadout := {}
var pos := Vector2(0, 14)
var vel := Vector2.ZERO
var r := 0.5
var hull := 100.0
var hull_max := 100.0
var shield := 0.0
var sh := {}                 ## shield stats
var sh_wait := 0.0
var energy := 40.0
var store := 40.0
var power := 14.0
var starved := 0.0           ## seconds since a gun could not fire at full speed
var perk := ""
var guns := []               ## [{w, sl, cd, ang}]
var special := {}
var ammo := 0
var sp_cd := 0.0
var sp_on := 0.0             ## time left of a lasting special
var fury := 0.0              ## 0..100
var fury_t := 0.0
var fury_max := 6.0
var dead := false
var wind := true
var iframe := 0.0
var safe := 0.0              ## second wind: immune to everything, lasers too
var control := false
var body: Node3D
var pods := {}
var bank := 0.0
var flash := 0.0
var input := {"move": Vector2.ZERO, "fire": false, "special": false, "fury": false}
var holes := []              ## gravity bombs: {pos, vel, t, w}
var trail: MeshInstance3D
var trail_pts := []
var low_t := 0.0
var bubble: MeshInstance3D
var trail_col := Color("28e6ff")

func setup(mission: Mission, ship_id: String, lo: Dictionary) -> void:
	m = mission
	ship = DB.item("ships", ship_id)
	loadout = lo
	perk = ship.get("perk", "")
	hull_max = float(ship.hull)
	hull = hull_max
	body = Kit.model(ship.model)
	add_child(body)
	fury_max = 9.0 if perk == "fury_plus" else 6.0
	if lo.get("generator") != null:
		var g := Arms.of(lo.generator)
		power = float(g.power) * float(ship.get("energy", 1.0))
		store = float(g.store)
	energy = store
	if lo.get("shield") != null and Game.has_slot("shield", ship_id):
		sh = Arms.of(lo.shield)
		shield = float(sh.cap)
	for sl in ["front", "rear", "left", "right"]:
		if lo.get(sl) == null or not Game.has_slot(sl, ship_id): continue
		var w := Arms.of(lo[sl])
		guns.append({"w": w, "sl": sl, "cd": 0.2, "ang": 0.0, "x": -2.3 if sl == "left" else (2.3 if sl == "right" else 0.0), "tick": {}, "mag": int(w.get("mag", 0)), "rl": 0.0, "idle": 0.0})
		if sl in ["left", "right"]:
			var pod := Kit.model(w.get("model", "pods/side_drone"))
			add_child(pod)
			pod.position = Vector3(-2.3 if sl == "left" else 2.3, 0, 0.7)
			pods[sl] = pod
	if lo.get("special") != null:
		special = Arms.of(lo.special)
		ammo = int(special.get("ammo", 1))
	trail = MeshInstance3D.new()
	trail.mesh = ImmediateMesh.new()
	trail.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var tm := StandardMaterial3D.new()
	tm.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	tm.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	tm.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
	tm.vertex_color_use_as_albedo = true
	tm.disable_fog = true
	tm.cull_mode = BaseMaterial3D.CULL_DISABLED
	trail.material_override = tm
	m.add_child(trail)
	bubble = MeshInstance3D.new()
	var bm := SphereMesh.new()
	bm.radius = 1.9
	bm.height = 2.2
	bm.radial_segments = 16
	bm.rings = 8
	bubble.mesh = bm
	var sm := ShaderMaterial.new()
	sm.shader = load("res://play/shield.gdshader")
	sm.render_priority = 4
	bubble.material_override = sm
	bubble.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	bubble.visible = false
	add_child(bubble)
	position = Vector3(pos.x, 0, pos.y)
	Encounters.boost(self)

# ---------- update ----------
func step(dt: float) -> void:
	if dead: return
	var sp := float(ship.speed) * (1.0 + m.streak.v("speed"))
	if control:
		var want: Vector2 = input.move.limit_length(1.0) * sp
		vel = vel.lerp(want, 1.0 - exp(-14.0 * dt))
		pos += vel * dt
		pos = pos.clamp(Vector2(-14.6, -11.5), Vector2(14.6, 7.8))
	position = Vector3(pos.x, 0, pos.y)
	bank = lerpf(bank, clampf(-vel.x / sp, -1, 1) * 0.55, 1.0 - exp(-10.0 * dt))
	body.rotation.z = bank
	body.rotation.x = lerpf(body.rotation.x, vel.y / sp * 0.15, 1.0 - exp(-8.0 * dt))
	Kit.animate(body, dt)
	for sl in pods:
		var q: Node3D = pods[sl]
		q.position.y = sin(m.t * 3.0 + (0.0 if sl == "left" else 1.5)) * 0.15 - bank * (1.0 if sl == "left" else -1.0) * 0.9
		q.rotation.z = bank
		Kit.animate(q, dt)
	iframe -= dt
	safe -= dt
	if fury_t > 0.0:
		fury_t -= dt
		m.fx.p(Fx.SPARK, m.v3(pos + Vector2(randf_range(-1.3, 1.3), 1.0)), Vector3(randf_range(-2, 2), 0, 14), 0.1, 0.04, 0.3, Color("ffd23a"))
		if fury_t <= 0.0: Sfx.play("fury_off")
	_regen(dt)
	if control:
		if input.fury: use_fury()
		if input.special: use_special()
	sp_cd -= dt
	for g in guns: _gun(g, dt)
	if sp_on > 0.0:
		sp_on -= dt
		if special.kind == "beam": _beam(special, 0.0, dt, _tick("sp", special, dt))
		elif special.kind == "orbit": _orbit(special, "sp", dt)
	_holes(dt)
	if flash > 0.0:
		flash -= dt
		if flash <= 0.0: bubble.visible = false
		else: bubble.material_override.set_shader_parameter("power", flash * 4.0)
	if hull < hull_max * 0.3:
		low_t -= dt
		if low_t <= 0.0:
			low_t = 1.1
			Sfx.play("low_hull", -6.0)
		if randf() < dt * 14.0: m.fx.p(Fx.SMOKE, m.v3(pos), Vector3(randf_range(-1, 1), 1, 6), 0.2, 0.8, 0.8, Color(0.1, 0.08, 0.12, 0.7))
	_trail(dt)

func _regen(dt: float) -> void:
	sh_wait -= dt
	if not sh.is_empty() and sh_wait <= 0.0 and shield < float(sh.cap) and energy > 1.0:
		var add := minf(float(sh.regen) * dt, float(sh.cap) - shield)
		shield += add
		energy -= add * 0.5
	if ship.has("mend") and sh_wait <= 0.0 and hull < hull_max * 0.8: hull += float(ship.mend) * dt       # ships without a shield patch their hull, up to 80%
	energy = minf(store, energy + power * dt * (3.0 if fury_t > 0.0 else 1.0) * (1.0 + m.streak.v("energy")))
	starved += dt

func _rate(g: Dictionary) -> float:
	var k := float(ship.get("fire", 1.0)) * (1.8 if fury_t > 0.0 else 1.0) * (1.0 + m.streak.v("rate"))
	if perk == "drone_boost" and g.sl in ["left", "right"]: k *= 1.4
	return k

func dmg_mul() -> float: return (1.35 if fury_t > 0.0 else 1.0) * (1.0 + m.streak.v("dmg"))

func _gun(g: Dictionary, dt: float) -> void:
	var w: Dictionary = g.w
	var k := _rate(g)
	if w.kind == "orbit":
		var need := float(w.energy) * float(w.rate) * dt
		var fed := fury_t > 0.0 or energy > need
		if fury_t <= 0.0 and fed: energy -= need
		_orbit(w, g.sl, dt * k if fed else 0.0)
		return
	g.cd -= dt * k
	var firing: bool = control and input.fire
	if w.kind == "beam":
		if firing:   # without power the beam stays lit but flickers and does damage only for the ticks it can pay for
			var n := _tick(g.sl, w, dt * k)
			if fury_t <= 0.0:
				var can := mini(n, int(energy / float(w.energy)))
				energy -= can * float(w.energy)
				if can < n: starved = 0.0
				n = can
			if starved > 0.1 or n > 0: _beam(w, g.x, dt, n)
		return
	if w.has("mag"):
		if g.rl > 0.0:
			g.rl -= dt * (3.0 if fury_t > 0.0 else 1.0)
			if g.rl > 0.0: return
			g.mag = int(w.mag)
			g.cd = 0.0
			if g.sl == "front": Sfx.play("hit_metal", -10.0, 0.6)
		g.idle = 0.0 if firing else g.idle + dt
		if g.mag <= 0 or (g.idle > 0.7 and g.mag < int(w.mag)):      # empty, or a pause in the shooting: reload
			g.rl = float(w.reload)
			g.idle = 0.0
			return
	if not firing or g.cd > 0.0: return
	var e := float(w.energy)
	if fury_t <= 0.0:
		if energy < e:
			starved = 0.0
			g.cd = 0.06
			return
		energy -= e
	g.cd = 1.0 / float(w.rate) if g.cd < -0.1 else g.cd + 1.0 / float(w.rate)
	if w.has("mag"):
		g.mag -= 1
		if g.sl == "front" or randf() < 0.35: m.fx.chunk(Vector3(pos.x + g.x, 0.5, pos.y), Vector3(randf_range(3, 6) * (1.0 if randf() < 0.5 else -1.0), 5.0, randf_range(1, 4)), 0.13, 0.6, Color("e0a83a"), 14.0)
	_volley(w, g.x)
	if g.sl == "front": m.fx.p(Fx.FLASH, Vector3(pos.x, 0.3, pos.y - 1.5), Vector3(0, 0, -4), 0.3, 0.9, 0.07, Color(w.color))

var _ticks := {}
## Whole damage ticks due in this step for a continuous weapon.
func _tick(key: String, w: Dictionary, dt: float) -> int:
	_ticks[key] = float(_ticks.get(key, 0.0)) + dt * float(w.rate)
	var n := int(_ticks[key])
	_ticks[key] -= n
	return n

func _volley(w: Dictionary, x: float) -> void:
	var o := pos + Vector2(x, 0.4 if x != 0.0 else -0.9)
	var col := Color(w.color)
	if w.kind == "lightning":
		for s in w.shots: _zap(o, float(s[1]), w, float(w.dmg) * float(s[2]) * dmg_mul(), col)
	else:
		for s in w.shots: _shot(w, o + Vector2(s[0], 0.0), float(s[1]), float(s[2]), col)
	Sfx.play(w.get("sfx", "shot_pulse"), -11.0 if x != 0.0 else -8.0)

func _shot(w: Dictionary, p: Vector2, deg: float, mult: float, col: Color) -> void:
	var b := Bullets.B.new()
	b.w = w
	b.cls = Arms.cls(w)
	b.pos = p
	b.ang = deg_to_rad(deg - 90.0)
	b.spd = float(w.get("speed", 28.0))
	b.vel = Vector2.from_angle(b.ang) * b.spd
	b.dmg = float(w.dmg) * mult * dmg_mul()
	b.col = col
	b.life = float(w.get("life", 3.0))
	b.pierce = int(w.get("pierce", 0))
	b.splash = float(w.get("splash", 0.0))
	b.knock = float(w.get("knock", 0.0))
	b.bounces = int(w.get("bounce", 0))
	b.sd = randf()
	var sz := float(w.get("size", 0.3))
	b.r = sz * 0.8 + 0.08
	b.wid = sz * 1.9
	b.len = maxf(b.wid * 3.2, 1.5)
	match w.kind:
		"homing":
			b.turn = 5.5
			b.shape = 2
			b.len = maxf(1.3, sz * 3.6)
			b.wid = b.len * 0.5
		"wave":
			b.shape = 3
			b.wid = sz * 2.0
			b.len = sz * 0.9
			b.grow = sz * 3.0
		"mine":
			b.shape = 4
			b.wid = sz * 2.2
			b.len = b.wid
		_:
			if w.get("return", false):
				b.shape = 5
				b.wid = sz * 2.4
				b.len = b.wid
			elif w.id == "flame":
				b.shape = 6
				b.vel += vel * 0.4
				b.wid = sz * 1.4
			elif float(w.dmg) > 50.0 and b.spd > 50.0:
				b.len = 7.0
				b.wid = sz * 1.7
			elif sz >= 0.6:
				b.len = sz * 2.6
				b.wid = sz * 2.0
	var sk: Array = Skins.MINE.get(w.get("skin", ""), [])
	if not sk.is_empty():
		b.skin = Skins.ID[w.skin]
		b.wid = sz * 2.0 * float(sk[1])
		b.len = b.wid * float(sk[0])
		b.trail = sk[2]
		b.hit = sk[3]
	if w.has("tug") or w.has("curl"): m.gravity()
	m.bullets.mine.append(b)

func _zap(from: Vector2, deg: float, w: Dictionary, dmg: float, col: Color) -> void:
	var dir := deg_to_rad(deg - 90.0)
	var best: Enemy = null
	var bd := 14.5
	for e in m.enemies:
		if e.dead or e.off: continue
		var d: Vector2 = e.pos - from
		var l: float = d.length() - e.r
		if l < bd and absf(angle_difference(d.angle(), dir)) < deg_to_rad(35.0):
			bd = l
			best = e
	if best == null:
		m.arc(from, from + Vector2.from_angle(dir + randf_range(-0.3, 0.3)) * 4.0, col)
		return
	var seen := {}
	var p := from
	for k in int(w.get("pierce", 0)) + 1:
		m.arc(p, best.pos, col)
		seen[best] = true
		p = best.pos
		m.fx.sparks(m.v3(p, 0.8), 2, 8.0, col)
		best.hurt(dmg, p, 0.0, "energy")
		dmg *= 0.8
		best = null
		bd = 6.0
		for e in m.enemies:
			if e.dead or e.off or seen.has(e): continue
			var l: float = e.pos.distance_to(p) - e.r
			if l < bd:
				bd = l
				best = e
		if best == null: break

func _beam(w: Dictionary, x: float, _dt: float, n: int) -> void:
	var col := Color(w.color)
	var o := pos + Vector2(x, 0.2 if x != 0.0 else -1.2)
	for s in w.get("shots", [[0, 0, 1]]):
		var p := o + Vector2(s[0], 0)
		var d := Vector2.from_angle(deg_to_rad(float(s[1]) - 90.0))
		var hw := float(w.size)
		if m.grav and m.grav.bends():
			m.grav.beam(w, p, d, float(s[2]), n, col)
			continue
		m.bullets.beams.append([p, p + d * 26.0, hw * 1.7, col])
		if n <= 0: continue
		for e in m.enemies:
			if e.dead or e.off: continue
			for c in [[0.0, 0.0, e.r]] + e.extra:      # big enemies have several hit circles
				var cr := float(c[2])
				var q: Vector2 = e.pos + Vector2(c[0], c[1]) - p
				if q.dot(d) > -cr and absf(q.cross(d)) < hw + cr * 0.9:
					e.hurt(float(w.dmg) * float(s[2]) * n * dmg_mul(), p + d * q.dot(d), 0.0, "energy")
					m.fx.sparks(m.v3(p + d * maxf(0.0, q.dot(d) - cr * 0.5), 0.6), 1, 9.0, col)
					break
	if n > 0: Sfx.play(w.get("sfx", "shot_laser"), -13.0)

func _orbit(w: Dictionary, key: String, dt: float) -> void:
	var col := Color(w.color)
	var sz := float(w.size)
	var base := m.clock * float(w.speed)
	var c := pos
	for s in w.shots:
		var q := c + Vector2.from_angle(deg_to_rad(base + float(s[1]))) * float(s[0])
		m.blades.append([q, sz * 2.3, col, m.t])
		if w.get("block", false):
			m.bullets.foe = m.bullets.foe.filter(func(b):
				if b.pos.distance_squared_to(q) > (sz + b.r) * (sz + b.r): return true
				m.fx.sparks(m.v3(b.pos), 2, 6.0, col)
				return false)
	var n := _tick(key + "o", w, dt)
	if n <= 0: return
	for e in m.enemies:
		if e.dead or e.off: continue
		for s in w.shots:
			var q := c + Vector2.from_angle(deg_to_rad(base + float(s[1]))) * float(s[0])
			if e.touches(q, sz * 1.2):
				e.hurt(float(w.dmg) * float(s[2]) * n * dmg_mul(), q, 0.0, "kinetic")
				m.fx.sparks(m.v3(q, 0.5), 2, 9.0, col)

# ---------- special and fury ----------
func use_special() -> void:
	if special.is_empty() or ammo <= 0 or sp_cd > 0.0 or sp_on > 0.0: return
	ammo -= 1
	sp_cd = float(special.get("cooldown", 3.0))
	Sfx.play(special.get("sfx", "special_bomb"), 2.0)
	if not m.preview: Pad.rumble(0.4, 0.8, 0.3)
	match special.kind:
		"beam", "orbit":
			sp_on = float(special.get("life", 2.0))
			sp_cd += sp_on
		"bomb":
			if special.has("stop"):
				m.gravity().stop(float(special.stop))
				return
			if special.has("gravity"):
				holes.append({"pos": pos + Vector2(0, -1), "t": 0.0, "w": special, "acc": 0.0})
				return
			var c := Color(special.color)
			m.bullets.clear_foe(true)
			m.white(0.55, c)
			m.shake(1.0)
			m.slow(0.35, 0.25)
			for k in 5: m.fx.p(Fx.RING, m.v3(pos), Vector3.ZERO, 0.5, 14.0 + k * 7.0, 0.8, c if k % 2 else Color.WHITE, k * 0.07)
			for k in 26: m.fx.p(Fx.FIRE, m.v3(pos + Vector2.from_angle(k * TAU / 26) * 2.0), m.v3(Vector2.from_angle(k * TAU / 26) * 26.0), 0.8, 2.6, 0.75, c, randf() * 0.1, 1.2)
			for e in m.enemies.duplicate():
				if e.dead or e.off: continue
				if special.has("stun"): e.stun = float(special.stun) * (0.4 if e is Boss or e.boss else 1.0)
				e.hurt(float(special.dmg) * dmg_mul(), e.pos)
				if randf() < 0.6: m.fx.explode(m.v3(e.pos, 0.5), 1.4, c)
		_: _volley(special, 0.0)

func use_fury() -> void:
	if fury < 100.0 or fury_t > 0.0: return
	fury = 0.0
	fury_t = fury_max * (1.0 + m.streak.v("fury_time"))
	m.stats_fury += 1
	m.bullets.clear_foe(true)
	m.white(0.4, Color("ffd23a"))
	m.shake(0.5)
	m.slow(0.3, 0.35)
	m.comic("OVERTIME!", pos + Vector2(0, -3), 1.7, Color("ffd23a"))
	Sfx.play("fury_on", 2.0)
	for k in 3: m.fx.p(Fx.RING, m.v3(pos), Vector3.ZERO, 0.5, 12.0 + k * 8.0, 0.7, Color("ffd23a"), k * 0.08)

func add_fury(n: float) -> void:
	if fury_t > 0.0: return
	var was := fury
	fury = minf(100.0, fury + n * (1.0 + m.streak.v("fury")))
	if fury >= 100.0 and was < 100.0: Sfx.play("fury_ready")

func _holes(dt: float) -> void:
	for h in holes:
		var w: Dictionary = h.w
		h.t += dt
		var rad := float(w.splash)
		if h.t < 1.0: h.pos.y -= float(w.speed) * dt
		var col := Color(w.color)
		m.fx.p(Fx.SPARK, m.v3(h.pos + Vector2.from_angle(randf() * TAU) * rad), Vector3.ZERO, 0.1, 0.05, 0.3, col)
		if randf() < dt * 20.0: m.fx.p(Fx.RING, m.v3(h.pos), Vector3.ZERO, rad, 0.2, 0.4, col)
		m.blades.append([h.pos, float(w.size) * 3.0, col, m.t])
		m.bullets.foe = m.bullets.foe.filter(func(b): return b.pos.distance_to(h.pos) > rad * 0.5)
		h.acc += dt * float(w.rate)
		var n := int(h.acc)
		h.acc -= n
		for e in m.enemies:
			if e.dead or e.off or e.pos.distance_to(h.pos) > rad + e.r: continue
			if not (e is Boss) and e.boss == null and not e.ground:
				var k: float = {"s": 1.0, "m": 0.5}.get(e.def.get("size", "s"), 0.0)
				var pull: Vector2 = (h.pos - e.pos).limit_length(1.0) * float(w.gravity) * k * dt
				e.pos += pull
				e.home += pull
			if n > 0: e.hurt(float(w.dmg) * n * dmg_mul(), e.pos)
		if h.t > 1.0 + float(w.life):
			h.done = true
			m.blast(h.pos, rad, float(w.dmg) * 6.0, null, col)
			m.fx.explode(m.v3(h.pos), 6.0, col)
			m.shake(0.9)
			Sfx.play("boom_big")
	holes = holes.filter(func(h): return not h.has("done"))

# ---------- damage ----------
func hurt(d: float, from: Vector2, steady := false) -> void:
	if dead or not control or m.god or safe > 0.0 or m.state == "outro" or (iframe > 0.0 and not steady): return
	m.hits += 0 if steady else 1
	if m.duty and not steady: m.duty.hit()
	if fury_t > 0.0: d *= 0.5
	d *= 1.0 - m.streak.v("armor")
	if not steady and d > shield and m.streak.block():
		iframe = 0.5
		return
	sh_wait = float(sh.get("delay", 2.0))
	if shield > 0.0:
		var a := minf(shield, d)
		shield -= a
		d -= a
		flash = 0.25
		bubble.visible = true
		if not steady: Sfx.play("hit_shield", -4.0)
		if shield <= 0.0:
			Sfx.play("shield_down")
			m.shake(0.35)
			m.fx.p(Fx.RING, m.v3(pos), Vector3.ZERO, 1.0, 4.0, 0.35, Color("28e6ff"))
	if d <= 0.0: return
	hull -= d
	m.hurt_flash(clampf(d / 20.0, 0.25, 1.0))
	m.shake(clampf(d * 0.03, 0.05, 0.6))
	m.break_combo()
	m.fx.sparks(m.v3(from), 8, 12.0, Color("ffb040"))
	Pad.rumble(0.3, 0.6, 0.15)
	if not steady:
		Sfx.play("hit_hull", -2.0)
		iframe = 0.12
	if hull <= 0.0:
		if perk == "second_wind" and wind:
			wind = false
			hull = hull_max * 0.25
			safe = 2.0
			m.bullets.clear_foe(true)
			m.comic("NOT YET!", pos + Vector2(0, -3), 1.6, Color("7dffb0"))
			m.slow(0.2, 0.5)
			return
		die()

func die() -> void:
	dead = true
	control = false
	visible = false
	trail.visible = false
	for k in 5: m.fx.explode(m.v3(pos) + Fx.rnd3() * 1.5, randf_range(2, 4), Color("28e6ff") if k == 0 else Color(1, 0.5, 0.1))
	m.fx.debris(m.v3(pos), 4.0, Color("5a7890"))
	Sfx.play("player_die", 2.0)
	m.shake(1.4)
	m.player_dead()

func heal(n: float) -> void: hull = minf(hull_max, hull + n)

# ---------- light trail ----------
func _trail(dt: float) -> void:
	for q in trail_pts: q.y += 26.0 * dt
	trail_pts.push_front(pos + Vector2(0, 1.2))
	while trail_pts.size() > 2 and (trail_pts[-1].y > pos.y + 9.0 or trail_pts.size() > 40): trail_pts.pop_back()
	var im: ImmediateMesh = trail.mesh
	im.clear_surfaces()
	if trail_pts.size() < 3: return
	var c := Color("ffd23a") if fury_t > 0.0 else trail_col
	for side in [-0.55, 0.55]:
		im.surface_begin(Mesh.PRIMITIVE_TRIANGLE_STRIP)
		for i in trail_pts.size():
			var u := float(i) / (trail_pts.size() - 1)
			var w := 0.13 * (1.0 - u) + 0.02
			im.surface_set_color(Color(c.r * 1.5, c.g * 1.5, c.b * 1.5, (1.0 - u) * 0.75))
			var q: Vector2 = trail_pts[i]
			im.surface_add_vertex(Vector3(q.x + side - w, -0.1, q.y))
			im.surface_set_color(Color(c.r * 1.5, c.g * 1.5, c.b * 1.5, (1.0 - u) * 0.75))
			im.surface_add_vertex(Vector3(q.x + side + w, -0.1, q.y))
		im.surface_end()
