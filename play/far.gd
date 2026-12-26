class_name Far
extends Node3D
## Other people's business: traffic that crosses far below, and battles that are not yours. Dim, small, and never in the colours of enemy shots.
## Between the ground and the clouds of Layers. Own dice, so a flight does not notice it. Off at low graphics.
## [colour of the lamps, how many in traffic, how many battles, picture of the craft (0 dart, 1 barge, 2 packet)]
const WORLD := {"earth": ["ffe6b0", 7, 1, 0], "earth/storm": ["ffe6b0", 3, 2, 0], "earth/base": ["c8f0ff", 8, 2, 0], "moon": ["c8e4ff", 6, 1, 1], "moon/cemetery": ["a0ffd0", 3, 0, 1], "mars": ["ffd8a0", 6, 2, 1], "mars/payroll": ["b0a8ff", 6, 0, 1],
	"mars/shrine": ["ffe0a0", 5, 0, 1], "ledger": ["6ad0ff", 12, 1, 2], "ledger/vault": ["ffd070", 10, 0, 2], "ledger/corrupted": ["6affb0", 9, 2, 2], "lost": ["e8d0a0", 5, 0, 1], "nofix": ["c0d0ff", 5, 2, 1], "queue": ["d0e0ff", 9, 0, 1],
	"sunset": ["ffe8c0", 4, 0, 1], "haven": ["fff0c0", 6, 0, 1], "beta": ["e0b0ff", 6, 1, 2]}
const TOP := -40.0
const END := 24.0
const SIDE := 28.0
const CODE := """shader_type spatial;
render_mode unshaded, blend_mix, depth_draw_never, cull_disabled, shadows_disabled, fog_disabled;
uniform vec3 lamp : source_color;
uniform float clock = 0.0;
varying flat vec4 q;        // picture (3 = battle), seed, alpha
float h(vec2 p) { p = fract(p * vec2(0.1031, 0.1030)); p += dot(p, p.yx + 33.33); return fract((p.x + p.y) * p.x); }
float seg(vec2 p, vec2 a, vec2 b) { vec2 e = b - a; return length(p - a - e * clamp(dot(p - a, e) / dot(e, e), 0.0, 1.0)); }
void vertex() { q = INSTANCE_CUSTOM; }
void fragment() {
	vec2 u = UV * 2.0 - 1.0; vec3 c = lamp; float a = 0.0; float pic = floor(q.x * 4.0 + 0.5);
	if (pic < 2.5) {        // flies towards -y; the wake is behind it
		float body = pic < 0.5 ? max(abs(u.x) * 2.0 - (u.y + 0.95) * 0.9, u.y + 0.25) : pic < 1.5 ? max(abs(u.x) - 0.42, abs(u.y + 0.5) - 0.42) : max(abs(u.x) - 0.5, abs(u.y + 0.7) - 0.25);
		float hull = smoothstep(0.06, -0.06, body);
		float wake = smoothstep(0.34, 0.0, abs(u.x)) * smoothstep(-0.2, 0.0, u.y) * (1.0 - smoothstep(0.0, 1.0, u.y));
		float blink = 0.55 + 0.45 * step(0.5, fract(clock * 0.8 + q.y * 7.0));
		float lamps = smoothstep(0.17, 0.05, length(vec2(abs(u.x) - 0.3, (u.y + 0.32) * 1.6)));
		c = pic > 1.5 ? lamp : mix(vec3(0.03, 0.04, 0.08), lamp, max(lamps, wake));
		a = max(hull * (pic > 1.5 ? 0.9 : 0.75), max(wake * 0.5, lamps * blink));
	} else {                // two sides, thin lines both ways, and now and then a flash
		c = vec3(0.0); float t = clock * 1.3 + q.y * 50.0;
		for (int i = 0; i < 7; i++) {
			float k = float(i); float n = floor(t + k * 0.37); float f = fract(t + k * 0.37);
			vec2 s = vec2(h(vec2(n, k)) - 0.5, h(vec2(k, n + 3.0)) - 0.5) * 1.5; float an = h(vec2(n + 9.0, k)) * 6.283; vec2 d = vec2(cos(an), sin(an));
			float head = f * 1.4; float l = smoothstep(0.026, 0.008, seg(u, s + d * max(0.0, head - 0.16) - d * 0.6, s + d * head - d * 0.6)) * (1.0 - f);
			vec3 side = mod(k, 2.0) < 0.5 ? lamp : vec3(0.75, 0.95, 1.0); c += side * l; a = max(a, l);
			float boom = step(0.55, h(vec2(n + 21.0, k))); float r = 0.05 + 0.16 * f; float g = smoothstep(r, r * 0.3, length(u - s)) * (1.0 - f) * (1.0 - f) * boom; c += vec3(1.0, 0.92, 0.75) * g; a = max(a, g);
		}
		c /= max(a, 0.001); a *= smoothstep(1.0, 0.7, length(u));
	}
	ALBEDO = c; ALPHA = clamp(a, 0.0, 1.0) * q.z;
}"""
static var shader: Shader
var mm: MultiMesh
var mat: ShaderMaterial
var items := []             ## {pos, vel, size, turn, custom}
var dice := RandomNumberGenerator.new()
var clock := 0.0
var craft := 0
var world := []

func setup(region: String, scene: String) -> void:
	world = WORLD.get(region + "/" + scene, WORLD.get(region, []))
	visible = Gfx.level() < 2
	if world.is_empty(): return
	dice.seed = hash(region + scene)
	if shader == null:
		shader = Shader.new()
		shader.code = CODE
	mat = ShaderMaterial.new()
	mat.shader = shader
	mat.render_priority = -2          # under the clouds
	mat.set_shader_parameter("lamp", Color(world[0]))
	var pm := PlaneMesh.new()
	pm.size = Vector2.ONE
	pm.material = mat
	mm = MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.use_custom_data = true
	mm.mesh = pm
	craft = int(world[1]) * 3          # they fly in threes
	mm.instance_count = craft + int(world[2])
	mm.custom_aabb = AABB(Vector3(-60, -20, -70), Vector3(120, 30, 120))
	var n := MultiMeshInstance3D.new()
	n.multimesh = mm
	n.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(n)
	for i in mm.instance_count:
		items.append({})
		_deal(i, dice.randf_range(TOP, END))
	scroll(0.0)

func _deal(i: int, z: float) -> void:
	var fights := i >= craft
	if fights:
		items[i] = {"pos": Vector3(dice.randf_range(9.0, 17.0) * (1.0 if dice.randf() < 0.5 else -1.0), -5.6, z), "vel": Vector3.ZERO, "size": Vector3(13, 1, 13), "turn": 0.0, "custom": Color(0.75, dice.randf(), 0.55, 0)}
		return
	if i % 3:          # follows the first of its three
		var a: Dictionary = items[i - i % 3]
		items[i] = a.duplicate()
		items[i].pos = a.pos - a.vel.normalized() * 3.4 * (i % 3) + Vector3(0.5, 0, 0.5) * (i % 3)
		return
	var across := dice.randf() < 0.65
	var way := 1.0 if dice.randf() < 0.5 else -1.0
	var v := Vector3(way * dice.randf_range(3.0, 7.0), 0, dice.randf_range(-1.5, 0.5)) if across else Vector3(dice.randf_range(-0.6, 0.6), 0, way * dice.randf_range(2.0, 4.5))
	var w: float = [1.8, 2.0, 0.9][world[3]] * dice.randf_range(0.8, 1.25)
	items[i] = {"pos": Vector3(dice.randf_range(-SIDE, SIDE), dice.randf_range(-5.4, -4.2), z), "vel": v, "size": Vector3(w, 1, w * 2.6), "turn": atan2(-v.x, -v.z), "custom": Color(float(world[3]) / 4.0, dice.randf(), 0.55, 0)}

## With the ground, a little faster because it is nearer.
func scroll(d: float) -> void:
	for i in items.size():
		var q: Dictionary = items[i]
		q.pos.z += d * 1.08
		if q.pos.z > END + 6.0: _deal(i, TOP - dice.randf_range(0.0, 8.0))
		q = items[i]
		mm.set_instance_transform(i, Transform3D(Basis(Vector3.UP, q.turn) * Basis.from_scale(q.size), q.pos))
		mm.set_instance_custom_data(i, q.custom)

func step(dt: float) -> void:
	clock += dt
	if mat: mat.set_shader_parameter("clock", fmod(clock, 900.0))
	for q in items:
		q.pos += q.vel * dt
		if absf(q.pos.x) > SIDE: q.pos.x = -signf(q.pos.x) * SIDE
