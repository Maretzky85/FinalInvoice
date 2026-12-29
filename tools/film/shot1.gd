extends Film
## Shot 1: your ship comes down over the river and flies under the superbridge.
var ships := []
var back: OmniLight3D

func stage() -> void:
	bolts = [[3.55, 1.0], [3.72, 0.6], [3.98, 0.85]]
	sounds = [[0.02, "rain", 2.0], [0.55, "engine", 5.0], [0.85, "special_beam", -2.0], [3.75, "thunder", 4.0], [6.62, "boom_big", -4.0]]
	for k in 2:
		var p := Node3D.new()
		p.scale.y = 1.0 if k == 0 else -1.0
		add_child(p)
		var holder := Node3D.new()
		p.add_child(holder)
		var s := Kit.model("ships/sparrow")
		holder.add_child(s)
		for x in [-0.5, 0.5]:
			var fl := CylinderMesh.new()
			fl.top_radius = 0.02
			fl.bottom_radius = 0.15
			fl.height = 0.9
			put(holder, fl, Vector3(x, 0.1, 1.85), flat(Color("ffb050"), 1.8), Vector3(PI * 0.5, 0, 0)).name = "flame%d" % int(x * 2)
			glow(holder, Vector3(x, 0.1, 1.6), 1.7, Color("ff7a20"), 0.8).name = "g%d" % int(x * 2)
		ships.append([holder, s])
	back = OmniLight3D.new()
	back.light_color = Color("ff9040")
	back.omni_range = 9
	back.light_energy = 1.6
	add_child(back)

func ship_at(q: float) -> Vector3:
	var u := q - 1.0
	return Vector3(5.5 * sin(u * 1.25 + 0.4) * smoothstep(0.0, 1.0, q), 6.8 - 3.2 * smoothstep(0.2, 2.2, u) + 0.25 * sin(q * 2.3), 6.0 - 28.0 * u - 0.55 * u * u)

func pose() -> void:
	var p := ship_at(t)
	var v := (ship_at(t + 0.03) - ship_at(t - 0.03)) / 0.06
	var ac := (ship_at(t + 0.15).x - 2.0 * p.x + ship_at(t - 0.15).x) / 0.0225
	for s in ships:
		s[0].position = p
		s[0].basis = Basis.looking_at(v.normalized(), Vector3.UP) * Basis(Vector3.BACK, clampf(-ac * 0.075 - v.x * 0.03, -0.9, 0.9))
		for n in s[0].get_children():
			if str(n.name).begins_with("flame"): n.scale = Vector3(1, 0.85 + 0.25 * sin(t * 91.0 + n.position.x * 9.0), 1)
	back.position = p + Vector3(0, 0.7, 2.8)
	var chase := smoothstep(1.0, 2.7, t)
	var c0 := Vector3(-2.2, 2.0, 3.0 - t * 1.2)
	var lag := ship_at(t - 0.26)
	var c1 := Vector3(lag.x * 0.72, p.y + lerpf(2.6, 1.7, smoothstep(3.0, 6.0, t)), p.z + lerpf(7.6, 5.9, smoothstep(2.5, 6.0, t)))
	cam.position = c0.lerp(c1, chase)
	cam.position.z = minf(cam.position.z, c0.z)
	if t > 1.0: cam.position.z = maxf(cam.position.z, p.z + 6.0) if p.z + 6.0 < c0.z else c0.z
	var look0 := Vector3(0, 13.5, -90)
	var look1 := p + Vector3(-p.x * 0.35, 1.9, -14)
	cam.look_at(look0.lerp(look1, chase))
	cam.rotation.z += p.x * 0.012 * chase
	var sh := 0.012 * chase + 0.07 * exp(-absf(t - 1.05) * 5.0)
	cam.rotation += Vector3(sin(t * 47.0) + sin(t * 29.3), cos(t * 41.0), 0) * sh * 0.35
	cam.fov = lerpf(46.0, 62.0, chase)
	common(Vector3(0, 0, -24.0 * chase))
	black.color.a = maxf(1.0 - t / 0.5, 1.0 if t > 6.75 else 0.0)
