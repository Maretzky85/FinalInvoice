extends Terrain
## The privatised Moon. Scenes: craters, colony, cemetery, mine, darkside.
## Each chunk = one height-field mesh + one merged mesh with all props (stamped from prefabs) + a neon line mesh + a few movers.
const HALF := 38.0       ## half width of the height field
const STEP := 0.95
const NX := 80
const NZ := 32
var prefabs := {}        # name -> Dictionary with arrays (Kit part)
var movers := []         # [node, kind, a, b, phase]
var trains := []         # [node, x, speed]
var line_mat: ShaderMaterial
var glass: StandardMaterial3D
var beam: StandardMaterial3D

const PAL := {   # low ground, high ground, lines
	"craters": [Color("20242e"), Color("6b7180"), Color("4a3a8c")],
	"colony": [Color("2c2938"), Color("514c60"), Color("6a3a86")],
	"cemetery": [Color("222d2e"), Color("465450"), Color("2f7a66")],
	"mine": [Color("2c2b2d"), Color("5b5753"), Color("7a4a1c")],
	"darkside": [Color("0e101a"), Color("2f344a"), Color("2a2f9c")]}

func look(sc: String) -> Dictionary:
	match sc:
		"colony": return {"sky": Color("0b0916"), "ambient": Color("948fc0"), "ambient_energy": 0.5, "sun": Color("ffe6d6"), "sun_energy": 0.95, "sun_dir": Vector3(0.75, -1.0, -0.3)}
		"cemetery": return {"sky": Color("050c0d"), "ambient": Color("76a29c"), "ambient_energy": 0.5, "sun": Color("d2ffe6"), "sun_energy": 0.8, "sun_dir": Vector3(-1.1, -0.9, 0.35), "fog": Color("16302f"), "fog_near": 34.0, "fog_far": 62.0, "fog_density": 0.45}
		"mine": return {"sky": Color("0c0a08"), "ambient": Color("9a96a0"), "ambient_energy": 0.42, "sun": Color("ffeed6"), "sun_energy": 1.0, "sun_dir": Vector3(0.9, -0.9, -0.55)}
		"darkside": return {"sky": Color("020308"), "ambient": Color("8088c0"), "ambient_energy": 0.5, "sun": Color("a9b4f0"), "sun_energy": 0.75, "sun_dir": Vector3(-1.0, -0.6, -0.5)}
	return {"sky": Color("060912"), "ambient": Color("7d8fb8"), "ambient_energy": 0.4, "sun": Color("fff8ea"), "sun_energy": 0.88, "sun_dir": Vector3(-1.0, -0.55, -0.35)}

func change_scene(sc: String) -> void:
	movers.clear()
	for q in trains: q[0].queue_free()
	trains.clear()
	super(sc)
	if sc in ["colony", "mine"]:
		for q in [[-19.0, 15.0], [-19.0, 15.0], [19.0, -9.0]]:
			var n := _train(sc)
			add_child(n)
			n.position = Vector3(q[0], GROUND + 2.6, -60.0 - trains.size() * 45.0 if q[1] > 0 else 30.0)
			trains.append([n, q[0], q[1]])

func tick(dt: float) -> void:
	for q in trains:
		var n: Node3D = q[0]
		n.position.z += (speed + float(q[2])) * dt
		if q[2] > 0.0 and n.position.z > 40.0: n.position.z = -90.0 - rng.randf() * 60.0
		elif q[2] < 0.0:
			if n.position.z < -75.0: n.position.z = 40.0 + rng.randf() * 40.0
	for q in movers:
		var n: Node3D = q[0]
		if not n.is_inside_tree(): continue
		match q[1]:
			"spin": n.rotation.y += float(q[2]) * dt
			"sweep": n.rotation.y = float(q[4]) + sin(t * float(q[2]) + float(q[4])) * float(q[3])
			"slide": n.position.x = float(q[4]) + sin(t * float(q[2]) + float(q[4])) * float(q[3])
			"bob": n.position.y = float(q[4]) + sin(t * float(q[2])) * float(q[3])
			"belt":
				n.position.z -= float(q[2]) * dt
				if n.position.z < -27.0: n.position.z = -4.5
			"cross":
				n.position.x += float(q[2]) * dt
				if absf(n.position.x) > 46.0: n.position.x = -signf(float(q[2])) * 46.0

# ---------- mesh plumbing ----------
func pre(name: String) -> Dictionary:
	if not prefabs.has(name):
		var k := Kit.new()
		call("_p_" + name, k)
		prefabs[name] = k.parts[0]
	return prefabs[name]

## Append a prefab to a chunk's Kit. Uniform scale only.
func stamp(k: Kit, name: String, p: Vector3, rot := 0.0, sc := 1.0) -> void:
	var s := pre(name)
	var d: Dictionary = k.parts[0]
	var b := Basis(Vector3.UP, rot)
	var xf := Transform3D(b.scaled(Vector3.ONE * sc), p)
	var r := Transform3D(b, Vector3.ZERO)
	for q in ["", "g"]:
		if s[q + "v"].is_empty(): continue
		d[q + "v"].append_array(xf * (s[q + "v"] as PackedVector3Array))
		d[q + "n"].append_array(r * (s[q + "n"] as PackedVector3Array))
		d[q + "c"].append_array(s[q + "c"])
		d[q + "s"].append_array(r * (s[q + "s"] as PackedVector3Array))

## Height field with craters and trenches. holes: [x, z, radius, depth, rim]. flats: [x, z, half w, half d, height]. Edges are the same in every chunk.
func _height(x: float, z: float, holes: Array, flats: Array, amp: float, ns: FastNoiseLite) -> float:
	var edge := minf(-z, LEN + z)
	var e := smoothstep(0.0, 5.0, edge)
	var h := lerpf(sin(x * 0.55) * 0.25 + sin(x * 0.21 + 2.0) * 0.3, ns.get_noise_2d(x, z) * 1.5 + ns.get_noise_2d(x * 3.1, z * 3.1) * 0.5, e) * amp
	h += smoothstep(17.0, 34.0, absf(x)) * 1.6 * amp
	for c in holes:
		var d := Vector2(x - c[0], z - c[1]).length() / float(c[2])
		if d > 1.7: continue
		if d < 1.0: h = lerpf(h, -float(c[3]) * (1.0 - pow(d, 3.0)) + float(c[4]) * pow(d, 4.0), 0.92)
		else: h += float(c[4]) * pow(1.0 - (d - 1.0) / 0.7, 2.0)
	for f in flats:
		var q := maxf(absf(x - f[0]) - float(f[2]), absf(z - f[1]) - float(f[3]))
		if q < 1.6: h = lerpf(float(f[4]), h, smoothstep(0.0, 1.6, q))
	# the seam is the same for every chunk: only full-length flats (rails) touch it
	var s := (sin(x * 0.55) * 0.25 + sin(x * 0.21 + 2.0) * 0.3 + smoothstep(17.0, 34.0, absf(x)) * 1.6) * amp
	for f in flats:
		if f[3] > 16.0: s = lerpf(float(f[4]), s, smoothstep(0.0, 1.6, absf(x - f[0]) - float(f[2])))
	return lerpf(s, h, smoothstep(0.0, 2.5, edge))

## patch: neon grid rectangles [x, z, half w, half d].
func _ground(root: Node3D, sc: String, r: RandomNumberGenerator, holes: Array, flats: Array, patches: Array, amp := 1.0) -> Callable:
	var ns := FastNoiseLite.new()
	ns.seed = r.randi() % 100000
	ns.frequency = 0.06
	var lo: Color = PAL[sc][0]
	var hi: Color = PAL[sc][1]
	var H := PackedFloat32Array()
	H.resize((NX + 1) * (NZ + 1))
	for j in NZ + 1:
		for i in NX + 1: H[j * (NX + 1) + i] = _height(-HALF + i * STEP, -LEN * j / NZ, holes, flats, amp, ns)
	var V := PackedVector3Array(); var N := PackedVector3Array(); var C := PackedColorArray()
	var dz := LEN / NZ
	for j in NZ:
		for i in NX:
			var x := -HALF + i * STEP
			var z := -j * dz
			var o := j * (NX + 1) + i
			var a := Vector3(x, H[o], z); var b := Vector3(x + STEP, H[o + 1], z)
			var c := Vector3(x + STEP, H[o + NX + 2], z - dz); var d := Vector3(x, H[o + NX + 1], z - dz)
			var m := (a.y + c.y) * 0.5
			var col := lo.lerp(hi, clampf(0.45 + m * 0.35, 0.0, 1.0)) * (0.96 + 0.08 * float(hash(Vector2i(i * 7, j * 13)) % 100) / 100.0)
			for q in patches:
				var inn: float = minf(q[2] - absf(x - q[0]), q[3] - absf(z - q[1]))
				if inn > 0.0 and (inn > 2.0 or hash(Vector2i(i / 2, j / 2)) % 100 < 45): col = col.lerp(Color("0a0c1c"), 0.7)
			col.a = 1.0
			for tri in ([[a, d, b], [b, d, c]] if (i + j) % 2 == 0 else [[a, d, c], [a, c, b]]):
				var n: Vector3 = (tri[2] - tri[0]).cross(tri[1] - tri[0]).normalized()
				for v in tri:
					V.append(v); N.append(n); C.append(col)
	var mesh := ArrayMesh.new()
	Kit._surface(mesh, V, N, C, V, Kit.body_material())
	var mi := MeshInstance3D.new()
	mi.mesh = mesh
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON
	root.add_child(mi)
	var at := func(x: float, z: float) -> float:
		var i := clampi(int((x + HALF) / STEP), 0, NX - 1)
		var j := clampi(int(-z / dz), 0, NZ - 1)
		var u := clampf((x + HALF) / STEP - i, 0, 1); var w := clampf(-z / dz - j, 0, 1)
		return lerpf(lerpf(H[j * (NX + 1) + i], H[j * (NX + 1) + i + 1], u), lerpf(H[(j + 1) * (NX + 1) + i], H[(j + 1) * (NX + 1) + i + 1], u), w)
	return at

## Flat neon ribbons lying on the ground.
class Lines:
	var v := PackedVector3Array(); var n := PackedVector3Array(); var c := PackedColorArray()
	func seg(a: Vector3, b: Vector3, w: float, col: Color) -> void:
		var s := Vector3(-(b.z - a.z), 0, b.x - a.x).normalized() * w * 0.5
		for q in [a - s, a + s, b - s, b - s, a + s, b + s]:
			v.append(q); n.append(Vector3.UP); c.append(col)
	func done(root: Node3D, mat: Material) -> void:
		if v.is_empty(): return
		var m := ArrayMesh.new()
		Kit._surface(m, v, n, c, v, mat)
		var mi := MeshInstance3D.new()
		mi.mesh = m
		mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		root.add_child(mi)

func _line_material() -> ShaderMaterial:
	if line_mat == null:
		var sh := Shader.new()
		sh.code = "shader_type spatial;\nrender_mode unshaded, shadows_disabled, cull_disabled;\nvoid fragment(){ ALBEDO = COLOR.rgb * (0.8 + 0.25 * sin(TIME * 1.7 + UV.x * 9.0)); }"
		line_mat = ShaderMaterial.new()
		line_mat.shader = sh
	return line_mat

func _grid(l: Lines, at: Callable, q: Array, col: Color, cell := 1.6, r: RandomNumberGenerator = null) -> void:
	var nx := int(q[2] * 2.0 / cell); var nz := int(q[3] * 2.0 / cell)
	for i in nx + 1:
		for j in nz + 1:
			var x: float = q[0] - q[2] + i * cell; var z: float = q[1] - q[3] + j * cell
			var a := Vector3(x, at.call(x, z) + 0.1, z)
			# ragged border: the glitch eats outwards
			var rim := i == 0 or j == 0 or i >= nx - 1 or j >= nz - 1
			var k := col * (1.5 if (i + j) % 7 == 0 else 1.0)
			if i < nx and not (rim and r and r.randf() < 0.5): l.seg(a, Vector3(x + cell, at.call(x + cell, z) + 0.1, z), 0.07, k)
			if j < nz and not (rim and r and r.randf() < 0.5): l.seg(a, Vector3(x, at.call(x, z + cell) + 0.1, z + cell), 0.07, k)

func _poly(l: Lines, at: Callable, pts: Array, col: Color, w := 0.1, lift := 0.12) -> void:
	for i in pts.size() - 1:
		var a: Vector2 = pts[i]; var b: Vector2 = pts[i + 1]
		var n := maxi(1, int(a.distance_to(b) / 1.2))
		for k in n:
			var p := a.lerp(b, float(k) / n); var q := a.lerp(b, float(k + 1) / n)
			l.seg(Vector3(p.x, at.call(p.x, p.y) + lift, p.y), Vector3(q.x, at.call(q.x, q.y) + lift, q.y), w, col)

func _circle(l: Lines, at: Callable, x: float, z: float, rad: float, col: Color, w := 0.1, n := 20) -> void:
	var pts := []
	for i in n + 1: pts.append(Vector2(x + cos(TAU * i / n) * rad, clampf(z + sin(TAU * i / n) * rad, -LEN, 0)))
	_poly(l, at, pts, col, w)

func _mover(root: Node3D, mesh: Mesh, p: Vector3, kind: String, a: float, b := 0.0, c := 0.0, mat: Material = null) -> MeshInstance3D:
	var n := MeshInstance3D.new()
	n.mesh = mesh
	n.position = p
	if mat:
		n.material_override = mat
		n.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	root.add_child(n)
	movers.append([n, kind, a, b, c])
	return n

func pmesh(name: String) -> ArrayMesh:
	if not prefabs.has("mesh_" + name):
		var k := Kit.new()
		call("_p_" + name, k)
		prefabs["mesh_" + name] = {"m": k.mesh()}
	return prefabs["mesh_" + name].m

# ---------- chunks ----------
func build_chunk(sc: String, r: RandomNumberGenerator, i: int) -> Node3D:
	if not PAL.has(sc): sc = "craters"
	var root := Node3D.new()
	var k := Kit.new()
	k.outline = 0.06
	var l := Lines.new()
	call("_c_" + sc, root, k, l, r, i)
	var mi := MeshInstance3D.new()
	mi.mesh = k.mesh()
	root.add_child(mi)
	l.done(root, _line_material())
	return preload("res://models/thrift.gd").lean(root)

## A place away from everything in `used` ([x, z, radius]); the new one is added.
func _spot(r: RandomNumberGenerator, used: Array, rad: float, x0 := 0.0, x1 := 25.0) -> Vector2:
	for q in 40:
		var p := Vector2(r.randf_range(x0, x1) * (1.0 if r.randf() < 0.5 else -1.0), -r.randf_range(rad * 0.8, LEN - rad * 0.8))
		if not used.any(func(u): return p.distance_to(Vector2(u[0], u[1])) < rad + float(u[2])):
			used.append([p.x, p.y, rad])
			return p
	return Vector2.INF

func _rocks(k: Kit, at: Callable, r: RandomNumberGenerator, n: int, names: Array, used: Array, big := 1.0) -> void:
	for i in n:
		var x := r.randf_range(-27, 27); var z := -r.randf() * LEN
		if used.any(func(u): return Vector2(x, z).distance_to(Vector2(u[0], u[1])) < float(u[2]) * 0.8): continue
		var s := pow(r.randf(), 2.5) * big * (1.0 if absf(x) > 11.0 else 0.6) + 0.35
		stamp(k, names[r.randi() % names.size()], Vector3(x, at.call(x, z) - 0.1, z), r.randf() * TAU, s)

func _c_craters(root: Node3D, k: Kit, l: Lines, r: RandomNumberGenerator, i: int) -> void:
	var used := []
	var holes := []
	for q in 2:
		var rad := r.randf_range(4.2, 6.8)
		var p := _spot(r, used, rad * 1.1, 2.0, 20.0)
		if p != Vector2.INF: holes.append([p.x, p.y, rad, rad * 0.42, rad * 0.26])
	for q in 26:
		var rad := 0.7 + pow(r.randf(), 2.0) * 2.4
		var p := _spot(r, used, rad * 1.2, 0.0, 27.0)
		if p != Vector2.INF: holes.append([p.x, p.y, rad, rad * 0.45, rad * 0.32])
	var patches := [[r.randf_range(-12, 12), -16.0, 6.4, 6.4]] if i == 0 else []
	var at := _ground(root, "craters", r, holes, [], patches)
	for q in patches: _grid(l, at, q, PAL.craters[2], 1.6, r)
	_rocks(k, at, r, 60, ["rock1", "rock2", "rock3"], [], 1.5)
	# the property market: surveyed plots, stakes, signs
	for h in holes.slice(0, 2):
		_circle(l, at, h[0], h[1], h[2] * 1.12, Color("5a4aa8") * 0.9, 0.12, 24)
		for a in 6:
			var q := Vector2(h[0], h[1]) + Vector2.from_angle(TAU * a / 6) * float(h[2]) * 1.12
			if q.y < -0.5 and q.y > -LEN + 0.5: stamp(k, "stake", Vector3(q.x, at.call(q.x, q.y), q.y))
		if absf(h[0]) > 6.0: stamp(k, "sign", Vector3(h[0], at.call(h[0], h[1]) + 0.1, h[1]), r.randf_range(-0.3, 0.3), 1.2)
	for q in 1 + i % 2:
		var x := r.randf_range(-20, 14); var z := -r.randf_range(4, 20)
		var w := r.randf_range(5, 9); var d := r.randf_range(5, 8)
		var pts := [Vector2(x, z), Vector2(x + w, z), Vector2(x + w, z - d), Vector2(x, z - d), Vector2(x, z)]
		_poly(l, at, pts, Color("4a3f92") * 0.8, 0.09)
		for p in pts.slice(0, 4): stamp(k, "stake", Vector3(p.x, at.call(p.x, p.y), p.y))
	# rover tracks
	var x0 := r.randf_range(-14, 14)
	for s in [-0.45, 0.45]:
		var pts := []
		for q in 17: pts.append(Vector2(x0 + s + sin(q * 0.42 + i) * 2.4 * smoothstep(0, 3, minf(q, 16 - q)), -q * 2.0))
		_poly(l, at, pts, Color("232a3e"), 0.26, 0.09)
	var lm := []
	match i % 3:
		0: lm = ["lander", 20.0]
		1: lm = ["solar", 17.0]
		2: lm = ["relay", 19.0]
	for q in (2 if i % 3 == 1 else 1):
		var x: float = lm[1] * (1.0 if r.randf() < 0.5 else -1.0); var z := -8.0 - q * 13.0
		stamp(k, lm[0], Vector3(x, at.call(x, z) - 0.1, z), r.randf_range(-0.4, 0.4), 1.25)

func _rails(k: Kit, x: float, neon := Color("4a2468"), y := 0.35) -> void:
	k.box(Vector3(x, y - 0.25, -LEN / 2), Vector3(2.6, 0.3, LEN), Color("26223a"))
	for j in 16: k.box(Vector3(x, y - 0.04, -j * 2.0 - 1.0), Vector3(2.9, 0.16, 0.5), Color("3b3552"))
	k.glow = true
	for s in [-0.75, 0.75]: k.box(Vector3(x + s, y + 0.1, -LEN / 2), Vector3(0.1, 0.1, LEN), neon)
	k.glow = false

## Elevated monorail for the scenery trains; the tracks on the ground belong to the enemy's.
func _monorail(k: Kit, at: Callable, x: float, col: Color) -> void:
	k.box(Vector3(x, 2.8, -LEN / 2), Vector3(0.7, 0.35, LEN), col)
	for j in 4: k.box(Vector3(x, 1.0, -4.0 - j * 8.0), Vector3(0.5, 3.6, 0.7), col.darkened(0.25))

func _c_colony(root: Node3D, k: Kit, l: Lines, r: RandomNumberGenerator, i: int) -> void:
	var used := [[-15.5, -8, 2.6], [-15.5, -24, 2.6], [15.5, -8, 2.6], [15.5, -24, 2.6], [-15.5, -16, 2.6], [15.5, -16, 2.6]]
	var flats := [[-15.5, -16.0, 1.6, 20.0, 0.0], [15.5, -16.0, 1.6, 20.0, 0.0]]
	var spots := []
	var plan: Array = [[[-6.5, -9.0, 5.6], [6.8, -22.0, 5.6], [23.8, -9.0, 3.2]], [[5.5, -10.0, 6.4], [-7.5, -23.5, 4.6], [-24.0, -20.0, 3.2]], [[-24.6, -9.0, 4.4], [24.6, -22.0, 4.4]], [[0.0, -16.0, 6.8], [-24.0, -9.0, 3.2], [23.0, -23.0, 3.2]], [[-8.0, -22.0, 5.2], [7.5, -9.5, 5.2]], [[8.5, -21.0, 4.6], [-24.6, -22.0, 4.4]]][i]
	for s in plan:
		spots.append(s)
		used.append([s[0], s[1], s[2] + 0.6])
		flats.append([s[0], s[1], s[2] * 0.75, s[2] * 0.75, 0.15])
	var holes := []
	for q in 12:
		var rad := r.randf_range(0.6, 1.8)
		var p := _spot(r, used, rad * 1.3, 0.0, 28.0)
		if p != Vector2.INF: holes.append([p.x, p.y, rad, rad * 0.3, rad * 0.2])
	var patches := [[r.randf_range(-6, 6), -r.randf_range(9, 23), 5.6, 5.6]] if i in [2, 5] else []
	var at := _ground(root, "colony", r, holes, flats, patches, 0.55)
	for q in patches: _grid(l, at, q, PAL.colony[2], 1.6, r)
	_rails(k, -15.5)
	_rails(k, 15.5)
	for q in [-19.0, 19.0]: _monorail(k, at, q, Color("4a4266"))
	# a cross tunnel joins the blocks in every other chunk
	if i % 2 == 1:
		var z := -3.4
		for s in 9: stamp(k, "tube", Vector3(-24 + s * 6, 0.9, z))
		for s in [-9.0, 3.0, 9.0]: stamp(k, "airlock", Vector3(s, 0.9, z))
	var n := 0
	for s in spots:
		var p := Vector3(s[0], at.call(s[0], s[1]), s[1])
		_dome(root, k, p, float(s[2]), ["garden", "village", "pool"][(i + n) % 3], r)
		_circle(l, at, s[0], s[1], float(s[2]) + 0.9, Color("6a3f8e") * 0.8, 0.12, 24)
		n += 1
	for q in 7:
		var p := _spot(r, used, 1.9, 0.0, 13.0)
		if p != Vector2.INF: stamp(k, ["hut", "tanks", "pad", "solar_s", "hut"][r.randi() % 5], Vector3(p.x, at.call(p.x, p.y), p.y), roundf(r.randf() * 4) * PI / 2, 1.0)
	_rocks(k, at, r, 22, ["rock1", "rock2"], used, 0.8)
	# lit paths between the lawns
	for s in spots:
		if absf(s[0]) < 13.0:
			var e: float = 14.0 * signf(s[0] + 0.01)
			_poly(l, at, [Vector2(s[0], s[1]), Vector2(e, s[1])], Color("8a5a2a") * 0.7, 0.14)
	if i in [2, 5]:
		_mover(root, pmesh("shuttle"), Vector3(-30, 3.6, -14), "cross", 5.0 if i == 2 else -4.0)

func _dome(root: Node3D, k: Kit, p: Vector3, rad: float, kind: String, r: RandomNumberGenerator) -> void:
	var lawn := {"garden": Color("274a3a"), "village": Color("3a4634"), "pool": Color("4a4258")}[kind] as Color
	k.tube(p + Vector3(0, 0.1, 0), rad + 0.35, rad, 0.7, Color("443b5e"), "y", 20)
	k.tube(p + Vector3(0, 0.48, 0), rad - 0.25, rad - 0.3, 0.1, lawn, "y", 20)
	k.glow = true
	for a in 20:
		var v := TAU * a / 20
		if a % 2 == 0: k.box(p + Vector3(cos(v) * (rad + 0.12), 0.5, sin(v) * (rad + 0.12)), Vector3(0.14, 0.12, 0.8), Color("7a4a14"), Vector3(0, -rad_to_deg(v), 0))
	k.glow = false
	var y := p + Vector3(0, 0.5, 0)
	match kind:
		"garden":
			for j in 5:
				var w := sqrt(maxf(0.1, rad * rad * 0.7 - pow((j - 2) * rad * 0.32, 2.0))) * 1.7
				k.box(y + Vector3(0, 0.1, (j - 2) * rad * 0.32), Vector3(w, 0.22, rad * 0.16), Color("3a2f3c"))
				for q in int(w / 0.8): stamp(k, "bush", y + Vector3(-w / 2 + 0.4 + q * 0.8, 0.2, (j - 2) * rad * 0.32), r.randf() * 6, r.randf_range(0.7, 1.1))
				k.glow = true
				k.box(y + Vector3(0, 1.0, (j - 2) * rad * 0.32 + 0.3), Vector3(w * 0.9, 0.06, 0.07), Color("6a2a6e"))
				k.glow = false
		"village":
			for a in 5: stamp(k, "bungalow", y + Vector3(cos(TAU * a / 5) * rad * 0.58, 0, sin(TAU * a / 5) * rad * 0.58), -TAU * a / 5 + PI / 2, rad / 5.5)
			for a in 7: stamp(k, "tree", y + Vector3(cos(TAU * a / 7 + 0.4) * rad * 0.27, 0, sin(TAU * a / 7 + 0.4) * rad * 0.27), a, 0.8)
		"pool":
			k.box(y, Vector3(rad * 0.9, 0.12, rad * 0.62), Color("6b6580"))
			k.box(y + Vector3(0, 0.05, 0), Vector3(rad * 0.76, 0.1, rad * 0.48), Color("1f5470"))
			for a in 9:
				var v := TAU * a / 9
				stamp(k, "lounger" if a % 3 else "parasol", y + Vector3(cos(v) * rad * 0.68, 0, sin(v) * rad * 0.6), -v + PI / 2)
	# glass with ribs
	if glass == null:
		glass = StandardMaterial3D.new()
		glass.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		glass.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		glass.vertex_color_use_as_albedo = true
	var key := "glass_%.1f" % rad
	if not prefabs.has(key):
		var g := Kit.new()
		g.ball(Vector3.ZERO, Vector3(rad, rad * 0.62, rad), Color(0.55, 0.62, 1.0, 0.13), 16, 6)
		var d: Dictionary = g.parts[0]
		var C: PackedColorArray = d.c
		var N: PackedVector3Array = d.n
		for q in C.size():      # a comic highlight on one flank, a denser rim
			var f := N[q].dot(Vector3(-0.55, 0.7, -0.45).normalized())
			C[q].a = 0.5 if f > 0.955 else (0.12 + 0.3 * pow(1.0 - maxf(0.0, N[q].y), 2.0))
		d.c = C
		var m := ArrayMesh.new()
		Kit._surface(m, d.v, d.n, d.c, d.s, glass)
		prefabs[key] = {"m": m}
	var mi := MeshInstance3D.new()
	mi.mesh = prefabs[key].m
	mi.position = p + Vector3(0, 0.45, 0)
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	root.add_child(mi)
	for a in 4:
		var v := TAU * a / 8
		var prev := Vector3.ZERO
		for q in 9:
			var th := PI * q / 8
			var c := p + Vector3(cos(v) * cos(th) * rad, 0.45 + sin(th) * rad * 0.62, sin(v) * cos(th) * rad)
			if q > 0: _bar(k, prev, c, 0.1, Color("57507a"))
			prev = c

static func _bar(k: Kit, a: Vector3, b: Vector3, w: float, col: Color) -> void:
	var d := (b - a).normalized()
	var s := (Vector3.UP.cross(d) if absf(d.y) < 0.98 else Vector3.RIGHT).normalized() * w * 0.5
	var u := d.cross(s).normalized() * w * 0.5
	k.solid([a - s - u, a + s - u, a + s + u, a - s + u, b - s - u, b + s - u, b + s + u, b - s + u], [[0, 1, 2, 3], [4, 5, 6, 7], [0, 1, 5, 4], [1, 2, 6, 5], [2, 3, 7, 6], [3, 0, 4, 7]], col)

func _c_cemetery(root: Node3D, k: Kit, l: Lines, r: RandomNumberGenerator, i: int) -> void:
	var used := []
	var flats := []
	var holes := []
	# the avenue wanders nowhere: it runs straight down the middle, as in life
	var premium := [[-20.0, -10.0], [20.0, -22.0]] if i % 2 == 0 else [[19.5, -9.0], [-20.0, -23.0]]
	for p in premium:
		flats.append([p[0], p[1], 4.4, 4.4, 0.5])
		used.append([p[0], p[1], 6.6])
	for q in 5:      # open graves: pre-ordered
		var p := _spot(r, used, 1.6, 4.0, 13.0)
		if p != Vector2.INF: flats.append([p.x, p.y, 0.5, 1.1, -1.5])
	var opened := flats.slice(2)
	for q in 5:
		var rad := r.randf_range(0.8, 2.2)
		var p := _spot(r, used, rad * 1.3, 4.0, 28.0)
		if p != Vector2.INF: holes.append([p.x, p.y, rad, rad * 0.3, rad * 0.2])
	var patches := [[r.randf_range(-9, 9), -16.0, 6.4, 8.0]] if i in [1, 4] else []
	var at := _ground(root, "cemetery", r, holes, flats, patches, 0.6)
	for q in patches: _grid(l, at, q, PAL.cemetery[2], 1.6, r)
	for s in [-1.7, 1.7]: _poly(l, at, [Vector2(s, 0), Vector2(s, -LEN)], Color("3d8a74") * 0.6, 0.12)
	for q in 11: k.box(Vector3(0, at.call(0.0, -1.5 - q * 2.9) + 0.02, -1.5 - q * 2.9), Vector3(2.7, 0.14, 2.5), Color("3a4a4c"), Vector3(0, r.randf_range(-2, 2), 0))
	for p in opened:
		k.box(Vector3(p[0] + 1.3, at.call(p[0] + 1.3, p[1]) + 0.1, p[1]), Vector3(0.9, 0.5, 2.0), Color("34443f"), Vector3(0, 8, 0))
		stamp(k, "grave2", Vector3(p[0], at.call(p[0], p[1] - 2.1), p[1] - 2.1))
	# economy class: rows and rows
	for z in range(-2, -32, -3):
		for q in range(-13, 14):
			var x := q * 1.95 + (0.5 if z % 2 else 0.0)
			if absf(x) < 3.2 or r.randf() < 0.3: continue
			var zz := z + r.randf_range(-0.2, 0.2)
			if used.any(func(u): return Vector2(x, zz).distance_to(Vector2(u[0], u[1])) < float(u[2])): continue
			if patches.any(func(u): return absf(x - u[0]) < u[2] and absf(zz - u[1]) < u[3]) and r.randf() < 0.6: continue
			stamp(k, ["grave1", "grave1", "grave2", "grave3"][r.randi() % 4], Vector3(x, at.call(x, zz) - 0.05, zz), r.randf_range(-0.15, 0.15), r.randf_range(0.8, 1.05))
	for j in premium.size():
		var p := Vector3(premium[j][0], 0.5, premium[j][1])
		stamp(k, ["mausoleum", "obelisk"][(i + j) % 2], p, 0.0, 1.15)
		var c := Vector2(p.x, p.z)
		_poly(l, at, [c + Vector2(-4.6, 4.6), c + Vector2(4.6, 4.6), c + Vector2(4.6, -4.6), c + Vector2(-4.6, -4.6), c + Vector2(-4.6, 4.6)], Color("b07a2a") * 0.75, 0.14)
		for a in 12: stamp(k, "rope", p + Vector3(-4.1 + a % 4 * 2.73, 0, [4.1, -4.1, 4.1][a / 4]) if a < 8 else p + Vector3([-4.1, 4.1][a % 2], 0, [-1.4, 1.4][(a / 2) % 2]))
	for z in [-5.0, -16.0, -27.0]:
		for s in [-1.0, 1.0]: stamp(k, "lamp_post", Vector3(s * 2.5, at.call(s * 2.5, z), z), 0.0 if s > 0 else PI)
	for q in 3:
		var p := _spot(r, used, 1.2, 14.0, 26.0)
		if p != Vector2.INF: stamp(k, "dead_tree", Vector3(p.x, at.call(p.x, p.y), p.y), r.randf() * 6, 1.2)
	_mover(root, pmesh("wisp"), Vector3(r.randf_range(-12, 12), 1.8, -r.randf_range(5, 27)), "slide", 0.5, 3.0, r.randf_range(-10, 10))

func _c_mine(root: Node3D, k: Kit, l: Lines, r: RandomNumberGenerator, i: int) -> void:
	var used := [[-15.5, -5, 2.4], [-15.5, -16, 4], [-15.5, -27, 2.4], [15.5, -5, 2.4], [15.5, -16, 4], [15.5, -27, 2.4]]
	var flats := [[-15.5, -16.0, 1.6, 20.0, 0.0], [15.5, -16.0, 1.6, 20.0, 0.0]]
	var holes := []
	# a terraced pit
	var pit := Vector2([-4.0, 5.0, 0.0, -6.0, 6.0, 2.0][i], -16.0)
	var terr := [[9.0, 8.5, -0.8], [7.2, 6.8, -1.7], [5.4, 5.0, -2.6], [3.4, 3.0, -3.6]] if i % 2 == 0 else []
	for q in terr: flats.append([pit.x, pit.y, q[0] * 0.95, q[1], q[2]])
	if i % 2 == 0: used.append([pit.x, pit.y, 11.0])
	else:
		for q in 2: flats.append([pit.x - 5.0 + q * 10.0, -16.0, 1.4, 9.5, -2.0])
	for q in 8:
		var rad := r.randf_range(0.7, 1.8)
		var p := _spot(r, used, rad * 1.3, 0.0, 28.0)
		if p != Vector2.INF: holes.append([p.x, p.y, rad, rad * 0.3, rad * 0.2])
	var patches := [[-pit.x, -16.0, 8.0, 8.0]] if i in [0, 3, 5] else []
	var at := _ground(root, "mine", r, holes, flats, patches, 0.7)
	for q in patches: _grid(l, at, q, PAL.mine[2], 1.6, r)
	_rails(k, -15.5, Color("5a3414"))
	_rails(k, 15.5, Color("5a3414"))
	for q in [-19.0, 19.0]: _monorail(k, at, q, Color("6b5530"))
	for q in terr:
		var c := pit
		_poly(l, at, [c + Vector2(-q[0], q[1]), c + Vector2(q[0], q[1]), c + Vector2(q[0], -q[1]), c + Vector2(-q[0], -q[1]), c + Vector2(-q[0], q[1])], Color("7a4c1e") * 0.7, 0.12, 0.2)
	if i % 2 == 0:
		stamp(k, "borer", Vector3(pit.x, -3.6, pit.y), 0.0, 1.1)
		_mover(root, pmesh("bit"), Vector3(pit.x, 0.6, pit.y), "spin", 3.0)
		for q in 5: stamp(k, "crystal", Vector3(pit.x + r.randf_range(-6, 6), -2.4, pit.y + r.randf_range(-5, 5)), r.randf() * 6, r.randf_range(0.5, 0.9))
	else:
		for q in 2:
			var x := pit.x - 5.0 + q * 10.0
			for z in 5: stamp(k, "crystal", Vector3(x + r.randf_range(-0.8, 0.8), -2.0, -8.5 - z * 3.6), r.randf() * 6, r.randf_range(0.6, 1.1))
			used.append([x, -10, 3.0]); used.append([x, -16, 3.0]); used.append([x, -22, 3.0])
		_conveyor(root, k, pit.x, at)
	for q in 4:
		var p := _spot(r, used, 3.0, 22.5, 26.0)
		if p != Vector2.INF: stamp(k, ["derrick", "silo", "heap", "crane"][(i + q) % 4], Vector3(p.x, at.call(p.x, p.y) - 0.1, p.y), roundf(r.randf() * 4) * PI / 2)
	for q in 6:
		var p := _spot(r, used, 1.7, 0.0, 13.0)
		if p != Vector2.INF: stamp(k, ["tanks", "heap_s", "crates", "hut"][r.randi() % 4], Vector3(p.x, at.call(p.x, p.y), p.y), roundf(r.randf() * 4) * PI / 2)
	_rocks(k, at, r, 34, ["rockb1", "rockb2"], used, 1.1)

func _conveyor(root: Node3D, k: Kit, x: float, _at: Callable) -> void:
	k.box(Vector3(x, 1.0, -16), Vector3(1.7, 0.25, 26), Color("3a3440"))
	for z in 7: k.box(Vector3(x, 0.4, -4.0 - z * 4), Vector3(2.0, 1.2, 0.3), Color("8a6a2c"))
	k.box(Vector3(x, 1.4, -29), Vector3(3.0, 1.8, 2.4), Color("8a6a2c"))
	k.box(Vector3(x, 1.2, -3), Vector3(2.6, 1.4, 1.8), Color("6b3a28"))
	var b := pmesh("ore")
	for q in 3: movers.append([_ore(root, b, Vector3(x, 1.3, -6.0 - q * 7.5)), "belt", 3.0, 0.0, 0.0])

func _ore(root: Node3D, mesh: Mesh, p: Vector3) -> MeshInstance3D:
	var n := MeshInstance3D.new()
	n.mesh = mesh
	n.position = p
	root.add_child(n)
	return n

func _c_darkside(root: Node3D, k: Kit, l: Lines, r: RandomNumberGenerator, i: int) -> void:
	var used := []
	var holes := []
	var flats := []
	var g := [[-9.0, -14.0, 9.6, 11.2], [8.0, -18.0, 11.2, 9.6], [0.0, -16.0, 14.4, 8.0], [-14.0, -20.0, 8.0, 9.6], [13.0, -12.0, 9.6, 9.6], [0.0, -16.0, 8.0, 12.8]][i] as Array
	for q in 2:
		var rad := r.randf_range(3.0, 5.0)
		var p := _spot(r, used, rad * 1.1, 4.0, 20.0)
		if p != Vector2.INF: holes.append([p.x, p.y, rad, rad * 0.35, rad * 0.24])
	for q in 14:
		var rad := r.randf_range(0.6, 1.9)
		var p := _spot(r, used, rad * 1.25, 0.0, 28.0)
		if p != Vector2.INF: holes.append([p.x, p.y, rad, rad * 0.45, rad * 0.32])
	var at := _ground(root, "darkside", r, holes, flats, [g])
	_grid(l, at, g, PAL.darkside[2], 1.6, r)
	# columns of data growing out of the grid
	for q in 9:
		var p := _spot(r, used, 1.0, 0.0, 24.0)
		if p == Vector2.INF: continue
		var h := r.randf_range(0.5, 1.3) if absf(p.x) < 12.0 else r.randf_range(1.5, 4.5)
		var w := r.randf_range(1.0, 1.7)
		k.box(Vector3(p.x, at.call(p.x, p.y) + h / 2, p.y), Vector3(w, h, w), Color("14162c"))
		k.glow = true
		var y: float = at.call(p.x, p.y) + h
		for s in [-1.0, 1.0]:
			k.box(Vector3(p.x + s * w * 0.5, y, p.y), Vector3(0.08, 0.08, w), Color("1c2470"))
			k.box(Vector3(p.x, y, p.y + s * w * 0.5), Vector3(w, 0.08, 0.08), Color("1c2470"))
		k.glow = false
	for q in 7:
		var p := _spot(r, used, 1.3, 3.0, 25.0)
		if p != Vector2.INF: stamp(k, "crystal_d", Vector3(p.x, at.call(p.x, p.y) - 0.2, p.y), r.randf() * 6, r.randf_range(0.7, 1.5) * (1.4 if absf(p.x) > 14.0 else 0.8))
	_rocks(k, at, r, 34, ["rockd1", "rockd2"], used, 1.3)
	# landmark on the flank: radio dish, relay or searchlight tower
	var sx := 19.5 if i % 2 == 0 else -19.5
	var y0: float = at.call(sx, -10.0)
	stamp(k, "tower", Vector3(sx, y0, -10))
	_mover(root, _beam_mesh(), Vector3(sx, y0 + 4.2, -10), "sweep", 0.55, 0.9, (PI / 2 if sx > 0 else -PI / 2) + r.randf_range(-0.4, 0.4), _beam_material())
	if i % 3 != 1:
		var y1: float = at.call(-sx, -23.0)
		stamp(k, "dish_base", Vector3(-sx, y1, -23))
		_mover(root, pmesh("dish"), Vector3(-sx, y1 + 2.2, -23), "spin", 0.5)

func _beam_material() -> StandardMaterial3D:
	if beam == null:
		beam = StandardMaterial3D.new()
		beam.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		beam.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		beam.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
		beam.cull_mode = BaseMaterial3D.CULL_DISABLED
		beam.vertex_color_use_as_albedo = true
	return beam

func _beam_mesh() -> ArrayMesh:      # a flat fading fan towards -z, slightly downwards
	if not prefabs.has("mesh_beam"):
		var V := PackedVector3Array(); var N := PackedVector3Array(); var C := PackedColorArray()
		var c0 := Color(0.45, 0.5, 0.9, 0.34); var c1 := Color(0.45, 0.5, 0.9, 0.0)
		for q in 6:
			var a0 := (q / 6.0 - 0.5) * 0.36; var a1 := ((q + 1) / 6.0 - 0.5) * 0.36
			var f0 := 1.0 - absf(q / 3.0 - 1.0); var f1 := 1.0 - absf((q + 1) / 3.0 - 1.0)
			for z in [[Vector3.ZERO, c0 * Color(1, 1, 1, (f0 + f1) * 0.5)], [Vector3(sin(a0) * 24, -3.4, -cos(a0) * 24), c1], [Vector3(sin(a1) * 24, -3.4, -cos(a1) * 24), c1]]:
				V.append(z[0]); N.append(Vector3.UP); C.append(z[1])
		var m := ArrayMesh.new()
		Kit._surface(m, V, N, C, V, _beam_material())
		prefabs["mesh_beam"] = {"m": m}
	return prefabs["mesh_beam"].m

# ---------- prefabs ----------
func _p_rock1(k: Kit) -> void: k.rock(Vector3(0, 0.25, 0), Vector3(1.0, 0.75, 0.85), Color("5c6270"), 3, 7, 4)
func _p_rock2(k: Kit) -> void: k.rock(Vector3(0, 0.2, 0), Vector3(1.2, 0.6, 0.7), Color("4e5462"), 8, 6, 4)
func _p_rock3(k: Kit) -> void:
	k.rock(Vector3(0, 0.4, 0), Vector3(0.8, 1.1, 0.8), Color("666c7a"), 5, 6, 4)
	k.rock(Vector3(0.9, 0.1, 0.4), Vector3(0.5, 0.4, 0.5), Color("585e6c"), 6, 5, 3)
func _p_rockb1(k: Kit) -> void: k.rock(Vector3(0, 0.25, 0), Vector3(1.0, 0.75, 0.85), Color("5d5347"), 3, 7, 4)
func _p_rockb2(k: Kit) -> void: k.rock(Vector3(0, 0.2, 0), Vector3(1.2, 0.6, 0.7), Color("4c443d"), 8, 6, 4)
func _p_rockd1(k: Kit) -> void: k.rock(Vector3(0, 0.3, 0), Vector3(1.0, 0.9, 0.85), Color("2a2f46"), 3, 6, 4)
func _p_rockd2(k: Kit) -> void: k.rock(Vector3(0, 0.2, 0), Vector3(1.2, 0.6, 0.7), Color("22263a"), 8, 6, 4)
func _p_stake(k: Kit) -> void:
	k.tube(Vector3(0, 0.45, 0), 0.07, 0.07, 1.0, Color("8a8296"), "y", 4)
	k.glow = true
	k.box(Vector3(0, 1.0, 0), Vector3(0.24, 0.24, 0.24), Color("5a3cb0"))
	k.glow = false
func _p_sign(k: Kit) -> void:      # SOLD, in every language: a red bar
	for x in [-0.9, 0.9]: k.box(Vector3(x, 0.6, 0), Vector3(0.14, 1.4, 0.14), Color("4a4458"))
	k.box(Vector3(0, 1.5, 0.2), Vector3(3.0, 0.14, 1.5), Color("8f8a9c"), Vector3(32, 0, 0))
	k.box(Vector3(0, 1.6, 0.22), Vector3(2.5, 0.1, 0.4), Color("7c3040"), Vector3(32, -14, 0))
	for z in [-0.42, 0.5]: k.box(Vector3(0, 1.57 - z * 0.55, 0.22 + z), Vector3(2.2, 0.06, 0.1), Color("3a3448"), Vector3(32, 0, 0))
func _p_lander(k: Kit) -> void:
	k.plate([[1.2, .5], [.5, 1.2], [-.5, 1.2], [-1.2, .5], [-1.2, -.5], [-.5, -1.2], [.5, -1.2], [1.2, -.5]], .7, 1.7, Color("7d6234"), .85)
	k.tube(Vector3(0, 2.1, 0), .8, .6, .8, Color("6d7184"), "y", 8)
	k.tube(Vector3(.2, 2.7, .1), .25, .3, .3, Color("2c3046"), "y", 6)
	for a in 4:
		var d := Vector3(cos(TAU * a / 4 + .78), 0, sin(TAU * a / 4 + .78))
		_bar(k, d * 1.1 + Vector3(0, 1.4, 0), d * 2.3 + Vector3(0, .1, 0), .16, Color("7d6234"))
		k.tube(d * 2.35 + Vector3(0, .08, 0), .42, .42, .16, Color("565b70"), "y", 8)
	_bar(k, Vector3(2.8, 0, 1.2), Vector3(2.8, 2.2, 1.2), .08, Color("8a8296"))
	k.box(Vector3(3.4, 1.9, 1.2), Vector3(1.2, .7, .06), Color("6a4a86"), Vector3(-30, 0, 0))
	k.tube(Vector3(-2.6, .1, -1.6), .7, .7, .1, Color("7c3040"), "y", 10)        # parking ticket disc
func _p_solar(k: Kit) -> void:
	for j in 3:
		k.box(Vector3(0, .5, -2.4 + j * 2.4), Vector3(.2, 1.0, .2), Color("4a4f66"))
		k.box(Vector3(0, 1.1, -2.4 + j * 2.4), Vector3(5.4, .12, 1.7), Color("3f4660"), Vector3(22, 0, 0))
		for x in 4: k.box(Vector3(-1.98 + x * 1.32, 1.18, -2.4 + j * 2.4), Vector3(1.18, .1, 1.5), Color("1f2a5c"), Vector3(22, 0, 0))
func _p_solar_s(k: Kit) -> void:
	k.box(Vector3(0, .35, 0), Vector3(.2, .7, .2), Color("4a4f66"))
	for x in 2: k.box(Vector3(-.75 + x * 1.5, .8, 0), Vector3(1.35, .1, 1.9), Color("262a62"), Vector3(20, 0, 0))
func _p_relay(k: Kit) -> void:
	k.box(Vector3(0, .5, 0), Vector3(2.2, 1.0, 1.8), Color("4d5570"))
	k.box(Vector3(0, 1.05, 0), Vector3(1.8, .15, 1.4), Color("6a7390"))
	_bar(k, Vector3(.6, 1, -.3), Vector3(.6, 4.4, -.3), .18, Color("5a617c"))
	k.tube(Vector3(-.5, 2.0, .2), .25, 1.1, .5, Color("7a82a0"), "y", 10, Vector3(25, 0, 15))
	k.glow = true
	k.box(Vector3(.6, 4.5, -.3), Vector3(.28, .28, .28), Color("8a2a50"))
	k.glow = false
func _p_tube(k: Kit) -> void:
	k.tube(Vector3.ZERO, .75, .75, 6.0, Color("4e4768"), "x", 10)
	for x in [-2.0, 0.0, 2.0]:
		k.tube(Vector3(x, 0, 0), .85, .85, .25, Color("38324e"), "x", 10)
		k.glow = true
		k.box(Vector3(x + 1.0, .72, 0), Vector3(1.1, .08, .26), Color("7a4c18"))
		k.glow = false
func _p_airlock(k: Kit) -> void:
	k.tube(Vector3(0, .1, 0), 1.35, 1.2, 1.8, Color("5a4a72"), "y", 8)
	k.tube(Vector3(0, 1.05, 0), .7, .6, .2, Color("7a5a34"), "y", 8)
func _p_hut(k: Kit) -> void:
	k.tube(Vector3(0, .1, 0), 1.0, 1.0, 2.8, Color("544c70"), "x", 10)
	for x in [-1.45, 1.45]: k.tube(Vector3(x, .1, 0), 1.08, 1.08, .2, Color("38324e"), "x", 10)
	k.box(Vector3(0, .5, .85), Vector3(.9, .7, .6), Color("443b5e"))
	k.glow = true
	for x in [-.75, .75]: k.box(Vector3(x, .98, .35), Vector3(.45, .08, .3), Color("80501a"), Vector3(28, 0, 0))
	k.glow = false
func _p_tanks(k: Kit) -> void:
	k.box(Vector3(0, .1, 0), Vector3(3.0, .3, 1.7), Color("38324a"))
	for x in 3:
		k.tube(Vector3(-.95 + x * .95, .85, 0), .42, .42, 1.3, Color("7a7488"), "y", 8)
		k.ball(Vector3(-.95 + x * .95, 1.5, 0), Vector3(.42, .25, .42), Color("6a647a"), 8, 4)
func _p_pad(k: Kit) -> void:
	k.tube(Vector3(0, .1, 0), 1.9, 1.8, .3, Color("3a3450"), "y", 12)
	k.glow = true
	k.box(Vector3(-.4, .27, 0), Vector3(.18, .05, 1.4), Color("6a3f8e"))
	k.box(Vector3(.4, .27, 0), Vector3(.18, .05, 1.4), Color("6a3f8e"))
	k.box(Vector3(0, .27, 0), Vector3(.8, .05, .18), Color("6a3f8e"))
	k.glow = false
func _p_bush(k: Kit) -> void: k.ball(Vector3(0, .22, 0), Vector3(.36, .4, .36), Color("33694a"), 6, 3)
func _p_tree(k: Kit) -> void:
	k.tube(Vector3(0, .3, 0), .1, .08, .6, Color("4a3a34"), "y", 5)
	k.ball(Vector3(0, .9, 0), Vector3(.5, .5, .5), Color("3a7050"), 6, 4)
func _p_bungalow(k: Kit) -> void:
	k.box(Vector3(0, .4, 0), Vector3(1.8, .8, 1.3), Color("77708a"))
	k.solid([Vector3(-1.05, .8, .8), Vector3(1.05, .8, .8), Vector3(1.05, .8, -.8), Vector3(-1.05, .8, -.8), Vector3(-1.05, 1.4, 0), Vector3(1.05, 1.4, 0)], [[0, 1, 5, 4], [2, 3, 4, 5], [0, 3, 4], [1, 2, 5], [0, 1, 2, 3]], Color("7a4456"))
	k.glow = true
	for x in [-.5, .5]: k.box(Vector3(x, .45, .67), Vector3(.4, .35, .05), Color("8a5a1c"))
	k.glow = false
func _p_lounger(k: Kit) -> void: k.box(Vector3(0, .2, 0), Vector3(.5, .14, 1.1), Color("8a7a94"))
func _p_parasol(k: Kit) -> void:
	k.tube(Vector3(0, .5, 0), .04, .04, 1.0, Color("8a8296"), "y", 4)
	k.tube(Vector3(0, 1.05, 0), .75, .05, .3, Color("8a4a60"), "y", 8)
func _p_shuttle(k: Kit) -> void:
	k.box(Vector3(0, 0, 0), Vector3(2.4, .6, 1.2), Color("5a5474"))
	k.box(Vector3(.4, .35, 0), Vector3(1.1, .3, .9), Color("2c2a48"))
	k.glow = true
	k.box(Vector3(-1.25, 0, 0), Vector3(.12, .3, .8), Color("7a3a8a"))
	k.glow = false
func _p_grave1(k: Kit) -> void:
	k.box(Vector3(0, .5, 0), Vector3(.95, 1.0, .26), Color("66756f"))
	k.tube(Vector3(0, 1.0, 0), .47, .47, .26, Color("66756f"), "z", 8)
	k.box(Vector3(0, .08, .75), Vector3(.95, .16, 1.3), Color("344541"))
func _p_grave2(k: Kit) -> void:
	k.box(Vector3(0, .7, 0), Vector3(.22, 1.5, .22), Color("707f78"))
	k.box(Vector3(0, .95, 0), Vector3(.9, .22, .22), Color("707f78"))
	k.box(Vector3(0, .08, .75), Vector3(.95, .16, 1.3), Color("33433f"))
func _p_grave3(k: Kit) -> void:      # the ad-supported model
	k.box(Vector3(0, .6, 0), Vector3(1.1, 1.2, .24), Color("4c5a5c"))
	k.glow = true
	k.box(Vector3(0, 1.22, 0), Vector3(1.0, .06, .16), Color("2a7a66"))
	k.box(Vector3(0, .7, .14), Vector3(.8, .6, .05), Color("1c5a50"))
	k.glow = false
	k.box(Vector3(0, .08, .75), Vector3(1.05, .16, 1.3), Color("33433f"))
func _p_mausoleum(k: Kit) -> void:
	for q in 3: k.box(Vector3(0, .1 + q * .25, 0), Vector3(6.2 - q * .7, .26, 6.2 - q * .7), Color("54635f"))
	k.box(Vector3(0, 1.7, -.3), Vector3(3.6, 2.2, 3.6), Color("66756f"))
	for x in [-1.6, -.55, .55, 1.6]: k.tube(Vector3(x, 1.7, 1.9), .22, .2, 2.2, Color("84938b"), "y", 8)
	k.solid([Vector3(-2.2, 2.8, 2.3), Vector3(2.2, 2.8, 2.3), Vector3(2.2, 2.8, -2.4), Vector3(-2.2, 2.8, -2.4), Vector3(0, 4.0, 2.3), Vector3(0, 4.0, -2.4)], [[0, 1, 4], [2, 3, 5], [0, 3, 5, 4], [1, 2, 5, 4], [0, 1, 2, 3]], Color("4a5a58"))
	k.glow = true
	k.box(Vector3(0, 4.02, 0), Vector3(.16, .12, 4.4), Color("9a6a20"))
	k.glow = false
func _p_obelisk(k: Kit) -> void:
	for q in 2: k.box(Vector3(0, .15 + q * .4, 0), Vector3(4.2 - q * 1.2, .42, 4.2 - q * 1.2), Color("54635f"))
	k.tube(Vector3(0, 2.7, 0), .95, .6, 3.6, Color("74837b"), "y", 4)
	k.glow = true
	k.tube(Vector3(0, 4.8, 0), .6, .02, .7, Color("a87220"), "y", 4)
	k.glow = false
func _p_rope(k: Kit) -> void:
	k.tube(Vector3(0, .4, 0), .1, .08, .9, Color("8a7440"), "y", 6)
	k.ball(Vector3(0, .9, 0), Vector3(.15, .15, .15), Color("9a8248"), 6, 3)
	k.tube(Vector3(0, .02, 0), .28, .24, .1, Color("6a5a34"), "y", 8)
func _p_lamp_post(k: Kit) -> void:
	k.tube(Vector3(0, 1.0, 0), .08, .06, 2.0, Color("2c3a3a"), "y", 5)
	k.box(Vector3(-.3, 2.0, 0), Vector3(.7, .08, .08), Color("2c3a3a"))
	k.glow = true
	k.ball(Vector3(-.6, 1.85, 0), Vector3(.2, .24, .2), Color("3a8a6a"), 6, 4)
	k.glow = false
func _p_dead_tree(k: Kit) -> void:
	_bar(k, Vector3.ZERO, Vector3(.2, 1.8, 0), .3, Color("3a3438"))
	for q in [Vector3(1.3, 3.0, .4), Vector3(-1.0, 2.8, .6), Vector3(.3, 3.2, -1.2), Vector3(.7, 2.4, 1.2)]:
		_bar(k, Vector3(.2, 1.7, 0), q, .16, Color("3a3438"))
		_bar(k, q.lerp(Vector3(.2, 1.7, 0), .4), q + Vector3(q.z * .6, .1, -q.x * .6), .09, Color("3a3438"))
func _p_wisp(k: Kit) -> void:
	k.outline = 0.0
	k.glow = true
	k.ball(Vector3.ZERO, Vector3(.24, .3, .24), Color("2f8a70"), 6, 4)
	k.ball(Vector3(1.4, .5, -.8), Vector3(.14, .18, .14), Color("2f8a70"), 6, 4)
	k.glow = false
func _p_borer(k: Kit) -> void:
	for a in 4:
		var d := Vector3(cos(TAU * a / 4 + .78), 0, sin(TAU * a / 4 + .78))
		_bar(k, d * 3.4, d * .9 + Vector3(0, 4.2, 0), .34, Color("8a6a2c"))
		_bar(k, d * 2.6 + Vector3(0, 1.4, 0), d.rotated(Vector3.UP, PI / 2) * 2.6 + Vector3(0, 1.4, 0), .18, Color("5c4a34"))
	k.tube(Vector3(0, 4.3, 0), 1.3, 1.1, .5, Color("6b3a28"), "y", 8)
func _p_bit(k: Kit) -> void:
	k.tube(Vector3(0, -.8, 0), .3, .5, 5.6, Color("6a6472"), "y", 6)
	for i in 5: k.box(Vector3(0, -3.0 + i * 1.0, 0), Vector3(1.7, .2, .4), Color("7a4a30"), Vector3(0, i * 50, 0))
	k.box(Vector3(0, 1.95, 0), Vector3(2.4, .2, .3), Color("9a7a34"))
func _p_crystal(k: Kit) -> void:
	k.glow = true
	k.tube(Vector3(0, .5, 0), .34, .04, 1.4, Color("6a4210"), "y", 5, Vector3(12, 0, 8))
	k.tube(Vector3(.5, .3, .2), .24, .03, .9, Color("5a3610"), "y", 5, Vector3(-14, 0, -22))
	k.glow = false
func _p_crystal_d(k: Kit) -> void:
	k.glow = true
	k.tube(Vector3(0, .8, 0), .4, .03, 2.0, Color("3a2a90"), "y", 5, Vector3(10, 0, 9))
	k.tube(Vector3(.6, .5, .2), .28, .03, 1.3, Color("5a2a88"), "y", 5, Vector3(-12, 0, -24))
	k.tube(Vector3(-.5, .4, .4), .24, .03, 1.0, Color("2f3a9a"), "y", 5, Vector3(24, 0, 20))
	k.glow = false
	k.rock(Vector3(0, 0, 0), Vector3(.9, .4, .8), Color("1a1f3a"), 4, 6, 3)
func _p_derrick(k: Kit) -> void:
	k.box(Vector3(0, .3, 0), Vector3(4.2, .6, 4.2), Color("453d3a"))
	for x in [-1.0, 1.0]:
		for z in [-1.0, 1.0]: _bar(k, Vector3(x * 1.6, .5, z * 1.6), Vector3(x * .4, 5.0, z * .4), .2, Color("8a6a2c"))
	for y in [1.8, 3.2]:
		var w: float = 1.6 - y * .26
		for s in [-1.0, 1.0]:
			_bar(k, Vector3(-w, y, s * w), Vector3(w, y, s * w), .13, Color("6b5330"))
			_bar(k, Vector3(s * w, y, -w), Vector3(s * w, y, w), .13, Color("6b5330"))
	k.box(Vector3(0, 5.0, 0), Vector3(1.1, .3, 1.1), Color("6b3a28"))
	k.glow = true
	k.box(Vector3(0, 5.3, 0), Vector3(.3, .3, .3), Color("9a3a18"))
	k.glow = false
func _p_silo(k: Kit) -> void:
	for x in [-1.1, 1.1]:
		k.tube(Vector3(x, 1.7, 0), 1.0, 1.0, 3.4, Color("6f675f"), "y", 10)
		k.tube(Vector3(x, 3.7, 0), 1.0, .2, .7, Color("544c46"), "y", 10)
		k.tube(Vector3(x, 2.0, 0), 1.05, 1.05, .3, Color("8a6a2c"), "y", 10)
	_bar(k, Vector3(-1.1, 4.0, 0), Vector3(1.1, 4.0, 0), .3, Color("453d3a"))
func _p_heap(k: Kit) -> void:
	k.tube(Vector3(0, .9, 0), 2.9, .3, 2.1, Color("6a5f52"), "y", 9)
	k.tube(Vector3(1.8, .5, 1.3), 1.6, .2, 1.2, Color("5d5347"), "y", 8)
func _p_heap_s(k: Kit) -> void: k.tube(Vector3(0, .4, 0), 1.5, .2, 1.0, Color("62574b"), "y", 8)
func _p_crates(k: Kit) -> void:
	k.box(Vector3(-.5, .45, 0), Vector3(1.0, .9, 1.4), Color("6b3a28"))
	k.box(Vector3(.65, .4, .2), Vector3(1.0, .8, 1.0), Color("5c5a4a"))
	k.box(Vector3(-.4, 1.15, .1), Vector3(.8, .5, .9), Color("7a5f30"), Vector3(0, 14, 0))
func _p_crane(k: Kit) -> void:
	k.box(Vector3(0, .4, 0), Vector3(2.4, .8, 2.4), Color("453d3a"))
	_bar(k, Vector3.ZERO, Vector3(0, 4.6, 0), .5, Color("8a6a2c"))
	_bar(k, Vector3(-1.6, 4.6, 0), Vector3(5.2, 4.8, 0), .4, Color("8a6a2c"))
	k.box(Vector3(-1.9, 4.4, 0), Vector3(1.0, .9, 1.0), Color("5c5a4a"))
	k.box(Vector3(4.8, 2.6, 0), Vector3(1.0, .7, .9), Color("6b3a28"))
	_bar(k, Vector3(4.8, 2.9, 0), Vector3(4.8, 4.7, 0), .07, Color("2a2426"))
func _p_ore(k: Kit) -> void:
	k.rock(Vector3(0, .1, 0), Vector3(.6, .45, .6), Color("6a5f52"), 2, 6, 3)
	k.glow = true
	k.box(Vector3(.1, .5, 0), Vector3(.3, .2, .3), Color("6a4210"), Vector3(20, 30, 0))
	k.glow = false
func _p_tower(k: Kit) -> void:
	k.box(Vector3(0, .3, 0), Vector3(2.4, .8, 2.4), Color("191d38"))
	for x in [-1.0, 1.0]:
		for z in [-1.0, 1.0]: _bar(k, Vector3(x * .9, .5, z * .9), Vector3(x * .5, 4.0, z * .5), .16, Color("2b315a"))
	k.box(Vector3(0, 4.1, 0), Vector3(1.6, .3, 1.6), Color("23284a"))
	k.glow = true
	k.ball(Vector3(0, 4.45, 0), Vector3(.45, .35, .45), Color("6a74b0"), 8, 4)
	k.glow = false
func _p_dish_base(k: Kit) -> void:
	k.box(Vector3(0, .4, 0), Vector3(3.0, .9, 3.0), Color("191d38"))
	k.tube(Vector3(0, 1.4, 0), .6, .4, 1.6, Color("2b315a"), "y", 8)
func _p_dish(k: Kit) -> void:
	k.tube(Vector3(0, .5, .4), .5, 2.6, 1.0, Color("2e3562"), "y", 14, Vector3(38, 0, 0))
	k.tube(Vector3(0, .75, .6), .3, 2.2, .75, Color("1c2142"), "y", 14, Vector3(38, 0, 0))
	_bar(k, Vector3(0, .9, .7), Vector3(0, 2.4, 1.9), .12, Color("4a5390"))
	k.glow = true
	k.box(Vector3(0, 2.4, 1.9), Vector3(.4, .4, .4), Color("5a2a88"))
	k.glow = false

func _train(sc: String) -> Node3D:
	var k := Kit.new()
	var c := Color("5a4a78") if sc == "colony" else Color("6a5a44")
	for i in 4:
		var z := -i * 4.6
		k.box(Vector3(0, .95, z), Vector3(1.7, 1.1, 4.2), c if i else Color("4a3a66"))
		k.box(Vector3(0, 1.55, z), Vector3(1.2, .16, 3.8), c.darkened(0.25))
		k.glow = true
		for s in [-1.0, 1.0]: k.box(Vector3(s * .86, 1.15, z), Vector3(.06, .3, 3.4), Color("7a5020"))
		k.glow = false
	return k.build()
