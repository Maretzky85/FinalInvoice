class_name Pow
extends Node3D
## Oversized comic words on jagged bursts. They lie in the world just under the ships and are drawn before enemy shots, so they never hide anything that hurts.
const WORDS := {
	"m": ["POW!", "BAM!", "KRAK!", "WHAM!", "BLAM!", "ZAP!", "THWACK!", "VOID!", "CRUNCH!"],
	"l": ["BOOM!", "KABOOM!", "KA-CHING!", "OVERDUE!", "WRITE-OFF!", "KRAKOOM!", "INVOICED!"],
	"xl": ["KA-BLAMMO!", "BULK DISCOUNT!", "MASS LAYOFFS!", "KRAKA-THOOM!", "CLEARANCE SALE!"]}
const INKS := [["ffd23a", "ff4a1c", "fff6d8"], ["ff3b6b", "ffd23a", "ffffff"], ["28e6ff", "5a2ad8", "ffffff"], ["ff8a1c", "c4122e", "fff27a"]]      # outer, inner, letters
const CODE := """shader_type spatial;
render_mode unshaded, blend_mix, depth_draw_never, cull_disabled, shadows_disabled, fog_disabled;
uniform vec3 outer : source_color;
uniform vec3 inner : source_color;
uniform float seed = 0.0;
uniform float fade = 1.0;
float h(float n) { return fract(sin(n * 91.7 + seed) * 4373.5); }
void fragment() {
	vec2 p = UV * 2.0 - 1.0;
	float r = length(p); float a = (atan(p.y, p.x) / 6.28318 + 0.5) * 15.0;
	float i = floor(a); float f = abs(fract(a) - 0.5) * 2.0;
	float edge = mix(0.60, mix(0.80, 0.97, h(i)), pow(1.0 - f, 1.25));
	float d = r / edge;
	vec2 g = fract(p * 15.0) - 0.5;
	float dots = 1.0 - step(clamp((d - 0.45) * 0.75, 0.0, 0.46), length(g));
	vec3 c = mix(inner, outer, smoothstep(0.66, 0.68, d));
	c = mix(c, outer, dots * (1.0 - step(0.67, d)));
	c = mix(c, vec3(0.03, 0.02, 0.06), step(0.90, d));
	ALBEDO = c; ALPHA = (1.0 - step(1.0, d)) * fade;
}"""
static var shader: Shader
var m: Mission
var live := []               ## {n, quad, text, t, d, r, at, rot}
var idle := []
var gap := 0.0
var big_gap := 0.0

func _make() -> Dictionary:
	if shader == null:
		shader = Shader.new()
		shader.code = CODE
	var n := Node3D.new()
	add_child(n)
	var q := MeshInstance3D.new()
	var qm := QuadMesh.new()
	qm.size = Vector2(2, 2)
	var mat := ShaderMaterial.new()
	mat.shader = shader
	mat.render_priority = 6
	q.mesh = qm
	q.material_override = mat
	q.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	n.add_child(q)
	var l := Label3D.new()
	l.font = Hud.F
	l.font_size = 128
	l.outline_size = 44
	l.outline_modulate = Hud.INK
	l.outline_render_priority = 7
	l.render_priority = 8
	l.fixed_size = false
	n.add_child(l)
	return {"n": n, "quad": q, "mat": mat, "text": l}

## r = radius on the screen in world units (the screen is about 34 wide)
func add(kind: String, at: Vector2, r: float, height := -1.6, word := "") -> void:
	if live.size() > 3 and kind != "xl": return
	if kind == "xl":
		for q in live: q.t = maxf(q.t, q.d - 0.08)
	if gap > 0.0 and word == "": return
	gap = 0.3
	var q: Dictionary = idle.pop_back() if not idle.is_empty() else _make()
	var c: Array = INKS.pick_random()
	q.mat.set_shader_parameter("outer", Color(c[0]))
	q.mat.set_shader_parameter("inner", Color(c[1]))
	q.mat.set_shader_parameter("seed", randf() * 50.0)
	q.text.text = word if word != "" else WORDS[kind].pick_random()
	q.text.modulate = Color(c[2])
	var w := Hud.F.get_string_size(q.text.text, 0, -1, 128).x
	q.text.pixel_size = 1.62 / w                      # as wide as the burst
	q.quad.scale = Vector3(1.0, clampf(0.62 + 40.0 / w, 0.62, 0.9), 1.0)
	q.t = 0.0
	q.d = 0.55 if kind == "m" else (0.75 if kind == "l" else 1.0)
	q.r = r
	q.rot = randf_range(-0.24, 0.24)
	q.at = Vector3(clampf(at.x, -15.0 + r, 15.0 - r), height, maxf(at.y, -12.0 + r * 0.6))
	q.n.visible = true
	live.append(q)
	_pose(q)

func _pose(q: Dictionary) -> void:
	var u: float = q.t / q.d
	var pop := 1.0 + 0.45 * exp(-q.t * 14.0) * cos(q.t * 38.0) - 0.9 * exp(-q.t * 40.0)
	var out := clampf((1.0 - u) * 5.0, 0.0, 1.0)
	q.n.global_transform = Transform3D(m.stage.cam.global_basis * Basis(Vector3.BACK, q.rot).scaled(Vector3.ONE * maxf(0.05, q.r * pop * (1.0 + 0.12 * u))), q.at)
	q.mat.set_shader_parameter("fade", out * 0.94)
	q.text.modulate.a = out
	q.text.outline_modulate.a = out

func step(dt: float) -> void:
	gap -= dt
	big_gap -= dt
	for q in live:
		q.t += dt
		if q.t >= q.d:
			q.n.visible = false
			idle.append(q)
		else: _pose(q)
	live = live.filter(func(q): return q.t < q.d)
