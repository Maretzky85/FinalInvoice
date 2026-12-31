class_name Scan
extends RefCounted
## With contraband in the hold a customs cutter may want a look inside. Three ways out: throw the goods overboard, stay out of its light until
## it gives up, or shoot it down. The flight only notes how it went (Tally.customs); core/customs.gd does the books.
const CHANCE := 0.65
const NEED := 4.0            ## seconds in the light until it knows
const PATIENCE := 17.0       ## seconds until it gives up
const SPAN := 0.15           ## half the width of the light, radians
const CALM := 1e12           ## its hull while it only looks
const REACH := 26.0
const TURN := 0.62           ## radians per second
const TEMPER := 1.5         ## seconds of steady fire until it shoots back; stray hits are forgiven
const HOLD := 0.8            ## how long the button is held to throw the goods out
const BLUE := Color("6fc8ff")
const RED := Color("ff4a5a")
var m: Mission
var at := -1.0               ## mission time of the start, < 0 = none
var phase := ""              ## "", called, scan, hostile, leaving, over
var e: Enemy
var seen := 0.0              ## 0..1
var left := PATIENCE
var ang := PI / 2.0
var held := 0.0
var anger := 0.0             ## seconds of fire so far
var _hit := 9.0              ## seconds since the last one
var lit := false
var light: MeshInstance3D
var _beep := 0.0

## Takes the place of the surprise of this mission.
func plan(mission: Mission) -> void:
	m = mission
	if Game.p.is_empty() or not Customs.watching(m.def) or (randf() > CHANCE and not m.def.has("scan") and not Customs.smuggling(m.def)): return
	at = Surprise.moment(m.def)
	if at >= 0.0: m.surprise.at = -1.0

func active() -> bool: return phase == "scan"

func step(dt: float) -> void:
	if at < 0.0 or phase == "over": return
	if m.state != "play" or not m.bosses.is_empty():      # the job is done or something larger arrives: they have to let it go
		if phase in ["scan", "hostile"]: _leave("")
	match phase:
		"": if m.t >= at and m.state == "play" and m.bosses.is_empty(): _call()
		"scan": _look(dt)
		"hostile":
			left -= dt
			_fly(m.player.pos.x * 0.5 + sin(m.clock * 0.9) * 8.0, 6.0, dt)
			if left <= 0.0: _leave("lost")
		"leaving":
			e.pos.y -= 13.0 * dt
			if e.pos.y < -18.0 and not e.dead: e.leave()
			if e.dead: phase = "over"

func _call() -> void:
	phase = "called"
	m.hud.warning("CUSTOMS PATROL\nAnything to declare?")
	Sfx.play("warn")
	m.later.append([1.8, m.spawn.bind({"spawn": "x_cutter", "hp": m.surprise.strength(), "n": 1, "x": 9.0 if m.player.pos.x < 0.0 else -9.0, "patrol": true})])

## The cutter is here (Spawner). It holds its fire until it is shot at.
func joined(en: Enemy) -> void:
	e = en
	var k: float = Region.of(m.def.get("region", "earth")).guest
	e.hp_max *= k
	e.hp = e.hp_max
	e.scale *= 1.2
	e.battery.fit([])
	e.spared = true
	e.hp = CALM
	phase = "scan"
	light = _cone()
	m.add_child(light)
	m.teach("scan")

func _look(dt: float) -> void:
	if e.dead: return
	left -= dt
	_fly(clampf(m.player.pos.x + (8.0 if m.player.pos.x < 0.0 else -8.0), -12.0, 12.0), 5.0, dt)
	if e.off: return
	var to := m.player.pos - e.pos
	ang = rotate_toward(ang, to.angle(), TURN * dt)
	lit = absf(angle_difference(ang, to.angle())) < SPAN and to.length() < REACH
	seen = clampf(seen + (dt / NEED if lit else -dt / NEED * 0.3), 0.0, 1.0)
	light.position = m.v3(e.pos, -0.6)
	light.rotation.y = -ang
	light.material_override.albedo_color = Color(BLUE.lerp(RED, seen), 0.5 if lit else 0.32)
	_beep -= dt
	if lit and _beep <= 0.0:
		_beep = lerpf(0.45, 0.14, seen)
		Sfx.play("ui_move", -3.0, 1.0 + seen)
	held = held + dt if m.player.input.get("dump", false) else 0.0
	if held >= HOLD: _dump()
	elif seen >= 1.0: _caught()
	elif _provoked(dt): _angry()
	elif left <= 0.0: _leave("lost")

## As long as it only looks, shots do no harm. They are noticed, though.
func _provoked(dt: float) -> bool:
	_hit = 0.0 if e.hp < CALM else _hit + dt
	e.hp = CALM
	anger = maxf(0.0, anger + (dt if _hit < 0.25 else -0.5 * dt))
	return anger >= TEMPER

func _fly(x: float, speed: float, dt: float) -> void:
	if e.stun > 0.0: return
	e.pos = e.pos.move_toward(Vector2(x, -6.0), (14.0 if e.pos.y < -10.0 else speed) * dt)

func _dump() -> void:
	for i in 7:
		var c := m.pickups.add("secret/salvage", m.player.pos + Vector2(randf_range(-1, 1), 1.4))
		c.vel = Vector2(randf_range(-9, 9), randf_range(9, 14))
		c.age = -9.0                                       # out of reach
	m.comic("NEVER SAW IT BEFORE!", m.player.pos + Vector2(0, -2.6), 1.1, BLUE)
	Sfx.play("crate")
	_leave("dumped")
	m.say("Clean as a whistle. Suspiciously clean. Drive safely.", "accounts", "CUSTOMS")

func _caught() -> void:
	m.hud.banner("CARGO SEIZED", 2.2, RED)
	Sfx.play("ui_deny")
	_leave("seized")
	m.say("What is this, then? We will be keeping it. You will be keeping the fine.", "accounts", "CUSTOMS")

func _angry() -> void:
	phase = "hostile"
	e.spared = false
	e.hp = e.hp_max
	left = 25.0
	_dark()
	e.battery.fit(e.def.guns)
	m.comic("THAT WAS A PUBLIC SERVANT!", e.pos + Vector2(0, 2.5), 1.1, RED)
	Sfx.play("warn")

func killed(en: Enemy) -> void:
	if en != e or phase in ["over", "leaving"]: return
	_dark()
	phase = "over"
	m.tally.customs = "shot"
	m.comic("NOTHING TO DECLARE!", e.pos + Vector2(0, -2.5), 1.3, Color("7dffb0"))
	m.pickups.drop(e.pos, 0.3)

## how: what the books will say, "" = nothing happened.
func _leave(how: String) -> void:
	_dark()
	phase = "leaving"
	m.tally.customs = how
	if e.battery: e.battery.fit([])
	if how == "lost": m.hud.banner("THEY LOST YOU", 2.0, Color("7dffb0"))

func _dark() -> void: if light: light.hide()

## A flat wedge of light along +x.
func _cone() -> MeshInstance3D:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for i in 8:
		var a := lerpf(-SPAN, SPAN, i / 8.0)
		var b := lerpf(-SPAN, SPAN, (i + 1) / 8.0)
		for q in [[0.0, a], [REACH, a], [REACH, b]]:
			st.set_color(Color(1, 1, 1, 1.0 if q[0] == 0.0 else 0.25))
			st.add_vertex(Vector3(cos(q[1]), 0.0, sin(q[1])) * float(q[0]))
	var mat := StandardMaterial3D.new()
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	mat.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
	mat.cull_mode = BaseMaterial3D.CULL_DISABLED
	mat.vertex_color_use_as_albedo = true
	mat.albedo_color = Color(BLUE, 0.2)
	var n := MeshInstance3D.new()
	n.mesh = st.commit()
	n.material_override = mat
	n.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	return n
