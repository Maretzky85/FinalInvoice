class_name Moves
extends RefCounted
## How an enemy flies: one method per "type" of its move data. A new way to move = a new method here, nothing else.
var e: Enemy
var way := _down

func _init(of: Enemy) -> void: e = of

func choose(type: String) -> void: way = Callable(self, "_" + type) if has_method("_" + type) else _down

func step(dt: float) -> void: way.call(dt)

func _speed() -> float: return float(e.mv.get("speed", 6.0))

func _down(dt: float) -> void: e.pos.y += _speed() * dt
func _hold(_dt: float) -> void: pass

func _ground(dt: float) -> void:
	e.gpos.y += (e.m.terrain.speed + float(e.mv.get("vy", 0.0))) * dt
	e.gpos.x += float(e.mv.get("vx", 0.0)) * e.side * dt
	e.pos = e.m.from_ground(e.gpos)

func _ground_drive(dt: float) -> void: _ground(dt)

func _sine(dt: float) -> void:
	e.pos.y += _speed() * dt
	e.pos.x = e.home.x + sin(e.t * float(e.mv.get("freq", 2.0))) * float(e.mv.get("amp", 4.0))

func _dive(dt: float) -> void:
	var sp := _speed()
	if e.pos.y < -4.0 or e.home == Vector2.INF:
		e.pos.y += sp * dt
		if e.home != Vector2.INF: e.pos.x = move_toward(e.pos.x, e.mark().x, float(e.mv.get("turn", 2.0)) * dt)
	else: e.pos.y += sp * 1.7 * dt

## Down, then round and back up at the side it came from.
func _swoop(dt: float) -> void:
	var sp := _speed()
	if e.pos.y < -3.0 and e.home != Vector2.INF: e.pos += Vector2(e.side * sp * 0.25, sp) * dt
	else:
		e.home = Vector2.INF
		e.bank += dt
		e.pos += Vector2(e.side * sp * 1.1, sp * maxf(-0.9, 0.6 - e.bank)) * dt
		if e.pos.y < -13.0: e.pos.y -= 9.0 * dt
		if e.pos.y < -18.0: e.leave()

func _hover(dt: float) -> void:
	var sp := _speed()
	var y := float(e.mv.get("y", -7.0))
	var stay := float(e.mv.get("stay", 9.0))
	if e.t < stay:
		e.pos.y += clampf((y - e.pos.y) * 2.0, -sp, sp) * dt
		if e.pos.y > y - 3.0: e.pos.x = clampf(e.home.x + sin((e.t + e.seed_t) * 0.8) * float(e.mv.get("drift", 3.0)), -14.0, 14.0) if e.t > 60.0 else move_toward(e.pos.x, clampf(e.home.x + sin(e.t * 0.9 + e.seed_t) * float(e.mv.get("drift", 3.0)), -14.0, 14.0), 4.0 * dt)
		for o in e.m.enemies:      # hovering neighbours keep apart
			if o != e and not o.dead and o.boss == null and o.mv.type == "hover" and absf(o.pos.y - e.pos.y) < e.r + o.r and absf(o.pos.x - e.pos.x) < e.r + o.r:
				e.home.x += (1.0 if e.pos.x > o.pos.x or (e.pos.x == o.pos.x and e.seed_t > o.seed_t) else -1.0) * 3.0 * dt
				e.pos.x += (1.0 if e.pos.x > o.pos.x or (e.pos.x == o.pos.x and e.seed_t > o.seed_t) else -1.0) * 3.0 * dt
	else: e.pos.y += sp * dt

func _chase(dt: float) -> void:
	var foe := e.mark()
	var want := (foe - e.pos).angle()
	if e.t < 0.1: e.bank = PI / 2.0
	if e.pos.y < foe.y - 1.0: e.at.x = rotate_toward(e.at.x if e.t > 0.1 else PI / 2.0, want, float(e.mv.get("turn", 1.2)) * dt)
	e.pos += Vector2.from_angle(e.at.x) * _speed() * (1.0 + (e.t * 0.35 if e.mv.type == "kamikaze" else 0.0)) * dt

func _kamikaze(dt: float) -> void: _chase(dt)

func _strafe(dt: float) -> void:
	var y2 := float(e.mv.get("y", -6.0))
	e.pos.x += e.side * _speed() * dt
	e.pos.y = lerpf(e.pos.y, y2 + sin(e.t * 2.0) * 0.8, minf(1.0, dt * 3.0))

func _orbit(dt: float) -> void:
	var sp := _speed()
	var rad := float(e.mv.get("rad", 5.0))
	var c := Vector2(e.home.x * 0.5, float(e.mv.get("y", -5.0)))
	var a := e.t * sp / rad + e.seed_t
	if e.t < float(e.mv.get("stay", 10.0)): e.pos = e.pos.move_toward(c + Vector2.from_angle(a) * rad, sp * 1.6 * dt)
	else: e.pos.y += sp * 1.3 * dt

func _path(dt: float) -> void:
	var pts: Array = e.mv.points
	var u := e.t / float(e.mv.get("dur", 6.0)) * (pts.size() - 1)
	var i := int(u)
	if i >= pts.size() - 1:
		e.leave()
		return
	var g := func(k): 
		var q = pts[clampi(k, 0, pts.size() - 1)]
		return Vector2(float(q[0]) * (e.side if e.mv.get("mirror", false) else 1.0), q[1])
	e.pos = g.call(i).cubic_interpolate(g.call(i + 1), g.call(i - 1), g.call(i + 2), u - i)

## Across the screen from the side.
func _flyby(dt: float) -> void:
	e.pos.x += e.side * _speed() * dt
	e.pos.y = float(e.mv.get("y", -6.0)) + sin(e.t * 1.7 + e.home.x) * 1.4

## From behind: overtakes, turns round, comes back from the front.
func _rise(dt: float) -> void:
	var sp := _speed()
	if e.at.y == 0.0:
		e.pos.y -= sp * dt * clampf((e.pos.y - float(e.mv.y)) * 0.4 + 0.15, 0.15, 1.0)
		e.pos.x += sin(e.t * 3.0) * 1.2 * dt
		if e.pos.y < float(e.mv.y) + 0.4: e.at.y = 1.0
	else:
		e.at.y = minf(3.0, e.at.y + dt)
		e.pos.y += sp * 0.75 * (e.at.y - 1.0) * 0.5 * dt
		e.pos.x = move_toward(e.pos.x, e.mark().x, 1.5 * dt)
