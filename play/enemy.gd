class_name Enemy
extends Node3D
## Anything the player can shoot, including boss parts. Behaviour comes from data (see docs/CONTRACT.md).
## Made of parts that each do one thing: Moves (how it flies), Battery (how it shoots), Armour (what a hit does), Elite (name and trait).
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
var moves := Moves.new(self)
var battery := Battery.new(self)
var armour := Armour.new(self)
var mv := {}:               ## move data; the type decides what Moves does
	set(v):
		mv = v
		moves.choose(str(v.get("type", "")))
var body: Node3D
var turret: Node3D
var flash := -1.0
var side := 1.0
var boss: Boss = null       ## set for boss parts
var at := Vector2.ZERO
var bank := 0.0
var seed_t := randf() * 10.0
var counted := true
var stun := 0.0
var cold := 0.0             ## share of its health taken by freezing shots; below 0 = immune for a moment
var elite: Elite = null     ## name, trait, glow, and a briefcase for whoever wins
var rush := 1.0             ## own rate of fire
var ill: Plague.Ill = null      ## fire, poison, viruses: play/plague.gd
var mute := 0.0             ## seconds without shooting
var hired := false          ## works for the player now
var spared := false         ## homing shots leave it alone: hitting it is up to the pilot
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
	armour.fit(d)
	hp = hp_max
	mv = d.get("move", {"type": "straight", "speed": 6})
	ground = d.get("ground", false) or str(mv.type).begins_with("ground")
	pos = p
	home = p
	side = -1.0 if p.x > 0 else 1.0
	battery.fit(d.get("guns", []))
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

## An enemy of its own: neither a boss nor a part of one.
func lone() -> bool: return boss == null

## Do the player's weapons touch it? Whoever works for him is left alone.
func solid() -> bool: return not dead and not off and not hired

## Is it worth aiming at? Homing shots do not waste themselves on the rest.
func open() -> bool: return not dead and not off and not spared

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
	if stun <= 0.0 or ground: moves.step(dt)
	if dt > 0.0: vel = (pos - old) / dt
	var rising: bool = mv.type == "rise" and at.y == 0.0
	off = pos.y < -16.0 or absf(pos.x) > 19.0 or (rising and pos.y > 11.0)
	_looks(dt)
	if elite: elite.step(dt)
	mute -= dt
	if stun <= 0.0 and mute <= 0.0 and not hired and not off and pos.y < 6.5 and m.shooting_allowed: battery.step(dt)
	if ((pos.y > 13.0 + reach and not rising) or absf(pos.x) > 25.0) and t > 1.0: leave()

func leave() -> void:
	if hired:                   # whoever works for the player is not let go without an invoice
		lay_off()
		return
	if elite and elite.again(): return
	dead = true
	bury()

## The end of a job for the player, wherever it is by then: a wreck like any other. Not hurt(), which spares what is out of the picture.
func lay_off() -> void:
	hired = false
	spared = false
	if not off: m.comic("LAID OFF!", pos, 0.9, Plague.BLUE)
	die()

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

# ---------- damage ----------
func hurt(d: float, _p := Vector2.ZERO, knock := 0.0, cls := "") -> void:
	if dead or off: return
	d = armour.absorb(d, cls)
	if d <= 0.0: return
	hp -= d
	m.tally.dealt += d
	if hp > 0.0: Sfx.play("hit_metal", -14.0)
	_flash()
	if knock > 0.0 and boss == null and not ground: pos.y -= knock * 0.1
	if hp <= 0.0: die()

## Pulses under steady fire instead of staying lit.
func _flash() -> void:
	if white == null:
		white = StandardMaterial3D.new()
		white.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		white.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
		white.albedo_color = Color(0.55, 0.5, 0.45)
		soft = white.duplicate()
		soft.albedo_color = Color(0.22, 0.18, 0.15)
	if flash >= -0.06: return
	_tint(white if lone() and size_n() < 1.5 else soft)
	flash = 0.05

func size_n() -> float:
	return {"s": 1.0, "m": 2.0, "l": 3.6}.get(def.get("size", "s"), 1.0)

func die() -> void:
	if dead: return
	dead = true
	m.killed(self)
	var s := size_n() * (1.0 if not def.has("blast") else 1.4)
	var c := Vector3(0, 0, m.terrain.speed) if ground else Vector3(vel.x, 0, vel.y) * 0.4
	var q := position + Vector3(0, 0.5, 0)
	m.wreckage.burst(def, q, s * (1.25 if ground else 1.0), c)
	Sfx.play("boom_ground" if ground else ["boom_small", "boom_mid", "boom_big"][clampi(int(size_n()) - 1, 0, 2)], -4.0)
	m.shake(0.08 * s * s)
	if boss: Sfx.play("part_break", 1.0)
	if s >= 2.0: m.pow_text(pos, s)
	if s >= 3.5: m.slow(0.25, 0.12)
	if def.has("blast"): m.chain(self, pos, float(def.blast.r), float(def.blast.dmg))
	bury()
