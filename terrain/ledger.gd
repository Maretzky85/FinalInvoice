extends Terrain
## The Ledger: inside the accounting machine. Scenes: grid, vault, core, audit (core on red alert), corrupted.
## Nearly everything is one unit box in a MultiMesh; the shader draws neon edges, data bits and digits on it.
## Instance colour = neon colour, alpha = style: .1 edges, .3 data bits, .5 digits, .7 cell with a number, .9 light trail, 1 solid light.
const COMMON := "
float h1(float hn) { return fract(sin(hn * 127.1) * 43758.5); }
float h2(vec2 hp) { return fract(sin(dot(hp, vec2(127.1, 311.7))) * 43758.5); }
float dig(vec2 du, float dn) {
	if (du.x < 0.0 || du.x >= 1.0 || du.y < 0.0 || du.y >= 1.0) return 0.0;
	int d = int(dn); int b = 31599;
	if (d == 1) b = 11415; else if (d == 2) b = 29671; else if (d == 3) b = 29647; else if (d == 4) b = 23497; else if (d == 5) b = 31183;
	else if (d == 6) b = 31215; else if (d == 7) b = 29257; else if (d == 8) b = 31727; else if (d == 9) b = 31695;
	int i = 14 - (int(du.y * 5.0) * 3 + int(du.x * 3.0));
	return float((b >> i) & 1);
}
float number(vec2 np, float ns) { // endless field of digits, cell 1 x 1.5
	vec2 nc = floor(vec2(np.x, np.y / 1.5)); vec2 nf = vec2(fract(np.x), fract(np.y / 1.5));
	return dig((nf - vec2(0.18, 0.16)) / vec2(0.64, 0.68), floor(h2(nc + ns) * 9.99));
}
"
const BOX := "shader_type spatial; render_mode unshaded, shadows_disabled;
uniform float dim = 1.0; uniform vec3 base = vec3(0.02, 0.035, 0.08);
varying vec3 v; varying vec3 s; varying vec3 n; varying vec4 c; varying flat float id;
" + COMMON + "
void vertex() {
	s = vec3(length(MODEL_MATRIX[0].xyz), length(MODEL_MATRIX[1].xyz), length(MODEL_MATRIX[2].xyz));
	v = VERTEX * s; n = NORMAL; c = COLOR; id = floor(h2(floor(s.xy * 50.0 + 0.5) + COLOR.rb) * 97.0);
}
void fragment() {
	vec3 a = abs(n); vec2 p; vec2 hs; float lit = 1.0;
	if (a.y > 0.5) { p = v.xz; hs = s.xz * 0.5; }
	else if (a.x > 0.5) { p = vec2(v.z * sign(n.x), -v.y); hs = s.zy * 0.5; lit = 0.5; }
	else { p = vec2(v.x, -v.y); hs = s.xy * 0.5; lit = 0.7; }
	vec2 e = hs - abs(p); float ed = min(e.x, e.y);
	float up = clamp(v.y / s.y + 0.5, 0.0, 1.0);
	vec3 col = base * (0.5 + lit) * mix(0.35, 1.0, up) + c.rgb * 0.05 * up;
	float line = smoothstep(0.13, 0.07, ed) * mix(0.25, 1.0, up);
	float mark = 0.0;
	if (c.a < 0.2) { mark = smoothstep(0.05, 0.02, abs(ed - 0.38)) * 0.35 * step(0.9, min(hs.x, hs.y)); }
	else if (c.a < 0.4) {
		vec2 g = p / vec2(0.55, 0.36); vec2 k = floor(g); vec2 f = fract(g);
		float on = step(0.66, h2(k + id)) * step(0.25, h2(k + id + floor(TIME * (0.6 + h1(id)) + h2(k) * 5.0)));
		mark = on * step(0.18, f.x) * step(0.3, f.y) * step(0.3, ed) * 0.6;
	} else if (c.a < 0.6) {
		vec2 q = p / 0.72; float cl = floor(q.x); q.y += floor(TIME * (1.0 + 3.0 * h1(cl + id)) ) * 1.5;
		mark = number(q, id) * step(0.25, ed) * (0.25 + 0.6 * h1(cl * 3.0 + id));
	} else if (c.a < 0.8) {
		float z = min(hs.y * 1.1, hs.x * 2.0 / 3.6); vec2 q = (p + vec2(z * 1.5, z * 0.75)) / z;
		mark = step(0.0, q.x) * step(q.x, 3.0) * step(0.0, q.y) * step(q.y, 1.5) * number(q + vec2(0.0, floor(TIME * 0.7 + id) * 1.5), id) * 0.75;
	} else if (c.a < 0.95) { mark = pow(clamp(v.z / s.z + 0.5, 0.0, 1.0), 2.0); line = mark; }
	else { mark = 1.0; }
	col += c.rgb * max(line, mark);
	ALBEDO = col * dim;
}"
const FLOOR := "shader_type spatial; render_mode unshaded, shadows_disabled, depth_draw_never;
uniform vec3 base = vec3(0.01, 0.02, 0.05); uniform vec3 minor = vec3(0.03, 0.09, 0.2); uniform vec3 major = vec3(0.05, 0.22, 0.45); uniform vec3 pulse = vec3(0.25, 0.7, 1.0);
uniform float glass = 0.72; uniform float digits = 0.0; uniform float hole = 0.0;
varying vec2 q;
" + COMMON + "
float ln(float x, float pitch, float w) { float d = abs(fract(x / pitch + 0.5) - 0.5) * pitch; float aa = fwidth(x); return 1.0 - smoothstep(w, w + aa * 1.2, d); }
void vertex() { q = VERTEX.xz; }
void fragment() {
	float mi = max(ln(q.x, 2.0, 0.02), ln(q.y, 2.0, 0.02));
	float ma = max(ln(q.x, 8.0, 0.05), ln(q.y, 8.0, 0.05));
	vec3 col = base + minor * mi + major * ma;
	float lx = floor(q.x / 4.0 + 0.5); float dir = h1(lx + 3.0) < 0.5 ? -1.0 : 1.0;   // pulses run up and down the lanes
	float f = fract(q.y / 32.0 * dir + TIME * (0.25 + 0.5 * h1(lx)) + h1(lx * 7.0));
	col += pulse * ln(q.x, 4.0, 0.045) * smoothstep(0.7, 1.0, f) * 0.8;
	float lz = floor(q.y / 8.0 + 0.5); lz = mod(lz + 8.0, 4.0);
	float g = fract(q.x / 60.0 + TIME * (0.12 + 0.2 * h1(lz + 9.0)) + h1(lz * 5.0));
	col += pulse * ln(q.y, 8.0, 0.05) * smoothstep(0.85, 1.0, g) * 0.6;
	vec2 cr = abs(fract(q / 8.0 + 0.5) - 0.5) * 8.0; col += major * step(cr.x + cr.y, 0.36);
	if (digits > 0.0) {
		vec2 c = floor(q / vec2(4.0, 2.0)); float on = step(0.45, h2(c + 0.5));
		vec2 u = (fract(q / vec2(4.0, 2.0)) * vec2(4.0, 2.0) - vec2(0.5, 0.45)) / 0.75;
		if (u.x > 0.0 && u.x < 4.0 && u.y > 0.0 && u.y < 1.5) col += major * digits * on * number(u + vec2(0.0, floor(TIME * 0.4 * h2(c + 9.0)) * 1.5), floor(h2(c) * 50.0));
	}
	float al = glass;
	if (hole > 0.0) { float m = max(mi * 0.5, ma); al = max(m, 0.12); al *= smoothstep(7.0, 12.0, abs(q.x)) * 0.8 + 0.2; }
	ALBEDO = col; ALPHA = clamp(al + (mi + ma) * 0.3, 0.0, 1.0);
}"
## Wireframe of a height field (style 0) or of any triangle mesh (style 1: UV = barycentric), with glitches.
const WIRE := "shader_type spatial; render_mode unshaded, shadows_disabled;
uniform vec3 col = vec3(0.1, 0.5, 0.5); uniform float style = 0.0; uniform float glitch = 1.0;
varying vec3 v; varying vec4 c; varying float torn; varying vec3 nn;
" + COMMON + "
void vertex() {
	v = VERTEX; c = COLOR; nn = NORMAL;
	float row = floor(VERTEX.z / 2.0 + 0.5); torn = 0.0;
	if (style < 0.5) {
		float a = step(0.95, h1(row * 1.7 + floor(TIME * 2.5) * 0.37)) * glitch;
		VERTEX.x += a * (h1(row + floor(TIME * 9.0)) - 0.5) * 5.0; VERTEX.y += a * 0.4; torn = a;
	}
}
void fragment() {
	float l; float fill = 0.17 + 0.05 * clamp(v.y, 0.0, 4.0);
	if (style < 0.5) {
		vec2 d = abs(fract(v.xz / 2.0 + 0.5) - 0.5) * 2.0; vec2 aa = fwidth(v.xz);
		l = 1.0 - min(smoothstep(0.035, 0.035 + aa.x * 1.2, d.x), smoothstep(0.035, 0.035 + aa.y * 1.2, d.y));
		l *= 0.30 + 0.16 * clamp(v.y, 0.0, 4.0);
		float scan = fract(v.z / 32.0 + TIME * 0.22); l += smoothstep(0.985, 1.0, scan) * 0.35;
	} else {
		vec3 b = vec3(UV, 1.0 - UV.x - UV.y); float m = min(b.x, min(b.y, b.z)); float w = fwidth(m);
		l = (1.0 - smoothstep(w * 0.8, w * 2.0, m)) * 0.75; fill = 0.12 + 0.1 * max(0.0, nn.y);
	}
	vec3 k = col * c.rgb;
	ALBEDO = mix(k * fill + vec3(0.004, 0.006, 0.02), k, clamp(l, 0.0, 1.0)) + torn * vec3(0.25, 0.02, 0.18);
}"
## Concentric machine rings on a flat quad (polar), additive.
const RINGS := "shader_type spatial; render_mode unshaded, shadows_disabled, blend_add, depth_draw_never;
uniform vec3 col = vec3(0.1, 0.35, 0.8); uniform float r0 = 10.0; uniform float r1 = 14.0; uniform float n = 48.0; uniform float power = 1.0; uniform float sd = 0.0;
varying vec2 p;
" + COMMON + "
void vertex() { p = VERTEX.xz; }
void fragment() {
	float r = length(p); if (r < r0 - 0.3 || r > r1 + 0.3) discard;
	float a = atan(p.y, p.x) / 6.28318 + 0.5; float u = (r - r0) / (r1 - r0); float aa = fwidth(r);
	float l = 1.0 - smoothstep(0.07, 0.07 + aa, min(abs(r - r0), abs(r - r1)));
	float seg = floor(a * n); float f = fract(a * n);
	float on = step(0.45, h1(seg + sd)) * step(0.12, f) * step(0.2, u) * step(u, 0.8);
	float tick = step(f, 0.06) * step(u, 0.6);
	float run = smoothstep(0.8, 1.0, fract(a + TIME * 0.08 * (h1(sd) > 0.5 ? 1.0 : -1.0)));
	float dg = 0.0; float k = (r1 - r0) * 0.5;
	vec2 q = vec2(a * 6.28318 * (r0 + r1) * 0.5 / k * 1.2, (1.0 - u) * 1.5 * 1.35 - 0.26);
	if (q.y > 0.0 && q.y < 1.5) dg = number(q, sd);
	float m = max(l, tick * 0.6) + (sd > 5.0 ? dg * 0.7 : on * 0.22) + run * 0.35 * step(u, 1.0) * step(0.0, u);
	ALBEDO = col * m * power;
}"
const BLUE := Color(.10, .38, .85)
const DEEP := Color(.05, .17, .45)
const ICE := Color(.35, .62, .85)
const GOLD := Color(.46, .28, .07)
const AMBER := Color(.58, .28, .04)
const MAG := Color(.55, .07, .36)
const RED := Color(.55, .05, .12)
static var _m := {}
static var _unit: ArrayMesh
var movers := []      # [MultiMeshInstance3D, [[x, z, speed, length, cross]]]
var spinners := []    # [node, radians/s]
var global: Node3D

func look(sc: String) -> Dictionary:
	var d := {"sky": Color("02040c"), "ambient": Color("93a4e0"), "ambient_energy": 0.8, "sun": Color("dfe6ff"), "sun_energy": 1.35, "sun_dir": Vector3(-.45, -1, -.4),
		"fog": Color("030817"), "fog_near": 40.0, "fog_far": 95.0, "fog_density": 0.7}
	match sc:
		"vault": d.merge({"sky": Color("080502"), "fog": Color("0a0603"), "ambient": Color("c0a890"), "sun": Color("ffe9c8")}, true)
		"core": d.merge({"fog_near": 46.0, "fog_far": 150.0, "fog_density": .8}, true)
		"audit": d.merge({"sky": Color("070208"), "fog": Color("0b020a"), "fog_near": 46.0, "fog_far": 150.0, "fog_density": .8, "ambient": Color("b0a0d8")}, true)
		"corrupted": d.merge({"sky": Color("03030a"), "fog": Color("05040f"), "ambient": Color("a8a0d8")}, true)
	return d

# ---------- materials and meshes ----------
static func _mat(key: String, code: String, par := {}) -> ShaderMaterial:
	if not _m.has(key):
		var s: Shader = _m.get(code)
		if s == null:
			s = Shader.new()
			s.code = code
			_m[code] = s
		var x := ShaderMaterial.new()
		x.shader = s
		for q in par: x.set_shader_parameter(q, par[q])
		_m[key] = x
	return _m[key]

static func _box_mesh() -> ArrayMesh:
	if _unit == null:
		var k := Kit.new()
		k.outline = 0.0
		k.box(Vector3.ZERO, Vector3.ONE, Color.WHITE)
		_unit = k.mesh()
	return _unit

static func _put(parent: Node3D, mesh: Mesh, mat: Material, xf: Array, cols: Array) -> MultiMeshInstance3D:
	if xf.is_empty(): return null
	var n := scatter(parent, mesh, xf, cols)
	n.material_override = mat
	n.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	return n

static func _flat(parent: Node3D, mat: Material, w: float, l: float, pos: Vector3) -> MeshInstance3D:
	var pm := PlaneMesh.new()
	pm.size = Vector2(w, l)
	var n := MeshInstance3D.new()
	n.mesh = pm
	n.material_override = mat
	mat.render_priority = -1
	n.position = pos
	n.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	parent.add_child(n)
	return n

## Collects boxes; draws them once, and once more upside down under the glass.
class Boxes:
	var xf := []
	var cols := []
	func add(x: float, z: float, w: float, h: float, l: float, c: Color, style: float, y := 0.0, rot := 0.0) -> void:
		xf.append(Transform3D(Basis(Vector3.UP, rot).scaled_local(Vector3(w, h, l)), Vector3(x, y + h * 0.5, z)))
		cols.append(Color(c.r, c.g, c.b, style))

static func _flush(b: Boxes, p: Node3D, mat: Material, mirror: Material = null) -> void:
	_put(p, _box_mesh(), mat, b.xf, b.cols)
	if mirror == null: return
	var low := []
	for t in b.xf:
		var o: Transform3D = t
		o.origin.y = -o.origin.y - 0.05
		low.append(o)
	_put(p, _box_mesh(), mirror, low, b.cols)

## Barycentric wireframe version of a Kit mesh.
static func _wire(key: String, make: Callable) -> ArrayMesh:
	if not _m.has(key):
		var k := Kit.new()
		k.outline = 0.0
		make.call(k)
		var src := k.mesh().surface_get_arrays(0)
		var n: int = src[Mesh.ARRAY_VERTEX].size()
		var uv := PackedVector2Array()
		uv.resize(n)
		for i in n: uv[i] = [Vector2(1, 0), Vector2(0, 1), Vector2.ZERO][i % 3]
		var a := []
		a.resize(Mesh.ARRAY_MAX)
		a[Mesh.ARRAY_VERTEX] = src[Mesh.ARRAY_VERTEX]
		a[Mesh.ARRAY_NORMAL] = src[Mesh.ARRAY_NORMAL]
		a[Mesh.ARRAY_COLOR] = src[Mesh.ARRAY_COLOR]
		a[Mesh.ARRAY_TEX_UV] = uv
		var m := ArrayMesh.new()
		m.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, a)
		_m[key] = m
	return _m[key]

# ---------- scenes ----------
func change_scene(sc: String) -> void:
	movers.clear()
	spinners.clear()
	if global: global.queue_free()
	global = Node3D.new()
	add_child(global)
	super(sc)
	var r := RandomNumberGenerator.new()
	r.seed = 77
	match sc:
		"vault": _traffic(r, 12, [GOLD, AMBER, ICE], true)
		"core", "audit":
			_machine(sc == "audit")
			_traffic(r, 10, [ICE, Color(.2, .6, 1)] if sc == "core" else [RED, MAG, ICE], false)
		"corrupted": _traffic(r, 12, [ICE, MAG, AMBER], false)
		_: _traffic(r, 22, [ICE, Color(.2, .6, 1), AMBER, MAG], false)

func build_chunk(sc: String, r: RandomNumberGenerator, i: int) -> Node3D:
	var n := Node3D.new()
	match sc:
		"vault": _vault(n, r, i)
		"core": _core(n, r, i, false)
		"audit": _core(n, r, i, true)
		"corrupted": _corrupted(n, r, i)
		_: _grid(n, r, i)
	return n

func _grid(n: Node3D, r: RandomNumberGenerator, i: int) -> void:
	_flat(n, _mat("f_grid", FLOOR), WIDTH, LEN, Vector3(0, 0, 0))
	n.get_child(0).position.z = -LEN / 2
	var b := Boxes.new()
	var used := {}
	for gx in range(-11, 12):
		for gz in 8:
			var x := gx * 4.0 + 2.0
			var z := -gz * 4.0 - 2.0
			if used.has([gx, gz]): continue
			var out := absf(x) > 11.0
			if r.randf() > (0.74 if out else 0.3): continue
			var c: Color = [BLUE, BLUE, DEEP, BLUE, ICE, AMBER][r.randi() % 6] if r.randf() < .86 else MAG
			if not out: c = [BLUE, DEEP, DEEP, ICE][r.randi() % 4] * .75
			var h := r.randf_range(1.6, 5.0) if out else r.randf_range(.25, 1.1)
			var big := out and gz < 7 and r.randf() < .22 and not used.has([gx, gz + 1])
			if big:
				used[[gx, gz + 1]] = true
				b.add(x, z - 2, 3.1, h, 7.1, c, .3)
				b.add(x, z - 2, 2.2, .7, 5.6, c, .5, h)
				continue
			match r.randi() % 5:
				0:  # stepped tower
					b.add(x, z, 3.2, h * .55, 3.2, c, .3)
					b.add(x, z, 2.2, h * .3, 2.2, c, .1, h * .55)
					b.add(x, z, 1.1, h * .15 + .1, 1.1, c, 1.0, h * .85)
				1:  # four pillars
					for q in [[-1, -1], [1, -1], [-1, 1], [1, 1]]: b.add(x + q[0] * .85, z + q[1] * .85, 1.2, h * r.randf_range(.5, 1), 1.2, c, .3)
				2:  # rack of plates
					for q in 4: b.add(x, z - 1.2 + q * .8, 3.0, h * .8, .4, c, .1)
				3:  # chip with legs
					b.add(x, z, 2.4, maxf(.35, h * .4), 2.4, c, .7)
					for q in 4:
						b.add(x - 1.45, z - .9 + q * .6, .5, .1, .16, c, 1.0)
						b.add(x + 1.45, z - .9 + q * .6, .5, .1, .16, c, 1.0)
				_: b.add(x, z, 2.6, h, 2.6, c, .3 if h > 1.2 else .5)
	if i % 3 == 0:   # a monument on one side
		var s := -1.0 if i % 2 else 1.0
		for k in 5: b.add(s * 19, -16, 11 - k * 2.2, .9, 11 - k * 2.2, [BLUE, DEEP, BLUE, ICE, AMBER][k], .1 if k < 4 else 1.0, k * .9)
	if i % 3 == 1:   # skyway
		b.add(0, -20, WIDTH, .25, 1.6, DEEP, .1, 3.2)
		for k in range(-5, 6): b.add(k * 8.0, -20, .5, 3.2, .5, BLUE, .1)
	_flush(b, n, _mat("b_grid", BOX), _mat("b_gridm", BOX, {"dim": .55}))

func _vault(n: Node3D, r: RandomNumberGenerator, i: int) -> void:
	_flat(n, _mat("f_vault", FLOOR, {"base": Vector3(.022, .014, .006), "minor": Vector3(.07, .042, .012), "major": Vector3(.24, .13, .03), "pulse": Vector3(1.0, .6, .15), "digits": .75, "glass": .8}), WIDTH, LEN, Vector3(0, 0, -LEN / 2))
	var b := Boxes.new()
	for s in [-1.0, 1.0]:
		for k in 4:   # the colonnade
			var z := -4.0 - k * 8.0
			b.add(s * 15.5, z, 4.6, .5, 4.6, GOLD, .1)
			b.add(s * 15.5, z, 3.4, 4.2, 3.4, GOLD, .5, .5)
			b.add(s * 15.5, z, 4.2, .35, 4.2, GOLD * 1.2, .1, 4.65)
			b.add(s * 15.5, z, 3.0, .12, 2.0, GOLD, .7, 5.0)
			for q in 3: b.add(s * (21.5 + q * 5), z, 4.4, r.randf_range(2.4, 5), 5.6, GOLD if r.randf() < .75 else DEEP * 1.4, .5 if r.randf() < .6 else .3)
			b.add(s * 18.7, z - 4, .5, 2.6, 7.4, AMBER, .1)
		b.add(s * 12.2, -16, .35, .3, LEN, AMBER, 1.0)
	for k in 9:   # bullion and cells on the floor
		var x := (r.randi_range(-4, 4)) * 2.4
		var z := -2.5 - r.randi_range(0, 7) * 3.8
		match r.randi() % 4:
			0:
				for q in 3:
					for w in 3 - q: b.add(x + (w - (2 - q) / 2.0) * .8, z, .72, .4, 1.7, Color(.6, .37, .08), .1, q * .4)
			1: b.add(x, z, 2.2, .4, 1.2, GOLD, .7)
			2: b.add(x, z, 2.2, .16, 1.2, ICE * .8, .7, r.randf_range(1, 2.6))
			3:
				for q in 5: b.add(x + (q - 2) * .55, z, .45, .3 + 1.7 * absf(sin(q * 1.7 + i + k)), .45, [GOLD, AMBER][q % 2], .1)
	if i % 2 == 0:   # beam with a running total
		b.add(0, -15.8, 32, .5, 2.0, GOLD, .5, 4.4)
	if i == 1 or i == 4:   # vault door in the floor
		for k in 12:
			var a := TAU * k / 12.0
			b.add(cos(a) * 7, -16 + sin(a) * 7, 3.4, .3, 1.0, Color(.7, .42, .1), .1, .05, -a + PI / 2)
			b.add(cos(a) * 4.4, -16 + sin(a) * 4.4, .5, .25, 2.2, GOLD, 1.0 if k % 3 == 0 else .1, .05, -a + PI / 2)
	_flush(b, n, _mat("b_vault", BOX, {"base": Vector3(.055, .036, .02)}), _mat("b_vaultm", BOX, {"dim": .5, "base": Vector3(.055, .036, .02)}))

func _core(n: Node3D, r: RandomNumberGenerator, i: int, red: bool) -> void:
	var c1 := RED if red else BLUE
	var c2 := MAG if red else ICE
	_flat(n, _mat("f_core%s" % red, FLOOR, {"hole": 1.0, "base": Vector3(.03, .008, .02) if red else Vector3(.01, .025, .06), "minor": Vector3(.1, .02, .06) if red else Vector3(.03, .09, .2),
		"major": Vector3(.3, .04, .1) if red else Vector3(.06, .24, .5), "pulse": Vector3(1, .75, .9) if red else Vector3(.3, .75, 1)}), WIDTH, LEN, Vector3(0, 0, -LEN / 2))
	var b := Boxes.new()
	for s in [-1.0, 1.0]:
		b.add(s * 17, -16, 1.6, .5, LEN, c1, .1, -.6)
		for k in 8: b.add(s * 17, -2 - k * 4.0, .5, .12, 1.8, c2, 1.0, -.08)
		for k in 7:
			var x: float = s * r.randf_range(20, 40)
			var y := r.randf_range(-22, -1)
			var w := r.randf_range(2, 6)
			b.add(x, -r.randf_range(2, 30), w, r.randf_range(.6, 4), r.randf_range(2, 7), c1 if r.randf() < .8 else c2, [.1, .3, .5][r.randi() % 3], y)
		for k in 3:   # hanging data pylons
			var z := -4.0 - k * 10.0 - r.randf_range(0, 4)
			b.add(s * r.randf_range(11.5, 14), z, 1.3, 14, 1.3, c1, .5, -14.4)
	for k in 6:   # small plates adrift in the shaft
		b.add(r.randf_range(-11, 11), -r.randf_range(1, 31), r.randf_range(1, 3), .3, r.randf_range(1, 3), c1, .7, r.randf_range(-12, -2))
	if i % 3 == 0:
		b.add(0, -16, 34, .4, 3, c1, .1, -.7)
		for k in range(-7, 8): b.add(k * 2.2, -16, 1.4, .06, .9, c1, .7, -.3)
	_flush(b, n, _mat("b_core%s" % red, BOX, {"base": Vector3(.05, .016, .04) if red else Vector3(.018, .035, .085)}))

## The great clockwork under the glass: does not scroll, only turns.
func _machine(red: bool) -> void:
	var cols := [Color(.8, .1, .2), Color(.7, .1, .5), Color(.55, .55, .8), Color(.9, .35, .1), Color(.9, .9, 1)] if red else [Color(.1, .4, .95), Color(.15, .6, .9), Color(.1, .3, .8), Color(.75, .4, .08), Color(.8, .9, 1)]
	var spec := [[-20, 17, 20.5, 60, .10, 1], [-27, 10.5, 15.5, 40, -.16, 9], [-34, 22, 30, 72, .05, 7], [-42, 12, 17, 24, -.24, 3], [-52, 3, 9, 16, .4, 4], [-60, 24, 40, 90, -.04, 2]]
	for i in spec.size():
		var q: Array = spec[i]
		var c: Color = cols[i % cols.size()]
		var f := _flat(global, _mat("r%d%s" % [i, red], RINGS, {"r0": float(q[1]), "r1": float(q[2]), "n": float(q[3]), "sd": float(q[5]), "col": Vector3(c.r, c.g, c.b), "power": .62}), q[2] * 2.1, q[2] * 2.1, Vector3(0, GROUND + q[0], -8))
		spinners.append([f, q[4]])
		var b := Boxes.new()
		var m: int = [30, 22, 40, 14, 9, 36][i]
		for k in m:
			var a := TAU * k / m
			if k % 7 == 3: continue
			b.add(cos(a) * q[2], sin(a) * q[2], 1.2 + (k % 3) * .5, 1.0 + (k * 7 % 5) * .7, 2.2, c * .7, .1 if k % 3 else .3, 0.0, -a + PI / 2)
		var h := Node3D.new()
		h.position = Vector3(0, GROUND + q[0] - .5, -8)
		global.add_child(h)
		_flush(b, h, _mat("b_core%s" % red, BOX))
		spinners.append([h, q[4]])

const ECHO := [Color(.10, .52, .40), Color(.42, .38, .72), Color(.62, .24, .10)]   # earth, moon, mars
func _corrupted(n: Node3D, r: RandomNumberGenerator, i: int) -> void:
	var kind := i % 3
	var col: Color = ECHO[kind]
	var noise := FastNoiseLite.new()
	noise.seed = 5 + i
	noise.frequency = .055 if kind == 0 else .04
	var craters := []
	for k in 6: craters.append(Vector3(r.randf_range(-24, 24), r.randf_range(2.6, 5.5), -r.randf_range(7, 25)))
	var h := func(x: float, z: float) -> float:
		var e := clampf(minf(-z, LEN + z) / 5.0, 0.0, 1.0)
		var side := clampf((absf(x) - 6.0) / 12.0, 0.0, 1.0)
		var v := noise.get_noise_2d(x, z)
		var y := 0.0
		match kind:
			0: y = maxf(0.0, v * 5.0 + .6) * (.25 + side) + side * 1.4
			1:
				y = .6 + v * 1.5 + side * .8
				for c in craters:
					var d := Vector2(x - c.x, z - c.z).length() / float(c.y)
					if d < 1.5: y += (1.8 * exp(-pow((d - 1.0) * 4.0, 2.0)) - (1.3 if d < .8 else 0.0))
			2: y = roundf(clampf(v * 4.0 + side * 3.0, 0.0, 4.0)) * 1.05
		return maxf(-.5, y) * e
	var V := PackedVector3Array()
	var C := PackedColorArray()
	var I := PackedInt32Array()
	var N := PackedVector3Array()
	for gz in 17:
		for gx in 41:
			var x := (gx - 20) * 2.0
			var z := -gz * 2.0
			V.append(Vector3(x, h.call(x, z), z))
			N.append(Vector3.UP)
			C.append(Color.WHITE)
	for gz in 16:
		for gx in 40:
			var a := gz * 41 + gx
			I.append_array([a, a + 41, a + 1, a + 1, a + 41, a + 42])
	var arr := []
	arr.resize(Mesh.ARRAY_MAX)
	arr[Mesh.ARRAY_VERTEX] = V
	arr[Mesh.ARRAY_COLOR] = C
	arr[Mesh.ARRAY_INDEX] = I
	arr[Mesh.ARRAY_NORMAL] = N
	var mesh := ArrayMesh.new()
	mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arr)
	var mi := MeshInstance3D.new()
	mi.mesh = mesh
	mi.material_override = _mat("w%d" % kind, WIRE, {"col": Vector3(col.r, col.g, col.b)})
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	n.add_child(mi)
	var wm := _mat("p%d" % kind, WIRE, {"col": Vector3(col.r, col.g, col.b) * 1.25, "style": 1.0})
	var b := Boxes.new()
	var lists := {}
	var prop := func(key: String, x: float, z: float, s: float) -> void:
		if not lists.has(key): lists[key] = []
		lists[key].append(Transform3D(Basis(Vector3.UP, r.randf() * TAU).scaled(Vector3.ONE * s), Vector3(x, h.call(x, z) - .05, z)))
	for k in 60:
		var s := -1.0 if k % 2 else 1.0
		var x := s * r.randf_range(5, 30)
		var z := -r.randf_range(3, 29)
		match kind:
			0:
				if k < 42: prop.call("tree", x, z, r.randf_range(.8, 1.4))
				else: prop.call("house", x, z, r.randf_range(.9, 1.3))
			1:
				if k < 14: prop.call("dome", x, z, r.randf_range(.8, 1.5))
				elif k < 34: prop.call("rock", x, z, r.randf_range(.5, 1.2))
			2:
				if k < 18: prop.call("rig", x, z, r.randf_range(.8, 1.2))
				elif k < 44: prop.call("rock", x, z, r.randf_range(.6, 1.6))
	for key in lists: _put(n, _wire("mesh_" + key, _prop.bind(key)), wm, lists[key], [Color.WHITE, Color(.8, .9, 1), Color(1, .8, .9)])
	for k in 16:   # blocks of the machine showing through
		var w: float = [1.0, 2.0, 2.0, 4.0][r.randi() % 4]
		b.add(r.randi_range(-12, 12) * 2.0, -r.randi_range(1, 14) * 2.0, w, r.randf_range(.5, 1.6), [1.0, 2.0][r.randi() % 2], [MAG, DEEP, BLUE, col][r.randi() % 4], [.1, .3, .7, .5][r.randi() % 4], r.randf_range(0, 1.5))
	_flush(b, n, _mat("b_grid", BOX))

static func _prop(k: Kit, key: String) -> void:
	var W := Color.WHITE
	match key:
		"tree":
			k.cone(Vector3(0, 1.6, 0), 1.0, 2.0, W, "y", 6, Vector3(180, 0, 0))
			k.tube(Vector3(0, .3, 0), .2, .2, .7, W, "y", 4)
		"house":
			k.box(Vector3(0, .8, 0), Vector3(2.2, 1.6, 2.8), W)
			k.solid([Vector3(-1.3, 1.6, -1.6), Vector3(1.3, 1.6, -1.6), Vector3(0, 2.7, -1.6), Vector3(-1.3, 1.6, 1.6), Vector3(1.3, 1.6, 1.6), Vector3(0, 2.7, 1.6)], [[0, 1, 2], [3, 4, 5], [0, 1, 4, 3], [1, 2, 5, 4], [2, 0, 3, 5]], W)
		"dome":
			k.ball(Vector3.ZERO, Vector3(2, 1.8, 2), W, 9, 6)
			k.tube(Vector3(2.4, .4, 0), .5, .5, 1.4, W, "x", 6)
		"rock": k.ball(Vector3(0, .4, 0), Vector3(1.1, .8, .9), W, 6, 4)
		"rig":
			k.cone(Vector3(0, 1.9, 0), 1.3, 3.8, W, "y", 4, Vector3(180, 0, 0))
			k.box(Vector3(0, 3.8, 0), Vector3(.4, .4, 2.6), W)

# ---------- moving lights ----------
func _traffic(r: RandomNumberGenerator, count: int, cols: Array, slow_ones: bool) -> void:
	var q := []
	var xf := []
	var cc := []
	for i in count:
		var cross := i % 4 == 3
		var sp := r.randf_range(16, 38) * (.5 if slow_ones else 1.0) * (-1.0 if r.randf() < .5 else 1.0)
		q.append([r.randi_range(-6, 6) * 4.0, r.randf_range(-40, 20), sp, r.randf_range(5, 11), cross])
		var c: Color = cols[i % cols.size()]
		xf.append(Transform3D())
		xf.append(Transform3D())
		cc.append(Color(c.r, c.g, c.b, .9))
		cc.append(Color(c.r * .5 + .4, c.g * .5 + .4, c.b * .5 + .4, 1))
	movers.append([_put(global, _box_mesh(), _mat("b_grid", BOX), xf, cc), q])
	movers[-1][0].custom_aabb = AABB(Vector3(-80, -20, -80), Vector3(160, 40, 160))

func tick(dt: float) -> void:
	for s in spinners: s[0].rotation.y += float(s[1]) * dt
	for mv in movers:
		var mm: MultiMesh = mv[0].multimesh
		var i := 0
		for q in mv[1]:
			var d := signf(q[2])
			var at: Vector3
			var bs: Basis
			if q[4]:   # across the screen, on a street that scrolls along
				q[1] += speed * dt
				if q[1] > 20.0: q[1] -= 64.0
				var x := fposmod(q[0] + q[2] * t + 50.0, 100.0) - 50.0
				at = Vector3(x, GROUND + .3, q[1])
				bs = Basis(Vector3.UP, PI / 2 * d)
			else:
				q[1] += (q[2] + speed) * dt
				if q[1] > 28.0: q[1] = -52.0
				elif q[1] < -52.0: q[1] = 28.0
				at = Vector3(q[0], GROUND + .3, q[1])
				bs = Basis(Vector3.UP, 0.0 if d > 0 else PI)
			var back: Vector3 = bs * Vector3(0, 0, -q[3] * .5)
			mm.set_instance_transform(i, Transform3D(bs.scaled_local(Vector3(.1, .5, q[3])), at + back))
			mm.set_instance_transform(i + 1, Transform3D(bs.scaled_local(Vector3(.42, .4, 1.1)), at))
			i += 2
