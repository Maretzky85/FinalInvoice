class_name Special
extends RefCounted
## The special weapon and its rounds: screen clearers, gravity bombs, and beams or blades that last a while.
var pl: Player
var m: Mission
var w := {}                 ## empty = none on board
var ammo := 0
var cd := 0.0
var on := 0.0               ## time left of a lasting special
var holes := []             ## gravity bombs: {pos, t, w, acc}

func start(player: Player, part) -> void:
	pl = player
	m = pl.m
	if part == null: return
	w = Arms.of(part)
	ammo = most()

func most() -> int: return int(w.get("ammo", 1))
func reload() -> void: ammo = mini(ammo + 1, most())

func step(dt: float) -> void:
	if on > 0.0:
		on -= dt
		if w.kind == "beam": pl.guns.beam(w, 0.0, dt, pl.guns.tick("sp", w, dt))
		elif w.kind == "orbit": pl.guns.orbit(w, "sp", dt)
	_holes(dt)

func use() -> void:
	if w.is_empty() or ammo <= 0 or cd > 0.0 or on > 0.0: return
	ammo -= 1
	m.tally.specials += 1
	cd = float(w.get("cooldown", 3.0))
	Sfx.play(w.get("sfx", "special_bomb"), 2.0)
	Growth.herald(m, w)
	if not m.preview: Pad.rumble(0.4, 0.8, 0.3)
	match w.kind:
		"beam", "orbit":
			on = float(w.get("life", 2.0))
			cd += on
		"bomb":
			if w.has("stop"):
				m.gravity().stop(float(w.stop))
				return
			if w.has("gravity"):
				holes.append({"pos": pl.pos + Vector2(0, -1), "t": 0.0, "w": w, "acc": 0.0})
				return
			var c := Color(w.color)
			m.bullets.clear_foe(true)
			if m.terrain.props: m.terrain.props.shock(pl.pos, 22.0)
			m.white(0.55, c)
			m.shake(1.0)
			m.slow(0.35, 0.25)
			for k in 5: m.fx.p(Fx.RING, m.v3(pl.pos), Vector3.ZERO, 0.5, 14.0 + k * 7.0, 0.8, c if k % 2 else Color.WHITE, k * 0.07)
			for k in 26: m.fx.p(Fx.FIRE, m.v3(pl.pos + Vector2.from_angle(k * TAU / 26) * 2.0), m.v3(Vector2.from_angle(k * TAU / 26) * 26.0), 0.8, 2.6, 0.75, c, randf() * 0.1, 1.2)
			for e in m.enemies.duplicate():
				if e.dead or e.off: continue
				if w.has("stun"): e.stun = float(w.stun) * (1.0 if e.lone() else 0.4)
				e.hurt(float(w.dmg) * pl.guns.dmg_mul(), e.pos)
				if randf() < 0.6: m.fx.explode(m.v3(e.pos, 0.5), 1.4, c)
		_: pl.guns.volley(w, 0.0)

func _holes(dt: float) -> void:
	for h in holes:
		var w: Dictionary = h.w
		h.t += dt
		var rad := float(w.splash)
		if h.t < 1.0: h.pos.y -= float(w.speed) * dt
		var col := Color(w.color)
		m.fx.p(Fx.SPARK, m.v3(h.pos + Vector2.from_angle(randf() * TAU) * rad), Vector3.ZERO, 0.1, 0.05, 0.3, col)
		if randf() < dt * 20.0: m.fx.p(Fx.RING, m.v3(h.pos), Vector3.ZERO, rad, 0.2, 0.4, col)
		m.blades.append([h.pos, float(w.size) * 3.0, col, m.t, Growth.of(w)])
		m.bullets.foe = m.bullets.foe.filter(func(b): return b.pos.distance_to(h.pos) > rad * 0.5)
		h.acc += dt * float(w.rate)
		var n := int(h.acc)
		h.acc -= n
		for e in m.enemies:
			if e.dead or e.off or e.pos.distance_to(h.pos) > rad + e.r: continue
			if e.lone() and not e.ground:
				var k: float = {"s": 1.0, "m": 0.5}.get(e.def.get("size", "s"), 0.0)
				var pull: Vector2 = (h.pos - e.pos).limit_length(1.0) * float(w.gravity) * k * dt
				e.pos += pull
				e.home += pull
			if n > 0: e.hurt(float(w.dmg) * n * pl.guns.dmg_mul(), e.pos)
		if h.t > 1.0 + float(w.life):
			h.done = true
			m.blast(h.pos, rad, float(w.dmg) * 6.0, null, col)
			m.fx.explode(m.v3(h.pos), 6.0, col)
			m.shake(0.9)
			Sfx.play("boom_big")
	holes = holes.filter(func(h): return not h.has("done"))
