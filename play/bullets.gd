class_name Bullets
extends Node3D
## Both sides' projectiles, lasers and lightning. Drawn in two MultiMeshes (enemy bullets always on top).
class B:
	var pos: Vector2
	var vel: Vector2
	var r := 0.25           ## hit radius
	var len := 1.0          ## drawn length / width
	var wid := 0.3
	var dmg := 1.0
	var t := 0.0
	var life := 4.0
	var shape := 0
	var skin := 0           ## picture, see Skins; 0 = draw the shape
	var way := ""          ## enemy shots: behaviour, see Skins.WAY
	var bend := 0.0
	var trail := ""
	var cls := ""          ## damage type, see Arms.cls
	var hit := ""           ## impact effect
	var col := Color.CYAN
	var pierce := 0
	var splash := 0.0
	var knock := 0.0
	var turn := 0.0         ## homing, rad/s
	var accel := 0.0
	var grow := 0.0         ## width per second (waves)
	var ang := 0.0
	var hits := {}          ## enemy -> time of last hit
	var target = null
	var w: Dictionary = {}  ## weapon stats, for special behaviour
	var sd := 0.0
	var spd := 0.0
	var side := 1.0
	var bounces := 0
	var did_split := false
	var grazed := false     ## counted as a close call
	var gen := 0            ## how often it was copied
	var hp := 0.0           ## > 0: can be shot down (enemy missiles)
	var home := Vector2.ZERO
	var by := ""            ## enemy shots: who fired it
	var gone := false       ## enemy shots: taken away by Bullets.remove
class Laser:
	var owner: Enemy
	var at := Vector2.ZERO
	var ang := 90.0
	var sweep := 0.0
	var t := 0.0
	var warn := 0.8
	var dur := 1.5
	var width := 0.8
	var dmg := 20.0
	var col := Color("ff3860")
	var fired := false
const CAP := 900
var m: Mission
var mine: Array[B] = []
var foe: Array[B] = []
var lasers: Array[Laser] = []
var arcs := []              # [from, to, col, t, upgrades]
var beams := []             # drawn this frame: [from, to, width, col, upgrades]
var a: MultiMesh
var e: MultiMesh

func _init() -> void:
	a = _pool(6)
	e = _pool(9)

func _pool(prio: int) -> MultiMesh:
	var pm := PlaneMesh.new()
	pm.size = Vector2.ONE
	var mat := ShaderMaterial.new()
	mat.shader = load("res://play/shot.gdshader")
	mat.render_priority = prio
	pm.material = mat
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.use_colors = true
	mm.use_custom_data = true
	mm.mesh = pm
	mm.instance_count = CAP
	mm.visible_instance_count = 0
	mm.custom_aabb = AABB(Vector3(-100, -60, -100), Vector3(200, 120, 200))
	var n := MultiMeshInstance3D.new()
	n.multimesh = mm
	n.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(n)
	return mm

# ---------- enemy fire ----------
func shoot(pos: Vector2, dir: float, speed: float, dmg: float, size: float, col: Color, shape := 1, accel := 0.0, skin := 0, by := "") -> B:
	if foe.size() > 420: return null
	var b := _make(pos, dir, speed, dmg, size, col, shape, accel, skin)
	b.by = by
	foe.append(b)
	return b

func _make(pos: Vector2, dir: float, speed: float, dmg: float, size: float, col: Color, shape: int, accel: float, skin: int) -> B:
	var b := B.new()
	b.pos = pos
	b.vel = Vector2.from_angle(dir) * speed
	b.ang = dir
	b.r = size * 0.7
	b.wid = size * 2.0
	b.len = size * (3.2 if shape == 10 else 2.0)
	b.dmg = dmg
	b.col = col
	b.shape = shape
	b.accel = accel
	b.sd = randf()
	b.skin = skin
	if Skins.FOE.has(skin):
		b.len = size * 2.0 * Skins.FOE[skin][0]
		b.wid = size * 2.0 * Skins.FOE[skin][1]
	b.life = 9.0
	b.spd = speed
	b.way = Skins.WAY.get(skin if skin else shape, "")
	b.bend = 0.45 if b.sd < 0.5 else -0.45
	return b

## The enemy shots around a place. edge: a shot counts as soon as its rim is inside, otherwise its middle has to be.
func near(p: Vector2, reach: float, edge := true) -> Array[B]:
	var out: Array[B] = []
	for b in foe:
		var l := reach + b.r if edge else reach
		if b.pos.distance_squared_to(p) <= l * l and not b.gone: out.append(b)
	return out

## Takes these enemy shots off the screen. The only way to do it from outside, besides clear_foe(); works at any moment, also while the shots are being moved.
func remove(list: Array[B]) -> void:
	if list.is_empty(): return
	for b in list: b.gone = true
	if _moving: _cut = true
	else: _sweep()
var _moving := false
var _cut := false

func _sweep() -> void:
	var keep: Array[B] = []
	for b in foe: if not b.gone: keep.append(b)
	foe = keep

## Puff.
func fizzle(b: B) -> void: m.fx.p(Fx.VOXEL, m.v3(b.pos), Vector3.ZERO, 0.3, 0.05, 0.4, b.col, 0.0, 1.0, 0.0, 6.0)

## The lasers of one enemy go out, or all of them.
func cut_lasers(who: Enemy = null) -> void: lasers = lasers.filter(func(l): return who != null and l.owner != who)

func clear_foe(to_coins := false) -> void:
	for b in foe:
		fizzle(b)
		if to_coins and randf() < 0.35: m.pickups.add("coin", b.pos, 3)
	foe.clear()
	_born.clear()
	lasers.clear()
	wiped = true

## Only those near p; lasers stay.
func clear_near(p: Vector2, rad: float) -> void:
	var hit := near(p, rad, false)
	for b in hit: fizzle(b)
	remove(hit)

# ---------- update ----------
func step(dt: float) -> void:
	for x in arcs: x[3] += dt
	arcs = arcs.filter(func(x): return x[3] < 0.14)
	_mine(dt)
	_foe(dt)
	_lasers(dt)

## Living enemies by column (4 units wide), so that a shot looks only at those near it. Same order as in m.enemies.
const COLS := 14
var _cols: Array[Array] = []
func _sort_enemies() -> void:
	var pad := 1.0                      # the widest shot, and a push from a hit
	for b in mine: pad = maxf(pad, b.r + 1.0)
	_cols.clear()
	for i in COLS: _cols.append([])
	for en in m.enemies:
		if not en.solid(): continue
		for i in range(_col(en.pos.x - en.reach - pad), _col(en.pos.x + en.reach + pad) + 1): _cols[i].append(en)
static func _col(x: float) -> int: return clampi(int(x / 4.0 + 7.0), 0, COLS - 1)

func _mine(dt: float) -> void:
	if not mine.is_empty(): _sort_enemies()
	var keep: Array[B] = []
	for b in mine:
		b.t += dt
		b.life -= dt
		var alive := b.life > 0.0
		if b.turn > 0.0:
			if b.target == null or b.target.dead or b.target.off: b.target = m.nearest(b.pos, 22.0)
			if b.target:
				var want: float = (b.target.pos - b.pos).angle()
				b.ang = rotate_toward(b.ang, want, b.turn * dt * minf(1.0, b.t * 4.0))
			b.vel = Vector2.from_angle(b.ang) * b.spd
		if b.accel != 0.0:
			b.spd = clampf(b.spd + b.accel * dt, 0.0, float(b.w.get("top", 60.0)))
			b.vel = Vector2.from_angle(b.ang) * b.spd
		if b.w.has("wobble"):
			b.pos += b.vel.orthogonal().normalized() * cos(b.t * 9.0) * float(b.w.wobble) * 9.0 * dt * b.side
		if b.w.get("return", false):
			var half := float(b.w.get("life", 1.5)) * 0.5
			alive = true
			if b.t < half: b.vel = Vector2.from_angle(b.ang) * b.spd * (1.0 - b.t / half) * 1.6
			else:
				if b.side > 0.0:
					b.side = -1.0
					b.hits.clear()
				var to := m.player.pos - b.pos
				b.vel = to.normalized() * b.spd * minf(1.0, (b.t - half) / half * 1.5 + 0.1)
				if to.length() < 1.3 or b.t > 5.0: alive = false
		if b.shape == 4: b.vel = b.vel.move_toward(Vector2.ZERO, b.spd * dt)
		b.pos += b.vel * dt
		if b.w.has("copies") and b.gen < int(b.w.copies) and b.t > 0.13 * (b.gen + 1): _late.append(m.player.guns.quirks.copy(b))
		if b.w.has("wrap") and b.pos.y < -15.5 and b.bounces > 0: m.player.guns.quirks.wrap(b)
		if b.w.has("soak") and not foe.is_empty(): m.player.guns.quirks.soak(b)
		if b.trail != "" and Fx.dice.randf() < dt * 45.0: _trail(b)
		m.flair.trail(b, dt)
		if b.grow > 0.0:
			b.wid += b.grow * dt
			b.len += b.grow * 0.35 * dt
			b.r = b.wid * 0.42
		if b.shape == 6:
			b.wid += 2.6 * dt
			b.len = b.wid
			b.r = b.wid * 0.45
		if b.w.has("bounce") and b.bounces > 0 and (absf(b.pos.x) > 16.0 or b.pos.y < -13.0):
			b.bounces -= 1
			if absf(b.pos.x) > 16.0: b.vel.x = -signf(b.pos.x) * absf(b.vel.x)
			else: b.vel.y = absf(b.vel.y)
			b.ang = b.vel.angle()
			b.hits.clear()
		if b.pos.y < -16.0 or b.pos.y > 13.0 or absf(b.pos.x) > 21.0:
			alive = false
			if m.duty and b.pos.y < -16.0 and b.hits.is_empty(): m.duty.missed(b)
		if alive:
			for en in _cols[_col(b.pos.x)]:
				if not en.solid(): continue
				var d: Vector2 = en.pos - b.pos
				if d.y > en.reach + b.r or d.y < -en.reach - b.r: continue
				if b.hits.has(en) and (b.shape != 6 or m.clock - b.hits[en] < 0.2): continue
				if not en.touches(b.pos, b.r): continue
				b.hits[en] = m.clock
				if b.splash > 0.0: m.blast(b.pos, b.splash, b.dmg * (1.0 if b.shape == 4 else 0.5), en, b.col, b.cls)
				m.player.guns.deal(b.w, en, b.dmg, b.pos, b.knock, b.cls)
				m.flair.impact(b)
				if b.w.has("fee"): m.player.guns.quirks.coin(b, en)
				if b.w.has("strike"): m.player.guns.quirks.strike(b)
				if b.w.has("pyramid"): m.player.guns.quirks.recruit(b, en)
				if b.w.has("stun"):
					for o in m.enemies: if not o.dead and not o.off and o.pos.distance_to(b.pos) < b.splash + o.r: o.stun = maxf(o.stun, float(b.w.stun) * (0.3 if o is Boss or o.boss else 1.0))
				if int(b.w.get("split", 0)) > 0 and not b.did_split: _split(b)
				if b.pierce <= 0:
					alive = false
					break
				b.pierce -= 1
		if not alive and b.w.has("pop") and absf(b.pos.y) < 13.5: m.player.guns.quirks.pop(b)
		if alive: keep.append(b)
		elif b.shape == 4 and b.life <= 0.0 and b.splash > 0.0: m.blast(b.pos, b.splash, b.dmg, null, b.col)
	mine = keep

func _trail(b: B) -> void:
	var p := m.v3(b.pos - b.vel.normalized() * b.len * 0.4, 0.2)
	match b.trail:
		"smoke": m.fx.p(Fx.SMOKE, p, Vector3(Fx.dice.randf_range(-1, 1), 0, 2), b.wid * 0.25, b.wid * 0.7, 0.4, Color(0.55, 0.6, 0.72, 0.4), 0.0, 1.5)
		"ember": m.fx.p(Fx.VOXEL, p, Vector3(Fx.dice.randf_range(-2, 2), 0, Fx.dice.randf_range(0, 3)), 0.14, 0.03, 0.4, b.col, 0.0, 1.0, 0.0, 6.0)
		"rail": m.fx.p(Fx.RING, p, Vector3.ZERO, 0.1, 0.55, 0.28, b.col)

func _split(b: B) -> void:
	b.did_split = true
	var n := int(b.w.split)
	for k in n:
		var c := B.new()
		c.w = b.w.duplicate()
		c.w.split = 0
		c.w.erase("return")
		c.ang = b.ang + deg_to_rad((k - (n - 1) / 2.0) * 100.0 / maxf(1, n - 1))
		c.spd = b.spd * 0.8
		c.vel = Vector2.from_angle(c.ang) * c.spd
		c.pos = b.pos
		c.r = b.r * 0.7
		c.wid = b.wid * 0.7
		c.len = b.len * 0.6
		c.dmg = b.dmg * 0.45
		c.col = b.col
		c.shape = 0
		c.skin = Skins.ID.shard if b.skin else 0
		c.hit = "shard"
		c.cls = b.cls
		c.life = 0.5
		c.hits = b.hits.duplicate()
		c.sd = randf()
		_late.append(c)
var _late: Array[B] = []

var wiped := false          ## clear_foe() was called while the lists were being worked through: a hit can set that off
func _foe(dt: float) -> void:
	wiped = false
	mine.append_array(_late)
	_late.clear()
	var keep: Array[B] = []
	var pl := m.player
	_moving = true
	for b in foe:
		if b.gone: continue
		b.t += dt
		b.life -= dt
		if b.turn > 0.0 and b.t < 3.2 and not pl.dead:
			b.ang = rotate_toward(b.ang, (pl.pos - b.pos).angle(), b.turn * dt)
			b.vel = Vector2.from_angle(b.ang) * b.vel.length()
			if randf() < dt * 40.0: m.fx.p(Fx.SMOKE, m.v3(b.pos), Vector3.ZERO, 0.12, 0.35, 0.4, Color(0.3, 0.2, 0.25, 0.5))
		if b.accel != 0.0: b.vel = Vector2.from_angle(b.ang) * maxf(2.0, b.vel.length() + b.accel * dt)
		if b.way != "": _way(b, dt)
		b.pos += b.vel * dt
		var ok := b.life > 0.0 and b.pos.y < 12.5 and b.pos.y > -18.0 and absf(b.pos.x) < 21.0
		if ok and b.hp > 0.0:
			for s in mine:
				if s.pos.distance_squared_to(b.pos) < (s.r + b.r + 0.2) * (s.r + b.r + 0.2):
					b.hp -= s.dmg
					if s.pierce <= 0: s.life = 0.0
					if b.hp <= 0.0:
						ok = false
						m.fx.explode(m.v3(b.pos), 0.8)
						Sfx.play("boom_small", -8.0)
						break
		if ok and not pl.dead and b.pos.distance_squared_to(pl.pos) < (b.r + pl.r) * (b.r + pl.r):
			_sting(b)
			if wiped: break
			ok = false
		if ok:
			keep.append(b)
			m.graze.watch(b)
	_moving = false
	if wiped: return
	keep.append_array(_born)
	_born.clear()
	foe = keep
	if _cut: _sweep()
	_cut = false

var _born: Array[B] = []
## Movement of the special enemy shots. All of it is slow enough to read, and starts a moment after the shot was fired.
func _way(b: B, dt: float) -> void:
	var was := b.t - dt
	match b.way:
		"curve":
			if b.t < 2.4: b.vel = b.vel.rotated(b.bend * dt)
			b.ang = b.vel.angle()
		"late":        # hangs back, then hurries
			b.vel = b.vel.normalized() * b.spd * (0.55 if b.t < 0.6 else minf(1.35, 0.55 + (b.t - 0.6) * 1.1))
		"aim":         # one in eight stops, turns white and goes for you
			if b.sd < 0.13 and b.pos.y < m.player.pos.y - 5.0 or b.side < 0.0:
				if b.t > 0.8 and was <= 0.8:
					b.side = -1.0
					b.home = b.vel
					b.vel = Vector2.ZERO
					m.fx.p(Fx.RING, m.v3(b.pos), Vector3.ZERO, 0.9, 0.3, 0.4, Color("ffffff"))
				elif b.side < 0.0 and b.t > 1.25 and was <= 1.25:
					b.ang = (m.player.pos - b.pos).angle()
					b.vel = Vector2.from_angle(b.ang) * b.spd
		"stamp": b.vel = Vector2.from_angle(b.ang) * b.spd * (1.65 if fmod(b.t, 1.1) < 0.6 else 0.12)
		"bounce":
			if b.bounces == 0 and absf(b.pos.x) > 15.5 and b.vel.x * b.pos.x > 0.0:
				b.bounces = 1
				b.vel.x = -b.vel.x
				b.ang = b.vel.angle()
		"weave": b.pos += b.vel.orthogonal().normalized() * cos(b.t * 5.0 + b.sd * TAU) * 3.2 * dt
		"fork":
			if b.bounces == 0 and b.t > 0.9:
				b.bounces = 1
				if b.sd < 0.4 and foe.size() + _born.size() < 400:
					for k in [-1.0, 1.0]:
						var c := _make(b.pos, b.ang + 0.24 * k, b.spd, b.dmg * 0.7, b.r / 0.7 * 0.75, b.col, b.shape, 0.0, b.skin)
						c.bounces = 1
						c.by = b.by
						_born.append(c)
					b.life = 0.0

## An enemy shot hits the ship.
func _sting(b: B) -> void:
	var pl := m.player
	match b.way:
		"slug": pl.hurt(b.dmg, b.pos, false, 0.3, b.by)
		"drain":
			pl.energy = maxf(0.0, pl.energy - 2.0)
			pl.hurt(b.dmg * (1.35 if pl.shield > 0.0 else 0.75), b.pos, false, 0.0, b.by)
		"glue":
			if pl.slow_t <= 0.0: m.comic("TAXED!", pl.pos + Vector2(0, -2.5), 0.8, Color("ffcf4a"))
			pl.slow_t = 0.7
			pl.hurt(b.dmg * 0.8, b.pos, false, 0.0, b.by)
		_: pl.hurt(b.dmg, b.pos, false, 0.0, b.by)

func _lasers(dt: float) -> void:
	wiped = false
	var keep: Array[Laser] = []
	for l in lasers:
		if l.owner == null or l.owner.dead: continue
		l.t += dt
		var from: Vector2 = l.owner.pos + l.at
		if l.t > l.warn:
			if not l.fired:
				l.fired = true
				Sfx.play("eshot_laser", -4.0)
				m.shake(0.2)
			l.ang += l.sweep * dt
			var d := Vector2.from_angle(deg_to_rad(l.ang))
			var q := m.player.pos - from
			if q.dot(d) > 0.0 and absf(q.cross(d)) < l.width * 0.5 + m.player.r * 0.7: m.player.hurt(l.dmg * dt, m.player.pos, true, 0.0, "laser:" + str(l.owner.def.get("id", "")))
			if wiped: return
			if randf() < dt * 30.0: m.fx.sparks(m.v3(from), 2, 10.0, l.col)
		if l.t < l.warn + l.dur: keep.append(l)
	lasers = keep

# ---------- drawing ----------
var _n := 0
func _put(mm: MultiMesh, pos: Vector2, ang: float, l: float, w: float, shape: int, col: Color, age: float, sd := 0.0, h := 0.0) -> void:
	if _n >= CAP: return
	var c := cos(ang); var s := sin(ang)
	mm.set_instance_transform(_n, Transform3D(Vector3(c * l, 0, s * l), Vector3.UP, Vector3(-s * w, 0, c * w), Vector3(pos.x, h, pos.y)))
	mm.set_instance_color(_n, col)
	mm.set_instance_custom_data(_n, Color(shape, age, l / maxf(w, 0.01), sd))
	_n += 1

func _seg(mm: MultiMesh, p: Vector2, q: Vector2, w: float, shape: int, col: Color, age: float) -> void:
	_put(mm, (p + q) * 0.5, (q - p).angle(), p.distance_to(q), w, shape, col, age)

## Drawn length and width of your shots: slimmer than the hit area, in your favour. Waves keep their span, because that is what they hit with.
func _slim(b: B) -> Vector2:
	if b.grow > 0.0 or b.shape == 6: return Vector2(b.len, b.wid)
	if b.len > b.wid * 1.2: return Vector2(b.len, b.wid * 0.66)
	if b.len < b.wid * 0.8: return Vector2(b.len * 0.75, b.wid)
	return Vector2(b.len, b.wid) * 0.7

## Enemy shots: never drawn smaller than the circle that hurts.
func _slim_foe(b: B) -> Vector2:
	return Vector2(maxf(b.len * (1.0 if b.len > b.wid * 1.2 else 0.8), b.r * 2.0), maxf(b.wid * 0.78, b.r * 2.0))

func draw() -> void:
	_n = 0
	for en in m.enemies:         # enemy shields and armour plating, visible at a glance
		if en.dead or en.off: continue
		en.armour.ward_hit -= get_process_delta_time()
		var at := Vector2(en.position.x, en.position.z)
		if en.armour.ward > 0.0:
			var f: float = en.armour.ward / en.armour.ward_max
			_put(a, at, 0.0, en.r * 2.9, en.r * 2.9, 60, Color(Color("6aa8ff"), 0.35 + 0.65 * f), m.clock, 1.0 if en.armour.ward_hit > 0.0 else 0.0, en.position.y)
		elif en.armour.plate: _put(a, at, 0.0, en.r * 2.7, en.r * 2.7, 61, Color("ffd9a0"), m.clock, 0.0, en.position.y)
	for b in mine:
		if b.shape == 3: _put(a, b.pos, b.ang, b.len, b.wid, Growth.shape(3, Growth.of(b.w)), b.col, b.t, b.sd)
		else: 
			var z := _slim(b)
			_put(a, b.pos, b.vel.angle() if b.shape in [0, 2] and b.vel != Vector2.ZERO else b.ang, z.x, z.y, Growth.shape(b.skin if b.skin else b.shape, Growth.of(b.w)), b.col, b.t, b.sd)
	var pl := m.player
	if pl.rack != null and pl.rack.lock != null and is_instance_valid(pl.rack.lock) and not pl.rack.lock.dead and not m.preview:
		var en := pl.rack.lock
		var sz: float = maxf(2.6, en.r * 3.0) * lerpf(1.9, 1.0, minf(1.0, pl.rack.lock_t))
		_put(a, Vector2(en.position.x, en.position.z), 0.0, sz, sz, 62, Color("ff5a4a") if pl.rack.lock_t >= 1.0 else Color("ffe08a"), m.clock, minf(1.0, pl.rack.lock_t), en.position.y)
	for x in beams: _seg(a, x[0], x[1], x[2], Growth.shape(7, x[4]), x[3], m.t)
	for x in arcs:
		var p: Vector2 = x[0]
		var q: Vector2 = x[1]
		var n := int(maxf(2.0, p.distance_to(q) / 1.2))
		var last := p
		var o := (q - p).orthogonal().normalized()
		for k in range(1, n + 1):
			var to := p.lerp(q, float(k) / n)
			if k < n: to += o * Fx.dice.randf_range(-0.6, 0.6)
			_seg(a, last, to, 0.45 + 0.05 * x[4], Growth.shape(8, x[4]), Color(x[2], 1.0 - x[3] / 0.14), 0.0)
			last = to
	a.visible_instance_count = _n
	_n = 0
	for l in lasers:
		var from: Vector2 = l.owner.pos + l.at
		var to := from + Vector2.from_angle(deg_to_rad(l.ang)) * 34.0
		if l.t < l.warn: _seg(e, from, to, l.width * 0.7, 9, l.col, l.t)
		else:
			var f := minf(1.0, minf((l.t - l.warn) * 10.0, (l.warn + l.dur - l.t) * 6.0))
			_seg(e, from, to, l.width * 1.35 * f, 7, l.col, l.t)
	for b in foe:
		var z := _slim_foe(b)
		_put(e, b.pos, b.ang, z.x, z.y, b.skin if b.skin else b.shape, b.col, b.t, b.sd)
	e.visible_instance_count = _n
