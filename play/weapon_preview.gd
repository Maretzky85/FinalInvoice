class_name WeaponPreview
extends Control
## Shows a part in action: the player's ship fires at dummies in a small viewport. show_part(id, lvl); "" shows the current loadout.
var vp: SubViewport
var m: Mission
var pick := ""

func _init() -> void:
	clip_contents = true
	mouse_filter = MOUSE_FILTER_IGNORE

func _ready() -> void:
	var c := SubViewportContainer.new()
	c.stretch = true
	c.set_anchors_and_offsets_preset(PRESET_FULL_RECT)
	c.mouse_filter = MOUSE_FILTER_IGNORE
	add_child(c)
	vp = SubViewport.new()
	vp.own_world_3d = true
	vp.msaa_3d = Viewport.MSAA_2X
	vp.render_target_update_mode = SubViewport.UPDATE_WHEN_VISIBLE
	c.add_child(vp)
	if pick != "" : show_part(pick, _lvl, _cl, _mods)

var _lvl := 1
var _cl := ""
var _mods := {}
func show_part(id: String, lvl: int, clause := "", mods := {}) -> void:
	_mods = mods
	pick = id
	_cl = clause
	_lvl = lvl
	if vp == null: return
	if m: m.queue_free()
	m = PreviewMission.new()
	m.preview = true
	m.fov = 30.0 if size.y >= size.x else 58.0      # a low picture needs a wider view to keep the ship in it
	m.def = {"region": "earth"}
	var part: Dictionary = DB.part(id) if id != "" else {}
	var lo := {"generator": {"id": "gen_5", "lvl": 7}}
	if id == "": lo = Game.p.loadout.duplicate()
	else:
		var sl: String = part.slot
		if sl in ["generator", "shield"]: lo = {"front": Game.p.loadout.get("front"), "generator": Game.p.loadout.get("generator"), sl: {"id": id, "lvl": lvl, "clause": clause, "mods": mods}}
		elif sl == "side":
			lo.left = {"id": id, "lvl": lvl, "clause": clause, "mods": mods}
			lo.right = {"id": id, "lvl": lvl, "clause": clause, "mods": mods}
		else: lo[sl] = {"id": id, "lvl": lvl, "clause": clause, "mods": mods}
	m.set("lo", lo)
	vp.add_child(m)

## Ends the little flight, so that a hidden preview costs nothing.
func stop() -> void:
	pick = ""
	if m: m.queue_free()
	m = null

class PreviewMission extends Mission:
	var lo := {}
	var special_t := 1.0
	var fov := 30.0
	func _ready() -> void:
		super()
		var was: Dictionary = Game.p.loadout
		player.setup(self, "sparrow" if not Game.p.has("ship") or not Game.has_slot("front") else Game.p.ship, lo)
		Game.p.loadout = was
		god = true
		player.pos = Vector2(0, 5)
		player.control = true
		stage.env.background_color = Color("0a0d1a")
		stage.cam.fov = fov
		for x in range(-5, 6): _line(Vector3(x * 4.0, -4, -10), Vector3(0.06, 0.02, 60))
		for q in [Vector2(-4.5, -7), Vector2(0, -9.5), Vector2(4.5, -7), Vector2(-3, -2.5), Vector2(4, -1.5), Vector2(0, 10)]: _dummy(q)
	func _line(p: Vector3, s: Vector3) -> void:
		var k := Kit.new()
		k.glow = true
		k.box(Vector3.ZERO, s, Color("12455a"))
		var n := k.build()
		n.position = p
		add_child(n)
	func _dummy(q: Vector2) -> void:
		var e := Enemy.new()
		add_child(e)
		e.setup(self, {"id": "dummy", "hp": 260, "r": 1.0, "pay": 0, "size": "s", "model": "pickups/crate", "move": {"type": "hold"}}, q)
		e.body.scale = Vector3.ONE * 1.6
		e.mv = {"type": "straight", "speed": 0}
		e.off = false
		enemies.append(e)
	func step(dt: float) -> void:
		if state == "intro": state = "play"
		player.pos.x = sin(clock * 0.9) * 2.5
		player.input.move = Vector2.ZERO
		player.input.fire = true
		special_t -= dt
		player.input.special = special_t <= 0.0
		player.input.missile = special_t <= 0.0 or (special_t > 2.4 and special_t < 2.45)
		if special_t <= 0.0:
			special_t = 5.0
			player.special.ammo = 9
			player.special.cd = 0.0
		Sfx.hush = true
		super(dt)
		Sfx.hush = false
	func killed(e: Enemy) -> void:
		var q := e.pos
		pending.append([1.2, func(): _dummy(q)])
	func _timeline() -> void: pass
	func shake(_n: float) -> void: pass
	func slow(_k: float, _s: float) -> void: pass
