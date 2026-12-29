extends Node3D
## TEST SHOT for a new intro: night, rain, your ship low over the river, under the superbridge. Everything is a function of t, so any moment can be photographed.
## args: movie            real time, for --write-movie, or
##       OUT T1 T2 ...    stills
const LEN := 7.4
const BRIDGE := -150.0
const DECK := 17.0
var t := 0.0
var movie := false
var cam: Camera3D
var ships := []
var mats := []
var sun: DirectionalLight3D
var env: Environment
var back: OmniLight3D
var cars := []
var beams := []
var black: ColorRect
var said := {}

const TOWER := """shader_type spatial;
render_mode unshaded;
varying vec3 w; varying vec3 n;
uniform float seed = 0.0; uniform float flash = 0.0; uniform vec3 wall : source_color = vec3(0.02,0.026,0.05);
float h(vec2 p){ return fract(sin(dot(p, vec2(127.1,311.7)) + seed) * 43758.5453); }
void vertex(){ w = (MODEL_MATRIX * vec4(VERTEX,1.0)).xyz; n = normalize((MODEL_MATRIX * vec4(NORMAL,0.0)).xyz); }
void fragment(){
	float y = abs(w.y);
	vec2 uv = vec2(abs(n.x) > 0.5 ? w.z : w.x, y) / vec2(1.25, 1.9);
	vec2 c = floor(uv), f = fract(uv);
	vec2 fw = fwidth(uv);
	float blur = clamp(max(fw.x, fw.y) * 1.3, 0.0, 1.0);
	float win = smoothstep(0.14, 0.14 + 0.08 + fw.x, f.x) * smoothstep(0.86, 0.78 - fw.x, f.x) * smoothstep(0.22, 0.3 + fw.y, f.y) * smoothstep(0.84, 0.76 - fw.y, f.y);
	float fl = h(vec2(floor(uv.y), 7.0));
	float on = step(0.72 - 0.35 * step(0.8, fl), h(c)) * step(0.12, fl);
	vec3 warm = mix(vec3(1.0,0.62,0.27), vec3(0.62,0.8,1.0), step(0.78, h(c + 9.0)));
	float side = abs(n.y) > 0.5 ? 0.0 : 1.0;
	vec3 lit = warm * (0.35 + 1.1 * h(c + 3.0));
	vec3 a = wall * (1.0 + 1.1 * abs(n.x)) + vec3(0.10,0.045,0.02) * exp(-y * 0.07);     // street light from below
	a = mix(a, lit, side * on * mix(win, 0.42, blur));
	a += (wall * 5.0 + vec3(0.05,0.07,0.12)) * flash * (0.35 + 0.65 * max(0.0, n.z));
	ALBEDO = a;
}"""
const WATER := """shader_type spatial;
render_mode unshaded, cull_disabled;
uniform sampler2D scr : hint_screen_texture, repeat_disable, filter_linear;
uniform float t = 0.0; uniform float flash = 0.0;
varying vec3 w;
float h(vec2 p){ return fract(sin(dot(p, vec2(127.1,311.7))) * 43758.5453); }
float ns(vec2 p){ vec2 i = floor(p), f = fract(p); f = f*f*(3.0-2.0*f); return mix(mix(h(i),h(i+vec2(1,0)),f.x),mix(h(i+vec2(0,1)),h(i+vec2(1,1)),f.x),f.y); }
void vertex(){ w = (MODEL_MATRIX * vec4(VERTEX,1.0)).xyz; }
void fragment(){
	float d = length(w - CAMERA_POSITION_WORLD);
	float k = clamp(9.0 / d, 0.06, 1.0);
	float a = ns(w.xz * vec2(0.7, 1.6) + vec2(t * 0.7, t * 1.9)) - 0.5;
	float b = ns(w.xz * vec2(2.3, 4.1) - vec2(t * 1.3, t * 0.6)) - 0.5;
	vec2 o = vec2(a * 0.022 + b * 0.012, a * 0.07 + b * 0.035) * (0.35 + k);
	vec3 s = vec3(0.0); float ww = 0.0;
	for (int i = 0; i < 9; i++) { float q = float(i) / 8.0 - 0.5; float g = 1.0 - abs(q) * 1.4; s += min(textureLod(scr, clamp(SCREEN_UV + o + vec2(b * 0.004, q * 0.085), vec2(0.001), vec2(0.999)), 0.0).rgb, vec3(1.6)) * g; ww += g; }
	s /= ww;
	float drop = 0.0;                                         // rain rings
	vec2 cell = floor(w.xz * 1.3); vec2 fr = fract(w.xz * 1.3) - 0.5;
	float ph = fract(t * 1.7 + h(cell)); drop = smoothstep(0.06, 0.0, abs(length(fr) - ph * 0.45)) * (1.0 - ph) * smoothstep(45.0, 8.0, d);
	ALBEDO = s * vec3(0.95,1.0,1.1) + vec3(0.010,0.018,0.034) + drop * vec3(0.10,0.13,0.17) + flash * vec3(0.05,0.07,0.1);
}"""
const SKY := """shader_type sky;
uniform float t = 0.0; uniform float flash = 0.0;
float h(vec2 p){ return fract(sin(dot(p, vec2(127.1,311.7))) * 43758.5453); }
float ns(vec2 p){ vec2 i = floor(p), f = fract(p); f = f*f*(3.0-2.0*f); return mix(mix(h(i),h(i+vec2(1,0)),f.x),mix(h(i+vec2(0,1)),h(i+vec2(1,1)),f.x),f.y); }
float fb(vec2 p){ float a = 0.5, s = 0.0; for (int i = 0; i < 5; i++){ s += a * ns(p); p = p * 2.07 + 3.1; a *= 0.5; } return s; }
void sky(){
	float y = max(abs(EYEDIR.y), 0.015);
	vec2 p = EYEDIR.xz / (y + 0.12) * 1.3 + vec2(t * 0.02, t * 0.05);
	float c = fb(p + fb(p * 0.7));
	vec3 col = mix(vec3(0.03,0.04,0.085), vec3(0.12,0.13,0.22), smoothstep(0.3, 0.8, c));
	col += vec3(0.34,0.15,0.07) * exp(-y * 7.0) * (0.5 + c);
	col += flash * vec3(0.5,0.6,0.85) * smoothstep(0.35, 0.85, c) * exp(-abs(EYEDIR.x + 0.25) * 1.6);
	COLOR = col;
}"""
const PYLON := """shader_type spatial;
render_mode unshaded;
varying vec3 w; varying vec3 n; uniform float flash = 0.0; uniform float deck = 17.0;
void vertex(){ w = (MODEL_MATRIX * vec4(VERTEX,1.0)).xyz; n = normalize((MODEL_MATRIX * vec4(NORMAL,0.0)).xyz); }
void fragment(){
	float y = abs(w.y) - deck;
	float up = y > 0.0 ? exp(-y * 0.035) : 0.32 * exp(y * 0.10);
	float side = 0.35 + 0.65 * max(0.0, n.z) + 0.25 * abs(n.x);
	ALBEDO = vec3(0.055,0.07,0.13) + vec3(1.0,0.56,0.25) * up * side * 0.85 + vec3(0.35,0.42,0.6) * flash * side;
}"""
const RAIN := """shader_type spatial;
render_mode unshaded, blend_add, cull_disabled, depth_draw_never, fog_disabled, skip_vertex_transform;
uniform float t = 0.0; uniform vec3 eye; uniform float flash = 0.0; uniform vec3 vel;
varying float a;
void vertex(){
	vec3 b = vec3(36.0, 22.0, 44.0);
	vec3 p = INSTANCE_CUSTOM.xyz * b + vec3(2.5, -34.0, 0.0) * t * (0.85 + 0.3 * INSTANCE_CUSTOM.w);
	p = mod(p - eye + b * 0.5, b) - b * 0.5 + eye;
	vec3 dir = normalize(vec3(2.5, -34.0, 0.0) - vel);
	vec3 side = normalize(cross(dir, p - eye));
	vec3 v = p + dir * VERTEX.y * 1.5 + side * VERTEX.x * 0.014;
	a = smoothstep(1.2, 5.0, length(p - eye)) * step(0.0, p.y);
	VERTEX = (VIEW_MATRIX * vec4(v, 1.0)).xyz;
}
void fragment(){ ALBEDO = vec3(0.55,0.66,0.85) * (1.0 + flash * 3.0); ALPHA = a * 0.17; }"""
const GLOW := """shader_type spatial;
render_mode unshaded, blend_add, depth_draw_never, cull_disabled, fog_disabled;
uniform vec3 col : source_color = vec3(1.0,0.55,0.2); uniform float power = 1.0;
void vertex(){ MODELVIEW_MATRIX = VIEW_MATRIX * mat4(INV_VIEW_MATRIX[0], INV_VIEW_MATRIX[1], INV_VIEW_MATRIX[2], MODEL_MATRIX[3]); }
void fragment(){ float d = length(UV - 0.5) * 2.0; float g = pow(max(0.0, 1.0 - d), 3.0); ALBEDO = (col + vec3(0.8) * pow(max(0.0, 1.0 - d * 2.6), 2.0)) * power; ALPHA = g; }"""
const BEAM := """shader_type spatial;
render_mode unshaded, blend_add, depth_draw_never, cull_disabled, fog_disabled;
void fragment(){ float e = pow(abs(dot(NORMAL, VIEW)), 1.6); ALBEDO = vec3(0.6,0.75,1.0); ALPHA = e * pow(UV.y * 2.0, 1.5) * 0.055; }"""
const FILM := """shader_type canvas_item;
uniform sampler2D scr : hint_screen_texture, filter_linear; uniform float t = 0.0; uniform bool comic = false;
float l(vec2 p){ return pow(dot(texture(scr, p).rgb, vec3(0.3,0.59,0.11)), 0.6); }
float h(vec2 p){ return fract(sin(dot(p, vec2(12.9898,78.233)) + t * 7.0) * 43758.5453); }
void fragment(){
	vec2 q = SCREEN_UV - 0.5;
	vec3 c = vec3(texture(scr, SCREEN_UV + q * 0.0022).r, texture(scr, SCREEN_UV).g, texture(scr, SCREEN_UV - q * 0.0022).b);
	c = mix(vec3(dot(c, vec3(0.3,0.59,0.11))), c, 1.08);
	c = c * (1.0 - dot(q, q) * 1.15) + (h(floor(SCREEN_UV * vec2(960.0, 540.0))) - 0.5) * 0.028;
	if (comic) {
		vec2 px = SCREEN_PIXEL_SIZE * 1.6; float gx = 0.0, gy = 0.0;
		float a = l(vec2(-px.x,-px.y)+SCREEN_UV), b = l(vec2(0.0,-px.y)+SCREEN_UV), d = l(vec2(px.x,-px.y)+SCREEN_UV), e = l(vec2(-px.x,0.0)+SCREEN_UV), f = l(vec2(px.x,0.0)+SCREEN_UV), g = l(vec2(-px.x,px.y)+SCREEN_UV), i = l(vec2(0.0,px.y)+SCREEN_UV), j = l(px+SCREEN_UV);
		gx = d + 2.0*f + j - a - 2.0*e - g; gy = g + 2.0*i + j - a - 2.0*b - d;
		vec3 m = vec3(0.0);
		for (int x = -1; x <= 1; x++) for (int y = -1; y <= 1; y++) m += texture(scr, SCREEN_UV + vec2(float(x), float(y)) * px * 1.3).rgb / 9.0;
		float v = max(m.r, max(m.g, m.b)) + 0.0001;
		float lum = clamp(pow(v, 0.85) * 1.5 - 0.17, 0.0, 1.0);
		vec2 r = mat2(vec2(0.707, 0.707), vec2(-0.707, 0.707)) * (SCREEN_UV / SCREEN_PIXEL_SIZE) / 7.0;
		float dot_ = (0.5 - length(fract(r) - 0.5)) * 0.24;                      // printed dots between the tones
		float q2 = floor((lum + dot_) * 5.0) / 5.0;
		vec3 hue = m / v; hue = mix(vec3(dot(hue, vec3(0.333))), hue, 1.45);
		c = clamp(hue, 0.0, 1.0) * (0.035 + q2 * 1.05);
		c *= 1.0 - smoothstep(0.35, 0.8, length(vec2(gx, gy))) * 0.9;
		c *= 1.0 - dot(q, q) * 0.7;
	}
	float bar = step(0.105, SCREEN_UV.y) * step(SCREEN_UV.y, 0.895);
	COLOR = vec4(c * bar, 1.0);
}"""

func shader(code: String) -> ShaderMaterial:
	var s := Shader.new()
	s.code = code
	var m := ShaderMaterial.new()
	m.shader = s
	mats.append(m)
	return m

func flat(col: Color, e := 1.0) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	m.albedo_color = Color(col.r * e, col.g * e, col.b * e)
	return m

func put(p: Node3D, mesh: Mesh, at: Vector3, m: Material, rot := Vector3.ZERO) -> MeshInstance3D:
	var i := MeshInstance3D.new()
	i.mesh = mesh
	i.position = at
	i.rotation = rot
	i.material_override = m
	i.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	p.add_child(i)
	return i

func box(p: Node3D, at: Vector3, size: Vector3, m: Material) -> MeshInstance3D:
	var b := BoxMesh.new()
	b.size = size
	return put(p, b, at, m)

func rod(p: Node3D, a: Vector3, b: Vector3, w: float, m: Material) -> void:
	if a.distance_to(b) < 0.05: return
	var q := box(p, (a + b) * 0.5, Vector3(w, w, a.distance_to(b)), m)
	q.transform.basis = Basis.looking_at((b - a).normalized(), Vector3.UP if absf((b - a).normalized().y) < 0.95 else Vector3.RIGHT)

func glow(p: Node3D, at: Vector3, s: float, col: Color, power := 1.0) -> MeshInstance3D:
	var q := QuadMesh.new()
	q.size = Vector2(s, s)
	var m := shader(GLOW)
	m.set_shader_parameter("col", col)
	m.set_shader_parameter("power", power)
	var i := put(p, q, at, m)
	i.extra_cull_margin = s
	return i

func world(p: Node3D, tower: Array, mirrored: bool) -> void:
	var r := RandomNumberGenerator.new()
	r.seed = 11
	var red := flat(Color("ff3020"), 1.6)
	for side in [-1.0, 1.0]:
		for row in 4:
			var z := 46.0
			while z > -520.0:
				var w := r.randf_range(11, 19)
				var d := r.randf_range(12, 22)
				var h := r.randf_range(16, 40) + row * r.randf_range(6, 22)
				if absf(z - d * 0.5 - BRIDGE) < 14.0: h = minf(h, 14.0)
				var x: float = side * (35.0 + row * 21.0 + w * 0.5 + r.randf_range(0, 5))
				var m: Material = tower[r.randi() % tower.size()]
				box(p, Vector3(x, h * 0.5, z - d * 0.5), Vector3(w, h, d), m)
				if h > 30.0:
					var h2 := h * r.randf_range(0.25, 0.5)
					box(p, Vector3(x, h + h2 * 0.5, z - d * 0.5), Vector3(w * 0.68, h2, d * 0.68), m)
					h += h2
					if r.randf() < 0.5:
						rod(p, Vector3(x, h, z - d * 0.5), Vector3(x, h + 9, z - d * 0.5), 0.25, m)
						box(p, Vector3(x, h + 9, z - d * 0.5), Vector3.ONE * 0.55, red)
				z -= d + r.randf_range(1.5, 6)
		var stone := flat(Color("0b0e18"))
		box(p, Vector3(side * 31.0, 1.0, -200), Vector3(8, 2, 560), stone)                       # the quay and its lamps
		for i in 60:
			var z := 40.0 - i * 9.0
			rod(p, Vector3(side * 28.0, 2, z), Vector3(side * 28.0, 5.4, z), 0.14, stone)
			box(p, Vector3(side * 27.6, 5.5, z), Vector3(1.0, 0.22, 0.4), flat(Color("ffb060"), 1.7))
			if not mirrored: glow(p, Vector3(side * 27.6, 5.4, z), 5.0, Color("ff8a30"), 0.5)
	for q in [[-31.5, 13, -34, "PARCEL & PERIL", "ff9a2e"], [31.5, 15, -58, "GRAVE & SONS", "a8f04a"], [-31.5, 17, -92, "SMILE", "ff5fa8"], [31.5, 10, -14, "HOTEL", "50c8ff"]]:
		var l := Label3D.new()
		l.text = q[3]
		l.font = Ui.title_font()
		l.font_size = 160
		l.pixel_size = 0.03
		l.outline_size = 0
		l.modulate = Color(q[4]) * 1.15
		l.position = Vector3(q[0], q[1], q[2])
		l.rotation.y = -signf(q[0]) * PI * 0.5 + signf(q[0]) * 0.12
		p.add_child(l)
	bridge(p, mirrored)

func bridge(p: Node3D, mirrored: bool) -> void:
	var steel := shader(PYLON)
	var lamp := flat(Color("ffd9a0"), 2.0)
	var red := flat(Color("ff3020"), 2.2)
	box(p, Vector3(0, DECK, BRIDGE), Vector3(180, 1.1, 9), steel)
	for z in [-4.6, 4.6]:
		box(p, Vector3(0, DECK + 1.2, BRIDGE + z), Vector3(180, 0.16, 0.16), steel)
		box(p, Vector3(0, DECK - 2.6, BRIDGE + z), Vector3(180, 0.4, 0.4), steel)
		for i in 60:                                                                              # the truss under the road
			var x := -90.0 + i * 3.0
			rod(p, Vector3(x, DECK - 0.5, BRIDGE + z), Vector3(x + (1.5 if i % 2 else -1.5) + 1.5, DECK - 2.6, BRIDGE + z), 0.2, steel)
	for x in [-22.0, 22.0]:
		for z in [-4.6, 4.6]:
			box(p, Vector3(x, 26, BRIDGE + z), Vector3(2.6, 52, 2.2), steel)
			box(p, Vector3(x, 1.5, BRIDGE + z), Vector3(5, 5, 5), steel)
		for y in [9.0, 28.0, 39.0, 50.5]: box(p, Vector3(x, y, BRIDGE), Vector3(2.0, 1.6, 9), steel)
		box(p, Vector3(x, 53.0, BRIDGE), Vector3(1, 1.4, 1), red)
		if not mirrored:
			glow(p, Vector3(x, 53.4, BRIDGE), 9.0, Color("ff2010"), 0.9)
	for z in [-4.6, 4.6]:
		var last := Vector3.ZERO
		for i in 61:
			var x := -90.0 + i * 3.0
			var u := absf(x) / 22.0
			var y := DECK + 3.0 + 31.0 * u * u if u <= 1.0 else maxf(DECK, 51.0 - (absf(x) - 22.0) * 0.62)
			var q := Vector3(x, y, BRIDGE + z)
			if i > 0: rod(p, last, q, 0.42, steel)
			rod(p, q, Vector3(x, DECK, BRIDGE + z), 0.09, steel)
			box(p, q + Vector3(0, 0.35, 0), Vector3.ONE * 0.5, lamp)
			if i % 2 == 0:
				box(p, Vector3(x, DECK + 3.2, BRIDGE + z), Vector3(0.5, 0.25, 0.5), lamp)
				if not mirrored: glow(p, Vector3(x, DECK + 3.2, BRIDGE + z), 4.2, Color("ffa850"), 0.45)
			last = q
	for i in 26:
		var dir := 1.0 if i % 2 else -1.0
		var c := box(p, Vector3.ZERO, Vector3(1.1, 0.35, 0.8), flat(Color("fff2d8") if dir > 0 else Color("ff3020"), 2.0))
		cars.append([c, dir, i * 7.1])

func _ready() -> void:
	var a := OS.get_cmdline_user_args()
	movie = a.is_empty() or a[0] == "movie"
	var we := WorldEnvironment.new()
	env = Environment.new()
	env.background_mode = Environment.BG_SKY
	env.sky = Sky.new()
	env.sky.sky_material = shader(SKY)
	env.sky.process_mode = Sky.PROCESS_MODE_REALTIME
	env.sky.radiance_size = Sky.RADIANCE_SIZE_256
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = Color("4a5c90")
	env.ambient_light_energy = 0.55
	env.fog_enabled = true
	env.fog_mode = Environment.FOG_MODE_EXPONENTIAL
	env.fog_density = 0.0052
	env.fog_light_color = Color("3a3450")
	env.fog_sky_affect = 0.0
	env.glow_enabled = true
	env.glow_intensity = 0.8
	env.glow_bloom = 0.04
	env.glow_hdr_threshold = 0.95
	env.glow_blend_mode = Environment.GLOW_BLEND_MODE_ADDITIVE
	we.environment = env
	add_child(we)
	sun = DirectionalLight3D.new()
	sun.rotation_degrees = Vector3(-38, 150, 0)
	sun.light_color = Color("8fb0ff")
	add_child(sun)
	var tower := []
	for i in 6:
		var m := shader(TOWER)
		m.set_shader_parameter("seed", i * 17.3)
		m.set_shader_parameter("wall", [Color("0a0e1c"), Color("0e1020"), Color("12101c"), Color("0a1220"), Color("100d18"), Color("0c1018")][i])
		tower.append(m)
	for k in 2:
		var p := Node3D.new()
		p.scale.y = 1.0 if k == 0 else -1.0
		add_child(p)
		world(p, tower, k == 1)
		var holder := Node3D.new()
		p.add_child(holder)
		var s := Kit.model("ships/sparrow")
		holder.add_child(s)
		for x in [-0.5, 0.5]:
			var fl := CylinderMesh.new()
			fl.top_radius = 0.02
			fl.bottom_radius = 0.15
			fl.height = 0.9
			put(holder, fl, Vector3(x, 0.1, 1.85), flat(Color("ffb050"), 1.8), Vector3(PI * 0.5, 0, 0)).name = "flame%d" % int(x * 2)
			glow(holder, Vector3(x, 0.1, 1.6), 1.7, Color("ff7a20"), 0.8).name = "g%d" % int(x * 2)
		ships.append([holder, s])
	back = OmniLight3D.new()
	back.light_color = Color("ff9040")
	back.omni_range = 9
	back.light_energy = 1.6
	add_child(back)
	var w := PlaneMesh.new()
	w.size = Vector2(70, 620)
	put(self, w, Vector3(0, 0, -230), shader(WATER))
	for q in [[-60, -210, 0.2], [75, -260, 1.7], [-95, -330, 3.0]]:
		var c := CylinderMesh.new()
		c.top_radius = 9.0
		c.bottom_radius = 0.6
		c.height = 190
		c.cap_top = false
		c.cap_bottom = false
		var hold := Node3D.new()
		hold.position = Vector3(q[0], 10, q[1])
		add_child(hold)
		put(hold, c, Vector3(0, 95, 0), shader(BEAM))
		beams.append([hold, q[2]])
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.use_custom_data = true
	var line := QuadMesh.new()
	line.size = Vector2(1, 1)
	mm.mesh = line
	mm.instance_count = 5000
	var r := RandomNumberGenerator.new()
	for i in mm.instance_count:
		mm.set_instance_transform(i, Transform3D())
		mm.set_instance_custom_data(i, Color(r.randf(), r.randf(), r.randf(), r.randf()))
	var mi := MultiMeshInstance3D.new()
	mi.multimesh = mm
	mi.material_override = shader(RAIN)
	mi.custom_aabb = AABB(Vector3(-500, -100, -900), Vector3(1000, 300, 1400))
	add_child(mi)
	cam = Camera3D.new()
	cam.near = 0.2
	cam.far = 700
	add_child(cam)
	cam.current = true
	var cl := CanvasLayer.new()
	add_child(cl)
	var film := ColorRect.new()
	film.set_anchors_preset(Control.PRESET_FULL_RECT)
	film.material = shader(FILM)
	film.material.set_shader_parameter("comic", "comic" in a)
	cl.add_child(film)
	black = ColorRect.new()
	black.set_anchors_preset(Control.PRESET_FULL_RECT)
	black.color = Color.BLACK
	cl.add_child(black)
	if movie: return
	set_process(false)
	for k in range(1, a.size()):
		if a[k] == "comic": continue
		t = float(a[k])
		pose()
		for i in 4: await RenderingServer.frame_post_draw
		get_viewport().get_texture().get_image().save_png("%s/s_%s.png" % [a[0], a[k]])
	print("shots done")
	get_tree().quit()

func ship_at(q: float) -> Vector3:
	var u := q - 1.0
	return Vector3(5.5 * sin(u * 1.25 + 0.4) * smoothstep(0.0, 1.0, q), 6.8 - 3.2 * smoothstep(0.2, 2.2, u) + 0.25 * sin(q * 2.3), 6.0 - 28.0 * u - 0.55 * u * u)

func flash() -> float:
	var f := 0.0
	for k in [[3.55, 1.0], [3.72, 0.6], [3.98, 0.85]]: if t >= k[0]: f = maxf(f, k[1] * exp(-(t - k[0]) * 7.0))
	return f

func pose() -> void:
	var p := ship_at(t)
	var v := (ship_at(t + 0.03) - ship_at(t - 0.03)) / 0.06
	var ac := (ship_at(t + 0.15).x - 2.0 * p.x + ship_at(t - 0.15).x) / 0.0225
	for s in ships:
		s[0].position = p
		s[0].basis = Basis.looking_at(v.normalized(), Vector3.UP) * Basis(Vector3.BACK, clampf(-ac * 0.075 - v.x * 0.03, -0.9, 0.9))
		for n in s[0].get_children():
			if str(n.name).begins_with("flame"): n.scale = Vector3(1, 0.85 + 0.25 * sin(t * 91.0 + n.position.x * 9.0), 1)
	back.position = p + Vector3(0, 0.7, 2.8)
	var chase := smoothstep(1.0, 2.7, t)
	var c0 := Vector3(-2.2, 2.0, 3.0 - t * 1.2)
	var lag := ship_at(t - 0.26)
	var c1 := Vector3(lag.x * 0.72, p.y + lerpf(2.6, 1.7, smoothstep(3.0, 6.0, t)), p.z + lerpf(7.6, 5.9, smoothstep(2.5, 6.0, t)))
	cam.position = c0.lerp(c1, chase)
	cam.position.z = minf(cam.position.z, c0.z)
	if t > 1.0: cam.position.z = maxf(cam.position.z, p.z + 6.0) if p.z + 6.0 < c0.z else c0.z
	var look0 := Vector3(0, 13.5, -90)
	var look1 := p + Vector3(-p.x * 0.35, 1.9, -14)
	cam.look_at(look0.lerp(look1, chase))
	cam.rotation.z += p.x * 0.012 * chase
	var sh := 0.012 * chase + 0.07 * exp(-absf(t - 1.05) * 5.0)
	cam.rotation += Vector3(sin(t * 47.0) + sin(t * 29.3), cos(t * 41.0), 0) * sh * 0.35
	cam.fov = lerpf(46.0, 62.0, chase)
	var f := flash()
	sun.light_energy = 0.9 + 3.0 * f
	env.ambient_light_energy = 0.9 + 0.8 * f
	for k in cars: k[0].position = Vector3(fposmod(k[2] + t * 11.0 * k[1], 180.0) - 90.0, DECK + 0.85, BRIDGE + 2.0 * k[1])
	for k in beams: k[0].rotation = Vector3(0.35 * sin(t * 0.5 + k[1]), 0, 0.45 * cos(t * 0.4 + k[1]))
	for m in mats:
		m.set_shader_parameter("t", t)
		m.set_shader_parameter("flash", f)
		m.set_shader_parameter("eye", cam.position)
		m.set_shader_parameter("vel", Vector3(0, 0, -24.0 * chase))
	black.color.a = maxf(1.0 - t / 0.5, 1.0 if t > 6.75 else 0.0)

func _process(dt: float) -> void:
	t += dt
	pose()
	for k in [[0.02, "rain", 2.0], [0.55, "engine", 5.0], [0.85, "special_beam", -2.0], [3.75, "thunder", 4.0], [6.62, "boom_big", -4.0]]:
		if t >= k[0] and not said.has(k[1]):
			said[k[1]] = true
			var s := AudioStreamPlayer.new()
			s.stream = load("res://audio/%s.wav" % k[1])
			s.volume_db = k[2]
			add_child(s)
			s.play()
	if t > LEN: get_tree().quit()
