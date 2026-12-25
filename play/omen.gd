class_name Omen
extends MeshInstance3D
## The shadow of a boss slides over the landscape before it arrives: a silhouette of the model, seen from above, on a sheet between the roofs and the ships.
const LASTS := 2.2
var t := 0.0

func start(mission: Mission, model: String) -> void:
	var v := SubViewport.new()
	v.size = Vector2i(192, 192)
	v.own_world_3d = true
	v.transparent_bg = true
	v.render_target_update_mode = SubViewport.UPDATE_ONCE
	var n := Kit.model(model)
	var box := AABB()
	for q in n.find_children("*", "MeshInstance3D", true, false): box = box.merge(q.transform * q.mesh.get_aabb())
	var wide_as := maxf(box.size.x, box.size.z) * 1.25
	v.add_child(n)
	var c := Camera3D.new()
	c.projection = Camera3D.PROJECTION_ORTHOGONAL
	c.size = wide_as
	c.position = box.get_center() + Vector3(0, 40, 0)
	c.rotation.x = -PI / 2
	v.add_child(c)
	mission.add_child(v)
	var mat := ShaderMaterial.new()
	mat.shader = load("res://play/omen.gdshader")
	mat.render_priority = 1
	mat.set_shader_parameter("shape", v.get_texture())
	var pm := PlaneMesh.new()
	pm.size = Vector2.ONE * wide_as * 1.9
	pm.material = mat
	mesh = pm
	cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	position = Vector3(0, 0, 60)
	rotation.y = -0.16
	v.add_sibling(self)
	v.reparent(self)

func step(dt: float) -> void:
	t += dt
	position = Vector3(lerpf(-9.0, 2.0, t / LASTS), -2.6, lerpf(24.0, -36.0, t / LASTS))
	if t > LASTS: queue_free()
