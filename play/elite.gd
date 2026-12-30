class_name Elite
extends RefCounted
## What makes one enemy special: a name, a trait (data/elites), a glow, more health and a briefcase for the player.
const NAMES := ["JOHN McCLAIM", "DOUGLAS QUOTA", "T-1040", "ROBO-CLERK", "SARAH CONDO", "ELLEN RIPOFF", "MARTIN RIGGED", "DUTCH DISCOUNT", "JOHN RAMBILL", "HANS GROSS", "IVAN DIVIDENDO", "SNAKE PLISSPEND", "INDIANA LOANS", "MARTY McFEE", "DOC BROWNOUT", "ROCKY BALANCE", "APOLLO CREDIT", "MR. MY-AGIO", "JOHNNY U-TAX", "AXEL FEELY", "FRANK DEBTIN", "JUDGE DEBT", "KEYSER SO-SUE", "TONY MONTHLY", "MAVERICK, OVERDRAWN", "GOOSE EGG", "SIMON FEENIX", "JACK BURDEN", "HUDSON, GAME OVERDUE", "BISHOP, HALF OFF", "MAD MAXIMUM", "CONAN THE BOOKKEEPER", "CLARICE STERLING", "THE TAX-ECUTIONER", "KEITH FROM AUDIT", "PETE, 40 YEARS IN"]
## Said over the wreck of one.
const LINES := ["HASTA LA INVOICE!", "YIPPEE-KI-FEE!", "CONSIDER THAT A WRITE-OFF!", "I LIED ABOUT THE DISCOUNT!", "TERMINATED. WITH NOTICE.", "SEE YOU AT THE AUDIT!", "LET OFF SOME STEAM!", "GAME OVERDUE, MAN!", "DEAD OR ALIVE, YOU'RE PAYING!", "GO AHEAD, MAKE MY PAYDAY!", "IT'S NOT PERSONAL, IT'S PERSONNEL!", "WELCOME TO THE PAYROLL, PAL!"]
var m: Mission
var e: Enemy
var kind := {}
var name := ""
var col := Color.WHITE
var call_t := 3.0
var seen := false
var rounds := 0             ## how often it came back
var glow: MeshInstance3D

static func make(mission: Mission, enemy: Enemy) -> Elite:
	var q := Elite.new()
	q.m = mission
	q.e = enemy
	q.kind = DB.all("elites").pick_random()
	q.name = NAMES.pick_random()
	q.col = Color(q.kind.color)
	q._arm()
	return q

func _arm() -> void:
	e.hp_max *= 3.0 * float(kind.get("hp", 1.0))
	e.hp = e.hp_max
	if kind.has("ward"):
		e.armour.strengthen(maxf(e.armour.ward_max * 3.0, e.hp_max * float(kind.ward)))
	e.scale *= 1.2
	e.tempo *= float(kind.get("tempo", 1.0))
	e.rush = float(kind.get("fire", 1.0))
	glow = Elite.shine(col, Vector2(e.r * 5.0, e.r * 5.0), false)
	glow.position.y = -0.4
	e.add_child(glow)

## A flat light on the battlefield: a round glow, or a beam that starts at its lower end.
static func shine(c: Color, size: Vector2, beam: bool) -> MeshInstance3D:
	var img := Image.create_empty(24, 48, false, Image.FORMAT_RGBA8)
	for y in 48:
		for x in 24:
			var u := (x + 0.5) / 12.0 - 1.0
			var v := (y + 0.5) / 48.0                    # 1 = lower end
			var a := (1.0 - absf(u)) * (0.45 + 0.55 * (1.0 - absf(u))) * v * v * minf(1.0, (1.0 - v) * 16.0) if beam else pow(maxf(0.0, 1.0 - Vector2(u, v * 2.0 - 1.0).length()), 1.4)
			img.set_pixel(x, y, Color(c, a))
	var t := ImageTexture.create_from_image(img)
	var mat := StandardMaterial3D.new()
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	mat.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
	mat.albedo_texture = t
	var q := PlaneMesh.new()
	q.size = size
	if beam: q.center_offset = Vector3(0, 0, -size.y * 0.5)
	q.material = mat
	var n := MeshInstance3D.new()
	n.mesh = q
	n.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	return n

func step(dt: float) -> void:
	if e.off: return
	if not seen:
		seen = true
		Sfx.play("lock_on", 2.0, 0.7)
		if m.hud: m.hud.banner("%s: %s" % [name, kind.name], 1.7, col)
		m.teach("ring")
	glow.scale = Vector3.ONE * (1.0 + 0.12 * sin(m.clock * 5.0))
	if randf() < dt * 12.0: m.fx.p(Fx.VOXEL, e.position + Vector3(randf_range(-e.r, e.r), 0.5, randf_range(-e.r, e.r)), Vector3(0, 2, -3), 0.18, 0.05, 0.6, col, 0.0, 1.0, 0.0, 4.0)
	if kind.has("calls") and m.shooting_allowed and m.state == "play":
		call_t -= dt
		if call_t <= 0.0:
			call_t = float(kind.calls)
			_call()

## Two small helpers of a kind that belongs to this mission.
func _call() -> void:
	var small: Array = m.def.get("events", []).filter(func(v): return v.has("spawn") and DB.item("enemies", v.spawn).get("size", "s") == "s" and not DB.item("enemies", v.spawn).get("ground", false))
	if small.is_empty(): return
	m.spawn({"spawn": small.pick_random().spawn, "n": 2, "form": "pair", "x": 5.0, "unpaid": true, "extra": true})
	m.comic("DELEGATED!", e.pos + Vector2(0, -e.r - 1.0), 0.8, col)

## It does not run away with the briefcase: twice it comes back and stays in front for a while.
func again() -> bool:
	if rounds >= 2 or m.state != "play" or not m.bosses.is_empty() or m.player.dead: return false
	rounds += 1
	e.pos = Vector2(clampf(e.pos.x, -8.0, 8.0), -17.0)
	e.home = e.pos
	e.at = Vector2.ZERO
	e.t = 0.0
	e.mv = {"type": "hover", "y": -6.0, "stay": 9.0, "speed": 7.0, "drift": 4.0}
	return true

func died() -> void:
	m.tally.feat("elite")
	if kind.has("ring"):
		for i in int(kind.ring): m.bullets.shoot(e.pos, TAU * i / float(kind.ring), 6.5, 9.0 * float(m.diff.dmg) * float(m.diff.shot), 0.4, col, 1, 0.0, 0, str(e.def.get("id", "")))
	m.fx.p(Fx.RING, m.v3(e.pos, 0.5), Vector3.ZERO, 0.5, 7.0, 0.6, col)
	m.comic(LINES.pick_random(), e.pos + Vector2(0, 2.5), 1.0, Color("ffffff"))
	m.pickups.drop(e.pos, 0.5)
