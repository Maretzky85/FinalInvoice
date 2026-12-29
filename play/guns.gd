class_name Guns
extends RefCounted
## Everything on the ship that shoots: two main guns of which one is in use, rear and side guns. Missiles and specials borrow volley(), shot(), beam() and orbit().
## The fields of a weapon are described in data/weapons/README.md.
const SLOTS := ["front", "front2", "rear", "left", "right"]
const ARM := {"left": -2.3, "right": 2.3}      ## where the side guns hang
var pl: Player
var m: Mission
var list := []              ## [{w, sl, cd, x, mag, rl, idle}]
var active := "front"       ## which main gun fires: front or front2
var swap_t := 0.0
var stance: Stance          ## where rear and side guns point
var quirks := Quirks.new()   ## what legendary guns do differently
var _ticks := {}

func start(player: Player, lo: Dictionary, ship_id: String) -> void:
	pl = player
	m = pl.m
	quirks.pl = pl
	quirks.m = m
	for sl in SLOTS:
		if lo.get(sl) == null or not Game.has_slot(sl, ship_id): continue
		var w := Arms.of(lo[sl])
		list.append({"w": w, "sl": sl, "cd": 0.2, "x": ARM.get(sl, 0.0), "mag": int(w.get("mag", 0)), "rl": 0.0, "idle": 0.0, "heat": 0.0})
	if not list.any(func(q): return q.sl == "front") and list.any(func(q): return q.sl == "front2"): active = "front2"
	stance = Stance.new(list)

func step(dt: float) -> void:
	swap_t -= dt
	stance.wait -= dt
	quirks.step(dt)
	for g in list:
		if g.sl.begins_with("front") and g.sl != active: _holster(g, dt)
		else: _gun(g, dt)

func _rate(g: Dictionary) -> float:
	var k := float(pl.ship.get("fire", 1.0)) * (1.8 if pl.fury_t > 0.0 else 1.0) * (1.0 + m.streak.v("rate"))
	if pl.can("drone_boost") and g.sl in ["left", "right"]: k *= 1.4
	k *= 1.0 + float(g.w.get("rampup", 0.0)) * g.heat
	return k

func dmg_mul() -> float: return (1.35 if pl.fury_t > 0.0 else 1.0) * (1.0 + m.streak.v("dmg"))

func _gun(g: Dictionary, dt: float) -> void:
	var w: Dictionary = g.w
	var k := _rate(g)
	if w.kind == "orbit":
		var need := float(w.energy) * float(w.rate) * dt
		var fed := pl.fury_t > 0.0 or pl.energy > need
		if pl.fury_t <= 0.0 and fed: pl.energy -= need
		orbit(w, g.sl, dt * k if fed else 0.0)
		return
	g.cd -= dt * k
	var firing: bool = pl.control and pl.input.fire
	g.heat = clampf(g.heat + (dt / 3.0 if firing else -dt * 1.5), 0.0, 1.0)
	if w.kind == "beam":
		if firing:   # without power the beam stays lit but flickers and does damage only for the ticks it can pay for
			var n := tick(g.sl, w, dt * k)
			if pl.fury_t <= 0.0:
				var can := mini(n, int(pl.energy / float(w.energy)))
				pl.energy -= can * float(w.energy)
				if can < n: pl.starved = 0.0
				n = can
			if pl.starved > 0.1 or n > 0: beam(w, g.x, dt, n)
		return
	if w.has("mag"):
		if g.rl > 0.0:
			g.rl -= dt * (3.0 if pl.fury_t > 0.0 else 1.0)
			if g.rl > 0.0: return
			g.mag = int(w.mag)
			g.cd = 0.0
			if g.sl.begins_with("front"): Sfx.play("mag_ready", -9.0)
		g.idle = 0.0 if firing else g.idle + dt
		if g.mag <= 0 or (g.idle > 0.7 and g.mag < int(w.mag)):      # empty, or a pause in the shooting: reload
			if g.mag <= 0 and g.sl.begins_with("front"): Sfx.play("mag_empty", -8.0)
			g.rl = float(w.reload)
			g.idle = 0.0
			return
	if not firing or g.cd > 0.0: return
	var e := float(w.energy)
	if pl.fury_t <= 0.0:
		if pl.energy < e:
			pl.starved = 0.0
			if g.sl == active and at("front2" if active == "front" else "front").get("w", {}).has("mag"): m.teach("power")
			elif at("front2").is_empty(): m.teach("energy")
			g.cd = 0.06
			return
		pl.energy -= e
	g.cd = 1.0 / float(w.rate) if g.cd < -0.1 else g.cd + 1.0 / float(w.rate)
	if w.has("mag"):
		g.mag -= 1
		if g.sl.begins_with("front") or Fx.dice.randf() < 0.35: m.fx.chunk(Vector3(pl.pos.x + g.x, 0.5, pl.pos.y), Vector3(Fx.dice.randf_range(3, 6) * (1.0 if Fx.dice.randf() < 0.5 else -1.0), 5.0, Fx.dice.randf_range(1, 4)), 0.13, 0.6, Color("e0a83a"), 14.0)
	volley(w, g.x)
	if w.has("again"):          # modification: a weaker echo of the volley
		var q := w.duplicate()
		q.dmg = float(w.dmg) * float(w.again)
		m.later.append([0.09, func(): if not pl.dead: volley(q, g.x)])
	if g.sl.begins_with("front"): m.flair.muzzle(w, pl.pos + Vector2(0, -0.9), 1.0)
	else: m.flair.muzzle(w, pl.pos + Vector2(g.x, 0.4 if g.x != 0.0 else 0.0), 0.6)

## Whole damage ticks due in this step for a continuous weapon.
func tick(key: String, w: Dictionary, dt: float) -> int:
	_ticks[key] = float(_ticks.get(key, 0.0)) + dt * float(w.rate)
	var n := int(_ticks[key])
	_ticks[key] -= n
	return n

func volley(w: Dictionary, x: float) -> void:
	var o := pl.pos + Vector2(x, 0.4 if x != 0.0 else -0.9)
	var col := Color(w.color)
	if w.kind == "lightning":
		for s in w.shots: _zap(o, float(s[1]), w, float(w.dmg) * float(s[2]) * dmg_mul(), col)
	else:
		var turn := quirks.dance(w)
		for s in w.shots: shot(w, o + Vector2(s[0], 0.0), float(s[1]) + turn, float(s[2]), col)
	Sfx.play(w.get("sfx", "shot_pulse"), -11.0 if x != 0.0 else -8.0)

func swap() -> void:
	var to := "front2" if active == "front" else "front"
	if swap_t > 0.0: return
	if not list.any(func(q): return q.sl == to):
		Sfx.play("ui_deny", -10.0)
		return
	active = to
	swap_t = 0.12
	for g in list: if g.sl == to: g.cd = maxf(g.cd, 0.1)
	Sfx.play("gun_swap", -4.0)
	m.fx.p(Fx.RING, m.v3(pl.pos), Vector3.ZERO, 0.6, 2.2, 0.2, color())

## The next stance of rear and side guns.
func turn() -> void:
	if not stance.next(): return
	Sfx.play("gun_swap", -5.0, 1.25)
	m.fx.p(Fx.RING, m.v3(pl.pos), Vector3.ZERO, 0.6, 2.2, 0.2, Color("7dffb0"))

func at(sl := active) -> Dictionary:
	for g in list: if g.sl == sl: return g
	return {}

func color() -> Color: return Color(at().w.color) if not at().is_empty() else Color.WHITE

## The gun that is not in use reloads quietly.
func _holster(g: Dictionary, dt: float) -> void:
	g.cd = minf(g.cd, 0.1)
	if not g.w.has("mag"): return
	if g.rl <= 0.0 and g.mag < int(g.w.mag): g.rl = float(g.w.reload)
	if g.rl > 0.0:
		g.rl -= dt
		if g.rl <= 0.0: g.mag = int(g.w.mag)

## Modification "vamp": hits give a little pl.shield (or pl.hull on ships without one).
func feed(w: Dictionary, d: float) -> void:
	var a := d * float(w.vamp)
	if not pl.sh.is_empty(): pl.shield = minf(float(pl.sh.cap), pl.shield + a)
	elif pl.hull < pl.hull_max * 0.8: pl.hull += a * 0.5

func shot(w: Dictionary, p: Vector2, deg: float, mult: float, col: Color) -> Bullets.B:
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
	b.bounces = int(w.get("wrap", w.get("bounce", 0)))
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
				b.vel += pl.vel * 0.4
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
	b.accel = float(w.get("accel", 0.0))
	b.turn = float(w.get("turn", b.turn))
	if w.has("trail"): b.trail = w.trail
	if w.has("crit") and randf() < float(w.crit):
		b.dmg *= 3.0
		b.wid *= 1.5
		b.len *= 1.5
		b.hit = "splash"
	quirks.shot(b)
	m.bullets.mine.append(b)
	return b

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
		m.arc(from, from + Vector2.from_angle(dir + Fx.dice.randf_range(-0.3, 0.3)) * 4.0, col, Growth.of(w))
		return
	var seen := {}
	var p := from
	for k in int(w.get("pierce", 0)) + 1:
		m.arc(p, best.pos, col, Growth.of(w))
		seen[best] = true
		p = best.pos
		m.flair.hit(Flair.landing(w), m.v3(p, 0.8), Vector3(0, 0, 1), 0.9, col)
		_mark(w, best, dmg)
		best.hurt(dmg, p, 0.0, Arms.cls(w))
		if w.has("chill"): m.plague.chill(w, best, dmg)
		if w.has("vamp"): feed(w, dmg)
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

func beam(w: Dictionary, x: float, _dt: float, n: int) -> void:
	var col := Color(w.color)
	var o := pl.pos + Vector2(x, 0.2 if x != 0.0 else -1.2)
	if w.has("leash"):
		quirks.leash(w, o, n, col)
		return
	for s in w.get("shots", [[0, 0, 1]]):
		var p := o + Vector2(s[0], 0)
		var d := Vector2.from_angle(deg_to_rad(float(s[1]) - 90.0))
		var hw := float(w.size)
		if m.grav and m.grav.bends():
			m.grav.beam(w, p, d, float(s[2]), n, col)
			continue
		m.bullets.beams.append([p, p + d * 26.0, hw * 1.25, col, Growth.of(w)])
		if n <= 0: continue
		if m.terrain.props: m.terrain.props.line(m, p, d, hw, float(w.dmg) * float(s[2]) * n)
		for e in m.enemies:
			if e.dead or e.off: continue
			for c in [[0.0, 0.0, e.r]] + e.extra:      # big enemies have several hit circles
				var cr := float(c[2])
				var q: Vector2 = e.pos + Vector2(c[0], c[1]) - p
				if q.dot(d) > -cr and absf(q.cross(d)) < hw + cr * 0.9:
					_mark(w, e, float(w.dmg) * float(s[2]) * n * dmg_mul())
					e.hurt(float(w.dmg) * float(s[2]) * n * dmg_mul(), p + d * q.dot(d), 0.0, Arms.cls(w))
					if w.has("chill"): m.plague.chill(w, e, float(w.dmg) * float(s[2]) * n)
					if w.has("vamp"): feed(w, float(w.dmg) * float(s[2]) * n)
					m.flair.hit(Flair.landing(w), m.v3(p + d * maxf(0.0, q.dot(d) - cr * 0.5), 0.6), m.v3(-d), 0.6 + hw, col)
					break
	if n > 0:
		m.flair.lens(m.v3(o, 0.3), col)
		Sfx.play(w.get("sfx", "shot_laser"), -13.0)

func _mark(w: Dictionary, e: Enemy, d: float) -> void: if Plague.carries(w): m.plague.touch(w, e, d)

func orbit(w: Dictionary, key: String, dt: float) -> void:
	var col := Color(w.color)
	var sz := float(w.size)
	var base := m.clock * float(w.speed)
	var c := pl.pos
	for s in w.shots:
		var q := c + Vector2.from_angle(deg_to_rad(base + float(s[1]))) * float(s[0])
		m.blades.append([q, sz * 2.3, col, m.t, Growth.of(w)])
		if w.get("block", false):
			m.bullets.foe = m.bullets.foe.filter(func(b):
				if b.pos.distance_squared_to(q) > (sz + b.r) * (sz + b.r): return true
				m.fx.sparks(m.v3(b.pos), 2, 6.0, col)
				if w.has("reflect"): quirks.reflect(w, b)
				return false)
	var n := tick(key + "o", w, dt)
	if n <= 0: return
	for e in m.enemies:
		if e.dead or e.off: continue
		for s in w.shots:
			var q := c + Vector2.from_angle(deg_to_rad(base + float(s[1]))) * float(s[0])
			if e.touches(q, sz * 1.2):
				_mark(w, e, float(w.dmg) * float(s[2]) * n * dmg_mul())
				e.hurt(float(w.dmg) * float(s[2]) * n * dmg_mul(), q, 0.0, Arms.cls(w))
				if w.has("chill"): m.plague.chill(w, e, float(w.dmg) * float(s[2]) * n)
				m.flair.hit(Flair.landing(w), m.v3(q, 0.5), m.v3((q - c).normalized()), 0.8, col)
