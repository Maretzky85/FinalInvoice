class_name Kit
extends RefCounted
## Builds low-poly models from convex pieces, merged into one mesh per part (1-3 draw calls), with comic ink outlines.
## Axes: +x right, +y up (towards the camera), -z forward / up the screen. The player's nose points to -z; enemies' noses to +z.
## Units: the playfield is 30 wide; the player ship is about 2.6 wide.
##   var k := Kit.new()
##   k.box(Vector3(0,0,0), Vector3(1,0.5,2), Color.RED)       # centre, size, colour
##   k.mirror = true  ; k.cone(...)  ; k.mirror = false        # also builds the piece at -x
##   k.glow = true    ; k.ball(...)  ; k.glow = false          # unshaded, bright (engines, lamps, eyes)
##   k.part("rotor", Vector3(0,1,0), Vector3(0,12,0))          # next pieces go to a child that spins (radians/s), origin there
##   return k.build()                                           # Node3D
var mirror := false
var glow := false
var outline := 0.055        ## ink thickness; 0 = none
var parts := []             # [{name, pos, spin, v, n, c, s, gv, gn, gc, gs}]
static var _mat: ShaderMaterial
static var _glow_mat: ShaderMaterial
static var _ink := {}
static var _cache := {}

func _init() -> void:
	part("body")

func part(name: String, pos := Vector3.ZERO, spin := Vector3.ZERO) -> void:
	parts.append({"name": name, "pos": pos, "spin": spin,
		"v": PackedVector3Array(), "n": PackedVector3Array(), "c": PackedColorArray(), "s": PackedVector3Array(),
		"gv": PackedVector3Array(), "gn": PackedVector3Array(), "gc": PackedColorArray(), "gs": PackedVector3Array()})

## Any convex solid: pts + faces (index lists, any winding).
func solid(pts: Array, faces: Array, col: Color) -> void:
	_solid(pts, faces, col)
	if mirror:
		var m := []
		for q in pts: m.append(Vector3(-q.x, q.y, q.z))
		_solid(m, faces, col)

func _solid(pts: Array, faces: Array, col: Color) -> void:
	var mid := Vector3.ZERO
	for q in pts: mid += q
	mid /= pts.size()
	var d: Dictionary = parts[-1]
	var pre := "g" if glow else ""
	var lc := col   # the Compatibility renderer shows vertex colours as they are
	var V: PackedVector3Array = d[pre + "v"]; var N: PackedVector3Array = d[pre + "n"]
	var C: PackedColorArray = d[pre + "c"]; var S: PackedVector3Array = d[pre + "s"]
	for f in faces:
		var a: Vector3 = pts[f[0]]
		for i in range(1, f.size() - 1):
			var b: Vector3 = pts[f[i]]
			var c: Vector3 = pts[f[i + 1]]
			var nn := (b - a).cross(c - a)
			if nn.length_squared() < 1e-12: continue
			nn = nn.normalized()
			var tri := [a, b, c]
			if nn.dot((a + b + c) / 3.0 - mid) > 0.0: tri = [a, c, b]   # Godot front faces are clockwise
			else: nn = -nn
			for q in tri:
				V.append(q); N.append(nn); C.append(lc); S.append((q - mid).normalized())
	d[pre + "v"] = V; d[pre + "n"] = N; d[pre + "c"] = C; d[pre + "s"] = S

static func _basis(rot: Vector3) -> Basis:
	return Basis.from_euler(rot * PI / 180.0)

## rot in degrees everywhere. taper shrinks the -z end: (x, y) factors.
func box(pos: Vector3, size: Vector3, col: Color, rot := Vector3.ZERO, taper := Vector2.ONE) -> void:
	var b := _basis(rot)
	var h := size * 0.5
	var pts := []
	for z in [-1.0, 1.0]:
		var t := taper if z < 0 else Vector2.ONE
		for q in [Vector2(-1, -1), Vector2(1, -1), Vector2(1, 1), Vector2(-1, 1)]:
			pts.append(pos + b * Vector3(q.x * h.x * t.x, q.y * h.y * t.y, z * h.z))
	solid(pts, [[0, 1, 2, 3], [4, 5, 6, 7], [0, 1, 5, 4], [1, 2, 6, 5], [2, 3, 7, 6], [3, 0, 4, 7]], col)

## Cylinder / cone / barrel along an axis ("x", "y" or "z"). r1 at the negative end, r2 at the positive end.
func tube(pos: Vector3, r1: float, r2: float, length: float, col: Color, axis := "z", sides := 8, rot := Vector3.ZERO) -> void:
	var b := _basis(rot)
	var pts := []
	var faces := []
	for i in sides:
		var a := TAU * (i + 0.5) / sides
		for e in 2:
			var r := maxf(0.001, r1 if e == 0 else r2)
			var l := (e - 0.5) * length
			var q := Vector3(cos(a) * r, sin(a) * r, l)
			if axis == "y": q = Vector3(cos(a) * r, l, sin(a) * r)
			elif axis == "x": q = Vector3(l, cos(a) * r, sin(a) * r)
			pts.append(pos + b * q)
		var j := (i + 1) % sides
		faces.append([i * 2, i * 2 + 1, j * 2 + 1, j * 2])
	faces.append(range(0, sides * 2, 2))
	faces.append(range(1, sides * 2, 2))
	solid(pts, faces, col)

func cone(pos: Vector3, r: float, length: float, col: Color, axis := "z", sides := 6, rot := Vector3.ZERO) -> void:
	tube(pos, 0.0, r, length, col, axis, sides, rot)

## Low-poly ellipsoid.
func ball(pos: Vector3, radii: Vector3, col: Color, sides := 8, rings := 4, rot := Vector3.ZERO) -> void:
	var b := _basis(rot)
	var pts := [pos + b * Vector3(0, radii.y, 0)]
	for r in range(1, rings):
		var th := PI * r / rings
		for i in sides:
			var a := TAU * (i + 0.5 * (r % 2)) / sides
			pts.append(pos + b * Vector3(cos(a) * sin(th) * radii.x, cos(th) * radii.y, sin(a) * sin(th) * radii.z))
	pts.append(pos + b * Vector3(0, -radii.y, 0))
	var faces := []
	var last := pts.size() - 1
	for i in sides:
		var j := (i + 1) % sides
		faces.append([0, 1 + i, 1 + j])
		faces.append([last, last - sides + i, last - sides + j])
		for r in range(0, rings - 2):
			var o := 1 + r * sides
			if r % 2 == 0:
				faces.append([o + i, o + j, o + sides + i]); faces.append([o + j, o + sides + j, o + sides + i])
			else:
				faces.append([o + i, o + j, o + sides + j]); faces.append([o + i, o + sides + j, o + sides + i])
	solid(pts, faces, col)

## Flat plate from an outline seen from above ([[x, z], ...], convex), from y0 to y1. top scales the upper face (bevel). Great for wings.
func plate(outline_xz: Array, y0: float, y1: float, col: Color, top := 1.0, tilt := 0.0) -> void:
	var n := outline_xz.size()
	var mid := Vector2.ZERO
	for q in outline_xz: mid += Vector2(q[0], q[1])
	mid /= n
	var pts := []
	for q in outline_xz: pts.append(Vector3(q[0], y0 + tilt * q[0], q[1]))
	for q in outline_xz:
		var w := mid + (Vector2(q[0], q[1]) - mid) * top
		pts.append(Vector3(w.x, y1 + tilt * w.x, w.y))
	var faces := [range(0, n), range(n, 2 * n)]
	for i in n:
		var j := (i + 1) % n
		faces.append([i, j, n + j, n + i])
	solid(pts, faces, col)

## Faceted dome / rock with random dents; the same seed gives the same rock.
func rock(pos: Vector3, radii: Vector3, col: Color, sd := 1, sides := 7, rings := 4) -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = sd
	var keep := mirror
	mirror = false
	var before: int = parts[-1]["v"].size()
	ball(pos, radii, col, sides, rings, Vector3(0, rng.randf() * 90.0, 0))
	var d: Dictionary = parts[-1]
	var V: PackedVector3Array = d.v; var N: PackedVector3Array = d.n; var C: PackedColorArray = d.c
	for i in range(before, V.size()):
		var q := V[i] - pos
		var h := float(hash(Vector3i((q * 40.0).round()) + Vector3i(sd, 0, 0)) % 1000) / 1000.0
		V[i] = pos + q * (0.78 + 0.4 * h)
	for i in range(before, V.size(), 3):
		var nn := (V[i + 2] - V[i]).cross(V[i + 1] - V[i]).normalized()
		var sh := 0.92 + 0.16 * rng.randf()
		for j in 3:
			N[i + j] = nn
			C[i + j] = Color(C[i + j].r * sh, C[i + j].g * sh, C[i + j].b * sh)
	d.v = V; d.n = N; d.c = C
	mirror = keep

# ---------- output ----------
static func body_material() -> ShaderMaterial:
	if _mat == null:
		_mat = ShaderMaterial.new()
		_mat.shader = load("res://models/toon.gdshader")
	return _mat

static func glow_material() -> ShaderMaterial:
	if _glow_mat == null:
		_glow_mat = ShaderMaterial.new()
		_glow_mat.shader = load("res://models/glow.gdshader")
	return _glow_mat

static func ink_material(w: float) -> ShaderMaterial:
	if not _ink.has(w):
		var m := ShaderMaterial.new()
		m.shader = load("res://models/ink.gdshader")
		m.set_shader_parameter("width", w)
		_ink[w] = m
	return _ink[w]

static func _surface(mesh: ArrayMesh, v: PackedVector3Array, n: PackedVector3Array, c: PackedColorArray, s: PackedVector3Array, mat: Material) -> void:
	if v.is_empty(): return
	var a := []
	a.resize(Mesh.ARRAY_MAX)
	a[Mesh.ARRAY_VERTEX] = v
	a[Mesh.ARRAY_NORMAL] = n
	a[Mesh.ARRAY_COLOR] = c
	var u1 := PackedVector2Array(); var u2 := PackedVector2Array()
	u1.resize(v.size()); u2.resize(v.size())
	for i in v.size():
		u1[i] = Vector2(s[i].x, s[i].y)
		u2[i] = Vector2(s[i].z, 0.0)
	a[Mesh.ARRAY_TEX_UV] = u1
	a[Mesh.ARRAY_TEX_UV2] = u2
	mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, a)
	mesh.surface_set_material(mesh.get_surface_count() - 1, mat)

func mesh_of(d: Dictionary) -> ArrayMesh:
	var m := ArrayMesh.new()
	_surface(m, d.v, d.n, d.c, d.s, body_material())
	_surface(m, d.gv, d.gn, d.gc, d.gs, glow_material())
	if outline > 0.0: _surface(m, d.v, d.n, d.c, d.s, ink_material(outline))
	return m

## One mesh with everything (for MultiMesh scenery). Ignores part offsets and spin.
func mesh() -> ArrayMesh:
	return mesh_of(parts[0])

func build() -> Node3D:
	var root := Node3D.new()
	for d in parts:
		if d.v.is_empty() and d.gv.is_empty(): continue
		var mi := MeshInstance3D.new()
		mi.name = d.name
		mi.mesh = mesh_of(d)
		mi.position = d.pos
		if d.spin != Vector3.ZERO: mi.set_meta("spin", d.spin)
		root.add_child(mi)
	return root

## Model by id "file/name": calls res://models/<file>.gd  static func build(name: String) -> Node3D. Cached, returns a copy.
## An unknown id gives a pink crate instead of a crash.
static func model(id: String) -> Node3D:
	if not _cache.has(id):
		var bits := id.split("/")
		var n: Node3D = null
		var path := "res://models/%s.gd" % bits[0]
		if bits.size() == 2 and ResourceLoader.exists(path): n = load(path).build(bits[1])
		if n == null:
			push_warning("Kit: no model " + id)
			var k := Kit.new()
			k.box(Vector3.ZERO, Vector3(1.5, 1, 1.5), Color.HOT_PINK)
			n = k.build()
		_cache[id] = n
	return _cache[id].duplicate()

## Call every frame for models with spinning parts.
static func animate(n: Node3D, dt: float) -> void:
	for c in n.get_children():
		if c.has_meta("spin"): c.rotation += (c.get_meta("spin") as Vector3) * dt
