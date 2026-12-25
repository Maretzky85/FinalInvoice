class_name ShipTrail
extends MeshInstance3D
## Two ribbons of light behind the ship.
var pts := []
var c := Color.WHITE

func _init() -> void:
	mesh = ImmediateMesh.new()
	cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var tm := StandardMaterial3D.new()
	tm.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	tm.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	tm.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
	tm.vertex_color_use_as_albedo = true
	tm.disable_fog = true
	tm.cull_mode = BaseMaterial3D.CULL_DISABLED
	material_override = tm

func step(dt: float, pos: Vector2, col: Color) -> void:
	c = col
	for q in pts: q.y += 26.0 * dt
	pts.push_front(pos + Vector2(0, 1.2))
	while pts.size() > 2 and (pts[-1].y > pos.y + 9.0 or pts.size() > 40): pts.pop_back()

## Once per picture, however many steps were made.
func draw() -> void:
	var im: ImmediateMesh = mesh
	im.clear_surfaces()
	if pts.size() < 3: return
	for side in [-0.55, 0.55]:
		im.surface_begin(Mesh.PRIMITIVE_TRIANGLE_STRIP)
		for i in pts.size():
			var u := float(i) / (pts.size() - 1)
			var w := 0.13 * (1.0 - u) + 0.02
			im.surface_set_color(Color(c.r * 1.5, c.g * 1.5, c.b * 1.5, (1.0 - u) * 0.75))
			var q: Vector2 = pts[i]
			im.surface_add_vertex(Vector3(q.x + side - w, -0.1, q.y))
			im.surface_set_color(Color(c.r * 1.5, c.g * 1.5, c.b * 1.5, (1.0 - u) * 0.75))
			im.surface_add_vertex(Vector3(q.x + side + w, -0.1, q.y))
		im.surface_end()
