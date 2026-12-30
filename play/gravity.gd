class_name Gravity
extends Node3D
## Everything that pulls: wells (black and white holes), a sloping world, frozen time, coin rapture and your own past.
## Exists only when needed: Mission.gravity() creates it (rift missions, a "well" or "rift" event, or a weapon with tug / curl / stop).
## Events:
##  "well": {x, y(-17), r(7: reach), h(1.3: event horizon), pull(5: units/s next to the horizon; negative = white hole, pushes), life(s, default: until it leaves), drift([0, 2.2]), sway([amp, rad/s]), slow(0..1: speed of time at the centre)}
##  "rift": {slope: [x, y] pull of the whole world | stop: s | ghost: "friend"|"foe"|"" , lag: s | rapture: s, rate: coins/s | clear: true (closes all wells)}
## Boss phases may have "wells": [well, ...]; "on": true ties one to the boss (no horizon).
## Weapon fields: tug {r, pull} drags enemies to the projectile; curl: shots bend back to a focus 2 / curl seconds away; stop: s of frozen time.
const SHIP_MAX := 5.5          ## total pull on the player; the slowest ship flies 14
const BEND := 0.026            ## curvature per unit of pull: the same path for every speed
const GOLD := Color("ffe08a")
const TINT := Color("a878ff")
var m: Mission
var wells := []
var slope := Vector2.ZERO
var slope_to := Vector2.ZERO
var halt := 0.0                ## seconds of frozen time left
var pocketed := 0
var rapture := 0.0
var rate := 8.0
var acc := 0.0
var ghost: Node3D
var ghost_on := false
var lag := 3.0
var gcd := 0.0
var past := []                 ## [clock, pos, firing]
var roll := 0.0
var phases := {}               ## boss -> phase seen
var timed := false             ## enemies run on changed time
var veil: ColorRect
static var _shader: Shader
static var _ghost_mat: ShaderMaterial

# ---------- events ----------
func event(d: Dictionary) -> void:
	if d.has("slope"):
		slope_to = Vector2(d.slope[0], d.slope[1])
		if slope_to != Vector2.ZERO:
			Sfx.play("boss_phase", -4.0, 0.7)
			m.shake(0.4)
	if d.has("stop"): stop(float(d.stop))
	if d.has("ghost"):
		lag = float(d.get("lag", lag))
		ghost_on = d.ghost == "friend"
		if ghost_on: _make_ghost()
		elif ghost: ghost.visible = false
	if d.has("rapture"):
		rapture = float(d.rapture)
		rate = float(d.get("rate", 8.0))
		m.white(0.5, GOLD)
		Sfx.play("fury_ready", 0.0, 0.7)
	if d.has("clear"): for w in wells: w.life = minf(w.life, w.t + 0.7)

func add_well(d: Dictionary, boss: Boss = null) -> void:
	var dr: Array = d.get("drift", [0, 2.2])
	var w := {"pos": Vector2(float(d.get("x", 0)), float(d.get("y", -17))), "r": float(d.get("r", 7.0)), "h": float(d.get("h", 1.3)), "pull": float(d.get("pull", 5.0)), "life": float(d.get("life", 99.0)),
		"drift": Vector2(dr[0], dr[1]), "slow": float(d.get("slow", 1.0)), "t": 0.0, "k": 0.0, "eaten": 0, "sway": d.get("sway", []), "boss": boss, "off": Vector2(float(d.get("x", 0)), float(d.get("y", 0)))}
	if boss or w.pull < 0.0: w.h = 0.0
	w.x0 = w.pos.x
	var pm := PlaneMesh.new()
	pm.size = Vector2.ONE * 2.0
	if _shader == null:
		_shader = Shader.new()
		_shader.code = WELL
	var mat := ShaderMaterial.new()
	mat.shader = _shader
	mat.set_shader_parameter("r", w.r)
	mat.set_shader_parameter("h", float(d.get("h", 1.3)) if not boss else 0.0)
	mat.set_shader_parameter("dir", signf(w.pull))
	mat.set_shader_parameter("slow", 1.0 - w.slow)
	pm.material = mat
	var n := MeshInstance3D.new()
	n.mesh = pm
	n.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(n)
	w.node = n
	w.mat = mat
	wells.append(w)
	_place(w)
	if w.pos.y > -14.0:
		m.fx.p(Fx.RING, m.v3(w.pos), Vector3.ZERO, w.r, 0.3, 0.7, TINT)
		Sfx.play("special_emp", -6.0, 0.6)

func stop(secs: float) -> void:
	halt = maxf(halt, secs)
	pocketed = 0
	m.bullets.lasers.clear()
	m.white(0.5, Color("bfe6ff"))
	Sfx.play("special_emp", 0.0, 0.5)
	for k in 3: m.fx.p(Fx.RING, m.v3(m.player.pos), Vector3.ZERO, 0.5, 12.0 + k * 9.0, 0.7, Color("bfe6ff"), k * 0.08)
	if veil == null and m.hud and m.hud.get_parent():
		veil = ColorRect.new()
		veil.color = Color(0.45, 0.62, 0.8, 0.0)
		veil.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
		veil.mouse_filter = Control.MOUSE_FILTER_IGNORE
		m.hud.get_parent().add_child(veil)
		m.hud.get_parent().move_child(veil, 0)

# ---------- the field ----------
## Pull of all wells at a point, in units per second for something loose.
func field(p: Vector2) -> Vector2:
	var f := Vector2.ZERO
	for w in wells:
		var d: Vector2 = w.pos - p
		var l2 := d.length_squared()
		if l2 > w.r * w.r or l2 < 0.0001: continue
		var u := 1.0 - sqrt(l2) / float(w.r)
		f += d / sqrt(l2) * float(w.pull) * float(w.k) * minf(1.0, 0.15 + u * 1.3)
	return f

func ship_pull(p: Vector2) -> Vector2: return (field(p) + slope * 0.8).limit_length(SHIP_MAX)

## Speed of time at a point.
func pace(p: Vector2) -> float:
	var k := 1.0
	for w in wells:
		if w.slow >= 1.0: continue
		var u := clampf(1.0 - p.distance_to(w.pos) / float(w.r), 0.0, 1.0) * float(w.k)
		k = minf(k, lerpf(1.0, w.slow, minf(1.0, u * 1.8)))
	return k

# ---------- every step ----------
func step(dt: float) -> void:
	if m.state in ["outro", "dead"]:
		slope_to = Vector2.ZERO
		halt = 0.0
		rapture = 0.0
		for w in wells: w.life = minf(w.life, w.t + 0.7)
	slope = slope.move_toward(slope_to, dt * 2.5)
	roll = lerpf(roll, clampf(slope.x * 0.022, -0.09, 0.09), minf(1.0, dt * 1.5))
	if slope.length() > 0.4:
		for i in 2: if randf() < dt * 24.0: m.fx.p(Fx.SPARK, Vector3(randf_range(-16, 16), randf_range(-5, -1), randf_range(-14, 10)), Vector3(slope.x, 0, slope.y) * 7.0, 0.05, 0.02, 0.9, Color("8fa6d8"), 0.0, 0.1)
	halt -= dt
	_wells(dt)
	_bosses()
	_ship(dt)
	_foes(dt)
	var bent := not wells.is_empty() or slope != Vector2.ZERO or halt > 0.0
	if bent: _shots(m.bullets.foe, dt, false)
	_own(dt, bent)
	_coins(dt)
	_ghosts(dt)
	if halt > 0.0: _frozen(dt)
	if veil: veil.color.a = move_toward(veil.color.a, 0.2 if halt > 0.0 else 0.0, dt * 0.9)

func _place(w: Dictionary) -> void:
	w.node.position = Vector3(w.pos.x, -0.9, w.pos.y)
	w.node.scale = Vector3.ONE * float(w.r)
	w.mat.set_shader_parameter("k", w.k)
	w.mat.set_shader_parameter("clock", w.t * (0.08 if halt > 0.0 else 1.0))

func _wells(dt: float) -> void:
	for w in wells:
		w.t += dt
		w.k = clampf(minf(w.t / 0.8, (w.life - w.t) / 0.6), 0.0, 1.0)
		if w.boss:
			w.pos = w.boss.pos + w.off
			if w.boss.dead or w.boss.dying > 0.0: w.life = minf(w.life, w.t + 0.6)
		else:
			w.pos += w.drift * dt * (0.1 if halt > 0.0 else 1.0)
			if w.sway.size() == 2: w.pos.x = w.x0 + sin(w.t * float(w.sway[1])) * float(w.sway[0])
		_place(w)
		if w.pull > 0.0 and randf() < dt * 26.0:       # matter on its way in
			var a := randf() * TAU
			var o: Vector2 = Vector2.from_angle(a) * float(w.r) * randf_range(0.5, 0.95)
			m.fx.p(Fx.SPARK, m.v3(w.pos + o, -0.5), m.v3((-o.normalized() * 1.0 + o.normalized().orthogonal() * -0.8) * 7.0), 0.07, 0.03, 0.5, TINT, 0.0, 0.5)
	for w in wells: if w.t >= w.life or w.pos.y > 13.0 + w.r or absf(w.pos.x) > 24.0 + w.r: w.node.queue_free(); w.node = null
	wells = wells.filter(func(w): return w.node != null)

func _bosses() -> void:
	for b in m.bosses:
		if b == null or b.phase < 0 or b.entering or phases.get(b, -1) == b.phase: continue
		phases[b] = b.phase
		for w in wells: w.life = minf(w.life, w.t + 0.7)
		var ph: Dictionary = b.def.phases[b.phase]
		for w in ph.get("wells", []): add_well(w, b if w.get("on", false) else null)
		if ph.has("rift"): event(ph.rift)

func _ship(dt: float) -> void:
	var pl := m.player
	if pl.dead or not pl.control: return
	pl.pos = (pl.pos + ship_pull(pl.pos) * dt).clamp(Vector2(-14.6, -11.5), Vector2(14.6, 7.8))
	for w in wells:
		if w.h > 0.0 and w.k > 0.7 and pl.pos.distance_to(w.pos) < w.h + pl.r * 0.4:
			pl.hurt((pl.hull_max * 0.22 + float(pl.sh.get("cap", 0.0)) * 0.3) * dt, pl.pos, true)      # about four seconds from full to dead
			if randf() < dt * 30.0: m.fx.sparks(m.v3(pl.pos), 2, 9.0, TINT)
			break

func _foes(dt: float) -> void:
	var change: bool = halt > 0.0 or wells.any(func(w): return w.slow < 1.0)
	for e in m.enemies:
		if e.dead: continue
		if change or timed:
			if not e.has_meta("tempo0"): e.set_meta("tempo0", e.tempo)
			var big: bool = e is Boss
			var k: float = (0.3 if big else 0.03) if halt > 0.0 and not e.off else (maxf(0.6, pace(e.pos)) if big else pace(e.pos))
			e.tempo = float(e.get_meta("tempo0")) * k
			if k < 0.5 and e.flash > 0.0: e.flash = maxf(0.0001, e.flash - dt)
		if e.def.has("echo"):
			_echo(e, dt)
			continue
		if e.off or not e.lone() or e.ground: continue
		var s: String = e.def.get("size", "s")
		if s == "l" or (wells.is_empty() and slope == Vector2.ZERO): continue
		var left: float = e.hp / e.hp_max                   # the battered lose their grip
		var grip: float = 0.3 + 1.5 * (1.0 - left) if s == "s" else 2.6 * maxf(0.0, 0.6 - left)
		var f: Vector2 = (field(e.pos) * grip + slope * (0.55 if s == "s" else 0.25)) * dt * e.tempo
		e.pos += f
		e.home += f
		var stretch := 0.0
		for w in wells:
			if w.h <= 0.0 or w.k < 0.7: continue
			var d: float = e.pos.distance_to(w.pos)
			stretch = maxf(stretch, clampf((w.h + 2.4 - d) / 2.4, 0.0, 1.0))
			if d < w.h + 0.25:
				e.hurt((e.hp_max * 2.4 + 4.0) * dt, e.pos)
				if e.dead:
					w.eaten += 1
					_fed(w, e)
					break
		if e.body and not e.dead:
			var want := Vector3(1.0 - 0.6 * stretch, 1.0, 1.0 + 1.3 * stretch)
			if e.body.scale != want: e.body.scale = want
	timed = change

func _fed(w: Dictionary, e: Enemy) -> void:
	m.fx.p(Fx.RING, m.v3(w.pos), Vector3.ZERO, w.r * 0.7, 0.3, 0.45, GOLD)
	if w.eaten % 5 == 0:       # a good meal comes with a tip
		m.comic("SERVICE CHARGE!", w.pos, 1.1, Color("ffd23a"))
		for i in 7: m.pickups.add("coin", w.pos + Vector2.from_angle(i * TAU / 7) * w.r * 0.5, int(5 * m.tally.wage))
	elif randf() < 0.5: m.comic(["SPAGHETTI!", "ABSORBED!", "DOWN THE DRAIN!", "OUT OF OFFICE!", "SLURP!"].pick_random(), e.pos, 0.8, Color("d8c0ff"))

## Turns the way of a bullet; its speed stays the same, so it stays readable.
func _shots(list: Array, dt: float, own: bool) -> void:
	for b in list:
		var k := 0.0 if halt > 0.0 and not own else 1.0
		var f: Vector2 = slope * 0.35
		for w in wells:
			var d: Vector2 = w.pos - b.pos
			var l := d.length()
			if l > w.r or l < 0.001: continue
			if w.h > 0.0 and w.k > 0.7 and l < w.h * 0.85:
				b.life = 0.0
				if own: b.splash = 0.0
				if randf() < 0.3: m.fx.sparks(m.v3(b.pos), 1, 5.0, b.col)
				break
			f += d / l * float(w.pull) * float(w.k) * minf(1.0, 0.15 + (1.0 - l / float(w.r)) * 1.3)
			if w.slow < 1.0: k = minf(k, lerpf(1.0, w.slow, minf(1.0, (1.0 - l / float(w.r)) * 1.8 * float(w.k))))
		if k < 1.0:
			b.pos -= b.vel * dt * (1.0 - k)
			b.life += dt * (1.0 - k)
		if b.shape == 4:
			b.pos += f * dt * k
			continue
		var v: float = b.vel.length()
		if v < 0.1 or f == Vector2.ZERO: continue
		var turn: float = b.vel.cross(f) / v * BEND * (1.0 if own else 0.75) * v * dt * k
		b.vel = b.vel.rotated(turn)
		b.ang += turn
		if own and b.home.x < 5.0:        # slingshot: a shot that went around a hole hits harder
			b.home.x += absf(turn)
			if b.home.x > 0.55:
				b.home.x = 9.0
				b.dmg *= 1.5
				b.col = GOLD
				m.fx.p(Fx.FLASH, m.v3(b.pos, 0.3), Vector3.ZERO, 0.3, 1.1, 0.12, GOLD)

## Weapons with a gravity of their own.
func _own(dt: float, bent: bool) -> void:
	for b in m.bullets.mine:
		if b.w.has("curl"):
			if b.home.y == 0.0: b.home.y = angle_difference(-PI / 2.0, b.ang)
			var turn: float = -b.home.y * float(b.w.curl) * dt
			if b.t * float(b.w.curl) < 2.0:
				b.ang += turn
				b.vel = Vector2.from_angle(b.ang) * b.spd
		if b.w.has("tug"):
			var rad := float(b.w.tug.r)
			if randf() < dt * 14.0:
				var o := Vector2.from_angle(randf() * TAU)
				m.fx.p(Fx.SPARK, m.v3(b.pos + o * rad * 0.8, -0.3), m.v3(b.vel - o * rad * 2.2), 0.06, 0.03, 0.35, b.col, 0.0, 0.5)
			for e in m.enemies:
				if e.dead or e.off or e.ground or not e.lone(): continue
				var d: Vector2 = b.pos - e.pos
				if d.length() > rad + e.r: continue
				var f: Vector2 = d.limit_length(1.0) * float(b.w.tug.pull) * {"s": 1.0, "m": 0.45}.get(e.def.get("size", "s"), 0.0) * dt
				e.pos += f
				e.home += f
	if bent: _shots(m.bullets.mine, dt, true)

func _coins(dt: float) -> void:
	if rapture > 0.0:
		rapture -= dt
		acc += dt * rate
		while acc > 1.0:
			acc -= 1.0
			var c := m.pickups.add("coin", Vector2(randf_range(-13, 13), 11.0), int(4 * m.tally.wage))
			if c.is_empty(): continue
			c.vel = Vector2.ZERO
			c.up = true
	if m.collect_all: return
	for c in m.pickups.list:
		if (rapture > 0.0 or c.has("up")) and c.kind == "coin":      # called to a higher account
			c.up = true
			c.pos.y -= 9.5 * dt
			if c.pos.y < -15.0: c.pos.y = 99.0
		elif slope != Vector2.ZERO: c.pos += slope * dt
		for w in wells:
			var d: Vector2 = c.pos - w.pos
			var l := d.length()
			if l > w.r * 0.95 or l < 0.01 or w.pull <= 0.0 or w.boss: continue
			var spin: float = c.get("spin", 0.0)
			if spin > 14.0: continue
			c.spin = spin + dt
			var n := d / l
			c.pos += (n.orthogonal() * 6.5 + n * (w.h + w.r * 0.3 - l) * 2.2 - c.vel * 0.9 + w.drift) * dt * w.k

func _frozen(dt: float) -> void:
	m.t -= dt * (1.0 if m.bosses.is_empty() and m.state == "play" else 0.0)
	for q in m.pending + m.later: q[0] += dt
	m.terrain.move(-m.terrain.speed * dt * 0.96)
	var keep: Array[Bullets.B] = []
	for b in m.bullets.foe:
		if b.pos.distance_to(m.player.pos) > 2.7:
			keep.append(b)
			continue
		pocketed += 1
		m.fx.p(Fx.VOXEL, m.v3(b.pos), Vector3.ZERO, 0.4, 0.05, 0.4, GOLD, 0.0, 1.0, 0.0, 6.0)
		m.tally.earn(3.0 * m.tally.wage)
		m.player.add_fury(0.8)
		Sfx.play("coin", -8.0, 1.0 + minf(0.8, pocketed * 0.02))
		if pocketed % 10 == 0: m.comic("%d POCKETED" % pocketed, b.pos, 0.9, Color("ffd23a"))
	m.bullets.foe = keep
	if randf() < dt * 20.0: m.fx.p(Fx.VOXEL, Vector3(randf_range(-15, 15), 0, randf_range(-13, 9)), Vector3.ZERO, 0.12, 0.02, 1.0, Color("bfe6ff"))
	if halt - dt <= 0.0:
		m.white(0.35, Color("ffe0b0"))
		Sfx.play("go", -4.0)

func killed(e: Enemy) -> void:
	if e.def.has("well"): add_well(e.def.well.merged({"x": e.pos.x, "y": e.pos.y}, true))

func cam() -> void: m.stage.cam.rotation.z += roll

# ---------- your own past ----------
func _make_ghost() -> void:
	if ghost:
		ghost.visible = true
		return
	if _ghost_mat == null:
		_ghost_mat = ShaderMaterial.new()
		_ghost_mat.shader = Shader.new()
		_ghost_mat.shader.code = "shader_type spatial; render_mode unshaded, blend_add, shadows_disabled, depth_draw_always;
void fragment() { float f = 1.0 - clamp(dot(NORMAL, VIEW), 0.0, 1.0); float l = 0.6 + 0.4 * step(0.35, fract(FRAGCOORD.y * 0.12 - TIME * 3.0)); ALBEDO = vec3(0.08, 0.5, 0.42) * (0.35 + 1.4 * f) * l; }"
	ghost = Kit.model(m.player.ship.model)
	for c in ghost.find_children("*", "GeometryInstance3D", true, false):
		c.material_override = _ghost_mat
		c.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(ghost)

func _then() -> Array:
	return past[0] if not past.is_empty() and m.clock - float(past[0][0]) >= lag - 0.1 else []

func _ghosts(dt: float) -> void:
	var foe: bool = m.enemies.any(func(e): return e.def.has("echo"))
	if not ghost_on and not foe:
		past.clear()
		return
	var pl := m.player
	if pl.dead: ghost_on = false
	past.append([m.clock, pl.pos, pl.input.fire and pl.control])
	while m.clock - float(past[0][0]) > lag: past.pop_front()
	if ghost: ghost.visible = ghost_on and not _then().is_empty()
	if not ghost_on or _then().is_empty(): return
	var h := _then()
	ghost.position = m.v3(h[1], -0.4)
	Kit.animate(ghost, dt)
	gcd -= dt
	if not h[2] or gcd > 0.0 or halt > 0.0: return
	gcd = 0.17
	var dps := 0.0
	for g in pl.guns.list:
		if g.sl == pl.guns.active:
			dps = float(g.w.dmg) * float(g.w.rate)
			var k := 0.0
			for s in g.w.get("shots", [[0, 0, 1]]): k += float(s[2])
			dps *= k
	for x in [-0.5, 0.5]:
		var b := Bullets.B.new()
		b.w = {"id": "ghost", "kind": "bullet"}
		b.pos = h[1] + Vector2(x, -1.0)
		b.ang = -PI / 2.0
		b.spd = 40.0
		b.vel = Vector2(0, -40.0)
		b.dmg = maxf(2.0, minf(dps, 700.0) * 0.6 * gcd * 0.5)
		b.col = Color("5affc8")
		b.r = 0.35
		b.wid = 0.5
		b.len = 1.7
		m.bullets.mine.append(b)

## An enemy that flies what you flew a moment ago, mirrored.
func _echo(e: Enemy, dt: float) -> void:
	var h := _then()
	var goal := Vector2(sin(e.t * 0.8) * 5.0, -7.5)
	if not h.is_empty(): goal = Vector2(h[1].x, clampf(-3.5 - h[1].y * 0.9, -10.5, -3.0))
	if e.t > float(e.def.get("stay", 24.0)): goal = Vector2(e.pos.x, -40.0)
	e.pos = e.pos.move_toward(goal, minf(26.0, 4.0 + e.pos.distance_to(goal) * 6.0) * dt * e.tempo)
	if e.pos.y < -15.0 and e.t > 5.0: e.leave()

# ---------- light ----------
## A beam follows the curve of space. Called by Player._beam when wells are open.
func bends() -> bool: return not wells.is_empty()

func beam(w: Dictionary, p: Vector2, d: Vector2, mult: float, n: int, col: Color) -> void:
	var hw := float(w.size)
	var seen := {}
	var turned := 0.0
	const SEG := 1.6
	for i in 18:
		var turn := d.cross(field(p)) * BEND * SEG
		turned += absf(turn)
		d = d.rotated(turn)
		var c := GOLD if turned > 0.55 else col
		m.bullets.beams.append([p - d * 0.12, p + d * (SEG + 0.12), hw * 2.6, c, Growth.of(w)])
		for e in m.enemies if n > 0 else []:
			if not e.solid() or seen.has(e) or not e.touches(p + d * SEG * 0.5, hw + SEG * 0.45): continue
			seen[e] = true
			m.player.guns.deal(w, e, float(w.dmg) * mult * n * m.player.guns.dmg_mul() * (1.5 if turned > 0.55 else 1.0), p)
			m.fx.sparks(m.v3(e.pos.move_toward(p, e.r * 0.6), 0.6), 1, 9.0, c)
		p += d * SEG
		if absf(p.x) > 18.0 or p.y < -17.0 or p.y > 13.0: return
		for q in wells: if q.h > 0.0 and p.distance_to(q.pos) < q.h * 0.85: return

const WELL := "shader_type spatial;
render_mode unshaded, blend_premul_alpha, depth_draw_never, cull_disabled, shadows_disabled, fog_disabled;
uniform float r = 7.0; uniform float h = 1.3; uniform float dir = 1.0; uniform float k = 1.0; uniform float slow = 0.0; uniform float clock = 0.0;
varying vec2 q;
float h2(vec2 p) { return fract(sin(dot(p, vec2(127.1, 311.7))) * 43758.5); }
float ns(vec2 p) { vec2 i = floor(p); vec2 f = fract(p); f = f * f * (3.0 - 2.0 * f); return mix(mix(h2(i), h2(i + vec2(1, 0)), f.x), mix(h2(i + vec2(0, 1)), h2(i + vec2(1, 1)), f.x), f.y); }
void vertex() { q = VERTEX.xz * r; }
void fragment() {
	float d = length(q); if (d > r) discard;
	float u = 1.0 - d / r; vec3 c = vec3(0.0); float a = 0.0;
	vec3 vio = vec3(0.52, 0.30, 1.0); vec3 ice = vec3(0.86, 0.80, 1.0);
	if (dir < 0.0) { vio = vec3(0.75, 0.85, 1.0); ice = vec3(1.0); }
	a = 0.34 * smoothstep(0.0, 0.7, u) * k; c = vio * 0.10 * u;                                  // space gets darker towards the hole
	float f = fract(pow(d / r, 0.7) * 4.0 + clock * 0.45 * dir);                                  // lens rings run in (or out)
	float aa = fwidth(d) * 1.5;
	c += vio * smoothstep(0.90, 0.97, f) * (0.15 + 0.5 * u) * smoothstep(0.0, 0.08, u) * k;
	float an = atan(q.y, q.x);
	float rim = smoothstep(0.10 + aa, 0.10, abs(d - r + 0.16)) * step(0.35, fract(an * 6.3662 + clock * 0.3));
	c += vio * rim * 0.75 * k;                                                                    // where the pull begins
	if (slow > 0.0) { float t = step(0.93, fract(an * 1.90986)) * step(r * 0.80, d) * step(d, r * 0.92); c += vec3(0.75, 0.9, 1.0) * t * 0.8 * k; a = max(a, 0.12 * k); }
	float ho = max(h, 0.55) * k;
	float x = d / ho;                                                                             // accretion disc: a spiral in hard comic bands
	float ro = 3.2 * log(max(x, 0.2)) - clock * 1.6 * dir; vec2 sp = mat2(vec2(cos(ro), sin(ro)), vec2(-sin(ro), cos(ro))) * q / ho;
	float n = ns(sp * 1.5) * 0.65 + ns(sp * 3.7 + 7.0) * 0.35;
	float disc = smoothstep(2.75, 1.5, x) * step(1.0, x); float b = disc + n - 0.72;
	if (h > 0.0) {
		if (b > 0.05) { c = b > 0.62 ? ice * 1.15 : (b > 0.34 ? vio * 1.05 : vio * vec3(0.55, 0.35, 0.6)); a = 1.0; }
		if (x < 1.0) { c = dir > 0.0 ? vec3(0.0) : ice; a = 1.0; }
		float ph = smoothstep(0.13, 0.06, abs(x - 1.03)); c = mix(c, vec3(1.0, 0.96, 1.0) * 1.5, ph * k); a = max(a, ph * k);
	}
	ALBEDO = c; ALPHA = a;
}"
