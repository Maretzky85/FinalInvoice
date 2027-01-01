class_name Caches
## Models, meshes and shaders that are kept for reuse. They must be gone before the engine shuts its renderer down:
## what is left then is cleaned up in the wrong order, and the game crashed on every exit ("corrupted size vs. prev_size").
## A new `static var` that holds nodes, meshes, materials, shaders or textures belongs in this list.
const KEPT := {
	"res://models/kit.gd": ["_mat", "_glow_mat", "_ink", "_cache"], "res://models/props.gd": ["made"], "res://models/mounts.gd": ["shader"],
	"res://models/nofix.gd": ["_p"], "res://models/lost.gd": ["_p"], "res://models/queue.gd": ["_p"],
	"res://terrain/ledger.gd": ["_m", "_unit"], "res://terrain/beta.gd": ["_bm"], "res://terrain/nofix.gd": ["_shader"], "res://terrain/secret.gd": ["_m"],
	"res://terrain/queue.gd": ["_shader"], "res://terrain/rift.gd": ["_shader", "_m"], "res://terrain/sunset.gd": ["_p", "_mat"], "res://terrain/lost.gd": ["_shader"],
	"res://terrain/mars.gd": ["_flat", "_haze", "_slag", "_meshes"],
	"res://core/paint.gd": ["_mats"], "res://play/weather.gd": ["shader"], "res://play/shatter.gd": ["cuts"], "res://play/pow.gd": ["shader"], "res://play/layers.gd": ["shaders"],
	"res://play/gravity.gd": ["_shader", "_ghost_mat"], "res://play/enemy.gd": ["white", "soft"],
	"res://menus/handbook.gd": ["shot_shader"], "res://ui/theme.gd": ["_title", "_body", "_dots"]}

static func clear() -> void:
	for path in KEPT:
		if not ResourceLoader.has_cached(path): continue
		var s: Script = load(path)
		for n in KEPT[path]:
			var v = s.get(n)
			if v is Dictionary:
				for x in v.values(): _free(x)
				v.clear()
			else: s.set(n, null)

static func _free(x) -> void:
	if x is Node and is_instance_valid(x) and not x.is_inside_tree(): x.free()
	elif x is Array: for y in x: _free(y)
