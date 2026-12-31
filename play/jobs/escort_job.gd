class_name EscortJob
extends Job
## Bring the convoy ship through. Bullets and rams hurt it, and some enemies prefer it to you.
const HP := 190.0               ## in small bullets
var vip: Node3D
var pos := Vector2(0, 16)
var hp := 1.0
var hp_max := 1.0
var t := 0.0
var flash := 0.0
var last := -1.0
var said := 0
var rams := {}

func begin() -> void:
	vip = Kit.model("secret/convoy")
	m.add_child(vip)
	hp_max = HP * duty.small() * (1.6 if duty.region == "mars" else 1.0) * float({4: 1.3, 5: 1.5}.get(int(m.def.get("danger", 2)), 1.0))
	hp = hp_max
	vip.position = Vector3(0, 0, 18)

func event(e: Dictionary) -> void: if e.duty == "convoy": t = 0.0
func spawned(e: Enemy, _ev: Dictionary) -> void: if not e.ground: e.prey = randf() < 0.45
func bait() -> Vector2: return pos if vip.visible else m.player.pos

func take(c: Dictionary) -> bool:
	if c.kind == "repair" and hp > 0.0:
		hp = minf(hp_max, hp + hp_max * 0.12)
		m.comic("+BARGE", pos, 0.8, GREEN)
	return false

func close(r: Dictionary) -> void:
	r.fee = 0.0 if hp <= 0.0 else 0.5 + 0.5 * hp / hp_max
	r.job = ["Convoy ship delivered", "%d%% of it" % _percent()]

func _percent() -> int: return int(ceil(100.0 * maxf(0.0, hp) / hp_max))
func objective() -> Array: return ["CONVOY SHIP", "%d%%" % _percent(), GREEN if hp > hp_max * 0.35 else RED, hp / hp_max] if vip else []

func paint(_W: float, blink: bool) -> void:
	if vip == null or not vip.visible or t <= 1.0: return
	var s := duty.spot(vip.position + Vector3(0, 0, -4.4))
	duty.bar(Rect2(s.x - 70, s.y - 12, 140, 10), hp / hp_max, GREEN if hp > hp_max * 0.35 or blink else RED)

func step(dt: float, playing: bool) -> void:
	if vip == null or not vip.visible: return
	t += dt
	flash -= dt
	if m.state == "outro" and m.st > 1.6: pos.y -= dt * 26.0 * (m.st - 1.6)
	else:
		var goal := Vector2(sin(t * 0.33) * 7.0, 0.6 + sin(t * 0.5) * 0.8)
		pos = pos.lerp(goal, 1.0 - exp(-dt * (0.9 if t < 4.0 else 2.0)))
	vip.rotation.z = lerpf(vip.rotation.z, -cos(t * 0.33) * 0.12, dt * 3.0)
	vip.position = m.v3(pos, -2.4)       # below the ships, so that nobody hides behind the pig
	Kit.animate(vip, dt)
	if hp < hp_max * 0.6 and randf() < dt * (20.0 if hp < hp_max * 0.3 else 8.0):
		m.fx.p(Fx.SMOKE, vip.position + Fx.rnd3() * 1.5, Vector3(0, 2, 5), 0.4, 1.5, 1.1, Color(0.1, 0.08, 0.12, 0.7))
	if not playing: return
	var got := m.bullets.near(pos, 4.1).filter(func(b): return absf(b.pos.x - pos.x) < 2.6 and _touches(b.pos, b.r))      # 4.1: from the middle to the ends
	for b in got: _hurt(b.dmg, b.pos)
	m.bullets.remove(got)
	for e in m.enemies:
		if e.dead or e.off or e.ground or not e.lone() or not _touches(e.pos, e.r * 0.8) or m.clock - float(rams.get(e, -9.0)) < 0.7: continue
		rams[e] = m.clock
		_hurt(duty.small() * (2.0 if e.size_n() < 1.5 else 3.0), e.pos)
		if e.size_n() < 1.5: e.hurt(e.hp_max * 3.0, e.pos)

func _touches(p: Vector2, r: float) -> bool:
	for c in [-2.6, 0.0, 2.4]:
		if p.distance_to(pos + Vector2(0, c)) < r + 1.45: return true
	return false

func _hurt(d: float, at: Vector2) -> void:
	if hp <= 0.0 or t - last < 0.2: return       # a short grace, so dense regions are not worse
	last = t
	hp -= minf(d, duty.small() * 2.0)
	m.fx.sparks(m.v3(at, 0.8), 5, 9.0, Color("7dffb0"))
	Sfx.play("hit_metal", -9.0)
	if flash < -0.4:
		flash = 0.1
		duty.pulse = 1.0
	var u := hp / hp_max
	var lines := [[0.7, "Ow! That was the canteen."], [0.45, "We have lost the pool table. Morale is going with it."], [0.2, "Three days! I had THREE DAYS!"]]
	if said < 3 and u < lines[said][0]:
		m.say(lines[said][1], "skipper")
		said += 1
	if hp <= 0.0:
		vip.visible = false
		for k in 7: m.fx.explode(vip.position + Fx.rnd3() * 2.5, randf_range(2.5, 5.0))
		m.fx.debris(vip.position, 6.0, Color("5a7890"))
		Sfx.play("boom_huge")
		m.shake(1.2)
		m.slow(0.3, 0.7)
		for k in 16: m.pickups.add("coin", pos + Vector2(randf_range(-2, 2), randf_range(-3, 3)), int(3 * Region.of(duty.region).wage))
		m.say("Well. That is the end of the pension plan. And of the pension.", "handler")
		m.wrap_up("CLIENT LOST", Color("ff5a6a"), "lose")
