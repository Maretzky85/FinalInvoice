class_name UiModel
extends SubViewportContainer
## Rotating 3D model (Kit id) on a neon turntable, transparent background.
var vp: SubViewport
var pivot: Node3D
var model: Node3D
var cam: Camera3D
var id := ""
var shown := ""            ## model and guns on the turntable
var spin := 0.6
var ring: MeshInstance3D
var tilt := 32.0
var fly := false           ## no turntable: hovers with its nose away from the viewer
var t := 0.0

static func make(parent: Node, r: Rect2, model_id := "") -> UiModel:
	var v := UiModel.new()
	v.position = r.position
	v.size = r.size
	parent.add_child(v)
	if model_id != "": v.show_model(model_id)
	return v

func _ready() -> void:
	stretch = true
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	vp = SubViewport.new()
	vp.own_world_3d = true
	vp.transparent_bg = true
	vp.msaa_3d = Viewport.MSAA_4X
	vp.size = Vector2i(size)
	add_child(vp)
	var we := WorldEnvironment.new()
	var env := Environment.new()
	env.background_mode = Environment.BG_CLEAR_COLOR
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = Color("8f9cd8")
	env.ambient_light_energy = 0.75
	we.environment = env
	vp.add_child(we)
	var sun := DirectionalLight3D.new()
	sun.rotation_degrees = Vector3(-50, 35, 0)
	sun.light_energy = 1.25
	vp.add_child(sun)
	cam = Camera3D.new()
	cam.fov = 32
	vp.add_child(cam)
	pivot = Node3D.new()
	vp.add_child(pivot)
	ring = MeshInstance3D.new()
	var im := ImmediateMesh.new()
	im.surface_begin(Mesh.PRIMITIVE_LINES)
	for rr in [0.72, 1.0, 1.04]:
		for i in 48:
			for j in 2: im.surface_add_vertex(Vector3(cos(TAU * (i + j) / 48.0) * rr, 0, sin(TAU * (i + j) / 48.0) * rr))
	for i in 24:
		var d := Vector3(cos(TAU * i / 24.0), 0, sin(TAU * i / 24.0))
		im.surface_add_vertex(d * 1.04)
		im.surface_add_vertex(d * 1.14)
	im.surface_end()
	ring.mesh = im
	var m := StandardMaterial3D.new()
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	m.albedo_color = Ui.CYAN
	ring.material_override = m
	vp.add_child(ring)

## lo = a loadout: the guns are bolted on. paint = id of a paint job.
func show_model(i: String, lo := {}, paint := "") -> void:
	var look := "%s %s %s" % [i, lo, paint]
	if look == shown or i == "": return
	shown = look
	id = i
	if model: model.queue_free()
	model = Kit.model(i)
	if paint != "": Paint.apply(model, paint)
	if not lo.is_empty(): Mounts.dress(model, lo)
	pivot.add_child(model)
	var box := AABB()
	var first := true
	for c in model.find_children("*", "MeshInstance3D", true, false):
		var b: AABB = c.transform * c.get_aabb()
		box = b if first else box.merge(b)
		first = false
	var rad := maxf(0.8, Vector2(box.size.x, box.size.z).length() * 0.5)
	model.position = -box.get_center()
	ring.scale = Vector3.ONE * rad * 1.08
	ring.position.y = -box.size.y * 0.5 - 0.25
	var asp := size.x / maxf(1.0, size.y)
	var dist := rad * 1.25 / tan(deg_to_rad(16.0)) / minf(1.0, asp)
	var a := deg_to_rad(tilt)
	cam.position = Vector3(0, sin(a), cos(a)) * dist
	cam.look_at(Vector3.ZERO)
	pivot.rotation.y = 0.6
	ring.visible = not fly

func _process(dt: float) -> void:
	t += dt
	if fly: pivot.rotation = Vector3(0.12 * sin(t * 1.1), 0.55 + 0.12 * sin(t * 0.5), 0.28 * sin(t * 0.8))
	elif pivot: pivot.rotation.y += dt * spin
	if ring: ring.rotation.y -= dt * 0.25
	if model: Kit.animate(model, dt)
