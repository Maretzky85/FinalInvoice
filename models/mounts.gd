class_name Mounts
## What the ship carries, visible on the hull: guns in the colour of their shots, missile tubes, the special. And the wear: soot, scratches and glowing cracks.
const WEAR := """shader_type spatial;
render_mode unshaded, blend_mix, depth_draw_never, shadows_disabled;
uniform float wear = 0.0;
varying vec3 p;
float h(vec3 q) { q = fract(q * 0.3183 + 0.1); q *= 17.0; return fract(q.x * q.y * q.z * (q.x + q.y + q.z)); }
float n(vec3 x) { vec3 i = floor(x); vec3 f = fract(x); f = f * f * (3.0 - 2.0 * f);
	return mix(mix(mix(h(i), h(i + vec3(1, 0, 0)), f.x), mix(h(i + vec3(0, 1, 0)), h(i + vec3(1, 1, 0)), f.x), f.y), mix(mix(h(i + vec3(0, 0, 1)), h(i + vec3(1, 0, 1)), f.x), mix(h(i + vec3(0, 1, 1)), h(i + vec3(1, 1, 1)), f.x), f.y), f.z); }
void vertex() { p = VERTEX; VERTEX += NORMAL * 0.012; }
void fragment() {
	float a = n(p * 2.3 + 4.0) * 0.65 + n(p * 6.0) * 0.35;
	float soot = smoothstep(0.76 - wear * 0.34, 0.82 - wear * 0.34, a);
	float line = (1.0 - smoothstep(0.015, 0.035, abs(n(p * vec3(3.0, 3.0, 1.2) + 9.0) - 0.5))) * step(0.35, wear) * step(0.45, n(p * 1.4 + 2.0));
	float hot = line * step(0.62, wear) * (0.65 + 0.35 * sin(TIME * 9.0 + p.z * 5.0));
	ALBEDO = mix(vec3(0.05, 0.04, 0.06), vec3(1.6, 0.55, 0.12), hot);
	ALPHA = clamp(max(soot * 0.72, line * 0.9), 0.0, 1.0) * step(0.02, wear);
}"""
static var shader: Shader

static func wear(body: Node3D) -> ShaderMaterial:
	if shader == null:
		shader = Shader.new()
		shader.code = WEAR
	var mat := ShaderMaterial.new()
	mat.shader = shader
	mat.render_priority = 1
	for n in body.find_children("*", "MeshInstance3D", true, false): n.material_overlay = mat
	return mat

static func _box(body: Node3D) -> AABB:
	var b := AABB()
	for n in body.find_children("*", "MeshInstance3D", true, false):
		if n.name == "mounts": continue
		var q: AABB = n.transform * n.mesh.get_aabb()
		b = q if b.size == Vector3.ZERO else b.merge(q)
	return b

const GOLD := Color("ffd98a")
## What the upgrades add to a barrel, one part each. tip = its front end, r = its radius, l = its length, to = 1 points ahead, -1 back.
static func _trim(k: Kit, tip: Vector3, r: float, l: float, up: int, col: Color, to := 1.0) -> void:
	var z := func(u: float) -> Vector3: return tip + Vector3(0, 0, l * u * to)
	if up >= 1: k.tube(z.call(0.32), r * 1.5, r * 1.5, l * 0.1, col, "z", 6)
	if up >= 2: k.tube(z.call(0.54), r * 1.5, r * 1.5, l * 0.1, col, "z", 6)
	for s in [-1.0, 1.0]:
		if up >= 3: k.box(z.call(0.85) + Vector3(s * r * 2.6, 0, 0), Vector3(r * 2.2, r * 0.9, l * 0.42), col.darkened(0.35), Vector3(0, s * 22.0 * to, 0))
		if up >= 5: k.tube(z.call(0.42) + Vector3(s * r * 1.9, 0, 0), r * 0.55, r * 0.55, l * 0.62, Color("8d93a8"), "z", 5)
	if up >= 4: _lamp(k, z.call(0.95) + Vector3(0, r * 2.4, 0), r * 1.3, col)
	if up >= 6:
		k.tube(z.call(0.02), r * 1.9, r * 1.9, l * 0.12, GOLD, "z", 6)
		for s in [-1.0, 1.0]: k.box(z.call(-0.1) + Vector3(s * r * 1.7, 0, 0), Vector3(r * 0.7, r * 0.7, l * 0.26), GOLD)

static func _lamp(k: Kit, at: Vector3, r: float, col: Color) -> void:
	k.glow = true
	k.ball(at, Vector3(r, r * 0.8, r), col.darkened(0.15), 6, 3)
	k.glow = false

## A row of lamps, one for each upgrade; the sixth makes them gold.
static func _lamps(k: Kit, mid: Vector3, r: float, up: int, col: Color) -> void:
	for i in up: _lamp(k, mid + Vector3((i - (up - 1) * 0.5) * r * 2.3, 0, 0), r, GOLD if up >= 6 else col)

static func _attach(k: Kit, body: Node3D) -> void:
	if k.parts[0].v.is_empty() and k.parts[0].gv.is_empty(): return
	var n := MeshInstance3D.new()
	n.name = "mounts"
	n.mesh = k.mesh()
	body.add_child(n)

## The side guns fly beside the ship: fins, then lamps along the tail, then gold.
static func dress_pod(pod: Node3D, w: Dictionary) -> void:
	var up := Growth.of(w)
	var b := _box(pod)
	var col := Color(w.color)
	var k := Kit.new()
	k.outline = 0.035
	_lamps(k, Vector3(b.get_center().x, b.end.y + 0.02, b.get_center().z + b.size.z * 0.22), 0.055, up, col)
	for s in [-1.0, 1.0]:
		var at := Vector3(b.get_center().x + s * (b.size.x * 0.5 + 0.02), b.get_center().y, b.get_center().z)
		if up >= 2: k.box(at + Vector3(0, 0, 0.12), Vector3(0.16, 0.05, 0.3), col.darkened(0.3), Vector3(0, s * 24.0, 0))
		if up >= 4: k.tube(at + Vector3(s * 0.08, 0, -0.12), 0.035, 0.035, 0.42, GOLD if up >= 6 else Color("8d93a8"), "z", 5)
	_attach(k, pod)

## Where a main gun sits: a pair, the second gun further out and back. nth = 0 or 1.
static func _gun_spots(b: AABB, nth: int) -> Array:
	var c := b.get_center()
	var px := clampf(b.size.x * 0.5 * 0.36, 0.45, 0.95) + nth * 0.42
	return [-1.0, 1.0].map(func(s): return Vector3(c.x + s * px, c.y + b.size.y * 0.12, b.position.z + b.size.z * (0.26 + 0.14 * nth)))

## The places of a slot on this model, for pointing at them: main guns on the hull, sidekicks beside it.
static func spots(body: Node3D, sl: String, lo: Dictionary) -> Array:
	var b := _box(body)
	if sl in ["left", "right"]: return [b.get_center() + Vector3((b.size.x * 0.5 + 0.25) * (-1.0 if sl == "left" else 1.0), 0, 0)]
	return _gun_spots(b, 1 if sl == "front2" and lo.get("front") != null else 0)

## Bolts the fitted parts onto a ship model. lo = loadout of the profile. Call before wear().
static func dress(body: Node3D, lo: Dictionary) -> void:
	var b := _box(body)
	var c := b.get_center()
	var half := b.size.x * 0.5
	var k := Kit.new()
	k.outline = 0.05
	var steel := Color("4a4e5c")
	var y := c.y + b.size.y * 0.12
	var slot := 0
	for sl in ["front", "front2"]:
		if lo.get(sl) == null: continue
		var w := Arms.of(lo[sl])
		var col := Color(w.get("color", "28e6ff"))
		var up := Growth.of(w)
		var big := 0.6 + 0.06 * int(lo[sl].lvl)
		for at in _gun_spots(b, slot):
			match str(w.get("kind", "bullet")):
				"beam", "lightning":
					k.tube(at, 0.15 * big, 0.2 * big, 0.9 * big, steel, "z", 6)
					k.glow = true
					k.ball(at + Vector3(0, 0, -0.5 * big), Vector3.ONE * 0.15 * big, col.darkened(0.2), 6, 4)
					k.glow = false
				"wave", "orbit", "mine", "bomb":
					k.box(at, Vector3(0.42, 0.24, 0.6) * big, steel)
					k.glow = true
					k.box(at + Vector3(0, 0.13 * big, -0.1), Vector3(0.26, 0.05, 0.36) * big, col.darkened(0.2))
					k.glow = false
				"homing":
					k.box(at, Vector3(0.36, 0.3, 0.7) * big, steel)
					k.box(at + Vector3(0, 0, -0.36 * big), Vector3(0.24, 0.18, 0.1) * big, col)
				_:
					k.box(at + Vector3(0, 0, 0.15), Vector3(0.24, 0.22, 0.55) * big, steel)
					k.tube(at + Vector3(0, 0, -0.42 * big), 0.075 * big, 0.075 * big, 0.8 * big, Color("2a2c36"), "z", 6)
					k.tube(at + Vector3(0, 0, -0.78 * big), 0.1 * big, 0.1 * big, 0.14 * big, col, "z", 6)
			_trim(k, at + Vector3(0, 0, -0.85 * big), 0.075 * big, 0.8 * big, up, col)
		slot += 1
	if lo.get("rear") != null:
		var w := Arms.of(lo.rear)
		var at := Vector3(c.x, y + 0.08, b.end.z - b.size.z * 0.2)
		k.box(at, Vector3(0.5, 0.24, 0.44), steel)
		for s in [-0.14, 0.14]: k.tube(at + Vector3(s, 0, 0.4), 0.07, 0.07, 0.5, Color(w.get("color", "ffb35a")), "z", 6)
		_trim(k, at + Vector3(0, 0.02, 0.68), 0.08, 0.5, Growth.of(w), Color(w.get("color", "ffb35a")), -1.0)
	if lo.get("missile") != null:
		var w := Arms.of(lo.missile)
		for s in [-1.0, 1.0]:
			var at := Vector3(c.x + s * half * 0.68, c.y - 0.02, c.z + b.size.z * 0.1)
			k.box(at, Vector3(0.4, 0.2, 0.72), steel)
			for q in [-0.1, 0.1]: k.cone(at + Vector3(q, 0.03, -0.45), 0.075, 0.24, Color(w.get("color", "ff7a3c")), "z", 6)
			_lamps(k, at + Vector3(0, 0.12, 0.12), 0.05, Growth.of(w), Color(w.get("color", "ff7a3c")))
	if lo.get("special") != null:
		var w := Arms.of(lo.special)
		k.glow = true
		k.ball(Vector3(c.x, y + 0.16, c.z + b.size.z * 0.16), Vector3(0.17, 0.12, 0.17), Color(w.get("color", "ff5fa8")).darkened(0.15), 7, 4)
		k.glow = false
		_lamps(k, Vector3(c.x, y + 0.24, c.z + b.size.z * 0.16 + 0.27), 0.07, Growth.of(w), Color(w.get("color", "ff5fa8")))
	_attach(k, body)
