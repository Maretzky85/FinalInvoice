extends Terrain
## The Founder's private ocean. Scenes: offshore (gold evening, islands of untaxed money), gala (night, neon grid water, fireworks).
## Water is one shader plane; islands, villas, palms, buoys and moored yachts are MultiMeshes. The middle stays open water.
const WATER := "shader_type spatial; render_mode unshaded, shadows_disabled;
uniform vec3 deep = vec3(0.015, 0.14, 0.19); uniform vec3 mid = vec3(0.03, 0.26, 0.31); uniform vec3 shine = vec3(0.9, 0.6, 0.25); uniform float scroll = 0.0; uniform float clock = 0.0; uniform float grid = 0.0; uniform vec3 neon = vec3(0.6, 0.3, 0.05);
varying vec2 q;
float h2(vec2 p) { return fract(sin(dot(p, vec2(127.1, 311.7))) * 43758.5); }
float ns(vec2 p) { vec2 i = floor(p); vec2 f = fract(p); f = f * f * (3.0 - 2.0 * f); return mix(mix(h2(i), h2(i + vec2(1, 0)), f.x), mix(h2(i + vec2(0, 1)), h2(i + vec2(1, 1)), f.x), f.y); }
void vertex() { q = VERTEX.xz; }
void fragment() {
	vec2 p = vec2(q.x, q.y - scroll);
	float n = ns(p * 0.16 + clock * 0.05) * 0.6 + ns(p * 0.42 - clock * 0.09) * 0.4;
	float band = smoothstep(0.42, 0.44, n) * 0.5 + smoothstep(0.6, 0.62, n) * 0.5;      // flat comic bands
	vec3 c = mix(deep, mid, band);
	float w = ns(vec2(p.x * 0.35, p.y * 1.7) + vec2(clock * 0.3, clock * 0.5));
	c += shine * smoothstep(0.80, 0.84, w) * 0.22 * smoothstep(34.0, 4.0, abs(q.x - 6.0));
	vec2 g = abs(fract(p / 4.0 + 0.5) - 0.5) * 4.0;
	float l = max(smoothstep(0.07, 0.02, g.x), smoothstep(0.07, 0.02, g.y));
	float patchy = mix(smoothstep(0.62, 0.72, ns(p * 0.05 + 9.0)), 1.0, grid);
	c += neon * l * patchy * (0.35 + 0.45 * grid);
	ALBEDO = c;
}"
var water: MeshInstance3D
var wm: ShaderMaterial
var gone := 0.0
var bobbers := []
var rockets: Node3D

func look(sc: String) -> Dictionary:
	if sc == "gala": return {"sky": Color("0c0a24"), "ambient": Color("7a70c0"), "ambient_energy": .6, "sun": Color("c8b8ff"), "sun_energy": .8, "sun_dir": Vector3(.5, -1, -.3), "fog": Color("120e30"), "fog_near": 36.0, "fog_far": 76.0, "fog_density": .6}
	return {"sky": Color("8a5040"), "ambient": Color("a08ab0"), "ambient_energy": .5, "sun": Color("ffd090"), "sun_energy": 1.1, "sun_dir": Vector3(-.9, -1, -.2), "fog": Color("8a5a48"), "fog_near": 36.0, "fog_far": 90.0, "fog_density": .3}

func change_scene(sc: String) -> void:
	if water: water.queue_free()
	bobbers.clear()
	super(sc)
	var pm := PlaneMesh.new()
	pm.size = Vector2(150, 130)
	wm = ShaderMaterial.new()
	var s := Shader.new()
	s.code = WATER
	wm.shader = s
	if sc == "gala":
		for q in [["deep", Vector3(.02, .02, .08)], ["mid", Vector3(.05, .04, .15)], ["shine", Vector3(.5, .3, .8)], ["grid", 1.0], ["neon", Vector3(.55, .3, .05)]]: wm.set_shader_parameter(q[0], q[1])
	water = MeshInstance3D.new()
	water.mesh = pm
	water.material_override = wm
	water.position = Vector3(0, GROUND - .3, -14)
	water.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(water)

func tick(dt: float) -> void:
	gone += speed * dt
	if wm:
		wm.set_shader_parameter("scroll", gone)
		wm.set_shader_parameter("clock", t)
	for b in bobbers:
		if b[0].is_inside_tree():
			b[0].position.y = b[1] + sin(t * 1.4 + b[2]) * .12
			b[0].rotation.z = sin(t * 1.1 + b[2]) * .05

# ---------- pieces ----------
static var _m := {}
static func _mesh(key: String, night := false) -> ArrayMesh:
	var id := key + str(night)
	if _m.has(id): return _m[id]
	var k := Kit.new()
	k.outline = .07
	var sand := Color("6a5a42") if not night else Color("3a3454"); var leaf := Color("2a5a3a") if not night else Color("1a3a4a"); var wall := Color("8a7e72") if not night else Color("4a4468"); var gold := Color("8a6426")
	match key:
		"palm":
			k.tube(Vector3(.1, 1.2, 0), .12, .2, 2.5, Color("5a4030"), "y", 5, Vector3(0, 0, 6))
			for i in 7:
				var a := TAU * i / 7
				k.plate([[0, -.16], [1.0, -.24], [1.9, 0], [1.0, .24], [0, .16]].map(func(q): return [q[0] * cos(a) - q[1] * sin(a), q[0] * sin(a) + q[1] * cos(a)]), 2.35, 2.5, leaf.lightened(.06 * (i % 3)), .8)
		"villa":
			k.box(Vector3(0, .6, 0), Vector3(3.4, 1.2, 2.4), wall)
			k.box(Vector3(.5, 1.5, -.2), Vector3(1.9, .8, 1.6), wall.lightened(.08))
			k.box(Vector3(0, 1.25, .0), Vector3(3.6, .12, 2.6), gold)
			k.box(Vector3(.5, 1.95, -.2), Vector3(2.1, .12, 1.8), gold)
			k.glow = true
			k.box(Vector3(-1.1, 1.33, .4), Vector3(.9, .05, 1.0), Color("0a5a64"))
			for i in 4: k.box(Vector3(-1.2 + i * .8, .6, 1.22), Vector3(.4, .5, .04), Color("8a5a18") if not night else Color("c08020"))
			k.glow = false
		"bank":            # a bank the size of a letterbox, times forty
			k.box(Vector3(0, .2, 0), Vector3(3.0, .4, 2.4), wall)
			for i in 4: k.tube(Vector3(-1.05 + i * .7, 1.0, .8), .15, .15, 1.3, wall.lightened(.12), "y", 7)
			k.box(Vector3(0, 1.0, -.3), Vector3(2.5, 1.3, 1.5), wall.darkened(.15))
			k.plate([[-1.6, 1.25], [1.6, 1.25], [1.6, -1.2], [-1.6, -1.2]], 1.65, 2.3, gold, .55)
			k.glow = true
			k.box(Vector3(0, 2.32, 0), Vector3(.5, .05, .5), Color("a06a10"))
			k.glow = false
		"boat":
			k.plate([[-.1, 3.0], [.1, 3.0], [.9, 1.2], [.9, -2.0], [-.9, -2.0], [-.9, 1.2]], -.3, .3, wall.lightened(.15), 1.0)
			k.plate([[-.6, 1.0], [.6, 1.0], [.7, -1.4], [-.7, -1.4]], .28, .9, wall, .8)
			k.plate([[-.4, .4], [.4, .4], [.45, -1.0], [-.45, -1.0]], .88, 1.05, gold, .9)
		"pile":            # money that could not find a bank
			for i in 9: k.box(Vector3((i % 3 - 1) * .62, .2 + (.3 if i == 4 else 0.0), (i / 3 - 1) * .5), Vector3(.54, .3, .42), gold.lightened(.1 * (i % 2)), Vector3(0, i * 7 % 20, 0))
		"brolly":
			k.tube(Vector3(0, .5, 0), .05, .05, 1.1, wall, "y", 4)
			for i in 6:
				var a := TAU * i / 6; var b := TAU * (i + 1) / 6
				k.solid([Vector3(0, 1.3, 0), Vector3(cos(a) * .9, .95, sin(a) * .9), Vector3(cos(b) * .9, .95, sin(b) * .9), Vector3(0, 1.0, 0)], [[0, 1, 2], [0, 1, 3], [0, 2, 3], [1, 2, 3]], Color("9a3040") if i % 2 else wall.lightened(.2))
	_m[id] = k.mesh()
	return _m[id]

func build_chunk(sc: String, r: RandomNumberGenerator, i: int) -> Node3D:
	var n := Node3D.new()
	var night := sc == "gala"
	var sand := Color("6a5a42") if not night else Color("3a3454")
	var land := Kit.new()
	land.outline = .06
	var xf := {"palm": [], "villa": [], "bank": [], "pile": [], "brolly": []}
	for s in [-1.0, 1.0]:
		for j in 2:
			if r.randf() < .18: continue
			var c := Vector3(s * r.randf_range(19.0, 27.0), 0, -r.randf_range(5.0, 11.0) - j * 15.0)
			var rad := r.randf_range(4.6, 7.0)
			land.rock(c + Vector3(0, -.5, 0), Vector3(rad * 1.12, .75, rad * .86), Color(sand.r * .75, sand.g * .85, sand.b * .9), r.randi() % 999, 11, 4)
			land.rock(c + Vector3(0, -.1, 0), Vector3(rad, .7, rad * .74), sand, r.randi() % 999, 11, 4)
			xf[["villa", "bank"][(i + j) % 2]].append(Transform3D(Basis(Vector3.UP, r.randf_range(-.5, .5)).scaled(Vector3.ONE * 1.25), c + Vector3(r.randf_range(-1, 1), .4, r.randf_range(-1, 1))))
			for k in 6:
				var a := r.randf() * TAU
				xf.palm.append(Transform3D(Basis(Vector3.UP, r.randf() * TAU).scaled(Vector3.ONE * r.randf_range(.8, 1.25)), c + Vector3(cos(a) * rad * .72, .2, sin(a) * rad * .5)))
			for k in 2:
				var a := r.randf() * TAU
				xf[["brolly", "pile"][k]].append(Transform3D(Basis(Vector3.UP, r.randf() * TAU), c + Vector3(cos(a) * rad * .55, .3, sin(a) * rad * .42)))
	# sandbars in the middle: flat, quiet, one of them a tax haven with a single letterbox
	if i % 2 == 0:
		var c := Vector3(r.randf_range(-11, 11), 0, -r.randf_range(8, 24))
		land.rock(c + Vector3(0, -.4, 0), Vector3(3.4, .55, 2.2), Color(sand.r * .8, sand.g * .85, sand.b * .85), r.randi() % 999, 10, 4)
		xf.palm.append(Transform3D(Basis(), c + Vector3(-.8, 0, 0)))
		xf.brolly.append(Transform3D(Basis(), c + Vector3(1.0, 0, .3)))
	if not land.parts[0].v.is_empty(): n.add_child(land.build())
	for k in xf:
		if not xf[k].is_empty(): scatter(n, _mesh(k, night), xf[k])
	for j in 2:
		var b := MeshInstance3D.new()
		b.mesh = _mesh("boat", night)
		var x := r.randf_range(13.0, 17.0) * (1.0 if (i + j) % 2 else -1.0)
		b.position = Vector3(x, 0, -4.0 - j * 15.0 - r.randf() * 6.0)
		b.rotation.y = r.randf() * TAU
		n.add_child(b)
		bobbers.append([b, 0.0, r.randf() * 9.0])
	return n
