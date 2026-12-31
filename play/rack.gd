class_name Rack
extends RefCounted
## Missiles: a rack of tubes that refill one by one, and a target lock.
var pl: Player
var m: Mission
var w := {}                 ## the missile (data/weapons)
var tubes := 0              ## loaded tubes
var refill := 0.0
var cd := 0.0
var lock: Enemy = null
var lock_t := 0.0           ## 0..1, 1 = locked

func _init(player: Player, part: Dictionary) -> void:
	pl = player
	m = pl.m
	w = Arms.of(part)
	fill()

func fill() -> void: tubes = int(w.rack)

func step(dt: float) -> void:
	cd -= dt
	if tubes < int(w.rack):
		refill += dt * (2.0 if pl.overtime_t > 0.0 else 1.0)
		if refill >= float(w.reload):
			refill = 0.0
			tubes += 1
			Sfx.play("mag_ready", -14.0, 0.8)
	if float(w.get("lock", 0.0)) > 0.0:
		var ok := lock != null and is_instance_valid(lock) and not lock.dead and not lock.off and lock.pos.y < pl.pos.y + 1.0 and absf(lock.pos.x - pl.pos.x) < 9.0
		if not ok:
			lock = null
			lock_t = 0.0
			var bd := 1e9
			for e in m.enemies:
				if not e.open() or e.pos.y > pl.pos.y - 1.0 or absf(e.pos.x - pl.pos.x) > 7.0: continue
				var s: float = absf(e.pos.x - pl.pos.x) + (pl.pos.y - e.pos.y) * 0.25 - e.size_n() * 2.5
				if s < bd:
					bd = s
					lock = e
		elif lock_t < 1.0:
			var was := int(lock_t * 4.0)
			lock_t += dt / float(w.lock)
			if lock_t >= 1.0: Sfx.play("lock_on", -8.0)
			elif int(lock_t * 4.0) > was and tubes > 0: Sfx.play("lock_tick", -8.0, 0.8 + 0.5 * lock_t)
	if pl.control and (pl.input.missile or (pl.input.fire and auto() and _worth_it())): launch()

## The player's choice in the outfitter: fires along with the guns.
static func auto() -> bool: return Game.p.get("flags", {}).get("auto_missile", false)

## Automatic fire waits for the lock, or for somebody straight ahead if this launcher has none.
func _worth_it() -> bool:
	if m.preview or tubes <= 0 or cd > 0.0: return false
	if float(w.get("lock", 0.0)) > 0.0: return lock_t >= 1.0
	return m.enemies.any(func(e): return not e.dead and not e.off and e.pos.y < pl.pos.y - 1.0 and absf(e.pos.x - pl.pos.x) < e.r + 0.6)

func launch() -> void:
	if cd > 0.0: return
	if tubes <= 0:
		Sfx.play("ui_deny", -8.0)
		return
	tubes -= 1
	cd = float(w.get("cooldown", 0.35))
	var full := lock_t >= 1.0
	var others := []
	if w.has("spray"):         # every missile gets a target of its own
		others = m.enemies.filter(func(e): return not e.dead and not e.off and e.pos.y < pl.pos.y)
		others.shuffle()
	var i := 0
	for s in w.shots:
		var b := pl.guns.shot(w, pl.pos + Vector2(float(s[0]), 0.2), float(s[1]), float(s[2]) * (1.5 if full else 1.0), Color(w.color))
		if not others.is_empty(): b.target = others[i % others.size()]
		elif lock != null: b.target = lock
		i += 1
	if full and not m.manual and not m.preview: Game.p.flags["used_lock"] = true
	if full: lock_t = 0.35
	Sfx.play(w.get("sfx", "shot_missile"), -9.0)
	m.shake(0.12)
	for k in 4: m.fx.p(Fx.SMOKE, m.v3(pl.pos), Vector3(randf_range(-3, 3), 0, randf_range(2, 6)), 0.3, 0.9, 0.5, Color(0.5, 0.55, 0.65, 0.5))
