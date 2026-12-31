class_name Player
extends Node3D
## The ship: movement, energy, shield, hull and combo-fed overtime. What it shoots with: Guns, Rack, Special.
var m: Mission
var ship := {}
var loadout := {}
var pos := Vector2(0, 14)
var vel := Vector2.ZERO
var r := 0.5
var hull := 100.0
var hull_max := 100.0
var shield := 0.0
var sh := {}                 ## shield stats
var sh_wait := 0.0
var energy := 40.0
var store := 40.0
var power := 14.0
var starved := 0.0           ## seconds since a gun could not fire at full speed
var talents := []            ## the talent of the ship and that of the module
var guns := Guns.new()
var rack: Rack              ## null without missiles
var special := Special.new()
var trail: ShipTrail
var burn_t := -1.0
var overtime := 0.0              ## 0..100
var overtime_t := 0.0
var worn: ShaderMaterial          ## soot and cracks, see Mounts
var overtime_max := 6.0
var dead := false
var wind := true
var iframe := 0.0
var safe := 0.0              ## second wind: immune to everything, lasers too
var control := false
var body: Node3D
var pods := {}
var bank := 0.0
var flash := 0.0
var input := {"move": Vector2.ZERO, "fire": false, "special": false, "overtime": false, "swap": false, "missile": false, "mode": false, "dump": false}
var slow_t := 0.0           ## glued by sticky shots
var low_t := 0.0
var gear_t := {"nova": 0.0, "surge": 0.0}      ## legendary gear: seconds until it works again
var surge := 0.0
var bubble: MeshInstance3D
var trail_col := Color("28e6ff")

func setup(mission: Mission, ship_id: String, lo: Dictionary) -> void:
	m = mission
	ship = DB.item("ships", ship_id)
	loadout = lo
	talents = [str(ship.get("talent", "")), Module.fitted()]
	hull_max = float(ship.hull)
	hull = hull_max
	body = Kit.model(ship.model)
	Paint.apply(body, Paint.current())
	trail_col = Paint.glow(Paint.current())
	Mounts.dress(body, lo)
	worn = Mounts.wear(body)
	add_child(body)
	overtime_max = 9.0 if can("overtime_plus") else 6.0
	if lo.get("generator") != null:
		var g := Arms.of(lo.generator)
		power = float(g.power) * float(ship.get("energy", 1.0))
		store = float(g.store)
		surge = float(g.get("surge", 0.0))
	energy = store
	if lo.get("shield") != null and Loadout.has_slot("shield", ship_id):
		sh = Arms.of(lo.shield)
		shield = float(sh.cap)
	guns.start(self, lo, ship_id)
	for g in guns.list:
		if not Guns.ARM.has(g.sl): continue
		var pod := Kit.model(g.w.get("model", "pods/side_drone"))
		Mounts.dress_pod(pod, g.w)
		add_child(pod)
		pod.position = Vector3(g.x, 0, 0.7)
		pods[g.sl] = pod
	if lo.get("missile") != null: rack = Rack.new(self, lo.missile)
	special.start(self, lo.get("special"))
	trail = ShipTrail.new()
	m.add_child(trail)
	bubble = MeshInstance3D.new()
	var bm := SphereMesh.new()
	bm.radius = 1.9
	bm.height = 2.2
	bm.radial_segments = 16
	bm.rings = 8
	bubble.mesh = bm
	var sm := ShaderMaterial.new()
	sm.shader = load("res://play/shield.gdshader")
	sm.render_priority = 4
	bubble.material_override = sm
	bubble.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	bubble.visible = false
	add_child(bubble)
	position = Vector3(pos.x, 0, pos.y)
	Encounters.boost(self)

func can(talent: String) -> bool: return talent in talents

# ---------- update ----------
func step(dt: float) -> void:
	if dead: return
	slow_t -= dt
	var sp := float(ship.speed) * (1.0 + m.streak.v("speed")) * (0.6 if slow_t > 0.0 else 1.0)
	if control:
		var want: Vector2 = input.move.limit_length(1.0) * sp
		vel = vel.lerp(want, 1.0 - exp(-14.0 * dt))
		pos += vel * dt
		pos = pos.clamp(Vector2(-14.6, -11.5), Vector2(14.6, 7.8))
	position = Vector3(pos.x, 0, pos.y)
	bank = lerpf(bank, clampf(-vel.x / sp, -1, 1) * 0.55, 1.0 - exp(-10.0 * dt))
	body.rotation.z = bank
	body.rotation.x = lerpf(body.rotation.x, vel.y / sp * 0.15, 1.0 - exp(-8.0 * dt))
	Kit.animate(body, dt)
	for sl in pods:
		var q: Node3D = pods[sl]
		q.position.y = sin(m.t * 3.0 + (0.0 if sl == "left" else 1.5)) * 0.15 - bank * (1.0 if sl == "left" else -1.0) * 0.9
		q.rotation.z = bank
		Kit.animate(q, dt)
	iframe -= dt
	safe -= dt
	if overtime_t > 0.0:
		overtime_t -= dt
		m.fx.p(Fx.SPARK, m.v3(pos + Vector2(randf_range(-1.3, 1.3), 1.0)), Vector3(randf_range(-2, 2), 0, 14), 0.1, 0.04, 0.3, Color("ffd23a"))
		if overtime_t <= 0.0: Sfx.play("overtime_off")
	_regen(dt)
	if control:
		if input.overtime: use_overtime()
		if input.special: special.use()
	special.cd -= dt
	if control and input.swap: guns.swap()
	if control and input.mode: guns.turn()
	guns.step(dt)
	if rack: rack.step(dt)
	special.step(dt)
	if flash > 0.0:
		flash -= dt
		if flash <= 0.0: bubble.visible = false
		else: bubble.material_override.set_shader_parameter("power", flash * 4.0)
	var harm := 1.0 - hull / hull_max
	worn.set_shader_parameter("wear", clampf((harm - 0.12) * 1.15, 0.0, 1.0))
	if harm > 0.4 and randf() < dt * 7.0 * harm: m.fx.p(Fx.SMOKE, m.v3(pos + Vector2(randf_range(-0.8, 0.8), 0.6)), Vector3(randf_range(-1, 1), 1, 7), 0.15, 0.6, 0.6, Color(0.2, 0.18, 0.24, 0.45))
	if harm > 0.55 and randf() < dt * 5.0 * harm:
		var o := Vector2(randf_range(-1.1, 1.1), randf_range(-0.8, 0.8))
		for k in 5: m.fx.p(Fx.SPARK, m.v3(pos + o, 0.4), Fx.rnd3() * 7.0 + Vector3(0, 3, 4), 0.09, 0.03, 0.3, Color("ffd27a"))
	if hull < hull_max * 0.3:
		low_t -= dt
		if low_t <= 0.0:
			low_t = 1.1
			Sfx.alert("low_hull", -3.0, false)
		if randf() < dt * 14.0: m.fx.p(Fx.SMOKE, m.v3(pos), Vector3(randf_range(-1, 1), 1, 6), 0.2, 0.8, 0.8, Color(0.1, 0.08, 0.12, 0.7))
	trail.step(dt, pos, Color("ffd23a") if overtime_t > 0.0 else trail_col)

func _regen(dt: float) -> void:
	for k in gear_t: gear_t[k] -= dt
	if surge > 0.0 and gear_t.surge <= 0.0 and m.clock > 1.0 and (starved <= 0.0 or energy < 1.0):
		gear_t.surge = surge
		guns.quirks.surge()
	sh_wait -= dt
	if not sh.is_empty() and sh_wait <= 0.0 and shield < float(sh.cap) and energy > 1.0:
		var add := minf(float(sh.regen) * dt, float(sh.cap) - shield)
		shield += add
		energy -= add * 0.5
	if ship.has("mend") and sh_wait <= 0.0 and hull < hull_max * 0.8: hull += float(ship.mend) * dt       # ships without a shield patch their hull, up to 80%
	energy = minf(store, energy + power * dt * (3.0 if overtime_t > 0.0 else 1.0) * (1.0 + m.streak.v("energy")))
	starved += dt

# ---------- overtime ----------
func use_overtime() -> void:
	if overtime < 100.0 or overtime_t > 0.0: return
	overtime = 0.0
	overtime_t = overtime_max * (1.0 + m.streak.v("overtime_time"))
	m.tally.overtime += 1
	if not m.preview: Game.p.flags["used_overtime"] = true
	m.bullets.clear_foe(true)
	m.white(0.4, Color("ffd23a"))
	m.shake(0.5)
	m.slow(0.3, 0.35)
	m.comic("OVERTIME!", pos + Vector2(0, -3), 1.7, Color("ffd23a"))
	Sfx.play("overtime_on", 2.0)
	for k in 3: m.fx.p(Fx.RING, m.v3(pos), Vector3.ZERO, 0.5, 12.0 + k * 8.0, 0.7, Color("ffd23a"), k * 0.08)

func add_overtime(n: float) -> void:
	if overtime_t > 0.0: return
	var was := overtime
	overtime = minf(100.0, overtime + n * (1.0 + m.streak.v("overtime")))
	if overtime >= 100.0 and was < 100.0:
		Sfx.play("overtime_ready")

# ---------- damage ----------
## leak: share of the damage that goes through the shield. by: whose shot it was; "ram:", "laser:" and "rule:" before it say what else.
func hurt(d: float, from: Vector2, steady := false, leak := 0.0, by := "") -> void:
	if dead or not control or m.god or safe > 0.0 or m.state == "outro" or (iframe > 0.0 and not steady): return
	m.tally.hits += 0 if steady else 1
	if m.duty and not steady: m.duty.hit()
	if overtime_t > 0.0: d *= 0.5
	d *= 1.0 - m.streak.v("armor")
	if not steady and d > shield and m.streak.block():
		iframe = 0.5
		return
	if m.box: m.box.hit(d, by, steady)
	if Recorder.me and not steady:
		Recorder.note("hit", {"at": snappedf(m.clock, 0.1), "dmg": snappedf(d, 0.1), "x": snappedf(pos.x, 0.1), "y": snappedf(pos.y, 0.1), "near": by})
	sh_wait = float(sh.get("delay", 2.0))
	if shield > 0.0:
		var a := minf(shield, d * (1.0 - leak))
		shield -= a
		d -= a
		flash = 0.25
		bubble.visible = true
		if not steady: Sfx.play("hit_shield")
		if shield <= 0.0:
			Sfx.alert("shield_down")
			m.teach("shield")
			m.shake(0.35)
			m.fx.p(Fx.RING, m.v3(pos), Vector3.ZERO, 1.0, 4.0, 0.35, Color("28e6ff"))
			if sh.has("nova") and gear_t.nova <= 0.0:
				gear_t.nova = float(sh.nova)
				guns.quirks.nova()
				return
	if d <= 0.0: return
	hull -= d
	if hull < hull_max * 0.5 and hull > 0.0 and not special.w.is_empty() and special.ammo > 0: m.teach("special")
	m.hurt_flash(clampf(d / 20.0, 0.25, 1.0))
	m.shake(clampf(d * 0.03, 0.05, 0.6))
	m.tally.break_combo()
	m.fx.sparks(m.v3(from), 8, 12.0, Color("ffb040"))
	Pad.rumble(0.3, 0.6, 0.15)
	if not steady:
		Sfx.alert("hit_hull")
		iframe = 0.12
	elif m.clock > burn_t + 0.25:      # a beam: keep saying so
		burn_t = m.clock
		Sfx.alert("hit_hull", -5.0)
	if hull <= 0.0:
		if can("second_wind") and wind:
			wind = false
			hull = hull_max * 0.25
			safe = 2.0
			m.bullets.clear_foe(true)
			m.comic("NOT YET!", pos + Vector2(0, -3), 1.6, Color("7dffb0"))
			m.slow(0.2, 0.5)
			return
		die()

func die() -> void:
	dead = true
	control = false
	visible = false
	trail.visible = false
	for k in 5: m.fx.explode(m.v3(pos) + Fx.rnd3() * 1.5, randf_range(2, 4), Color("28e6ff") if k == 0 else Color(1, 0.5, 0.1))
	m.fx.debris(m.v3(pos), 4.0, Color("5a7890"))
	Sfx.play("player_die", 2.0)
	m.shake(1.4)
	m.player_dead()

func heal(n: float) -> void: hull = minf(hull_max, hull + n)
