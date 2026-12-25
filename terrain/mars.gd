extends Terrain
## Mars: a failed terraforming startup gone feral. Scenes: dunes, shrine, canyon, storm, foundry, payroll.
## Ground colours stay dark purple-brown so that hot bullets pop. Neon patches grow from scene to scene.
const M := preload("res://models/mars.gd")
const EDGE := 5.0
const LOOKS := {
	"dunes": {"sky": Color("2a1c26"), "ambient": Color("a08aa8"), "ambient_energy": 0.5, "sun": Color("ffd9b8"), "sun_energy": 1.25, "sun_dir": Vector3(-0.75, -1.0, -0.3), "fog": Color("3a2830"), "fog_near": 40.0, "fog_far": 90.0},
	"shrine": {"sky": Color("1b1428"), "ambient": Color("8a84c8"), "ambient_energy": 0.55, "sun": Color("e8b8c8"), "sun_energy": 0.95, "sun_dir": Vector3(0.8, -1.0, -0.2), "fog": Color("241a34"), "fog_near": 40.0, "fog_far": 85.0},
	"canyon": {"sky": Color("150f1c"), "ambient": Color("7c86b8"), "ambient_energy": 0.5, "sun": Color("ffe0c0"), "sun_energy": 1.12, "sun_dir": Vector3(-0.9, -1.0, 0.25), "fog": Color("1c1526"), "fog_near": 39.0, "fog_far": 70.0},
	"storm": {"sky": Color("221d24"), "ambient": Color("8c8794"), "ambient_energy": 0.6, "sun": Color("e0ccbc"), "sun_energy": 0.8, "sun_dir": Vector3(-0.4, -1.0, -0.3), "fog": Color("2a222b"), "fog_near": 35.0, "fog_far": 62.0},
	"foundry": {"sky": Color("0e0b14"), "ambient": Color("7a78a8"), "ambient_energy": 0.5, "sun": Color("ffd0b0"), "sun_energy": 0.95, "sun_dir": Vector3(-0.6, -1.0, -0.5), "fog": Color("1a121c"), "fog_near": 40.0, "fog_far": 85.0},
	"payroll": {"sky": Color("08060f"), "ambient": Color("7078b8"), "ambient_energy": 0.5, "sun": Color("c8c0ff"), "sun_energy": 0.8, "sun_dir": Vector3(-0.5, -1.0, -0.4), "fog": Color("0c0a18"), "fog_near": 42.0, "fog_far": 85.0},
}
## base, crest, low, strata a, strata b
const PAL := {
	"dunes": [Color("36252d"), Color("523839"), Color("211721"), Color("5a3f3f"), Color("402c36")],
	"shrine": [Color("3a2b3c"), Color("4a3745"), Color("281d30"), Color("5a4350"), Color("453346")],
	"canyon": [Color("2c202c"), Color("4b363f"), Color("1d1522"), Color("5c4245"), Color("3e2c38")],
	"storm": [Color("2f272e"), Color("3c3237"), Color("201a21"), Color("453a3f"), Color("362d34")],
	"foundry": [Color("292430"), Color("37303c"), Color("1c1822"), Color("453a45"), Color("352d3a")],
	"payroll": [Color("191628"), Color("231e36"), Color("110f1e"), Color("2b2544"), Color("1f1a33")],
}
const NET := Color("1b5a6c")       # dim teal grid
const NET2 := Color("49307c")      # dim violet grid
static var _flat: StandardMaterial3D
static var _haze: StandardMaterial3D
static var _slag: ShaderMaterial
static var _meshes := {}
var extras := []
var dust: MultiMesh
var dust_p := []
var dust_v := Vector3.ZERO
var bolt: MeshInstance3D
var glare: DirectionalLight3D
var bolt_t := 3.0
var bolt_age := 9.0

func look(sc: String) -> Dictionary: return LOOKS.get(sc, LOOKS.dunes)

func change_scene(sc: String) -> void:
	if not PAL.has(sc): sc = "dunes"
	for n in extras: n.queue_free()
	extras.clear()
	dust = null
	bolt = null
	glare = null
	super(sc)
	match sc:
		"dunes": _dust(34, Vector3(9, 0, 5), Vector2(0.4, 2.5), Vector2(9, 0.5), Color(0.62, 0.45, 0.42, 0.26))
		"shrine": _dust(16, Vector3(-3, 0, 1), Vector2(1.0, 4.0), Vector2(6, 1.2), Color(0.5, 0.42, 0.6, 0.12))
		"canyon": _dust(16, Vector3(1.5, 0, 9), Vector2(0.5, 4.0), Vector2(1.0, 8), Color(0.5, 0.42, 0.5, 0.13))
		"storm":
			_dust(80, Vector3(34, 0, 12), Vector2(1.0, 6.4), Vector2(17, 1.4), Color(0.50, 0.42, 0.42, 0.17))
			_lightning()
		"foundry": _dust(20, Vector3(2, 0, -2), Vector2(3.0, 6.0), Vector2(5, 3.5), Color(0.2, 0.17, 0.24, 0.3))

# ---------- materials ----------
static func flat_mat() -> StandardMaterial3D:
	if _flat == null:
		_flat = StandardMaterial3D.new()
		_flat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		_flat.vertex_color_use_as_albedo = true
	return _flat

static func haze_mat() -> StandardMaterial3D:
	if _haze == null:
		_haze = StandardMaterial3D.new()
		_haze.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		_haze.vertex_color_use_as_albedo = true
		_haze.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		_haze.cull_mode = BaseMaterial3D.CULL_DISABLED
		_haze.disable_fog = true
	return _haze

## Molten metal, kept a dull ember red: only bullets are allowed to be bright orange.
static func slag_mat() -> ShaderMaterial:
	if _slag == null:
		var s := Shader.new()
		s.code = """shader_type spatial;
render_mode unshaded, shadows_disabled;
varying vec3 q;
void vertex() { q = VERTEX; }
void fragment() {
	float z = q.z * 0.19634954 * 4.0;
	float a = sin(z + TIME * 1.3 + sin(q.x * 2.3 + TIME * 0.5) * 1.2) + sin(z * 3.0 + q.x * 3.1 + TIME * 2.1) * 0.6 + sin(q.x * 5.0 - z * 2.0) * 0.4;
	float b = smoothstep(-0.2, 0.1, a) * 0.5 + smoothstep(0.9, 1.1, a) * 0.5;
	ALBEDO = mix(vec3(0.17, 0.05, 0.07), mix(vec3(0.42, 0.11, 0.07), vec3(0.48, 0.16, 0.09), step(0.75, b)), b);
	if (COLOR.r < 0.5) ALBEDO = ALBEDO.bgr * vec3(1.6, 1.0, 1.1);
}"""
		_slag = ShaderMaterial.new()
		_slag.shader = s
	return _slag

# ---------- building blocks ----------
## 1 inside the chunk, 0 at its top and bottom edge, so that all chunks tile.
static func inner(z: float) -> float: return smoothstep(0.0, EDGE, minf(-z, LEN + z))

## Low-poly height field. h(x, z) -> height, c(x, z, height, up) -> colour.
func field(h: Callable, c: Callable, cell := 2.0) -> MeshInstance3D:
	var nx := int(68.0 / cell)
	var nz := roundi(LEN / cell)
	cell = LEN / nz
	var pts := PackedVector3Array()
	for j in nz + 1:
		for i in nx + 1:
			var edge := j == 0 or j == nz
			var hh := hash(Vector2i(i, 0 if edge else j * 7 + 3))
			var x := -34.0 + i * cell + ((hh % 100) / 100.0 - 0.5) * cell * 0.6
			var z := -j * cell + (0.0 if edge else ((hh / 100 % 100) / 100.0 - 0.5) * cell * 0.6)
			pts.append(Vector3(x, h.call(x, z), z))
	var v := PackedVector3Array(); var n := PackedVector3Array(); var cc := PackedColorArray()
	for j in nz:
		for i in nx:
			var a := j * (nx + 1) + i
			var quad := [a, a + nx + 1, a + 1, a + 1, a + nx + 1, a + nx + 2]
			if (i + j) % 2: quad = [a, a + nx + 1, a + nx + 2, a, a + nx + 2, a + 1]
			for q in [0, 3]:
				var p0 := pts[quad[q]]; var p1 := pts[quad[q + 1]]; var p2 := pts[quad[q + 2]]
				var nn := (p2 - p0).cross(p1 - p0).normalized()
				var mid := (p0 + p1 + p2) / 3.0
				var col: Color = c.call(mid.x, mid.z, mid.y, nn.y)
				for p in [p0, p1, p2]:
					v.append(p); n.append(nn); cc.append(col)
	var mi := _mesh_node(v, n, cc, Kit.body_material())
	return mi

func _mesh_node(v: PackedVector3Array, n: PackedVector3Array, c: PackedColorArray, mat: Material) -> MeshInstance3D:
	var a := []
	a.resize(Mesh.ARRAY_MAX)
	a[Mesh.ARRAY_VERTEX] = v; a[Mesh.ARRAY_NORMAL] = n; a[Mesh.ARRAY_COLOR] = c
	var m := ArrayMesh.new()
	m.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, a)
	m.surface_set_material(0, mat)
	var mi := MeshInstance3D.new()
	mi.mesh = m
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	return mi

## Flat unshaded quads in one mesh: rects = [[x, z, w, l, y, colour, angle], ...]
func rects(parent: Node3D, list: Array, mat: Material) -> void:
	if list.is_empty(): return
	var v := PackedVector3Array(); var n := PackedVector3Array(); var c := PackedColorArray()
	for q in list:
		var b := Basis(Vector3.UP, deg_to_rad(q[6] if q.size() > 6 else 0.0))
		var o := Vector3(q[0], q[4], q[1])
		var p := []
		for e in [Vector3(-1, 0, -1), Vector3(1, 0, -1), Vector3(1, 0, 1), Vector3(-1, 0, 1)]: p.append(o + b * (e * Vector3(q[2], 0, q[3]) * 0.5))
		for i in [0, 1, 2, 0, 2, 3]:
			v.append(p[i]); n.append(Vector3.UP); c.append(q[5])
	parent.add_child(_mesh_node(v, n, c, mat))

## Digitised patch: the ground forgets to be rock.
func net(list: Array, r: RandomNumberGenerator, x: float, z: float, w: float, l: float, y := 0.3, col := NET) -> void:
	var s := 1.6
	var nx := int(w / s); var nz := int(l / s)
	list.append([x, z, w + 0.6, l + 0.6, y - 0.05, Color("0d0b18")])
	for i in nx + 1: list.append([x - w / 2 + i * w / nx, z, 0.09, l, y, col])
	for j in nz + 1: list.append([x, z - l / 2 + j * l / nz, w, 0.09, y, col])
	for i in int(nx * nz * 0.16):      # ledger cells switched on
		var cx := x - w / 2 + (r.randi() % nx + 0.5) * w / nx
		var cz := z - l / 2 + (r.randi() % nz + 0.5) * l / nz
		list.append([cx, cz, w / nx * 0.72, l / nz * 0.72, y, col * (0.45 + 0.35 * r.randf())])
	for i in 5:                        # loose pixels at the rim
		var a := r.randf() * TAU
		list.append([x + cos(a) * (w * 0.5 + 1.2), z + sin(a) * (l * 0.5 + 1.2), 0.5, 0.5, y, col * 0.8])

static func mesh(name: String) -> Mesh:
	if not _meshes.has(name): _meshes[name] = _make(name)
	return _meshes[name]

static func _make(name: String) -> Mesh:
	var k := Kit.new()
	k.outline = 0.0
	match name:
		"rock": k.rock(Vector3(0, 0.2, 0), Vector3(1, 0.8, 0.85), Color.WHITE, 3, 6, 3)
		"slab": k.box(Vector3(0, 0.25, 0), Vector3(1, 0.5, 1), Color.WHITE)
		"mesa":
			k.outline = 0.018
			for i in 5:
				var w := 1.0 - i * 0.135
				k.tube(Vector3(sin(i * 2.0) * 0.05, i * 0.2 + 0.1, cos(i * 3.0) * 0.05), w, w * 0.94, 0.2, [Color(1, 1, 1), Color(0.68, 0.66, 0.74), Color(1.12, 1.05, 1.0), Color(0.74, 0.7, 0.78), Color(1.2, 1.12, 1.06)][i], "y", 7, Vector3(0, i * 17.0, 0))
		"panel":
			k.box(Vector3(0, 0.45, 0), Vector3(1.9, 0.08, 1.2), Color("2c3450"), Vector3(-22, 0, 0))
			for i in 3: k.box(Vector3(-0.6 + i * 0.6, 0.5, 0), Vector3(0.05, 0.08, 1.2), Color("5a5264"), Vector3(-22, 0, 0))
			k.box(Vector3(0, 0.15, 0), Vector3(0.15, 0.5, 0.15), Color("5a5264"))
		"tent":
			k.outline = 0.05
			k.plate([[-1, -0.8], [1, -0.8], [1, 0.8], [-1, 0.8]], 0.0, 0.55, Color(0.8, 0.8, 0.8), 0.92)
			k.plate([[-1.2, -1.0], [1.2, -1.0], [1.2, 1.0], [-1.2, 1.0]], 0.5, 1.15, Color.WHITE, 0.15)
			for i in 2: k.box(Vector3(0, 0.6, -0.55 + i * 1.1), Vector3(2.3, 0.14, 0.16), Color(0.6, 0.55, 0.65))
		"hut":
			k.outline = 0.06
			k.box(Vector3(0, 0.6, 0), Vector3(2, 1.2, 1.7), Color.WHITE)
			k.box(Vector3(0.4, 1.35, -0.2), Vector3(0.8, 0.4, 0.7), Color(0.7, 0.7, 0.78))
			k.box(Vector3(-0.6, 1.25, 0.4), Vector3(0.6, 0.1, 0.6), Color(0.5, 0.5, 0.56))
			for i in 4: k.box(Vector3(0, 1.22, -0.7 + i * 0.45), Vector3(1.96, 0.05, 0.08), Color(0.75, 0.72, 0.75))
		"candle":
			k.tube(Vector3(0, 0.25, 0), 0.16, 0.12, 0.5, Color("6a5c60"), "y", 6)
			k.glow = true
			k.ball(Vector3(0, 0.6, 0), Vector3(0.13, 0.2, 0.13), Color("9a6420"), 5, 3)
		"can":
			k.tube(Vector3(0, 0.5, 0), 0.4, 0.4, 0.9, Color.WHITE, "y", 8)
			k.tube(Vector3(0, 0.98, 0), 0.34, 0.3, 0.08, Color(0.8, 0.8, 0.85), "y", 8)
		"pipe":
			k.outline = 0.05
			k.tube(Vector3(0, 0.5, 0), 0.42, 0.42, 8.0, Color.WHITE, "z", 8)
			for i in 3:
				k.tube(Vector3(0, 0.5, -2.7 + i * 2.7), 0.56, 0.56, 0.3, Color(0.72, 0.7, 0.76), "z", 8)
				k.box(Vector3(0, 0.2, -2.1 + i * 2.7), Vector3(1.0, 0.4, 0.3), Color(0.5, 0.5, 0.55))
		"stack":
			k.outline = 0.08
			k.tube(Vector3(0, 0.3, 0), 1.5, 1.3, 0.6, Color(0.7, 0.7, 0.75), "y", 10)
			k.tube(Vector3(0, 2.4, 0), 1.1, 0.8, 4.0, Color.WHITE, "y", 10)
			k.tube(Vector3(0, 3.6, 0), 0.93, 0.89, 0.4, Color(0.55, 0.4, 0.42), "y", 10)
			k.tube(Vector3(0, 4.45, 0), 0.98, 0.98, 0.3, Color(0.7, 0.7, 0.75), "y", 10)
			k.tube(Vector3(0, 4.58, 0), 0.7, 0.7, 0.1, Color(0.1, 0.08, 0.1), "y", 10)
		"vent":
			k.box(Vector3(0, 0.15, 0), Vector3(1.8, 0.3, 1.8), Color.WHITE)
			k.box(Vector3(0, 0.31, 0), Vector3(1.4, 0.04, 1.4), Color(0.25, 0.12, 0.14))
			for i in 4: k.box(Vector3(-0.51 + i * 0.34, 0.36, 0), Vector3(0.12, 0.08, 1.4), Color(0.8, 0.8, 0.85))
		"tank":
			k.outline = 0.06
			k.tube(Vector3(0, 0.6, 0), 1.2, 1.2, 1.2, Color.WHITE, "y", 10)
			k.tube(Vector3(0, 1.35, 0), 1.2, 0.5, 0.35, Color(0.85, 0.85, 0.9), "y", 10)
			k.tube(Vector3(0, 0.8, 0), 1.25, 1.25, 0.14, Color(0.6, 0.6, 0.66), "y", 10)
			k.box(Vector3(1.3, 0.6, 0), Vector3(0.2, 1.4, 0.5), Color(0.6, 0.6, 0.66))
		"mast":
			k.outline = 0.05
			k.tube(Vector3(0, 2.3, 0), 0.22, 0.1, 4.6, Color.WHITE, "y", 5)
			for i in 3: k.box(Vector3(0, 1.4 + i * 1.3, 0), Vector3(1.7 - i * 0.4, 0.09, 0.09), Color(0.8, 0.8, 0.8), Vector3(0, i * 40.0, 0))
		"prism":      # block of a digitised building; its lit edges are drawn by the chunk
			k.box(Vector3(0, 0.5, 0), Vector3(1, 1, 1), Color("17142a"))
	return k.mesh()

func put(parent: Node3D, name: String, list: Array, cols := []) -> void:
	if list.is_empty(): return
	var n := scatter(parent, mesh(name), list, cols)
	if name in ["rock", "candle", "can", "slab", "vent", "mast", "panel", "pipe"]: n.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF

static func xf(p: Vector3, s: Vector3, yaw := 0.0) -> Transform3D:
	return Transform3D(Basis(Vector3.UP, yaw) * Basis.from_scale(s), p)

## Random place on one of the sides, away from the busy middle. Stays off the chunk's edges.
static func aside(r: RandomNumberGenerator, x0: float, x1: float, pad := 3.0) -> Vector3:
	return Vector3(r.randf_range(x0, x1) * (1.0 if r.randf() < 0.5 else -1.0), 0, -r.randf_range(pad, LEN - pad))

static func anywhere(r: RandomNumberGenerator, w := 30.0, pad := 1.0) -> Vector3:
	return Vector3(r.randf_range(-w, w), 0, -r.randf_range(pad, LEN - pad))

func shades(sc: String, k := 1.0) -> Array:
	var p: Array = PAL[sc]
	return [p[3] * k, p[4] * k, p[1] * k]

# ---------- chunks ----------
func build_chunk(sc: String, r: RandomNumberGenerator, i: int) -> Node3D:
	var n := Node3D.new()
	match sc:
		"dunes": _dunes(n, r, i)
		"shrine": _shrine(n, r, i)
		"canyon": _canyon(n, r, i)
		"storm":
			_storm(n, r, i)
			for q in n.find_children("*", "GeometryInstance3D", true, false): q.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF   # overcast
		"foundry": _foundry(n, r, i, false)
		_: _foundry(n, r, i, true)
	return preload("res://models/thrift.gd").lean(n)

func _ground(n: Node3D, sc: String, r: RandomNumberGenerator, h: Callable, cell := 2.0) -> void:
	var p: Array = PAL[sc]
	var sd := r.randi() % 1000
	var c := func(x: float, z: float, y: float, up: float) -> Color:
		var col: Color = (p[2] as Color).lerp(p[0], smoothstep(-0.8, -0.2, y)).lerp(p[1], smoothstep(-0.1, 1.2, y))
		if up < 0.72: col = p[3] if int(floor(y * 1.6)) % 2 == 0 else p[4]
		var j := 0.94 + 0.12 * float(hash(Vector3(x, z, sd)) % 100) / 100.0
		return Color(col.r * j, col.g * j, col.b * j)
	n.add_child(field(h, c, cell))

func _noise(r: RandomNumberGenerator, f := 0.09) -> FastNoiseLite:
	var g := FastNoiseLite.new()
	g.seed = r.randi() % 9999
	g.frequency = f
	return g

func _mesas(n: Node3D, r: RandomNumberGenerator, sc: String, count: int, x0 := 18.0, hmax := 5.0) -> void:
	var a := []; var c := []
	for i in count:
		var p := aside(r, x0, 30.0, 4.5)
		var w := r.randf_range(2.2, 4.4)
		if absf(p.x) - w < x0 - 2.0: p.x = signf(p.x) * (x0 - 2.0 + w)
		a.append(xf(p + Vector3(0, -0.4, 0), Vector3(w, r.randf_range(2.0, hmax), w * r.randf_range(0.7, 1.2)), r.randf() * TAU))
		c.append(shades(sc, r.randf_range(0.9, 1.15))[i % 2])
	put(n, "mesa", a, c)

func _rocks(n: Node3D, r: RandomNumberGenerator, sc: String, count: int, big := 0.9) -> void:
	var a := []
	for i in count:
		var s := r.randf_range(0.15, 0.45) if r.randf() < 0.75 else r.randf_range(0.5, big)
		a.append(xf(anywhere(r), Vector3(s, s * r.randf_range(0.6, 1.0), s), r.randf() * TAU))
	put(n, "rock", a, shades(sc, 0.95))

func _dunes(n: Node3D, r: RandomNumberGenerator, idx: int) -> void:
	var g := _noise(r)
	_ground(n, "dunes", r, func(x: float, z: float) -> float:
		var side := smoothstep(14.0, 26.0, absf(x))
		var rip := sin(x * 0.2 + sin(x * 0.17) * 0.8 + z * TAU / LEN * 2.0 + g.get_noise_2d(x * 0.6, z * 0.6) * 1.6 * inner(z))
		var ridge := 1.0 - absf(rip)
		return -0.75 + pow(ridge, 1.6) * lerpf(1.3, 2.9, side) + g.get_noise_2d(x * 1.5, z * 1.5) * 1.2 * side * inner(z), 1.4)
	_mesas(n, r, "dunes", 3)
	_rocks(n, r, "dunes", 60)
	var k := Kit.new()
	k.outline = 0.06
	var s := 1.0 if r.randf() < 0.5 else -1.0
	match idx % 6:
		0: _dome(k, Vector3(s * 17, 0, -15), 5.0, r)
		1: _board(k, Vector3(s * 15.5, 0, -14), ["SERIES", "A"], s)
		2: _rover(k, Vector3(s * 9, 0, -18), r)
		3: _board(k, Vector3(s * 16.0, 0, -18), ["AIR", "SOON"], s)
		4: _pump(k, Vector3(s * 12, 0, -14))
		5: _dome(k, Vector3(s * -11, 0, -20), 3.2, r)
	n.add_child(k.build())
	if idx % 2 == 0:
		var a := []
		var o := Vector3(-s * r.randf_range(7, 12), 0.0, -r.randf_range(8, 12))
		for q in 12:
			if r.randf() < 0.8: a.append(xf(o + Vector3((q % 3) * 2.6, 0, -(q / 3) * 2.4), Vector3.ONE, r.randf_range(-0.15, 0.15) + (0.8 if r.randf() < 0.15 else 0.0)))
		put(n, "panel", a, [Color(0.85, 0.8, 0.85), Color(0.7, 0.66, 0.72)])
	var l := []
	for t in 2:                      # wheel tracks
		for q in 16: l.append([-3.0 + sin((q * 2.0) * TAU / LEN) * 2.0 + t * 1.5, -q * 2.0 - 1.0, 0.4, 1.3, 0.12, Color("2e2029")])
	rects(n, l, flat_mat())
	if idx == 3:
		var w := []
		net(w, r, -s * 9.0, -11.0, 8.0, 6.4, 0.22, NET2)
		rects(n, w, flat_mat())

## Cracked terraforming dome: ribs, a few surviving panes.
func _dome(k: Kit, p: Vector3, rad: float, r: RandomNumberGenerator) -> void:
	k.tube(p + Vector3(0, 0.25, 0), rad * 1.08, rad, 0.6, Color("5c4a55"), "y", 12)
	k.tube(p + Vector3(0, 0.5, 0), rad * 0.94, rad * 0.94, 0.12, Color("332a38"), "y", 12)
	for i in 10:
		var a := TAU * i / 10
		var broken := r.randf() < 0.35
		for j in (2 if broken else 4):
			var t0 := j * PI / 8.0; var t1 := (j + 1) * PI / 8.0
			var a0 := p + Vector3(cos(a) * cos(t0), sin(t0) * 0.75, sin(a) * cos(t0)) * rad + Vector3(0, 0.4, 0)
			var a1 := p + Vector3(cos(a) * cos(t1), sin(t1) * 0.75, sin(a) * cos(t1)) * rad + Vector3(0, 0.4, 0)
			M.bar(k, a0, a1, 0.16, Color("7c6670"))
			if not broken and r.randf() < 0.45 and j < 3:
				var b := a + TAU / 10
				var b0 := p + Vector3(cos(b) * cos(t0), sin(t0) * 0.75, sin(b) * cos(t0)) * rad + Vector3(0, 0.4, 0)
				var b1 := p + Vector3(cos(b) * cos(t1), sin(t1) * 0.75, sin(b) * cos(t1)) * rad + Vector3(0, 0.4, 0)
				M.pane(k, [a0, a1, b1, b0], Color("3c4a5e") if i % 3 else Color("4a586a"))
	for i in 5: k.rock(p + Vector3(r.randf_range(-0.5, 0.5) * rad, 0.6, r.randf_range(-0.5, 0.5) * rad), Vector3(0.5, 0.7, 0.5), Color("43503f"), i, 5, 3)

func _board(k: Kit, p: Vector3, lines: Array, s: float) -> void:
	for x in [-1.8, 1.8]: k.box(p + Vector3(x, 1.0, -0.6), Vector3(0.25, 2.4, 0.25), Color("4a3d48"))
	k.box(p + Vector3(0, 2.2, 0), Vector3(6.4, 0.2, 3.6), Color("6d5b62"), Vector3(28, s * 9.0, 0))
	k.box(p + Vector3(0, 2.3, 0), Vector3(6.0, 0.2, 3.2), Color("2b2433"), Vector3(28, s * 9.0, 0))
	var b := Basis.from_euler(Vector3(28, s * 9.0, 0) * PI / 180.0)
	for i in lines.size(): M.text(k, lines[i], p + Vector3(0, 2.3, 0) + b * Vector3(0, 0.14, (i - 0.5) * 1.35), 0.2, Color("8d7a72"), Vector3(28, s * 9.0, 0))

func _rover(k: Kit, p: Vector3, r: RandomNumberGenerator) -> void:
	k.box(p + Vector3(0, 0.6, 0), Vector3(2.0, 0.7, 3.2), Color("6a5a60"), Vector3(6, 24, 10))
	k.box(p + Vector3(-0.2, 1.1, 0.6), Vector3(1.5, 0.6, 1.2), Color("3a4656"), Vector3(6, 24, 10))
	for i in 5: k.tube(p + Vector3((-1.2 if i % 2 else 1.3), 0.4, -1.4 + (i / 2) * 1.4), 0.5, 0.5, 0.4, Color("2a2430"), "x", 8, Vector3(0, 24, 0))
	k.tube(p + Vector3(2.6, 0.2, 1.6), 0.5, 0.5, 0.4, Color("2a2430"), "y", 8)
	k.box(p + Vector3(-2.4, 0.15, -1.0), Vector3(1.0, 0.2, 0.7), Color("6a5a60"), Vector3(0, r.randf() * 90.0, 0))

func _pump(k: Kit, p: Vector3) -> void:
	k.box(p + Vector3(0, 0.2, 0), Vector3(4.0, 0.4, 4.0), Color("4a3f4a"))
	k.tube(p + Vector3(0, 1.0, 0), 1.2, 1.0, 1.4, Color("63525a"), "y", 8)
	for x in [-1.0, 1.0]: k.tube(p + Vector3(x * 2.6, 0.5, 0), 0.3, 0.3, 3.4, Color("55464f"), "x", 7)
	k.part("fan", p + Vector3(0, 1.85, 0), Vector3(0, 1.4, 0))
	for i in 5: k.box(Vector3(cos(i * TAU / 5), 0, sin(i * TAU / 5)) * 0.9, Vector3(1.7, 0.08, 0.5), Color("7d6a70"), Vector3(12, -i * 72.0, 0))
	k.tube(Vector3.ZERO, 0.3, 0.3, 0.3, Color("3a3040"), "y", 8)

func _shrine(n: Node3D, r: RandomNumberGenerator, idx: int) -> void:
	var g := _noise(r)
	_ground(n, "shrine", r, func(x: float, z: float) -> float:
		var side := smoothstep(20.0, 30.0, absf(x))
		return -0.12 + g.get_noise_2d(x * 1.5, z * 1.5) * inner(z) * lerpf(0.35, 3.0, side) + side * 2.5 - (0.12 if absf(x) < 5.0 else 0.0))
	var sl := []; var sc := []        # procession road
	for z in 16:
		for x in 4:
			if r.randf() < 0.88: sl.append(xf(Vector3(-3.3 + x * 2.2 + (z % 2) * 0.5, -0.32, -z * 2.0 - 1.0), Vector3(2.0, 0.75 + r.randf() * 0.15, 1.8)))
	for q in 9:
		var v := 0.8 + 0.3 * r.randf()
		sc.append(Color(0.3 * v, 0.235 * v, 0.33 * v))
	put(n, "slab", sl, sc)
	var tents := []; var huts := []; var candles := []; var cans := []
	for s in [-1.0, 1.0]:
		for q in 7:
			var p := Vector3(s * r.randf_range(8.0, 10.0), 0, -2.6 - q * 4.4)
			if q == 3 and s == (1.0 if idx % 2 else -1.0): continue
			tents.append(xf(p, Vector3.ONE * r.randf_range(0.9, 1.25), r.randf_range(-0.25, 0.25) + PI / 2))
		for q in 8:
			var p := Vector3(s * r.randf_range(13.0, 23.0), 0, -2.5 - q * 3.8)
			huts.append(xf(p, Vector3(r.randf_range(1.0, 1.7), r.randf_range(0.9, 2.4), r.randf_range(0.9, 1.4)), r.randi() % 4 * PI / 2 + r.randf_range(-0.1, 0.1)))
		for q in 16: candles.append(xf(Vector3(s * (5.3 + 0.4 * (q % 2)), 0, -q * 2.0 - 1.0), Vector3.ONE * r.randf_range(0.8, 1.4)))
		for q in 5: cans.append(xf(Vector3(s * r.randf_range(6.2, 7.0), 0, -r.randf() * 30.0 - 1.0), Vector3.ONE * r.randf_range(0.5, 0.8), r.randf() * TAU))
	put(n, "tent", tents, [Color("6a4a5c"), Color("4c4a6c"), Color("6c5c4c"), Color("40505c"), Color("5a3e4e")])
	put(n, "hut", huts, [Color("4e3f4e"), Color("5c4a50"), Color("43384a")])
	put(n, "candle", candles)
	put(n, "can", cans, [Color("6e3c4a"), Color("3f5a68"), Color("6a5a3c")])
	var k := Kit.new()
	k.outline = 0.06
	var sx := 1.0 if idx % 2 else -1.0
	_idol(k, Vector3(sx * 9.6, 0, -2.6 - 3 * 4.4), 1.0 if idx % 3 else 1.5)
	for q in 2:                       # prayer flag ropes over the road
		var z := -7.0 - q * 16.0
		for i in 13:
			var x := -7.8 + i * 1.3
			var y := 2.6 - 1.1 * (1.0 - pow(x / 7.8, 2.0))
			k.box(Vector3(x, y, z + sin(i * 1.7) * 0.15), Vector3(0.8, 0.05, 0.55), [Color("5d4358"), Color("44506a"), Color("6b5b48")][i % 3], Vector3(10, 0, 0))
	n.add_child(k.build())
	if idx in [1, 4]:
		var w := []
		net(w, r, -sx * 10.5, -16.0, 9.6, 8.0, 0.3, NET2 if idx == 1 else NET)
		rects(n, w, flat_mat())

## Roadside vending machine shrine.
func _idol(k: Kit, p: Vector3, s: float) -> void:
	for i in 3: k.box(p + Vector3(0, 0.15 + i * 0.25, 0), Vector3((4.4 - i * 0.8) * s, 0.3, (4.0 - i * 0.8) * s), Color("51424f") * (1.0 + i * 0.1))
	k.box(p + Vector3(0, 1.5, -0.4) * s, Vector3(2.0, 0.8, 2.6) * s, Color("5e3440"), Vector3(24, 0, 0))
	k.box(p + Vector3(-0.25, 1.95, -0.45) * s, Vector3(1.2, 0.1, 2.2) * s, Color("26303e"), Vector3(24, 0, 0))
	for y in 4:
		for x in 3: k.box(p + Vector3(-0.62 + x * 0.37, 2.35 - y * 0.22, -1.2 + y * 0.5) * s, Vector3(0.24, 0.12, 0.3) * s, [Color("6e4a4a"), Color("4a6a74"), Color("7a6a48")][(x + y) % 3], Vector3(24, 0, 0))
	k.box(p + Vector3(0.7, 2.0, -0.4) * s, Vector3(0.3, 0.12, 0.7) * s, Color("8a7a5a"), Vector3(24, 0, 0))

func _canyon(n: Node3D, r: RandomNumberGenerator, idx: int) -> void:
	var g := _noise(r, 0.11)
	_ground(n, "canyon", r, func(x: float, z: float) -> float:
		var e := inner(z)
		var cut := 18.5 + sin(z * TAU / LEN + (0.0 if x > 0 else 1.7)) * 0.8 + g.get_noise_2d(signf(x) * 40.0, z * 2.0) * 3.0 * e
		var d := absf(x) - cut
		var y := -0.2 + g.get_noise_2d(x * 1.4, z * 1.4) * 0.5 * e
		if d > 0.0: y = 2.1
		if d > 3.2 + g.get_noise_2d(x, z * 1.6 + 90.0) * 2.5 * e: y = 4.1
		if d > 7.5: y = 5.4 + g.get_noise_2d(x * 2.0, z * 2.0) * 1.2 * e
		return y)
	var a := []; var c := []        # strata shelves hide the grid of the height field
	for i in 26:
		var s := -1.0 if i % 2 else 1.0
		var lvl := i % 3
		var p := Vector3(s * (19.2 + lvl * 3.6 + r.randf_range(-0.6, 0.6)), [-0.1, 1.5, 3.3][lvl], -r.randf_range(3.0, LEN - 3.0))
		a.append(xf(p, Vector3(r.randf_range(1.4, 2.6), r.randf_range(1.6, 2.6), r.randf_range(1.6, 3.2)), r.randf() * TAU))
		c.append(shades("canyon", r.randf_range(0.85, 1.2))[i % 3])
	put(n, "mesa", a, c)
	_rocks(n, r, "canyon", 70, 1.1)
	var k := Kit.new()
	k.outline = 0.07
	if idx % 2 == 0: _bridge(k, -16.0 + r.randf_range(-3, 3), r.randf_range(-9, 9), idx == 2)
	elif idx == 1: _elevator(k, Vector3(16.6, 0, -15))
	else: _pump(k, Vector3(-13.5, 0, -17))
	n.add_child(k.build())
	var l := []                      # ore railway and the dry river
	for q in 32: l.append([-6.0, -q - 0.5, 2.6, 0.4, 0.42, Color("2b2029")])
	for x in [-6.8, -5.2]: l.append([x, -LEN / 2, 0.16, LEN, 0.5, Color("6b5a62")])
	for q in 16:
		var x := 6.0 + sin(q * TAU / 16.0) * 3.0
		var an := -rad_to_deg(cos(q * TAU / 16.0) * 0.55)
		l.append([x, -q * 2.0 - 1.0, 3.6, 2.5, 0.2, Color("261c2b"), an])
		if q % 2: l.append([x + 0.6, -q * 2.0 - 1.0, 0.5, 2.4, 0.24, Color("33283a"), an])
	if idx in [0, 3, 5]: net(l, r, [9.5, 0.0, 10.5][idx / 2], [-9.0, -20.0, -22.0][idx / 2], 8.0, 9.6, 0.45, [NET, NET2, NET][idx / 2])
	rects(n, l, flat_mat())

func _bridge(k: Kit, z: float, x: float, broken: bool) -> void:
	var col := Color("6a5458")
	for i in 20:
		var px := -21.0 + i * 2.2
		if broken and absf(px - x) < 3.5: continue
		var hang := broken and absf(px - x) < 5.0
		k.box(Vector3(px, 4.0 if hang else 4.4, z), Vector3(2.0, 0.3, 2.2), col if i % 2 else col * 0.88, Vector3(0, 8, 24.0 * signf(px - x)) if hang else Vector3.ZERO)
		if i % 3 == 0:
			for s in [-1.0, 1.0]: k.box(Vector3(px, 4.9, z + s * 1.1), Vector3(0.2, 0.8, 0.2), Color("4a3b45"))
	for s in [-1.0, 1.0]:
		for h in ([[-21.0, x - 3.5], [x + 3.5, 22.0]] if broken else [[-21.0, 22.0]]):
			k.box(Vector3((h[0] + h[1]) / 2, 5.2, z + s * 1.1), Vector3(h[1] - h[0], 0.12, 0.12), Color("85707a"))
	for px in [-13.0, 13.0]: k.box(Vector3(px, 2.0, z), Vector3(0.8, 4.4, 1.4), Color("4c3c46"))

func _elevator(k: Kit, p: Vector3) -> void:
	k.box(p + Vector3(0, 0.4, 0), Vector3(4, 0.8, 5), Color("4b3e4a"))
	for x in [-1.4, 1.4]:
		for z in [-1.8, 1.8]: k.box(p + Vector3(x, 2.8, z), Vector3(0.3, 5, 0.3), Color("6a5860"))
	k.box(p + Vector3(0, 5.2, 0), Vector3(3.6, 0.4, 4.4), Color("5a4a54"))
	k.part("wheel", p + Vector3(0, 5.7, 0), Vector3(0, 1.2, 0))
	for i in 6: k.box(Vector3.ZERO, Vector3(3.0, 0.12, 0.2), Color("84707a"), Vector3(0, i * 30.0, 0))
	k.tube(Vector3.ZERO, 0.5, 0.5, 0.3, Color("352b38"), "y", 8)

func _storm(n: Node3D, r: RandomNumberGenerator, idx: int) -> void:
	var g := _noise(r)
	_ground(n, "storm", r, func(x: float, z: float) -> float:
		var side := smoothstep(15.0, 28.0, absf(x))
		return -0.3 + absf(g.get_noise_2d(x, z * 1.8)) * inner(z) * lerpf(0.9, 5.0, side) + side)
	_rocks(n, r, "storm", 80, 1.2)
	_mesas(n, r, "storm", 2, 20.0, 4.0)
	var masts := []; var huts := []; var pipes := []
	for i in 5: masts.append(xf(aside(r, 9.0, 24.0), Vector3(1, r.randf_range(0.7, 1.1), 1), r.randf() * TAU))
	for i in 7: huts.append(xf(aside(r, 10.0, 24.0), Vector3(r.randf_range(1.0, 1.8), r.randf_range(0.5, 1.5), 1.2), r.randf() * TAU))
	for i in 4: pipes.append(xf(Vector3(12.5, -0.1, -i * 8.0 - 4.0), Vector3(1.3, 1.3, 1)))
	put(n, "mast", masts, [Color("63565c")])
	put(n, "hut", huts, [Color("4d4248"), Color("594c4e")])
	put(n, "pipe", pipes, [Color("5a4c54")])
	var k := Kit.new()
	k.outline = 0.06
	var s := 1.0 if idx % 2 else -1.0
	if idx % 3 == 0: _dome(k, Vector3(s * 8, 0, -14), 4.0, r)
	elif idx % 3 == 1: _board(k, Vector3(s * 14, 0, -16), ["CLEAR", "SKIES"], s)
	else: _rover(k, Vector3(s * 6, 0, -14), r)
	for q in 2:
		var p := Vector3((-s if q else s) * 17.0, 0, -8.0 - q * 14.0)
		k.tube(p + Vector3(0, 2.2, 0), 0.45, 0.25, 4.4, Color("6a5e66"), "y", 6)
	for q in 2:                       # wind turbines, very happy today
		var p := Vector3((-s if q else s) * 17.0, 0, -8.0 - q * 14.0)
		k.part("b%d" % q, p + Vector3(0, 4.6, 0), Vector3(0, 9.0 + q * 2.0, 0))
		for i in 3: k.box(Vector3(cos(i * TAU / 3), 0, -sin(i * TAU / 3)) * 2.0, Vector3(3.6, 0.1, 0.5), Color("8a7c84"), Vector3(14, i * 120.0, 0))
	n.add_child(k.build())
	var l := []
	if idx != 2 and idx != 5: net(l, r, r.randf_range(-7, 5), -r.randf_range(9, 23), 9.6, 8.0, 0.55, NET if idx % 2 else NET2)
	if idx in [1, 4]: net(l, r, -14.0, -9.0, 6.4, 6.4, 0.6, NET)
	rects(n, l, flat_mat())

func _foundry(n: Node3D, r: RandomNumberGenerator, idx: int, digital: bool) -> void:
	var sc := "payroll" if digital else "foundry"
	var p: Array = PAL[sc]
	var ch := [-8.0, 10.0]           # two slag channels, always at the same place
	var v := []; var cols := []       # floor plates
	for z in 8:
		for x in 17:
			var cx := -32.0 + x * 4.0
			var pw := 3.9
			for q in ch:
				if absf(cx - q) < 2.1: pw = 0.0
			if pw > 0.0: v.append(xf(Vector3(cx, -0.5 + (r.randi() % 3) * 0.06, -z * 4.0 - 2.0), Vector3(pw, 1.0, 3.9)))
	for q in 11:
		var c: Color = p[[0, 0, 0, 1, 2][r.randi() % 5]]
		cols.append(c * r.randf_range(0.92, 1.08))
	put(n, "slab", v, cols)
	rects(n, [[0, -LEN / 2, 80, LEN, -0.62, p[2]]], flat_mat())
	var hot := Color(0, 0, 1) if digital else Color.WHITE
	var slag := []
	for q in ch: slag.append([q, -LEN / 2, 2.0, LEN, -0.3, hot])
	if idx % 2 == 0: slag.append([1.0, -LEN / 2, 16.0, 1.6, 0.03, hot])
	rects(n, slag, slag_mat())
	var k := Kit.new()
	k.outline = 0.06
	for q in ch:
		for s in [-1.0, 1.0]: k.box(Vector3(q + s * 1.35, 0.05, -LEN / 2), Vector3(0.6, 0.5, LEN), p[3])
	if idx % 2 == 0:
		for s in [-1.0, 1.0]: k.box(Vector3(1.0, 0.06, -LEN / 2 + s * 1.05), Vector3(15.4, 0.46, 0.5), p[3])
	var s2 := 1.0 if idx % 2 else -1.0
	match idx % 3:
		0:                             # gear house
			var o := Vector3(s2 * 16.5, 0, -10)
			k.box(o + Vector3(0, 0.8, 0), Vector3(6, 1.6, 6), p[3] * 1.1)
			k.box(o + Vector3(0, 1.7, 0), Vector3(5.2, 0.2, 5.2), p[4])
			_gear(k, "g1", o + Vector3(-0.8, 2.1, 0.6), 1.7, 0.8, p[3] * 1.45)
			_gear(k, "g2", o + Vector3(1.35, 2.1, -1.35), 1.1, -1.23, p[3] * 1.25)
		1:                             # conveyor
			var o := Vector3(s2 * 15.5, 0, -16)
			k.box(o + Vector3(0, 0.5, 0), Vector3(3.0, 1.0, 22), p[3])
			for i in 11: k.box(o + Vector3(0, 1.06, -10 + i * 2), Vector3(2.6, 0.12, 0.8), p[4] * 1.3)
			for i in 5: k.rock(o + Vector3(r.randf_range(-0.6, 0.6), 1.4, -9 + i * 4.3), Vector3(0.8, 0.6, 0.8), p[3] * 1.3, i + idx, 6, 3)
		2:                             # overhead crane
			for x in [-13.5, 14.5]: k.box(Vector3(x, 1.6, -16), Vector3(1.0, 3.4, 2.4), p[3])
			for z in [-16.8, -15.2]: k.box(Vector3(0.5, 3.4, z), Vector3(29, 0.4, 0.35), p[3] * 1.25)
			k.box(Vector3(s2 * 4.5, 3.6, -16), Vector3(2.2, 0.8, 2.4), Color("6d5a3c") if not digital else p[3] * 1.5)
	n.add_child(k.build())
	var st := []; var vents := []; var tanks := []; var pipes := []
	for i in 3: st.append(xf(aside(r, 20.0, 27.0, 3.0), Vector3(1.2, r.randf_range(0.8, 1.05), 1.2)))
	for i in 7: vents.append(xf(Vector3([-13.0, -3.6, 1.0, 5.4, 14.0][i % 5], 0.0, -2.0 - 4.0 * (r.randi() % 8)), Vector3.ONE * r.randf_range(0.7, 1.0)))
	for i in 5: tanks.append(xf(aside(r, 19.0, 26.0, 2.0), Vector3(1, r.randf_range(0.8, 2.0), 1) * r.randf_range(0.9, 1.3), r.randf() * TAU))
	for i in 4:
		pipes.append(xf(Vector3(-18.0, 0.2, -i * 8.0 - 4.0), Vector3(1.4, 1.4, 1)))
		pipes.append(xf(Vector3(19.6, 0.0, -i * 8.0 - 4.0), Vector3.ONE))
	if not digital:
		put(n, "stack", st, [p[3] * 1.3, p[3] * 1.15])
		put(n, "tank", tanks, [p[3] * 1.2, p[1] * 1.3])
	put(n, "vent", vents, [p[3]])
	put(n, "pipe", pipes, [p[3] * 1.15])
	var l := []
	if digital:
		for i in 17: l.append([-34.0 + i * 4.0, -LEN / 2, 0.1, LEN, 0.2, NET * (0.75 if i % 4 else 1.15)])
		for i in 8: l.append([0, -i * 4.0, 80, 0.1, 0.2, NET * 0.75])
		for i in 26:
			var c := Vector2(-32.0 + (r.randi() % 17) * 4.0, -(r.randi() % 8) * 4.0 - 2.0)
			if absf(c.x + 8) < 2.1 or absf(c.x - 10) < 2.1: continue
			l.append([c.x, c.y, 2.9, 2.9, 0.2, (NET2 if r.randf() < 0.5 else NET) * r.randf_range(0.35, 0.6)])
		var blocks := []
		for i in 12:                  # filing towers, edges lit
			var b := aside(r, 17.5, 27.0, 3.0)
			b = Vector3(roundf(b.x / 4) * 4.0, 0, clampf(roundf((b.z - 2.0) / 4) * 4.0 + 2.0, -LEN + 2.0, -2.0))
			var h := r.randf_range(1.5, 5.0)
			blocks.append(xf(b, Vector3(3.2, h, 3.2)))
			var ec := NET2 * 1.5 if i % 2 else NET * 1.4
			for e in [[-1.6, 0, 0.12, 3.3], [1.6, 0, 0.12, 3.3], [0, -1.6, 3.3, 0.12], [0, 1.6, 3.3, 0.12]]: l.append([b.x + e[0], b.z + e[1], e[2], e[3], h + 0.03, ec])
			for q in 3: l.append([b.x, b.z - 0.8 + q * 0.8, 2.2 - q * 0.5, 0.18, h + 0.03, ec * 0.6])
		put(n, "prism", blocks)
	else:
		for i in 2 + idx % 2: net(l, r, [1.0, -14.0, 14.2][i], -r.randf_range(8, 24), [9.6, 6.4, 4.8][i], 8.0, 0.32, NET if (i + idx) % 2 else NET2)
	rects(n, l, flat_mat())

func _gear(k: Kit, name: String, p: Vector3, rad: float, sp: float, col: Color) -> void:
	k.part(name, p, Vector3(0, sp, 0))
	k.tube(Vector3.ZERO, rad * 0.86, rad * 0.86, 0.4, col, "y", 14)
	for i in 10: k.box(Vector3(cos(i * TAU / 10), 0, -sin(i * TAU / 10)) * rad * 0.92, Vector3(rad * 0.34, 0.4, rad * 0.26), col, Vector3(0, i * 36.0, 0))
	k.tube(Vector3(0, 0.22, 0), rad * 0.3, rad * 0.3, 0.2, col * 0.6, "y", 8)
	for i in 3: k.box(Vector3(0, 0.23, 0), Vector3(rad * 1.4, 0.06, rad * 0.14), col * 0.7, Vector3(0, i * 60.0, 0))

# ---------- weather ----------
## Translucent streaks between the ground and the fighters: they never cover a bullet.
func _dust(count: int, v: Vector3, y: Vector2, size: Vector2, col: Color) -> void:
	var pv := PackedVector3Array(); var pc := PackedColorArray(); var pn := PackedVector3Array()
	var o := [Vector3(-0.5, 0, 0), Vector3(-0.2, 0, -0.42), Vector3(0.25, 0, -0.5), Vector3(0.5, 0, 0), Vector3(0.2, 0, 0.5), Vector3(-0.25, 0, 0.4)]
	for i in 6:
		for q in [Vector3.ZERO, o[i], o[(i + 1) % 6]]:
			pv.append(q * Vector3(size.x, 1, size.y))
			pn.append(Vector3.UP)
			pc.append(col if q == Vector3.ZERO else Color(col, 0.0))
	var mi := _mesh_node(pv, pn, pc, haze_mat())
	dust_v = v
	dust_p.clear()
	var xs := []
	for i in count:
		dust_p.append([Vector3(rng.randf_range(-32, 32), GROUND + rng.randf_range(y.x, y.y), rng.randf_range(-30, 18)), rng.randf_range(0.6, 1.5)])
		xs.append(Transform3D())
	var n := scatter(self, mi.mesh, xs)
	mi.free()
	n.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	n.custom_aabb = AABB(Vector3(-60, -10, -50), Vector3(120, 12, 90))
	dust = n.multimesh
	extras.append(n)

func _lightning() -> void:
	bolt = MeshInstance3D.new()
	bolt.visible = false
	bolt.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	bolt.position.y = GROUND + 6.2
	add_child(bolt)
	glare = DirectionalLight3D.new()
	glare.light_color = Color("b8b4ff")
	glare.visible = false
	glare.rotation_degrees = Vector3(-60, 60, 0)
	add_child(glare)
	extras.append(bolt)
	extras.append(glare)

func _strike() -> void:
	var k := Kit.new()
	k.outline = 0.0
	var end := Vector3(rng.randf_range(9, 20) * (1.0 if rng.randf() < 0.5 else -1.0), 0, rng.randf_range(-20, 2))
	var dir := Vector3(1, 0, 0).rotated(Vector3.UP, rng.randf() * TAU)
	for i in 9:
		var q := end + dir.rotated(Vector3.UP, rng.randf_range(-0.9, 0.9)) * rng.randf_range(1.2, 2.8)
		M.bar(k, end, q, 0.24 - i * 0.02, Color("a8a2e0"))
		if i % 3 == 1: M.bar(k, q, q + dir.rotated(Vector3.UP, rng.randf_range(-1.6, 1.6)) * 2.0, 0.08, Color("8a84c8"))
		end = q
	var m := k.mesh()
	m.surface_set_material(0, flat_mat())
	bolt.mesh = m
	bolt_age = 0.0

func tick(dt: float) -> void:
	for c in live:
		for n in c.get_children():
			if n.get_child_count() > 0: Kit.animate(n, dt)
	if dust:
		var yaw := Basis(Vector3.UP, -atan2(dust_v.z, dust_v.x)) if absf(dust_v.x) > absf(dust_v.z) else Basis()
		for i in dust_p.size():
			var q: Array = dust_p[i]
			var p: Vector3 = q[0]
			p += (dust_v * q[1] + Vector3(0, 0, speed * 0.8)) * dt
			if p.x > 34.0: p.x -= 68.0
			elif p.x < -34.0: p.x += 68.0
			if p.z > 18.0:
				p.z -= 50.0
				p.x = rng.randf_range(-34, 34)
			q[0] = p
			dust.set_instance_transform(i, Transform3D(yaw * Basis.from_scale(Vector3.ONE * q[1]), p))
	if bolt:
		bolt_t -= dt
		bolt_age += dt
		if bolt_t <= 0.0:
			bolt_t = rng.randf_range(2.5, 6.0)
			_strike()
		bolt.visible = bolt_age < 0.1 or (bolt_age > 0.16 and bolt_age < 0.26)
		glare.light_energy = maxf(0.0, 0.7 - bolt_age * 2.0)
		glare.visible = glare.light_energy > 0.0
