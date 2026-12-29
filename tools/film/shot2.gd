extends Film
## Shot 2: something red in the clouds. Lightning. Then Major Deduction dives between the towers of the bridge, straight at us.
const EYE := Vector3(1.5, 23.0, -92.0)
const CLOUD := """shader_type spatial;
render_mode unshaded, depth_draw_never, cull_disabled, fog_disabled;
uniform float t = 0.0; uniform float flash = 0.0; uniform float seed = 0.0; uniform vec3 fire = vec3(0.0);
float h(vec2 p){ return fract(sin(dot(p, vec2(127.1,311.7)) + seed) * 43758.5453); }
float ns(vec2 p){ vec2 i = floor(p), f = fract(p); f = f*f*(3.0-2.0*f); return mix(mix(h(i),h(i+vec2(1,0)),f.x),mix(h(i+vec2(0,1)),h(i+vec2(1,1)),f.x),f.y); }
float fb(vec2 p){ float a = 0.5, s = 0.0; for (int i = 0; i < 4; i++){ s += a * ns(p); p = p * 2.1 + 3.7; a *= 0.5; } return s; }
void vertex(){ MODELVIEW_MATRIX = VIEW_MATRIX * mat4(INV_VIEW_MATRIX[0], INV_VIEW_MATRIX[1], INV_VIEW_MATRIX[2], MODEL_MATRIX[3]); }
void fragment(){
	vec2 q = UV - 0.5; float n = fb(UV * vec2(4.0, 2.6) + seed + vec2(t * 0.05, 0.0));
	float d = 1.0 - length(q * vec2(2.0, 2.3)) + (n - 0.5) * 1.1;
	float up = fb(UV * vec2(4.0, 2.6) + seed + vec2(t * 0.05, -0.16)) ;
	float lit = clamp((n - up) * 3.0 + 0.4, 0.0, 1.0);
	ALBEDO = mix(vec3(0.03,0.034,0.07), vec3(0.13,0.14,0.24), lit) + vec3(0.30,0.13,0.06) * smoothstep(0.45, 1.0, UV.y) * 0.6 + flash * mix(vec3(0.10,0.13,0.24), vec3(0.65,0.75,1.0), lit) + fire * d;
	ALPHA = smoothstep(0.15, 0.55, d) * 0.93;
}"""
const FIRE := """shader_type spatial;
render_mode unshaded, depth_draw_never, cull_disabled, fog_disabled;
uniform float u = 0.0; uniform float seed = 0.0;
float h(vec2 p){ return fract(sin(dot(p, vec2(127.1,311.7)) + seed) * 43758.5453); }
float ns(vec2 p){ vec2 i = floor(p), f = fract(p); f = f*f*(3.0-2.0*f); return mix(mix(h(i),h(i+vec2(1,0)),f.x),mix(h(i+vec2(0,1)),h(i+vec2(1,1)),f.x),f.y); }
float fb(vec2 p){ float a = 0.5, s = 0.0; for (int i = 0; i < 4; i++){ s += a * ns(p); p = p * 2.1 + 3.7; a *= 0.5; } return s; }
void vertex(){ MODELVIEW_MATRIX = VIEW_MATRIX * mat4(INV_VIEW_MATRIX[0], INV_VIEW_MATRIX[1], INV_VIEW_MATRIX[2], MODEL_MATRIX[3]); }
void fragment(){
	vec2 q = (UV - 0.5) * 2.0; float n = fb(q * 2.6 + seed + vec2(0.0, u * 1.6));
	float r = pow(clamp(u * 1.6, 0.0, 1.0), 0.35) * 0.78;
	float d = r - length(q) + (n - 0.5) * 0.75;
	float heat = clamp(d * 2.6 + 0.75 - u * 1.5, 0.0, 1.0);
	vec3 c = mix(vec3(0.05,0.035,0.05), vec3(0.95,0.18,0.03), smoothstep(0.05, 0.35, heat));
	c = mix(c, vec3(1.3,0.62,0.12), smoothstep(0.35, 0.65, heat)); c = mix(c, vec3(1.7,1.5,0.9), smoothstep(0.7, 1.0, heat));
	ALBEDO = c; ALPHA = u <= 0.0 ? 0.0 : smoothstep(0.0, 0.08, d) * (1.0 - smoothstep(0.65, 1.0, u));
}"""
var jet: Node3D
var jaw: Node3D
var fires := []
var shots := []
var key: OmniLight3D
var eyes := []
var throat: MeshInstance3D

func stage() -> void:
	length = 5.6
	bolts = [[1.35, 1.1], [1.5, 0.7], [1.82, 0.9], [3.0, 0.5]]
	sounds = [[0.02, "rain", 2.0], [0.1, "engine", -4.0, 0.6], [1.5, "thunder", 5.0], [2.1, "engine", 6.0, 0.8], [2.35, "shot_heavy", -2.0], [2.6, "shot_heavy", -1.0], [2.85, "shot_heavy", 0.0], [2.75, "boom_mid", 0.0], [3.15, "boom_big", 0.0], [3.62, "boss_enter", 5.0, 0.75], [3.65, "special_beam", 2.0, 0.6], [4.72, "boom_huge", 2.0]]
	var r := RandomNumberGenerator.new()
	r.seed = 5
	for i in 46:
		var q := QuadMesh.new()
		var s := r.randf_range(110, 210)
		q.size = Vector2(s, s * 0.5)
		var m := shader(CLOUD)
		m.set_shader_parameter("seed", r.randf() * 60.0)
		var far := i / 46.0
		m.render_priority = -40 + i
		put(self, q, Vector3(r.randf_range(-260, 260) * (1.25 - far * 0.5), r.randf_range(98, 165) - far * 14.0, lerpf(-560, -235, far)), m)
	for q in [[2.62, -58, 24, -238, 46.0], [3.0, 46, 30, -215, 60.0], [3.3, -40, 20, -190, 50.0], [3.72, 34, 24, -178, 56.0], [4.0, -52, 26, -170, 60.0]]:
		var sq := QuadMesh.new()
		sq.size = Vector2.ONE * q[4]
		var m := shader(FIRE)
		m.set_shader_parameter("seed", q[0] * 7.0)
		put(self, sq, Vector3(q[1], q[2], q[3]), m)
		var l := OmniLight3D.new()
		l.position = Vector3(q[1], q[2], q[3] + 10)
		l.omni_range = 90
		l.light_color = Color("ff8030")
		add_child(l)
		fires.append([q[0], m, l])
	jet = MajorJet.build()
	jet.scale = Vector3.ONE * 1.0
	add_child(jet)
	jaw = jet.get_node("jaw")
	for x in [-1.4, 1.4]: eyes.append(glow(jet, Vector3(x * 0.75, 0.95, 7.2), 3.0, Color("ff1810"), 1.0))
	for e in eyes: e.material_override.render_priority = 20
	throat = glow(jet, Vector3(0, -0.9, 3.2), 5.0, Color("ff6a14"), 0.0)
	for x in [-3.3, 3.3]:
		for i in 9:
			var b := box(self, Vector3.ZERO, Vector3(0.14, 0.14, 7.0), flat(Color("ffd060"), 2.0))
			shots.append([b, x, 2.3 + i * 0.085])
	key = OmniLight3D.new()
	key.light_color = Color("ff8a3c")
	key.omni_range = 26
	add_child(key)

## How far he is from the eye. Around 3.6 s time itself holds its breath.
func dist(q: float) -> float:
	if q < 3.45: return lerpf(185.0, 24.0, pow(clampf((q - 0.2) / 3.25, 0.0, 1.0), 1.35))
	if q < 4.55: return lerpf(24.0, 11.4, ease((q - 3.45) / 1.1, 0.32))
	return 11.4 - 80.0 * (q - 4.55)

func jet_at(q: float) -> Vector3:
	var d := dist(q)
	var u := clampf(d / 230.0, 0.0, 1.0)
	return EYE + Vector3(16.0 * sin(u * 5.0) * smoothstep(0.05, 0.3, u) - 1.2, 0.35 + 62.0 * pow(u, 0.62) * smoothstep(0.02, 0.2, u) + 34.0 * u, -d)

func pose() -> void:
	var p := jet_at(t)
	var near := 1.0 - smoothstep(12.0, 70.0, dist(t))
	var roar := smoothstep(3.62, 3.95, t)
	var v := (jet_at(t + 0.05) - jet_at(t - 0.05)).normalized()
	jet.position = p
	var face := Basis.looking_at(-(v.lerp((EYE - p).normalized(), 0.35 + 0.6 * near)).normalized(), Vector3.UP)
	jet.basis = face * Basis(Vector3.BACK, 0.75 * sin(t * 2.1 + 0.4) * (1.0 - near) - 0.16 * near + 0.05 * sin(t * 31.0) * roar * 0.4)
	jaw.rotation.x = 0.03 + 0.40 * roar + 0.03 * sin(t * 57.0) * roar
	throat.material_override.set_shader_parameter("power", 0.15 + 1.3 * roar + 0.2 * sin(t * 63.0) * roar)
	for e in eyes: e.scale = Vector3.ONE * lerpf(4.6, 0.55, smoothstep(215.0, 25.0, dist(t)))
	for e in eyes: e.material_override.set_shader_parameter("power", lerpf(1.5, 0.3, near))
	cam.position = EYE + Vector3(0, 0, t * 0.8)
	var aim := EYE + Vector3(0, 46, -260)
	cam.look_at(aim.lerp(p + Vector3(0, -0.3, 0), smoothstep(1.7, 3.3, t)))
	var sh := 0.002 + 0.006 * smoothstep(2.2, 3.4, t) + 0.016 * roar
	cam.rotation += Vector3(sin(t * 61.0) + sin(t * 37.3), cos(t * 53.0) + sin(t * 43.0), 0.6 * sin(t * 49.0)) * sh * 0.5
	cam.fov = lerpf(50.0, 58.0, smoothstep(3.2, 3.6, t)) - 6.0 * smoothstep(3.6, 4.5, t)
	key.position = p + Vector3(3.5, -4.5, 13.0)
	key.light_energy = 1.2 + 1.4 * roar
	for k in shots:
		var u: float = t - k[2]
		k[0].visible = u > 0.0 and u < 0.8 and t < 3.5
		if k[0].visible:
			var from: Vector3 = jet_at(k[2]) + Vector3(k[1], -0.7, 3)
			var to: Vector3 = EYE + Vector3(k[1] * 3.2, -9.0 + 3.0 * sin(k[2] * 40.0), 6)
			var dir := (to - from).normalized()
			k[0].position = from + dir * u * 330.0
			k[0].basis = Basis.looking_at(dir, Vector3.UP)
	for k in fires:
		var u: float = (t - k[0]) / 2.0
		k[1].set_shader_parameter("u", clampf(u, 0.0, 1.0))
		k[2].light_energy = 7.0 * exp(-u * 4.0) if u > 0.0 else 0.0
	common()
	black.color.a = maxf(1.0 - t / 0.4, 1.0 if t > 4.7 else 0.0)
