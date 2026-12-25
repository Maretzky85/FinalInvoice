extends SceneTree
## Renders the player's ships and pods to PNG. See tools/ship_shots.sh. Args: output dir, then model ids (default: all ships).
func _initialize() -> void: _go()

func _go() -> void:
	var a := OS.get_cmdline_user_args()
	var out: String = a[0] if a.size() else "user://"
	var K = load("res://models/kit.gd")
	var ids: Array = Array(a.slice(1))
	if ids.is_empty(): ids = ["ships/sparrow", "ships/pickpocket", "ships/mule", "ships/stiletto", "ships/dynamo", "ships/committee", "ships/bottomline"]
	root.size = Vector2i(1500, 750)
	var w := Node3D.new()
	root.add_child(w)
	var env := WorldEnvironment.new()
	env.environment = Environment.new()
	env.environment.background_mode = Environment.BG_COLOR
	env.environment.background_color = Color("24324a")
	env.environment.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.environment.ambient_light_color = Color("8fa8d0")
	env.environment.ambient_light_energy = 0.55
	w.add_child(env)
	var sun := DirectionalLight3D.new()
	sun.light_color = Color("fff0d8")
	sun.light_energy = 1.25
	w.add_child(sun)
	sun.look_at_from_position(Vector3.ZERO, Vector3(-0.5, -1.0, -0.35))
	var cam := Camera3D.new()
	cam.projection = Camera3D.PROJECTION_ORTHOGONAL
	cam.size = 4.4
	w.add_child(cam)
	cam.look_at_from_position(Vector3(0, 20, 6), Vector3.ZERO)
	for id in ids:
		# left: as in the game (big + actual size), right: hangar view
		var n = K.model(id)
		n.position = Vector3(-2.2, 0, 0)
		w.add_child(n)
		var s = K.model(id)
		s.scale = Vector3.ONE * 0.28
		s.position = Vector3(-3.95, 0, -1.4)
		w.add_child(s)
		var h = K.model(id)
		h.transform = Transform3D(Basis(Vector3.RIGHT, deg_to_rad(-38)) * Basis(Vector3.UP, deg_to_rad(-140)), Vector3(2.1, 0, 0))
		h.transform.basis = Basis(Vector3.RIGHT, deg_to_rad(-42)) * Basis(Vector3.UP, deg_to_rad(-35))
		w.add_child(h)
		var tris := 0
		for c in n.get_children():
			if c is MeshInstance3D: for i in c.mesh.get_surface_count(): tris += c.mesh.surface_get_array_len(i) / 3
		for i in 3: await process_frame
		await RenderingServer.frame_post_draw
		root.get_texture().get_image().save_png("%s/%s.png" % [out, id.replace("/", "_")])
		print(id, " triangles ", tris)
		for q in [n, s, h]: q.queue_free()
	quit()
