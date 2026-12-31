class_name ChaseJob
extends Job
## Rob the bullion train. A wrecked wagon derails everything behind it.
var seen := 0
var trains := []

func hold() -> bool: return not trains.is_empty()

func close(r: Dictionary) -> void:
	r.fee = clampf(0.2 + 0.8 * share(seen) / 0.7, 0.0, 1.0)
	r.job = ["Wagons derailed", "%d of %d" % [got, seen]]
	if got == seen and seen > 0: r.cuts.append(["Entire train, no survivors", 0.25])

func objective() -> Array: return ["WAGONS", "%d / %d" % [got, seen], GOLD, share(seen)] if seen > 0 else []

func event(ev: Dictionary) -> void:
	if ev.duty != "train": return
	var cars := []
	for i in int(ev.n):
		var d: Dictionary = DB.item("enemies", "secret_loco" if ev.loco and i == 0 else ("secret_guard" if i % 2 else "secret_wagon"))
		var e := Enemy.new()
		m.add_child(e)
		e.setup(m, d, Vector2(0, -24 + i * 3.7), float(ev.hp))
		duty.spawned(e, {})
		e.set_meta("car", true)
		m.enemies.append(e)
		m.tally.total += 1
		cars.append(e)
	seen += cars.size()
	trains.append({"cars": cars, "t": 0.0, "stay": float(ev.stay) + (6.0 if ev.loco else 0.0), "y": -24.0, "v": 0.0})
	Sfx.play("boss_enter", -6.0, 1.3)
	m.hud.banner("END OF THE LINE" if ev.loco else "ALL ABOARD", 1.8, Color("ffd23a"))

func step(dt: float, _playing: bool) -> void:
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

func killed(e: Enemy) -> void:
	if not e.has_meta("car"): return
	got += 1
	duty.pulse = 1.0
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
