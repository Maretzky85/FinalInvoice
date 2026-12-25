class_name Layers
extends Node3D
## More depth: clouds between the ships and the ground, blurred shapes racing past above everything at the edges of the screen, and a world below
## the water or the glass floor. Nothing here may hide a bullet: the front shapes stay in the outer fifth, enemy shots are drawn over them anyway.
## mid: [colour, alpha, how many]   front: [picture, colour, alpha, how many]   deep: [picture, colour, strength, height above the ground]
const SKY := {
	"earth/coast": {"mid": ["dcecf0", 0.30, 5], "front": ["cloud", "e4f0f4", 0.5, 4], "deep": ["sunken", "061c2c", 0.75, -0.09]},
	"earth/farms": {"mid": ["e8a888", 0.24, 5], "front": ["cloud", "e0a090", 0.42, 4]},
	"earth/city": {"mid": ["5a4aa0", 0.26, 4], "front": ["girder", "0a0818", 0.85, 4]},
	"earth/blackout": {"mid": ["2a4060", 0.30, 5], "front": ["girder", "04060c", 0.85, 4]},
	"earth/outskirts": {"mid": ["c8d4e0", 0.24, 6], "front": ["cable", "1c242c", 0.8, 4]},
	"earth/base": {"mid": ["a89890", 0.24, 4], "front": ["girder", "181820", 0.8, 4]},
	"earth/storm": {"mid": ["5a5890", 0.34, 7], "front": ["cloud", "2c2a50", 0.6, 6], "deep": ["sunken", "04040e", 0.75, -0.09]},
	"moon": {"mid": ["8a94b8", 0.13, 4], "front": ["rock", "0c0e18", 0.85, 4]},
	"moon/colony": {"mid": ["a088c0", 0.14, 4], "front": ["girder", "120c20", 0.8, 4]},
	"moon/mine": {"mid": ["b09a70", 0.16, 5], "front": ["girder", "14100c", 0.85, 5]},
	"moon/cemetery": {"mid": ["78c8a0", 0.17, 6], "front": ["leaf", "04140e", 0.85, 4]},
	"mars": {"mid": ["c08070", 0.20, 6], "front": ["rock", "1c0c10", 0.85, 5]},
	"mars/storm": {"mid": ["c09080", 0.30, 9], "front": ["cloud", "7a4c44", 0.55, 6]},
	"mars/foundry": {"mid": ["d07850", 0.18, 5], "front": ["girder", "140a10", 0.85, 5]},
	"mars/payroll": {"mid": ["5040c0", 0.18, 4], "front": ["girder", "080618", 0.85, 5]},
	"mars/shrine": {"mid": ["c080c0", 0.18, 5], "front": ["cable", "18081c", 0.85, 5]},
	"ledger": {"front": ["data", "2a90ff", 0.5, 5], "deep": ["city", "1c6cd0", 0.75, 0.04]},
	"ledger/vault": {"front": ["data", "ff9a2a", 0.45, 5], "deep": ["city", "b0681c", 0.7, 0.04]},
	"ledger/audit": {"front": ["data", "ff3a5a", 0.45, 5], "deep": ["city", "b02040", 0.8, 0.04]},
	"ledger/corrupted": {"front": ["data", "2aff9a", 0.45, 6]},
	"lost": {"mid": ["a07858", 0.12, 4], "front": ["cable", "120a10", 0.85, 5]},
	"nofix": {"mid": ["8a7098", 0.16, 4], "front": ["girder", "0c080e", 0.85, 5]},
	"queue": {"front": ["cable", "080a14", 0.85, 5]},
	"sunset": {"mid": ["ff90b0", 0.10, 3], "front": ["leaf", "14060e", 0.85, 5]},
	"haven": {"mid": ["f0e8d0", 0.14, 3], "front": ["girder", "14100c", 0.8, 4]},
	"haven/beach": {"mid": ["f0f4e8", 0.24, 4], "front": ["leaf", "06201c", 0.85, 5], "deep": ["sunken", "04202c", 0.6, 0.0]},
	"beta": {"front": ["data", "ff40ff", 0.4, 4]}}
const PICS := {"cloud": 0, "girder": 1, "cable": 2, "leaf": 3, "rock": 4, "data": 5}
const TOP := -34.0
const END := 26.0
const CODE := """shader_type spatial;
render_mode unshaded, blend_mix, depth_draw_never, cull_disabled, shadows_disabled, fog_disabled;
uniform vec3 tint : source_color;
uniform float alpha = 0.3;
uniform int pic = 0;
uniform float blur = 0.03;
varying flat vec4 q;
float h(float n) { return fract(sin(n * 91.7 + q.x * 37.0) * 43758.5); }
float seg(vec2 p, vec2 a, vec2 b) { vec2 e = b - a; return length(p - a - e * clamp(dot(p - a, e) / dot(e, e), 0.0, 1.0)); }
void vertex() { q = INSTANCE_CUSTOM; }
void fragment() {
	vec2 u = UV * 2.0 - 1.0; float a = 0.0; vec3 c = tint;
	if (pic == 0) {
		float d = 9.0; float up = 9.0;
		for (int i = 0; i < 6; i++) { float k = float(i); vec2 o = vec2(h(k) - 0.5, (h(k + 9.0) - 0.5) * 0.7); float r = 0.24 + 0.2 * h(k + 20.0); d = min(d, length(u - o) - r); up = min(up, length(u - o - vec2(-0.06, -0.08)) - r * 0.72); }
		a = smoothstep(blur, -blur, d) * (0.65 + 0.35 * smoothstep(blur, -blur, up));
	} else if (pic == 1) {
		float y = u.y * 3.0; float d = min(abs(u.x - 0.55), abs(u.x + 0.55)) - 0.1; float f = abs(fract(y * 0.5) * 2.0 - 1.0) * 1.1 - 0.55;
		d = min(d, max(abs(u.x - f) - 0.07, abs(u.x) - 0.55)); d = min(d, max(abs(u.x + f) - 0.07, abs(u.x) - 0.55));
		a = smoothstep(blur, -blur, max(d, abs(u.y) - 0.92));
	} else if (pic == 2) {
		float d = 9.0;
		for (int i = 0; i < 3; i++) { float k = float(i); d = min(d, abs(u.x - (k - 1.0) * 0.4 - 0.14 * sin(u.y * 2.2 + k + q.x * 6.0)) - 0.035); }
		vec2 l = vec2(u.x, fract(u.y * 1.5 + q.x) - 0.5); d = min(d, max(abs(u.x) - 0.62, abs(l.y) - 0.05));
		a = smoothstep(blur, -blur, d) * smoothstep(1.0, 0.8, abs(u.y));
	} else if (pic == 3) {
		float d = 9.0; vec2 o = vec2(0.85, 0.1);
		for (int i = 0; i < 7; i++) { float k = float(i); float an = 1.9 + k * 0.42 + 0.2 * h(k); vec2 e = vec2(cos(an), sin(an)); vec2 p = u - o; float t = clamp(dot(p, e), 0.0, 1.7); float s = p.x * e.y - p.y * e.x + t * t * 0.13; float w = 0.17 * sin(clamp(t / 1.7, 0.0, 1.0) * 3.1) * (0.75 + 0.25 * step(0.35, fract(t * 7.0))); d = min(d, max(abs(s) - w, -dot(p, e))); }
		a = smoothstep(blur, -blur, d);
	} else if (pic == 4) {
		float an = atan(u.y, u.x); float r = 0.62 + 0.14 * sin(an * 3.0 + q.x * 9.0) + 0.09 * sin(an * 7.0 + q.x * 5.0); a = smoothstep(blur, -blur, length(u) - r);
	} else {
		vec2 g = vec2(floor(u.x * 4.0), floor(u.y * 14.0 + TIME * 3.0)); vec2 f = abs(fract(vec2(u.x * 4.0, u.y * 14.0 + TIME * 3.0)) - 0.5);
		a = step(0.45, h(g.x * 7.0 + g.y)) * smoothstep(0.42, 0.3, max(f.x, f.y)) * smoothstep(1.0, 0.6, abs(u.y)) * smoothstep(1.0, 0.7, abs(u.x)) * (0.4 + 0.6 * h(g.y + 3.0)); c *= 1.3;
	}
	ALBEDO = c; ALPHA = a * alpha * q.y;
}"""
## The floor is a window: for each pixel the ray goes on to planes far below, which move slower, as they should.
const DEEP := """shader_type spatial;
render_mode unshaded, blend_mix, depth_draw_never, shadows_disabled, fog_disabled;
uniform vec3 tint : source_color;
uniform float power = 0.7;
uniform float gone = 0.0;
uniform int pic = 0;
varying vec3 w;
float h(vec2 p) { p = fract(p * vec2(0.1031, 0.1030)); p += dot(p, p.yx + 33.33); return fract((p.x + p.y) * p.x); }
void vertex() { w = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz; }
void fragment() {
	vec3 d = normalize(w - CAMERA_POSITION_WORLD); vec3 c = vec3(0.0); float a = 0.0;
	for (int i = 0; i < 2; i++) {
		float dep = i == 0 ? 9.0 : 24.0; float fade = i == 0 ? 1.0 : 0.45;
		vec3 p3 = w + d * (dep / -d.y); vec2 p = vec2(p3.x, p3.z - gone) + float(i) * 71.0;
		float s = pic == 0 ? 7.0 : 11.0; vec2 cell = floor(p / s); vec2 f = (fract(p / s) - 0.5) * s; float r = h(cell + 3.0);
		vec2 hs = vec2(1.2 + 1.9 * h(cell + 9.0), 1.2 + 1.9 * h(cell + 17.0)); vec2 b = abs(f) - hs; float box = max(b.x, b.y);
		if (pic == 0) {
			float line = smoothstep(0.13, 0.05, abs(box)); float inner = smoothstep(0.1, 0.04, abs(box + 0.7)) * 0.5;
			float win = step(box, -0.9) * step(0.6, h(floor(p * 1.6) + 5.0)) * 0.35;
			float on = step(0.35, r); float road = smoothstep(0.08, 0.03, abs(abs(f.x) - s * 0.5)) * 0.35;
			float car = smoothstep(0.12, 0.04, abs(abs(f.x) - s * 0.5)) * step(0.93, fract(p.y * 0.06 + TIME * 0.35 + r));
			a += ((line + inner + win) * on + road + car * 1.5) * fade;
		} else {
			float on = step(0.55, r); float block = smoothstep(0.25, -0.25, box) * on;
			float win = step(box, -0.4) * on * step(0.86, h(floor(p * 1.3) + 5.0)) * step(0.7, h(cell + 40.0));
			a = max(a, block * 0.8 * fade); c += vec3(0.35, 0.8, 0.7) * win * 0.35 * fade;
		}
	}
	if (pic == 0) { ALBEDO = tint; ALPHA = clamp(a * power * 0.55, 0.0, 0.85); } else { ALBEDO = tint + c; ALPHA = clamp(a * power, 0.0, 0.8); }
}"""
var sets := []               ## {mm, items: [[pos, size, turn, seed]], front}
var deep: ShaderMaterial
var gone := 0.0
static var shaders := {}

static func _shader(code: String) -> Shader:
	if not shaders.has(code):
		var s := Shader.new()
		s.code = code
		shaders[code] = s
	return shaders[code]

func setup(region: String, scene: String) -> void:
	visible = Gfx.level() < 2
	var d: Dictionary = SKY.get(region + "/" + scene, SKY.get(region, {}))
	if d.has("deep"):
		deep = ShaderMaterial.new()
		deep.shader = _shader(DEEP)
		deep.render_priority = -2
		deep.set_shader_parameter("tint", Color(d.deep[1]))
		deep.set_shader_parameter("power", d.deep[2])
		deep.set_shader_parameter("pic", 0 if d.deep[0] == "city" else 1)
		var pm := PlaneMesh.new()
		pm.size = Vector2(110, 130)
		pm.material = deep
		var n := MeshInstance3D.new()
		n.mesh = pm
		n.position = Vector3(0, Terrain.GROUND + float(d.deep[3]), -30)
		n.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		add_child(n)
	if d.has("mid"): _group("cloud", d.mid[0], d.mid[1], d.mid[2], false)
	if d.has("front"): _group(d.front[0], d.front[1], d.front[2], d.front[3], true)

func _group(pic: String, col: String, alpha: float, n: int, front: bool) -> void:
	var mat := ShaderMaterial.new()
	mat.shader = _shader(CODE)
	mat.render_priority = 4 if front else -1
	mat.set_shader_parameter("tint", Color(col))
	mat.set_shader_parameter("alpha", alpha)
	mat.set_shader_parameter("pic", PICS[pic])
	mat.set_shader_parameter("blur", (0.3 if pic == "cloud" else 0.07) if front else 0.05)
	var pm := PlaneMesh.new()
	pm.size = Vector2.ONE
	pm.material = mat
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.use_custom_data = true
	mm.mesh = pm
	mm.instance_count = n
	mm.custom_aabb = AABB(Vector3(-60, -20, -60), Vector3(120, 50, 120))
	var node := MultiMeshInstance3D.new()
	node.multimesh = mm
	node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(node)
	var s := {"mm": mm, "items": [], "front": front, "pic": pic}
	for i in n:
		s.items.append([])
		_deal(s, i, TOP + (END - TOP) * (i + randf() * 0.6) / n)
	sets.append(s)

func _deal(s: Dictionary, i: int, z: float) -> void:
	var side := 1.0 if (i + randi() % 2) % 2 else -1.0
	var sd := randf()
	if s.front:
		var y := randf_range(7.0, 10.0)
		var w: float = {"cloud": 9.0, "girder": 2.6, "cable": 3.2, "leaf": 6.5, "rock": 5.0, "data": 2.6}[s.pic] * randf_range(0.85, 1.15)
		var l: float = w * {"cloud": 1.4, "girder": 5.0, "cable": 5.0, "leaf": 1.0, "rock": 1.3, "data": 5.0}[s.pic]
		var edge := (Mission.CAM_H - y) * 0.625                   # half of what the camera sees at that height
		var x := side * (edge - 2.4 + w * 0.5)                    # its inner side reaches 2.4 into the picture
		s.items[i] = [Vector3(x, y, z), Vector3(w * side, 1, l), 0.0, sd]
	else: s.items[i] = [Vector3(randf_range(3.0, 21.0) * side, randf_range(-5.0, -2.5), z), Vector3(randf_range(9, 16), 1, randf_range(5, 9)), randf_range(-0.3, 0.3), sd]

func scroll(d: float) -> void:
	gone += d
	if deep: deep.set_shader_parameter("gone", gone)
	for s in sets:
		for i in s.items.size():
			var q: Array = s.items[i]
			q[0].z += d * (1.6 if s.front else 1.12)
			if q[0].z > END: _deal(s, i, q[0].z - (END - TOP))
			q = s.items[i]
			(s.mm as MultiMesh).set_instance_transform(i, Transform3D(Basis(Vector3.UP, q[2]) * Basis.from_scale(q[1]), q[0]))
			(s.mm as MultiMesh).set_instance_custom_data(i, Color(q[3], 1, 0, 0))
