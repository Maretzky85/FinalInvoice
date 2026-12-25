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
		var q: AABB = n.transform * n.mesh.get_aabb()
		b = q if b.size == Vector3.ZERO else b.merge(q)
	return b

## Bolts the fitted parts onto a ship model. lo = loadout of the profile. Call before wear().
static func dress(body: Node3D, lo: Dictionary) -> void:
	var b := _box(body)
	var c := b.get_center()
	var half := b.size.x * 0.5
	var k := Kit.new()
	k.outline = 0.05
	var steel := Color("4a4e5c")
	var x := clampf(half * 0.36, 0.45, 0.95)
	var y := c.y + b.size.y * 0.12
	var slot := 0
	for sl in ["front", "front2"]:
		if lo.get(sl) == null: continue
		var w := Arms.of(lo[sl])
		var col := Color(w.get("color", "28e6ff"))
		var big := 0.6 + 0.06 * int(lo[sl].lvl)
		var px := x + slot * 0.42
		var z := b.position.z + b.size.z * (0.26 + 0.14 * slot)
		for s in [-1.0, 1.0]:
			var at := Vector3(c.x + s * px, y, z)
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
		slot += 1
	if lo.get("rear") != null:
		var w := Arms.of(lo.rear)
		var at := Vector3(c.x, y + 0.08, b.end.z - b.size.z * 0.2)
		k.box(at, Vector3(0.5, 0.24, 0.44), steel)
		for s in [-0.14, 0.14]: k.tube(at + Vector3(s, 0, 0.4), 0.07, 0.07, 0.5, Color(w.get("color", "ffb35a")), "z", 6)
	if lo.get("missile") != null:
		var w := Arms.of(lo.missile)
		for s in [-1.0, 1.0]:
			var at := Vector3(c.x + s * half * 0.68, c.y - 0.02, c.z + b.size.z * 0.1)
			k.box(at, Vector3(0.4, 0.2, 0.72), steel)
			for q in [-0.1, 0.1]: k.cone(at + Vector3(q, 0.03, -0.45), 0.075, 0.24, Color(w.get("color", "ff7a3c")), "z", 6)
	if lo.get("special") != null:
		var w := Arms.of(lo.special)
		k.glow = true
		k.ball(Vector3(c.x, y + 0.16, c.z + b.size.z * 0.16), Vector3(0.17, 0.12, 0.17), Color(w.get("color", "ff5fa8")).darkened(0.15), 7, 4)
		k.glow = false
	if k.parts[0].v.is_empty(): return
	var n := MeshInstance3D.new()
	n.name = "mounts"
	n.mesh = k.mesh()
	body.add_child(n)
