class_name Enemy
extends Node3D
## Anything the player can shoot, including boss parts. Behaviour comes from data (see docs/CONTRACT.md).
var m: Mission
var def := {}
var hp := 10.0
var hp_max := 10.0
var r := 1.0
var reach := 1.0            ## largest extent, for quick rejection
var unplanned := false    ## not in the plan of the mission: neither helps nor hurts the grade
var unpaid := false       ## a boss calls help for free after a while, so it cannot be farmed
var extra := []             ## more hit circles: [x, y, r]
var pos := Vector2.ZERO     ## on the play plane, also for ground targets
var gpos := Vector2.ZERO    ## ground targets: position on the ground
var vel := Vector2.ZERO
var ground := false
var dead := false
var off := true             ## not on screen yet
var t := 0.0
var home := Vector2.ZERO
var mv := {}
var guns := []
var gt := []                ## per gun: time to the next shot
var gb := []                ## per gun: [shots left in the burst, time, angle]
var gphase := []
var body: Node3D
var turret: Node3D
var flash := -1.0
var side := 1.0
var armor := 0.0
var plate := false          ## armour plating: kinetic x1.25, energy x0.75
var ward := 0.0             ## shield points, a share of the hp (data: "shield": 0.35)
var ward_max := 0.0
var ward_hit := 0.0
var boss: Boss = null       ## set for boss parts
var at := Vector2.ZERO
var bank := 0.0
var seed_t := randf() * 10.0
var counted := true
var stun := 0.0
var cold := 0.0             ## share of its health taken by freezing shots; below 0 = immune for a moment
var elite: Elite = null     ## name, trait, glow, and a briefcase for whoever wins
var rush := 1.0             ## own rate of fire
var gilded := false         ## golden aura only (contract riders)
var tempo := 1.0            ## own speed of time
var prey := false           ## goes for the convoy ship instead of the player
static var white: StandardMaterial3D
static var soft: StandardMaterial3D      ## hit flash of big things: keeps their detail visible

func setup(mission: Mission, d: Dictionary, p: Vector2, hpm := 1.0) -> void:
	m = mission
	def = d
	hp_max = float(d.hp) * hpm * float(m.diff.hp)
	hp = hp_max
	r = float(d.get("r", 1.0))
	reach = r
	extra = d.get("hits", [])
	for c in extra: reach = maxf(reach, Vector2(c[0], c[1]).length() + float(c[2]))
	armor = float(d.get("armor", 0.0))
	plate = d.get("plate", armor > 0.0)
	var share := float(d.get("shield", 0.0))
	ward_max = hp_max * share if share < 1.0 else 0.0        # rivals have shields of their own, in points
	ward = ward_max
	hp_max -= ward_max
	hp = hp_max
	mv = d.get("move", {"type": "straight", "speed": 6})
	ground = d.get("ground", false) or str(mv.type).begins_with("ground")
	pos = p
	home = p
	side = -1.0 if p.x > 0 else 1.0
	set_guns(d.get("guns", []))
	body = Kit.model(d.get("model", "none/none"))
	add_child(body)
	if d.has("turret"):
		turret = Kit.model(d.turret)
		add_child(turret)
		turret.position.y = float(d.get("turret_y", 0.6))
	if ground:
		gpos = m.to_ground(p)
		scale = Vector3.ONE / m.ground_k
	place()

func make_elite() -> void:
	m.spawner.elites += 1
	elite = Elite.make(m, self)

## What it aims at.
func mark() -> Vector2: return m.duty.bait() if prey and m.duty else m.player.pos

func set_guns(g: Array) -> void:
	guns = g
	gt.clear(); gb.clear(); gphase.clear()
	for x in g:
		gt.append(float(x.get("delay", randf_range(0.3, 1.0) * float(x.get("every", 2.0)))))
		gb.append([0, 0.0, 0.0])
		gphase.append(0.0)

func touches(p: Vector2, pr: float) -> bool:
	if pos.distance_squared_to(p) < (r + pr) * (r + pr): return true
	for c in extra:
		if (pos + Vector2(c[0], c[1])).distance_squared_to(p) < (c[2] + pr) * (c[2] + pr): return true
	return false

func place() -> void:
	if ground: position = Vector3(gpos.x, Terrain.GROUND, gpos.y)
	else: position = Vector3(pos.x, 0, pos.y)

func step(dt: float) -> void:
	t += dt
	var old := pos
	if stun > 0.0:
		stun -= dt
		if randf() < dt * 12.0: m.arc(pos + Vector2(randf_range(-r, r), randf_range(-r, r)), pos, Color("9fd8ff"))
	if stun <= 0.0 or ground: _move(dt)
	if dt > 0.0: vel = (pos - old) / dt
	var rising: bool = mv.type == "rise" and at.y == 0.0
	off = pos.y < -16.0 or absf(pos.x) > 19.0 or (rising and pos.y > 11.0)
	_looks(dt)
	if elite: elite.step(dt)
	if stun <= 0.0 and not off and pos.y < 6.5 and m.shooting_allowed: _guns(dt)
	if ((pos.y > 13.0 + reach and not rising) or absf(pos.x) > 25.0) and t > 1.0: leave()

func leave() -> void:
	if elite and elite.again(): return
	dead = true
	bury()

## Hidden now, freed later: bullets, lasers and bosses may still refer to it. Boss parts go together with their boss.
func bury() -> void:
	visible = false
	if boss == null: m.graves.append([m.clock + 10.0, self])

func _looks(dt: float) -> void:
	place()
	Kit.animate(self if boss or body == null else body, dt)
	if body: Kit.animate(body, dt)
	if turret:
		var a := (m.player.pos - pos).angle()
		turret.rotation.y = lerp_angle(turret.rotation.y, PI / 2.0 - a, minf(1.0, dt * 6.0))
	if not ground and boss == null and body:
		bank = lerpf(bank, clampf(-vel.x * 0.06, -0.6, 0.6), minf(1.0, dt * 5.0))
		body.rotation.z = bank
		if mv.type in ["chase", "kamikaze", "path", "swoop", "flyby", "rise"] and vel.length() > 1.0:
			body.rotation.y = lerp_angle(body.rotation.y, PI / 2.0 - vel.angle(), minf(1.0, dt * 8.0))
	if gilded and randf() < dt * 14.0:
		m.fx.p(Fx.VOXEL, position + Vector3(randf_range(-r, r), 0.5, randf_range(-r, r)), Vector3(0, 2, -3), 0.16, 0.05, 0.6, Color("ffd23a"), 0.0, 1.0, 0.0, 4.0)
	if flash > -0.1:
		if flash > 0.0 and flash <= dt: _tint(null)
		flash -= dt

func _tint(mat: Material) -> void:
	for n in [body, turret]:
		if n:
			for c in n.get_children():
				if c is GeometryInstance3D: c.material_overlay = mat

# ---------- movement ----------
func _move(dt: float) -> void:
	var sp := float(mv.get("speed", 6.0))
	match mv.type:
		"ground", "ground_drive":
			gpos.y += (m.terrain.speed + float(mv.get("vy", 0.0))) * dt
			gpos.x += float(mv.get("vx", 0.0)) * side * dt
			pos = m.from_ground(gpos)
		"sine":
			pos.y += sp * dt
			pos.x = home.x + sin(t * float(mv.get("freq", 2.0))) * float(mv.get("amp", 4.0))
		"dive":
			if pos.y < -4.0 or home == Vector2.INF:
				pos.y += sp * dt
				if home != Vector2.INF: pos.x = move_toward(pos.x, mark().x, float(mv.get("turn", 2.0)) * dt)
			else: pos.y += sp * 1.7 * dt
		"swoop":
			if pos.y < -3.0 and home != Vector2.INF: pos += Vector2(side * sp * 0.25, sp) * dt
			else:
				home = Vector2.INF
				bank += dt
				pos += Vector2(side * sp * 1.1, sp * maxf(-0.9, 0.6 - bank)) * dt
				if pos.y < -13.0: pos.y -= 9.0 * dt
				if pos.y < -18.0: leave()
		"hover":
			var y := float(mv.get("y", -7.0))
			var stay := float(mv.get("stay", 9.0))
			if t < stay:
				pos.y += clampf((y - pos.y) * 2.0, -sp, sp) * dt
				if pos.y > y - 3.0: pos.x = clampf(home.x + sin((t + seed_t) * 0.8) * float(mv.get("drift", 3.0)), -14.0, 14.0) if t > 60.0 else move_toward(pos.x, clampf(home.x + sin(t * 0.9 + seed_t) * float(mv.get("drift", 3.0)), -14.0, 14.0), 4.0 * dt)
				for e in m.enemies:      # hovering neighbours keep apart
					if e != self and not e.dead and e.boss == null and e.mv.type == "hover" and absf(e.pos.y - pos.y) < r + e.r and absf(e.pos.x - pos.x) < r + e.r:
						home.x += (1.0 if pos.x > e.pos.x or (pos.x == e.pos.x and seed_t > e.seed_t) else -1.0) * 3.0 * dt
						pos.x += (1.0 if pos.x > e.pos.x or (pos.x == e.pos.x and seed_t > e.seed_t) else -1.0) * 3.0 * dt
			else: pos.y += sp * dt
		"chase", "kamikaze":
			var foe := mark()
			var want := (foe - pos).angle()
			if t < 0.1: bank = PI / 2.0
			if pos.y < foe.y - 1.0: at.x = rotate_toward(at.x if t > 0.1 else PI / 2.0, want, float(mv.get("turn", 1.2)) * dt)
			pos += Vector2.from_angle(at.x) * sp * (1.0 + (t * 0.35 if mv.type == "kamikaze" else 0.0)) * dt
		"strafe":
			var y2 := float(mv.get("y", -6.0))
			pos.x += side * sp * dt
			pos.y = lerpf(pos.y, y2 + sin(t * 2.0) * 0.8, minf(1.0, dt * 3.0))
		"orbit":
			var rad := float(mv.get("rad", 5.0))
			var c := Vector2(home.x * 0.5, float(mv.get("y", -5.0)))
			var a := t * sp / rad + seed_t
			if t < float(mv.get("stay", 10.0)): pos = pos.move_toward(c + Vector2.from_angle(a) * rad, sp * 1.6 * dt)
			else: pos.y += sp * 1.3 * dt
		"path":
			var pts: Array = mv.points
			var u := t / float(mv.get("dur", 6.0)) * (pts.size() - 1)
			var i := int(u)
			if i >= pts.size() - 1:
				leave()
				return
			var g := func(k): 
				var q = pts[clampi(k, 0, pts.size() - 1)]
				return Vector2(float(q[0]) * (side if mv.get("mirror", false) else 1.0), q[1])
			pos = g.call(i).cubic_interpolate(g.call(i + 1), g.call(i - 1), g.call(i + 2), u - i)
		"flyby":       # across the screen from the side
			pos.x += side * sp * dt
			pos.y = float(mv.get("y", -6.0)) + sin(t * 1.7 + home.x) * 1.4
		"rise":        # from behind: overtakes, turns round, comes back from the front
			if at.y == 0.0:
				pos.y -= sp * dt * clampf((pos.y - float(mv.y)) * 0.4 + 0.15, 0.15, 1.0)
				pos.x += sin(t * 3.0) * 1.2 * dt
				if pos.y < float(mv.y) + 0.4: at.y = 1.0
			else:
				at.y = minf(3.0, at.y + dt)
				pos.y += sp * 0.75 * (at.y - 1.0) * 0.5 * dt
				pos.x = move_toward(pos.x, mark().x, 1.5 * dt)
		"hold": pass
		_: pos.y += sp * dt

# ---------- guns ----------
func _guns(dt: float) -> void:
	for i in guns.size():
		var g: Dictionary = guns[i]
		var b: Array = gb[i]
		gphase[i] += float(g.get("spin", 0.0)) * dt
		if b[0] > 0:
			b[1] -= dt
			if b[1] <= 0.0:
				b[0] -= 1
				b[1] = float(g.get("gap", 0.12))
				_fire(g, i, b)
		gt[i] -= dt * float(m.diff.fire) * rush
		if gt[i] <= 0.0:
			gt[i] = float(g.get("every", 2.0))
			b[0] = int(g.get("burst", 1))
			b[1] = 0.0
			b[2] = 0.0

func _fire(g: Dictionary, i: int, _b: Array) -> void:
	var o := Vector2(g.get("at", [0, r * 0.7])[0], g.get("at", [0, r * 0.7])[1])
	var p := pos + o
	var aim := (mark() - p).angle()
	var n := int(g.get("count", 1))
	var sp := float(g.get("speed", 9.0))
	var dmg := float(g.get("dmg", 8.0)) * float(m.diff.dmg)
	var sz := float(g.get("size", 0.36))
	var who := str(def.get("id", ""))
	var col := Skins.foe_col(g, who)
	var sk := Skins.foe(g, who)
	var sh := 10 if g.get("shape", "") == "dart" else 1
	var ac := float(g.get("accel", 0.0))
	var spread := deg_to_rad(float(g.get("spread", 30.0)))
	var snd := "eshot_small" if sz < 0.5 else "eshot_big"
	var from := m.bullets.foe.size()
	match g.type:
		"aimed":
			for k in n: m.bullets.shoot(p, aim + (0.0 if n == 1 else (float(k) / (n - 1) - 0.5) * spread), sp, dmg, sz, col, sh, ac, sk)
		"fan":
			var c := PI / 2.0 + deg_to_rad(float(g.get("angle", 0.0)) + gphase[i])
			for k in n: m.bullets.shoot(p, c + (0.0 if n == 1 else (float(k) / (n - 1) - 0.5) * spread), sp, dmg, sz, col, sh, ac, sk)
		"ring", "spiral":
			var c := deg_to_rad(gphase[i]) + (seed_t if g.type == "ring" else 0.0)
			for k in n: m.bullets.shoot(p, c + TAU * k / n, sp, dmg, sz, col, sh, ac, sk)
			if g.type == "ring": gphase[i] += 180.0 / maxf(1, n)
		"rain":
			for k in n: m.bullets.shoot(p + Vector2(randf_range(-0.5, 0.5) * float(g.get("width", 6.0)), 0), PI / 2.0 + randf_range(-0.5, 0.5) * spread, sp * randf_range(0.8, 1.2), dmg, sz, col, sh, ac, sk)
		"wall":   # a row with one gap
			var w := float(g.get("width", 28.0))
			var hole := randi_range(1, maxi(1, n - 3))
			for k in n:
				if k == hole or k == hole + 1: continue
				m.bullets.shoot(Vector2(p.x * 0.0 + (float(k) / (n - 1) - 0.5) * w, p.y), PI / 2.0, sp, dmg, sz, col, sh, ac, sk)
		"homing":
			for k in n:
				var b := m.bullets.shoot(p, PI / 2.0 + (k - (n - 1) / 2.0) * 0.6, sp, dmg, maxf(sz, 0.45), Color("ff2a4a"), 12, ac)
				if b:
					b.turn = float(g.get("turn", 1.5))
					b.hp = float(g.get("hp", 6.0))
					b.len = 1.9
					b.wid = 1.15
			snd = "eshot_big"
		"mine":
			for k in n:
				var b := m.bullets.shoot(p + Vector2(randf_range(-1, 1) * n * 0.5, 0), PI / 2.0 + randf_range(-0.6, 0.6), sp * 0.4, dmg, maxf(sz, 0.6), Color("ff5a2a"), 4)
				if b: b.hp = float(g.get("hp", 14.0))
		"laser":
			var l := Bullets.Laser.new()
			l.owner = self
			l.at = o
			l.warn = float(g.get("warn", 0.9))
			l.dur = float(g.get("dur", 1.4))
			l.width = float(g.get("width", 0.9))
			l.sweep = float(g.get("sweep", 0.0)) * (1.0 if randf() < 0.5 or not g.get("flip", false) else -1.0)
			l.ang = rad_to_deg(aim) if g.get("aimed", false) else 90.0 + float(g.get("angle", 0.0))
			l.dmg = float(g.get("dmg", 30.0)) * float(m.diff.dmg)
			l.col = Color(g.get("color", "ff3860"))
			m.bullets.lasers.append(l)
			snd = "eshot_laser_warn"
	if g.has("way"): for k in range(from, m.bullets.foe.size()): m.bullets.foe[k].way = g.way
	Sfx.play(snd, -9.0)
	m.fx.p(Fx.FLASH, m.v3(p, 0.4), Vector3.ZERO, sz * 1.5, sz * 3.5, 0.1, col)

# ---------- damage ----------
func hurt(d: float, _p := Vector2.ZERO, knock := 0.0, cls := "") -> void:
	if dead or off: return
	if ward > 0.0:
		var k: float = WARD.get(cls, 1.0)
		m.tally.dealt += minf(ward, d * k)
		ward -= d * k
		if ward_hit <= 0.0: Sfx.play("hit_armor", -16.0, 1.7)
		ward_hit = 0.12
		if cls == "kinetic": m.teach("ward")
		if ward > 0.0: return
		d = -ward / k
		ward = 0.0
		m.fx.p(Fx.RING, m.v3(pos, 0.6), Vector3.ZERO, r * 0.8, r * 2.0 + 0.6, 0.35, Color("7ab8ff"))
		for i in 8: m.fx.p(Fx.VOXEL, m.v3(pos, 0.6), Fx.rnd3() * 9.0, 0.26, 0.05, 0.5, Color("9accff"), 0.0, 2.5, 0.0, randf_range(-9, 9))
		Sfx.play("hit_armor", -6.0, 0.7)
		if d <= 0.0: return
	if not cls.begins_with("kinetic"): d = maxf(d * 0.4, d - armor)
	if plate:
		d *= PLATE.get(cls, 1.0)
		if cls == "energy": m.teach("plate")
	elif cls == "ion": d *= 0.6
	hp -= d
	m.tally.dealt += d
	if hp > 0.0: Sfx.play("hit_metal", -14.0)
	if white == null:
		white = StandardMaterial3D.new()
		white.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		white.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
		white.albedo_color = Color(0.55, 0.5, 0.45)
		soft = white.duplicate()
		soft.albedo_color = Color(0.22, 0.18, 0.15)
	if flash < -0.06:       # pulses under steady fire instead of staying lit
		_tint(white if boss == null and not (self is Boss) and size_n() < 1.5 else soft)
		flash = 0.05
	if knock > 0.0 and boss == null and not ground: pos.y -= knock * 0.1
	if hp <= 0.0: die()

const WARD := {"energy+": 1.5, "kinetic+": 1.0, "energy": 1.5, "kinetic": 0.5, "ion": 3.0}
const PLATE := {"energy+": 1.0, "kinetic+": 1.25, "energy": 0.75, "kinetic": 1.25, "ion": 0.5}
func size_n() -> float:
	return {"s": 1.0, "m": 2.0, "l": 3.6}.get(def.get("size", "s"), 1.0)

func die() -> void:
	if dead: return
	dead = true
	m.killed(self)
	var s := size_n() * (1.0 if not def.has("blast") else 1.4)
	var c := Vector3(0, 0, m.terrain.speed) if ground else Vector3(vel.x, 0, vel.y) * 0.4
	var q := position + Vector3(0, 0.5, 0)
	m.fx.explode(q, s * (1.25 if ground else 1.0), Color(1, 0.45, 0.15), c)
	m.fx.debris(q, s, Color(def.get("color", "6a5560")), c)
	Sfx.play("boom_ground" if ground else ["boom_small", "boom_mid", "boom_big"][clampi(int(size_n()) - 1, 0, 2)], -4.0)
	m.shake(0.08 * s * s)
	if boss: Sfx.play("part_break", 1.0)
	if s >= 2.0: m.pow_text(pos, s)
	if s >= 3.5: m.slow(0.25, 0.12)
	if def.has("blast"): m.chain(self, pos, float(def.blast.r), float(def.blast.dmg))
	bury()
