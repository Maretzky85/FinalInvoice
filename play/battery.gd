class_name Battery
extends RefCounted
## The guns of an enemy: timing, bursts, and one method per "type" of shot pattern. A new pattern = a new method here.
var e: Enemy
var list := []              ## gun data, see docs/CONTRACT.md
var wait := []              ## per gun: time to the next shot
var burst := []             ## per gun: [shots left in the burst, time]
var turn := []              ## per gun: angle of patterns that rotate

## Everything a pattern needs to know about the shot that is due.
class Volley:
	var g: Dictionary
	var i := 0
	var p: Vector2
	var at: Vector2          ## muzzle, seen from the middle of the enemy
	var n := 1
	var speed := 9.0
	var dmg := 8.0
	var size := 0.36
	var col: Color
	var skin := 0
	var shape := 1
	var accel := 0.0
	var spread := 0.0
	var aim := 0.0
	func angle(k: int) -> float: return 0.0 if n == 1 else (float(k) / (n - 1) - 0.5) * spread

func _init(of: Enemy) -> void: e = of

func fit(guns: Array) -> void:
	list = guns
	wait.clear(); burst.clear(); turn.clear()
	for g in guns:
		wait.append(float(g.get("delay", randf_range(0.3, 1.0) * float(g.get("every", 2.0)))))
		burst.append([0, 0.0])
		turn.append(0.0)

func step(dt: float) -> void:
	for i in list.size():
		var g: Dictionary = list[i]
		var b: Array = burst[i]
		turn[i] += float(g.get("spin", 0.0)) * dt
		if b[0] > 0:
			b[1] -= dt
			if b[1] <= 0.0:
				b[0] -= 1
				b[1] = float(g.get("gap", 0.12))
				_fire(g, i)
		wait[i] -= dt * float(e.m.threat.fire) * e.m.crowd * e.rush
		if wait[i] <= 0.0:
			wait[i] = float(g.get("every", 2.0))
			b[0] = int(g.get("burst", 1))
			b[1] = 0.0

func _fire(g: Dictionary, i: int) -> void:
	var who := str(e.def.get("id", ""))
	var v := Volley.new()
	v.g = g
	v.i = i
	v.at = Vector2(g.get("at", [0, e.r * 0.7])[0], g.get("at", [0, e.r * 0.7])[1])
	v.p = e.pos + v.at
	v.aim = (e.mark() - v.p).angle()
	v.n = int(g.get("count", 1))
	v.speed = float(g.get("speed", 9.0))
	var force := float(e.m.threat.dmg) * float(e.m.threat.shot) / e.m.crowd
	v.dmg = float(g.get("dmg", 30.0 if g.type == "laser" else 8.0)) * force
	v.size = float(g.get("size", 0.36))
	v.col = Skins.foe_col(g, who)
	v.skin = Skins.foe(g, who)
	v.shape = 10 if g.get("shape", "") == "dart" else 1
	v.accel = float(g.get("accel", 0.0))
	v.spread = deg_to_rad(float(g.get("spread", 30.0)))
	var from := e.m.bullets.foe.size()
	call("_" + str(g.type), v)
	if g.has("way"): for k in range(from, e.m.bullets.foe.size()): e.m.bullets.foe[k].way = g.way
	Sfx.play("eshot_laser_warn" if g.type == "laser" else Skins.voice(who, g.type == "homing" or v.size >= 0.5), -9.0)
	e.m.fx.p(Fx.FLASH, e.m.v3(v.p, 0.4), Vector3.ZERO, v.size * 1.5, v.size * 3.5, 0.1, v.col)

func _shot(v: Volley, p: Vector2, angle: float, speed: float) -> void: e.m.bullets.shoot(p, angle, speed, v.dmg, v.size, v.col, v.shape, v.accel, v.skin, str(e.def.get("id", "")))

# ---------- patterns ----------
func _aimed(v: Volley) -> void: for k in v.n: _shot(v, v.p, v.aim + v.angle(k), v.speed)

func _fan(v: Volley) -> void:
	var c := PI / 2.0 + deg_to_rad(float(v.g.get("angle", 0.0)) + turn[v.i])
	for k in v.n: _shot(v, v.p, c + v.angle(k), v.speed)

func _spiral(v: Volley, more := 0.0) -> void:
	var c := deg_to_rad(turn[v.i]) + more
	for k in v.n: _shot(v, v.p, c + TAU * k / v.n, v.speed)

func _ring(v: Volley) -> void:
	_spiral(v, e.seed_t)
	turn[v.i] += 180.0 / maxf(1, v.n)

func _rain(v: Volley) -> void:
	for k in v.n: _shot(v, v.p + Vector2(randf_range(-0.5, 0.5) * float(v.g.get("width", 6.0)), 0), PI / 2.0 + randf_range(-0.5, 0.5) * v.spread, v.speed * randf_range(0.8, 1.2))

## A row with one gap.
func _wall(v: Volley) -> void:
	var w := float(v.g.get("width", 28.0))
	var hole := randi_range(1, maxi(1, v.n - 3))
	for k in v.n: if k != hole and k != hole + 1: _shot(v, Vector2((float(k) / (v.n - 1) - 0.5) * w, v.p.y), PI / 2.0, v.speed)

func _homing(v: Volley) -> void:
	for k in v.n:
		var b := e.m.bullets.shoot(v.p, PI / 2.0 + (k - (v.n - 1) / 2.0) * 0.6, v.speed, v.dmg, maxf(v.size, 0.45), Color("ff2a4a"), 12, v.accel, 0, str(e.def.get("id", "")))
		if b == null: continue
		b.turn = float(v.g.get("turn", 1.5))
		b.hp = float(v.g.get("hp", 6.0))
		b.len = 1.9
		b.wid = 1.15

func _mine(v: Volley) -> void:
	for k in v.n:
		var b := e.m.bullets.shoot(v.p + Vector2(randf_range(-1, 1) * v.n * 0.5, 0), PI / 2.0 + randf_range(-0.6, 0.6), v.speed * 0.4, v.dmg, maxf(v.size, 0.6), Color("ff5a2a"), 4, 0.0, 0, str(e.def.get("id", "")))
		if b: b.hp = float(v.g.get("hp", 14.0))

func _laser(v: Volley) -> void:
	var l := Bullets.Laser.new()
	l.owner = e
	l.at = v.at
	l.warn = float(v.g.get("warn", 0.9))
	l.dur = float(v.g.get("dur", 1.4))
	l.width = float(v.g.get("width", 0.9))
	l.sweep = float(v.g.get("sweep", 0.0)) * (1.0 if randf() < 0.5 or not v.g.get("flip", false) else -1.0)
	l.ang = rad_to_deg(v.aim) if v.g.get("aimed", false) else 90.0 + float(v.g.get("angle", 0.0))
	l.dmg = v.dmg
	l.col = Color(v.g.get("color", "ff3860"))
	e.m.bullets.lasers.append(l)
