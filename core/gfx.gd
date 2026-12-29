extends CanvasLayer
## Graphics level (high / medium / low, or auto: starts high and steps down when a mission runs below 50 fps) and the FPS counter.
const LEVELS := ["auto", "high", "medium", "low"]
var auto_level := 0          ## 0 high, 1 medium, 2 low
var slow := 0.0
var seen := 0.0
var label: Label

func _ready() -> void:
	layer = 100
	process_mode = Node.PROCESS_MODE_ALWAYS
	label = Label.new()
	label.position = Vector2(12, 6)
	label.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	label.add_theme_font_size_override("font_size", 26)
	label.add_theme_constant_override("outline_size", 8)
	label.add_theme_color_override("font_outline_color", Color.BLACK)
	add_child(label)
	apply()

## Which graphics card draws this, in words: the built-in one of a laptop has no model number, only "Radeon Graphics".
static func card() -> String:
	var n := RenderingServer.get_video_adapter_name().get_slice("(", 0).strip_edges()
	if n.ends_with("Radeon Graphics") or (n.contains("Intel") and not n.contains("Arc")): return "WEAK built-in card"
	return n.replace("AMD ", "").replace("NVIDIA ", "").replace("/PCIe/SSE2", "")

func level() -> int:
	return {"high": 0, "medium": 1, "low": 2}.get(Game.settings.get("quality", "auto"), auto_level)

func apply() -> void:
	var l := level()
	var v := get_viewport()
	v.msaa_3d = [Viewport.MSAA_4X, Viewport.MSAA_2X, Viewport.MSAA_DISABLED][l]
	v.scaling_3d_scale = minf(1.0, [9999.0, 1080.0, 810.0][l] / maxf(1.0, DisplayServer.window_get_size().y))          # lines of the picture: 1440 are almost twice the work of 1080
	RenderingServer.directional_shadow_atlas_set_size([2048, 1024, 1024][l], true)
	label.visible = Game.settings.get("fps", false)
	var m = Game.screen
	if m is Mission: mission(m)

## Called by a mission when a scene is ready.
func mission(m: Mission) -> void:
	var l := level()
	m.stage.env.glow_enabled = l < 2
	m.stage.sun.shadow_enabled = l < 2 and not m.preview
	if m.terrain and m.terrain.layers: m.terrain.layers.visible = l < 2
	if m.terrain and m.terrain.far: m.terrain.far.visible = l < 2
	if m.stage.weather and m.stage.weather.sheet: m.stage.weather.sheet.visible = l < 2

func _process(dt: float) -> void:
	if label.visible:
		# in flight the corner at the top is free, everywhere else the one at the bottom right
		label.position = Vector2(12, 6) if Game.screen is Mission else get_viewport().get_visible_rect().size - label.size - Vector2(16, 10)
		label.modulate.a = 0.0 if get_tree().get_nodes_in_group("receipt").any(func(r): return r.is_visible_in_tree()) else 1.0
		label.text = "%d fps  %s  %s" % [Engine.get_frames_per_second(), ["high", "medium", "low"][level()], card()]
	var m = Game.screen
	if not m is Mission or m.manual or get_tree().paused or Game.settings.get("quality", "auto") != "auto" or auto_level >= 2:
		seen = 0.0
		return
	seen += dt
	if seen < 3.0: return
	slow = maxf(0.0, slow + (dt if dt > 1.0 / 50.0 else -dt))
	if slow > 2.5:
		slow = 0.0
		seen = 0.0
		auto_level += 1
		apply()
