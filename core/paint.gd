class_name Paint
## Paint jobs for the player's ships (data/paints): bought in any hangar, found on elites, or given for the ending. One for all ships.
## State: Game.p.flags.paint = id in use, Game.p.flags.paints = owned ids.
static var _mats := {}

static func current() -> String: return str(Game.p.get("flags", {}).get("paint", "factory")) if not Game.p.is_empty() else "factory"

static func owned(id: String) -> bool:
	if id == "factory": return true
	if DB.item("paints", id).get("how", "") == "finale" and Contracts.finished() or id == "gold" and Game.year() > 0: return true
	return id in Game.p.flags.get("paints", [])

static func own(id: String) -> void:
	if owned(id): return
	if not Game.p.flags.has("paints"): Game.p.flags.paints = []
	Game.p.flags.paints.append(id)

## Puts a paint job on, buys it first if it has to be bought. False = not possible.
static func wear(id: String) -> bool:
	if not owned(id):
		var d: Dictionary = DB.item("paints", id)
		if d.has("how") or int(Game.p.credits) < int(d.price): return false
		own(id)
		Game.pay(-int(d.price), str(d.name))
	Game.p.flags.paint = id
	Game.changed.emit()
	return true

## A mission in which elites went down may bring a paint job home. Returns its name or "".
static func find(r: Dictionary) -> String:
	if not r.win or int(r.get("feats", {}).get("elite", 0)) == 0 or randf() > 0.2: return ""
	var pool := DB.all("paints").filter(func(d): return d.get("how", "") == "found" and not owned(d.id))
	if pool.is_empty(): return ""
	var d: Dictionary = pool.pick_random()
	own(d.id)
	return d.name

## Colour of the neon lines and the engine trail.
static func glow(id: String) -> Color: return Color(DB.item("paints", id).get("glow", "28e6ff"))

## Paints a ship model. Guns that are bolted on keep their colours.
static func apply(body: Node3D, id: String) -> void:
	var d: Dictionary = DB.item("paints", id)
	if not d.has("main"): return
	if not _mats.has(id):
		var hull := ShaderMaterial.new()
		hull.shader = load("res://models/paint.gdshader")
		hull.set_shader_parameter("main_col", Color(d.main))
		hull.set_shader_parameter("second_col", Color(d.second))
		hull.set_shader_parameter("pattern", int(d.pattern))
		var neon := ShaderMaterial.new()
		neon.shader = load("res://models/paint_glow.gdshader")
		neon.set_shader_parameter("tint", Color(d.glow))
		_mats[id] = [hull, neon]
	for n in body.find_children("*", "MeshInstance3D", true, false):
		if n.name == "mounts": continue
		for i in n.mesh.get_surface_count():
			var m: Material = n.mesh.surface_get_material(i)
			if m == Kit.body_material(): n.set_surface_override_material(i, _mats[id][0])
			elif m == Kit.glow_material(): n.set_surface_override_material(i, _mats[id][1])
