class_name Boss
extends Enemy
## Core + destroyable parts + phases. Each part is an Enemy in the mission's list with `boss` set.
## Data with "rival": true puts a Duelist at the controls, who then decides how it flies and takes the first hits.
var pilot: Duelist = null
var parts := {}
var phase := -1
var entering := true
var mini := false
var pt := 0.0
var dying := 0.0
var adds_t := 0.0
var add_waves := 0
const PAID_WAVES := 8
const BRACED := 0.65             ## share of the damage a boss takes during overtime: still a feast, no longer the whole meal
var charge := 0.0
var base := Vector2.ZERO
var hp_mul := 1.0
var formed := false              ## second form, from half health on
var loose := []                  ## parts that broke off and fight on their own; may hold freed ones
var finale: Finale               ## the show at the end
var bits: Shatter                ## what is left of it

func start(mission: Mission, d: Dictionary, is_mini: bool, hpm := 1.0) -> void:
	mini = is_mini
	hp_mul = hpm
	hpm *= Tuning.boss(mission.def)          # its helpers stay as they are
	setup(mission, d, Vector2(0, -24), hpm)
	mv = {"type": "hold"}
	base = Vector2(d.get("enter", [0, -7])[0], d.get("enter", [0, -7])[1])
	for q in d.get("parts", []):
		var e := Enemy.new()
		e.boss = self
		m.add_child(e)
		var dd: Dictionary = q.duplicate()
		if not dd.has("size"): dd.size = "m"
		if not dd.has("pay"): dd.pay = 60
		if q.get("turret", false) and q.has("model"):
			dd.turret = q.model
			dd.turret_y = 0.0
			dd.model = "pickups/coin"      # replaced by the turret below
		e.setup(m, dd, pos, hpm)
		if dd.has("turret") and e.body:
			e.body.queue_free()
			e.body = null
		e.at = Vector2(q.at[0], q.at[1])
		parts[q.id] = e
		m.enemies.append(e)
	if d.get("rival", false): pilot = Duelist.new(self, hpm)

func lone() -> bool: return false
func open() -> bool: return super() and not shielded()

func shielded() -> bool:
	for id in def.get("shielded_by", []):
		if parts.has(id) and not parts[id].dead: return true
	return false

func hurt(d: float, p := Vector2.ZERO, knock := 0.0, cls := "") -> void:
	if entering or dying > 0.0: return
	if m.player.fury_t > 0.0: d *= BRACED
	if pilot: d = pilot.absorb(d, cls)
	if d <= 0.0: return
	if shielded():
		if flash < -0.06:
			Sfx.play("hit_armor", -8.0)
			m.fx.p(Fx.RING, m.v3(p, 1.0), Vector3.ZERO, 0.2, 1.1, 0.25, Color("ff9a3a"))
			flash = 0.05
		return
	super(d, p, knock, cls)

func step(dt: float) -> void:
	t += dt
	pt += dt
	var old := pos
	if dying > 0.0:
		_dying(dt)
		return
	stun = maxf(0.0, stun - dt)
	if entering:
		pos = pos.move_toward(base, dt * maxf(3.0, pos.distance_to(base) * 1.6))
		if pos.distance_to(base) < 0.1:
			entering = false
			next_phase()
	else:
		if stun <= 0.0: pilot.steer(dt) if pilot else _sway(dt)
		var ph: Array = def.phases
		if phase < ph.size() - 1 and hp / hp_max <= float(ph[phase].get("until", 0.0)): next_phase()
		if not mini and not formed and pilot == null and hp / hp_max < 0.5: _second_form()
		var a = ph[phase].get("adds")
		if a:
			adds_t -= dt
			if adds_t <= 0.0:
				adds_t = float(a.every)
				add_waves += 1
				m.spawn({"unpaid": add_waves > PAID_WAVES, "spawn": a.enemy, "n": int(a.get("n", 3)), "form": a.get("form", "sides"), "hp": hp_mul})
	vel = (pos - old) / maxf(dt, 0.0001)
	off = pos.y < -16.0
	_looks(dt)
	body.rotation.z = lerpf(body.rotation.z, clampf(-vel.x * 0.02, -0.2, 0.2), dt * 3.0)
	if not entering and stun <= 0.0 and m.shooting_allowed: battery.step(dt)
	for q in parts.values():
		if q.dead: continue
		q.t += dt
		q.pos = pos + q.at
		q.off = off or entering
		q._looks(dt)
		q.position.y = float(q.def.get("height", 0.8))
		if not entering and stun <= 0.0 and m.shooting_allowed: q.battery.step(dt)
	if hp / hp_max < 0.5 and randf() < dt * 8.0:
		m.fx.p(Fx.SMOKE, position + Fx.rnd3() * r, Vector3(0, 2, 0), 0.4, 1.4, 1.2, Color(0.08, 0.06, 0.1, 0.8))
	if pilot: pilot.step(dt)

func _sway(dt: float) -> void:
	var w: Dictionary = def.phases[phase].get("move", {"type": "sway"})
	var sp := float(w.get("speed", 0.6))
	var goal := base
	match w.type:
		"sway": goal = base + Vector2(sin(pt * sp) * float(w.get("amp", 7.0)), sin(pt * sp * 2.3) * 0.7)
		"figure8": goal = base + Vector2(sin(pt * sp) * float(w.get("ax", 8.0)), sin(pt * sp * 2.0) * float(w.get("ay", 2.5)))
		"charge":
			charge += dt
			var ev := float(w.get("every", 6.0))
			goal = base + Vector2(sin(pt * sp) * float(w.get("amp", 6.0)), 0)
			if charge > ev - 0.8 and charge < ev: goal = pos + Vector2(randf_range(-0.4, 0.4), -0.15)
			elif charge >= ev and charge < ev + 1.0:
				if charge - dt < ev:
					home = Vector2(m.player.pos.x, minf(m.player.pos.y, 5.0))
					Sfx.play("boss_enter", -6.0)
				goal = home
				pos = pos.move_toward(goal, 26.0 * dt)
			elif charge > ev + 1.0: charge = 0.0
	pos = pos.move_toward(goal, maxf(4.0, pos.distance_to(goal) * 2.5) * dt)

## Half dead: up to two parts tear themselves off and hunt you, and the core gets one more attack (data: "form2").
func _second_form() -> void:
	formed = true
	var f: Dictionary = def.get("form2", {})
	var free := parts.keys().filter(func(id): return not parts[id].dead and not parts[id].battery.list.is_empty() and not id in def.get("shielded_by", []))
	free.sort_custom(func(x, y): return absf(parts[x].at.x) > absf(parts[y].at.x))
	for id in free.slice(0, 2):
		var q: Enemy = parts[id]
		parts.erase(id)
		loose.append(q)
		q.boss = null
		q.hp = clampf(q.hp, q.hp_max * 0.25, q.hp_max * 0.45)
		q.rush = 0.55
		q.t = 0.0
		q.home = Vector2(clampf(q.pos.x * 1.3, -11.0, 11.0), q.pos.y)
		q.at = Vector2.ZERO
		q.mv = {"type": "hover", "y": base.y + 4.5, "stay": 55.0, "speed": 5.0, "drift": 4.0}
		m.fx.explode(m.v3(q.pos, 1.0), 2.5)
		m.fx.p(Fx.RING, m.v3(q.pos, 0.6), Vector3.ZERO, 0.6, 5.0, 0.5, Color("ff9a3a"))
	for k in ["repair", "shield"]: m.pickups.add(k, pos + Vector2(-4.0 if k == "repair" else 4.0, 3.0))      # a fair trade
	rush = 0.75                         # more weapons, each a little slower
	battery.fit(battery.list + f.get("guns", []))
	m.bullets.clear_foe(true)
	m.shake(0.9)
	m.slow(0.25, 0.5)
	m.white(0.5, Color("ff6a3a"))
	Sfx.play("boss_enter", 2.0, 0.8)
	var glow := Elite.shine(Color("ff4a2a"), Vector2.ONE * reach * 4.0, false)
	glow.position.y = -0.6
	add_child(glow)
	m.fx.explode(position + Vector3(0, 1, 0), 6.0)
	if m.hud: m.hud.banner(f.get("name", "SECOND FORM, IN TRIPLICATE"), 2.4, Color("ff7a3a"))
	if f.has("say"): m.say(f.say, def.get("who", "boss"), def.name)

func next_phase() -> void:
	phase += 1
	pt = 0.0
	charge = 0.0
	adds_t = 1.5
	var ph: Dictionary = def.phases[phase]
	battery.fit(ph.get("guns", []) + (def.get("form2", {}).get("guns", []) if formed else []))
	m.bullets.lasers = m.bullets.lasers.filter(func(l): return l.owner != self)
	if phase > 0:
		m.bullets.clear_foe(true)
		Sfx.play("boss_phase")
		m.shake(0.6)
		m.slow(0.3, 0.25)
		m.fx.explode(position + Vector3(0, 1, 0), 5.0)
	if ph.has("say"): m.say(ph.say, def.get("who", "boss"), def.name)

func die() -> void:
	if dying > 0.0: return
	dying = 0.001
	m.bullets.clear_foe(true)
	for q in parts.values():
		if not q.dead: q.die()
	for q in loose: if is_instance_valid(q) and not q.dead: q.die()      # those that fell long ago are freed already (Mission.graves)
	bits = Shatter.new()
	m.add_child(bits)
	bits.begin(m, body, def.model)
	m.wrecks.append(bits)
	finale = Finale.new(self)
	m.boss_dying(self)

func _dying(dt: float) -> void:
	var a := int(dying * (7.0 if mini else 9.0))
	dying += dt
	pos += Vector2(sin(dying * 40.0) * 0.06, dt * 0.7)
	place()
	body.rotation.z = sin(dying * 3.0) * 0.12
	var total := 1.3 if mini else 2.8
	bits.follow(body)
	finale.step(dt, total - dying)
	if int(dying * (7.0 if mini else 9.0)) != a:
		var o := Fx.rnd3() * reach * 0.8
		m.fx.explode(position + o + Vector3(0, 1, 0), randf_range(1.5, 3.5))
		m.fx.debris(position + o, 1.5, Color("7a6470"))
		Sfx.play(["boom_mid", "boom_big"].pick_random(), -3.0)
		m.shake(0.35)
		if bits.left() > (total - dying) * (3.0 if mini else 2.6): bits.drop()
		if m.pows and randf() < 0.4: m.pows.add("l", pos + Vector2(o.x, o.z), 3.4, 3.0)
	if dying > total:
		dead = true
		m.fx.explode(position + Vector3(0, 1, 0), 7.0 if mini else 12.0)
		m.fx.explode(position + Vector3(0, 1, 0), 4.0, Color("28e6ff"))
		for k in 3: m.fx.p(Fx.RING, position, Vector3.ZERO, 1.0, 14.0 + k * 10.0, 0.9, [Color("ff9a3a"), Color("28e6ff"), Color.WHITE][k], k * 0.12)
		m.fx.debris(position, 7.0, Color("7a6470"))
		m.shake(1.2)
		while bits.left() > 0: bits.drop(2.2)
		m.boss_dead(self)
		finale.blast()
		for q in parts.values(): m.graves.append([m.clock + 10.0, q])
		bury()
