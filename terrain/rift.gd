extends Terrain
## Inside the black holes. Scenes: disc (above the accretion disc), office (time stands still), noodle (a city being pulled out like dough),
## shards (floating pieces of the four worlds), void (everything inverted: a pale funnel of neon with black things in it).
## One big shader plane per scene, below MultiMeshes of junk. Kept darker and calmer than ships and bullets.
const L := preload("res://models/ledger.gd")
const S := preload("res://models/ships.gd")
const LEAN := preload("res://models/thrift.gd")
const SKY := "shader_type spatial; render_mode unshaded, shadows_disabled;
uniform int mode = 0; uniform float scroll = 0.0; uniform float clock = 0.0; uniform vec2 eye = vec2(0.0);
varying vec2 q;
float h2(vec2 p) { return fract(sin(dot(p, vec2(127.1, 311.7))) * 43758.5); }
float ns(vec2 p) { vec2 i = floor(p); vec2 f = fract(p); f = f * f * (3.0 - 2.0 * f); return mix(mix(h2(i), h2(i + vec2(1, 0)), f.x), mix(h2(i + vec2(0, 1)), h2(i + vec2(1, 1)), f.x), f.y); }
float star(vec2 p, float cell, float cut) { vec2 i = floor(p / cell); vec2 f = fract(p / cell) - 0.5; vec2 o = vec2(h2(i), h2(i + 9.0)) - 0.5; float s = step(cut, h2(i + 4.0)); return s * smoothstep(0.09, 0.03, length(f - o * 0.7)); }
void vertex() { q = VERTEX.xz; }
void fragment() {
	vec3 c = vec3(0.0);
	if (mode == 0) {
		vec2 p = (q - eye) / vec2(1.0, 0.72); float r = length(p);
		float ro = 5.0 * log(max(r, 1.0)) - clock * 0.22;
		vec2 s = mat2(vec2(cos(ro), sin(ro)), vec2(-sin(ro), cos(ro))) * p;
		float n = ns(s * 0.10) * 0.6 + ns(s * 0.27 + 5.0) * 0.4;
		float b = n + smoothstep(62.0, 10.0, r) * 0.42 - 0.35;
		b = floor(clamp(b, 0.0, 0.999) * 6.0) / 5.0;
		vec3 far = vec3(0.045, 0.022, 0.10); vec3 mid = vec3(0.17, 0.05, 0.19); vec3 near = vec3(0.36, 0.17, 0.15);
		c = b < 0.5 ? mix(far, mid, b * 2.0) : mix(mid, near, b * 2.0 - 1.0);
		c = mix(vec3(0.018, 0.008, 0.04), c, smoothstep(12.0, 21.0, r));
		c += vec3(0.20, 0.10, 0.16) * smoothstep(0.5, 0.2, abs(r - 15.0 - n * 3.0));
		c += vec3(0.5, 0.45, 0.7) * star(q, 3.1, 0.86) * step(b, 0.15) * step(12.0, r);
	} else if (mode == 1) {
		vec2 p = vec2(q.x, q.y - scroll * 0.35);
		float n = ns(p * 0.045) * 0.6 + ns(p * 0.11 + 3.0) * 0.4;
		c = n > 0.62 ? vec3(0.075, 0.045, 0.16) : (n > 0.46 ? vec3(0.045, 0.035, 0.115) : vec3(0.022, 0.022, 0.07));
		c += vec3(0.45, 0.5, 0.75) * star(p, 2.7, 0.8) + vec3(0.7, 0.6, 0.8) * star(vec2(q.x, q.y - scroll * 0.6) + 40.0, 5.3, 0.82);
		vec2 g = abs(fract(p / 9.0 + 0.5) - 0.5) * 9.0;
		c += vec3(0.05, 0.10, 0.22) * max(smoothstep(0.10, 0.04, g.x), smoothstep(0.10, 0.04, g.y)) * step(0.55, ns(p * 0.03 + 20.0));
	} else if (mode == 2) {                       // pale funnel: light ground, dark lines
		vec2 p = (q - eye) / vec2(1.0, 0.75); float r = length(p); float a = atan(p.y, p.x);
		float z = log(max(r, 0.6)) * 3.2 - clock * 0.32;
		float ring = floor(z); float lane = floor(a * 3.8197 + ring * 0.5);
		float t = mod(ring + lane, 2.0);
		vec3 lo = vec3(0.24, 0.17, 0.33); vec3 hi = vec3(0.33, 0.25, 0.41);
		c = mix(lo, hi, t) * smoothstep(1.0, 20.0, r) * mix(1.0, 0.72, smoothstep(30.0, 70.0, r));
		float fr = min(fract(z), 1.0 - fract(z)); float fa = abs(fract(a * 3.8197 + ring * 0.5 + 0.5) - 0.5) * r * 0.26;
		c = mix(c, vec3(0.035, 0.015, 0.07), max(smoothstep(0.045, 0.02, fr), smoothstep(0.10, 0.04, fa)));
		float pul = step(0.965, fract(a * 0.95493 + ring * 0.37 + clock * 0.05 * (mod(ring, 2.0) * 2.0 - 1.0)));
		c = mix(c, vec3(0.10, 0.42, 0.36), pul * 0.8);
		c = mix(vec3(0.0), c, smoothstep(5.0, 6.5, r)); c += vec3(0.65, 0.5, 0.8) * smoothstep(0.4, 0.15, abs(r - 5.6)) * 0.6;
	} else if (mode == 3) {                       // streets pulled into streaks
		vec2 p = vec2(q.x, q.y - scroll); float bend = q.x * 0.10 + sin(q.x * 0.05) * 3.0; p.y += bend;
		float row = floor(p.y / 8.0); float f = fract(p.y / 8.0) * 8.0;
		float n = ns(vec2(p.x * 0.03, p.y * 0.8));
		c = mix(vec3(0.045, 0.055, 0.10), vec3(0.075, 0.08, 0.14), step(0.5, n));
		float road = step(1.0, f) * step(f, 3.6); c = mix(c, vec3(0.03, 0.032, 0.055), road);
		float d = step(0.5, fract(p.x / 7.0 + clock * 0.35 + row * 0.3)); c += vec3(0.16, 0.13, 0.07) * smoothstep(0.10, 0.04, abs(f - 2.3)) * d;
		float w = fract(p.x / 46.0 - clock * (0.30 + 0.2 * h2(vec2(row, 1.0))) + h2(vec2(row, 3.0)));
		c += vec3(0.42, 0.36, 0.26) * smoothstep(0.75, 1.0, w) * smoothstep(0.16, 0.05, abs(f - 1.6)); 
		float w2 = fract(-p.x / 40.0 + clock * -0.22 + h2(vec2(row, 5.0)));
		c += vec3(0.40, 0.07, 0.08) * smoothstep(0.75, 1.0, w2) * smoothstep(0.16, 0.05, abs(f - 3.0));
	} else {                                      // office carpet
		vec2 p = vec2(q.x, q.y - scroll); vec2 t = floor(p / 2.0); float k = mod(t.x + t.y, 2.0);
		c = mix(vec3(0.052, 0.085, 0.10), vec3(0.062, 0.10, 0.115), k) * (0.9 + 0.2 * h2(t));
		vec2 g = abs(fract(p / 2.0 + 0.5) - 0.5) * 2.0; c *= mix(0.72, 1.0, smoothstep(0.02, 0.06, min(g.x, g.y)));
		float lamp = length((fract(p / 16.0) - 0.5) * vec2(16.0, 16.0)); c += vec3(0.12, 0.085, 0.045) * (step(lamp, 5.2) * 0.45 + step(lamp, 3.4) * 0.45);
	}
	ALBEDO = c;
}"
const MODE := {"disc": 0, "shards": 1, "void": 2, "noodle": 3, "office": 4}
var plane: MeshInstance3D
var pm: ShaderMaterial
var gone := 0.0
static var _shader: Shader
static var _m := {}

func look(sc: String) -> Dictionary:
	match sc:
		"office": return {"sky": Color("0a1216"), "ambient": Color("86a4ac"), "ambient_energy": .5, "sun": Color("ffe2b0"), "sun_energy": .95, "sun_dir": Vector3(-.35, -1, -.45)}
		"noodle": return {"sky": Color("0a0c16"), "ambient": Color("8088b8"), "ambient_energy": .55, "sun": Color("ffc8a0"), "sun_energy": .95, "sun_dir": Vector3(-1.1, -1, -.3)}
		"shards": return {"sky": Color("060614"), "ambient": Color("9088c8"), "ambient_energy": .5, "sun": Color("fff0dc"), "sun_energy": 1.05, "sun_dir": Vector3(-.6, -1, -.4)}
		"void": return {"sky": Color("2a1c3a"), "ambient": Color("c8b4e0"), "ambient_energy": .75, "sun": Color("ffffff"), "sun_energy": .9, "sun_dir": Vector3(.4, -1, -.3)}
	return {"sky": Color("08040e"), "ambient": Color("8878c0"), "ambient_energy": .5, "sun": Color("ffc8a0"), "sun_energy": 1.1, "sun_dir": Vector3(-.2, -1, .55)}

func change_scene(sc: String) -> void:
	if plane: plane.queue_free()
	super(sc)
	if _shader == null:
		_shader = Shader.new()
		_shader.code = SKY
	pm = ShaderMaterial.new()
	pm.shader = _shader
	pm.set_shader_parameter("mode", MODE.get(sc, 0))
	plane = MeshInstance3D.new()
	var mesh := PlaneMesh.new()
	mesh.size = Vector2(260, 200)
	plane.mesh = mesh
	plane.material_override = pm
	plane.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	plane.position = Vector3(0, GROUND - (.05 if sc in ["office", "noodle"] else 22.0), -20)
	add_child(plane)

func tick(dt: float) -> void:
	gone += speed * dt
	if pm == null: return
	pm.set_shader_parameter("scroll", gone)
	pm.set_shader_parameter("clock", t)
	pm.set_shader_parameter("eye", Vector2(sin(t * .05) * 14.0, -6.0 + sin(t * .037) * 6.0) if scene == "disc" else Vector2(sin(t * .06) * 8.0, -4.0))

# ---------- pieces ----------
static func _mesh(key: String) -> ArrayMesh:
	if _m.has(key): return _m[key]
	var k := Kit.new()
	k.outline = .07
	var office := key in ["cubicle", "sheet", "chair", "clerk", "cooler", "wallclock"]; var wall := Color("26363e"); var desk := Color("2c3034"); var bone := Color("5c6262") if office else Color("8f897a"); var dark := Color("161c26")
	match key:
		"rock": k.rock(Vector3.ZERO, Vector3(1.3, .9, 1.1), Color("3a3048"), 3, 7, 4)
		"rock2": k.rock(Vector3.ZERO, Vector3(1.0, 1.0, 1.6), Color("443448"), 8, 7, 4)
		"beam":
			k.box(Vector3.ZERO, Vector3(.5, .5, 6.0), Color("3c3850"))
			for i in 4: k.box(Vector3(0, .1, -2.2 + i * 1.5), Vector3(1.5, .26, .3), Color("4c4660"))
			k.glow = true
			k.box(Vector3(0, .28, 0), Vector3(.1, .05, 4.6), Color("5a2a18"))
		"panel":
			k.box(Vector3.ZERO, Vector3(3.4, .16, 2.0), Color("23264a"))
			k.glow = true
			for i in 3: k.box(Vector3(-1.0 + i, .1, 0), Vector3(.05, .04, 1.8), Color("34306a"))
		"cubicle":
			k.box(Vector3(0, .8, -3.2), Vector3(6.6, 1.6, .22), wall)
			k.box(Vector3(-3.2, .8, -.8), Vector3(.22, 1.6, 4.8), wall.lightened(.04))
			k.box(Vector3(3.2, .8, -.8), Vector3(.22, 1.6, 4.8), wall.lightened(.04))
			k.box(Vector3(0, 1.64, -3.2), Vector3(6.7, .1, .34), Color("34474e"))
			k.box(Vector3(-3.2, 1.64, -.8), Vector3(.34, .1, 4.8), Color("34474e"))
			k.box(Vector3(3.2, 1.64, -.8), Vector3(.34, .1, 4.8), Color("34474e"))
			k.box(Vector3(0, .9, -2.2), Vector3(5.6, .16, 1.6), desk)
			k.box(Vector3(-2.2, .9, -.6), Vector3(1.4, .16, 2.0), desk)
			k.box(Vector3(.2, 1.4, -2.5), Vector3(1.5, .9, .5), dark)
			k.box(Vector3(1.9, 1.05, -2.1), Vector3(.7, .16, .9), bone, Vector3(0, 12, 0))
			k.box(Vector3(-2.2, 1.05, -.4), Vector3(.7, .14, .9), bone, Vector3(0, -9, 0))
			k.tube(Vector3(-1.2, 1.1, -2.0), .14, .16, .26, Color("8a5a44"), "y", 7)
			k.glow = true
			k.box(Vector3(.2, 1.42, -2.23), Vector3(1.2, .6, .04), Color("123238"))
			k.box(Vector3(.2, 1.87, -2.5), Vector3(1.3, .03, .08), Color("153c42"))
		"chair":
			k.box(Vector3(0, .6, 0), Vector3(1.0, .2, 1.0), Color("3a3048"))
			k.box(Vector3(0, 1.1, .5), Vector3(1.0, .9, .18), Color("443a54"))
			k.tube(Vector3(0, .3, 0), .1, .1, .5, dark, "y", 5)
			k.box(Vector3(0, .1, 0), Vector3(1.2, .1, .16), dark)
			k.box(Vector3(0, .1, 0), Vector3(.16, .1, 1.2), dark)
		"sheet": k.box(Vector3.ZERO, Vector3(.7, .03, .95), bone)
		"clerk":           # still typing
			k.ball(Vector3(0, 1.75, 0), Vector3(.36, .38, .36), Color("7a6250"), 8, 4)
			k.box(Vector3(0, 1.1, .05), Vector3(.95, .9, .5), Color("4c4258"))
			k.box(Vector3(0, 2.02, .06), Vector3(.5, .16, .5), dark)
			k.mirror = true
			k.box(Vector3(.45, 1.15, -.55), Vector3(.2, .2, .9), Color("4c4258"), Vector3(0, -8, 0))
		"cooler":
			k.box(Vector3(0, .9, 0), Vector3(1.0, 1.8, 1.0), Color("5a6a70"))
			k.tube(Vector3(0, 2.3, 0), .42, .42, 1.0, Color("2a5a70"), "y", 9)
			for i in 4: k.ball(Vector3(.8 + i * .25, 1.2 - i * .1, .3 * sin(i * 2.0)), Vector3(.1, .1, .1), Color("3a7a90"), 5, 3)      # a splash, eleven thousand years old
		"wallclock":
			k.tube(Vector3(0, 0, 0), 2.4, 2.4, .3, dark, "y", 18)
			k.tube(Vector3(0, .16, 0), 2.1, 2.1, .1, Color("454a4a"), "y", 18)
			for i in 12: k.box(Vector3(cos(TAU * i / 12) * 1.75, .24, sin(TAU * i / 12) * 1.75), Vector3(.36, .04, .12), dark, Vector3(0, -i * 30.0, 0))
			k.box(Vector3(0, .28, -.72), Vector3(.12, .05, 1.5), dark)
			k.box(Vector3(.32, .28, .3), Vector3(.16, .05, 1.0), dark, Vector3(0, 48, 0))
		"tower", "tower2", "tower3":        # one house, several postcodes
			var h: float = {"tower": 4.6, "tower2": 3.4, "tower3": 4.0}[key]
			var len: float = {"tower": 19.0, "tower2": 13.0, "tower3": 24.0}[key]
			var col: Color = {"tower": Color("2b3149"), "tower2": Color("382d44"), "tower3": Color("243743")}[key]
			for i in 11:
				var u := i / 10.0
				var p := Vector3(pow(u, 1.8) * len, h * sin(minf(1.0, u * 1.25) * PI / 2), sin(u * 5.0) * 2.4 * u)
				var w := lerpf(3.4, .2, pow(u, .6))
				var l := lerpf(2.2, len * .15, u)
				k.box(p, Vector3(l if i > 2 else w, lerpf(2.6, .4, u), w), col.lightened(.05 * (i % 2)), Vector3(0, -rad_to_deg(cos(u * 5.0) * .45 * u), lerpf(0.0, 10.0, u)))
				k.glow = true
				for j in 2: k.box(p + Vector3(0, lerpf(1.32, .22, u), (j - .5) * w * .5), Vector3(l * .55, .04, w * .16), Color("3a2a16") if (i + j) % 3 else Color("12343c"))
				k.glow = false
		"car":
			k.box(Vector3(0, .4, 0), Vector3(3.6, .5, .8), Color("3c2630"))
			k.box(Vector3(.3, .75, 0), Vector3(1.9, .3, .66), dark)
			k.box(Vector3(2.8, .4, 0), Vector3(2.2, .2, .3), Color("3c2630"))
		"earth": 
			_isle(k, Color("4a3a30"), Color("3c5a38"))
			for i in 4: k.box(Vector3(-1.8 + i * .7, .42, 1.4), Vector3(.3, .16, 2.2), Color("6a6430") if i % 2 else Color("4a6a34"))
			k.box(Vector3(1.5, 1.1, -1.0), Vector3(1.9, 1.5, 1.6), Color("6e3a34"))
			k.box(Vector3(1.05, 2.0, -1.0), Vector3(1.25, .16, 1.9), Color("4a4650"), Vector3(0, 0, 32))
			k.box(Vector3(1.95, 2.0, -1.0), Vector3(1.25, .16, 1.9), Color("4a4650"), Vector3(0, 0, -32))
			for q in [[-1.6, -1.6], [-2.4, -.5], [-.4, -2.0], [2.6, 1.0]]:
				k.tube(Vector3(q[0], .7, q[1]), .13, .13, .8, Color("4a3628"), "y", 5)
				k.ball(Vector3(q[0], 1.5, q[1]), Vector3(.62, .7, .62), Color("35603a"), 6, 4)
		"moon":
			_isle(k, Color("45405a"), Color("615c78"))
			k.tube(Vector3(-1.2, .42, .8), 1.3, 1.1, .24, Color("55506c"), "y", 11)
			k.tube(Vector3(-1.2, .5, .8), .85, .85, .12, Color("35304a"), "y", 11)
			k.ball(Vector3(1.4, .4, -.9), Vector3(1.4, 1.2, 1.4), Color("3e5066"), 10, 5)
			k.box(Vector3(1.4, .6, .7), Vector3(.8, .7, .9), Color("77728c"))
			k.glow = true
			for i in 3: k.box(Vector3(1.0 + i * .4, 1.3 - absf(i - 1) * .2, .1), Vector3(.16, .1, .2), Color("6a4c9a"))
		"mars":
			_isle(k, Color("5a2e26"), Color("7c4634"))
			for i in 3: k.tube(Vector3(-1.7 + i * 1.25, 1.2, -1.2), .5, .38, 2.0 + i * .5, Color("6a5450"), "y", 8)
			k.tube(Vector3(0, .8, .8), .3, .3, 4.6, Color("7a4a3a"), "x", 7)
			k.box(Vector3(1.8, .8, 1.2), Vector3(1.4, 1.0, 1.2), Color("54424a"))
			k.glow = true
			for i in 3: k.tube(Vector3(-1.7 + i * 1.25, 2.24 + i * .25, -1.2), .28, .28, .06, Color("8a3410"), "y", 8)
		"ledger":
			_isle(k, Color("0c1226"), Color("101a34"))
			k.outline = 0.0
			k.glow = true
			for i in 5:
				k.box(Vector3(-2.4 + i * 1.2, .38, 0), Vector3(.06, .04, 5.2), Color("0c4a60"))
				k.box(Vector3(0, .38, -2.4 + i * 1.2), Vector3(5.6, .04, .06), Color("0c4a60"))
			for q in [[-1.2, -1.2, 1.6], [1.2, .2, 1.1], [0, 1.4, .7]]:
				k.glow = false
				k.box(Vector3(q[0], .35 + q[2] / 2, q[1]), Vector3(1.1, q[2], 1.1), Color("162444"))
				k.glow = true
				S.path(k, [[q[0] - .5, q[1] - .5], [q[0] + .5, q[1] - .5], [q[0] + .5, q[1] + .5], [q[0] - .5, q[1] + .5], [q[0] - .5, q[1] - .5]], .38 + q[2], .08, Color("146a80"))
		"crumb": k.rock(Vector3.ZERO, Vector3(.7, .5, .6), Color("4a4058"), 5, 6, 4)
		"slab":              # black things with light edges: the negative of a city
			k.outline = 0.0
			k.box(Vector3.ZERO, Vector3(2.4, 3.0, 2.4), Color("0e0a16"))
			k.box(Vector3(.5, 1.7, .4), Vector3(1.1, .8, 1.1), Color("0a0710"))
			for y in [1.52, -.4]: S.path(k, [[-1.2, -1.2], [1.2, -1.2], [1.2, 1.2], [-1.2, 1.2], [-1.2, -1.2]], y, .09, Color("453a58"))
			S.path(k, [[-.05, -.15], [1.05, -.15], [1.05, .95], [-.05, .95], [-.05, -.15]], 2.12, .07, Color("16524a"))
		"pyramid":
			k.outline = 0.0
			k.tube(Vector3.ZERO, 2.2, .1, 2.6, Color("0e0a16"), "y", 4)
			S.path(k, [[-1.56, -1.56], [1.56, -1.56], [1.56, 1.56], [-1.56, 1.56], [-1.56, -1.56]], -1.24, .1, Color("453a58"))
			for q in [[-1.5, -1.5], [1.5, -1.5], [1.5, 1.5], [-1.5, 1.5]]: S.ln(k, Vector3(q[0], -1.2, q[1]), Vector3(0, 1.34, 0), .08, Color("5a2448"))
		"queue0", "queue1", "queue2":       # numbers that were called while nobody was looking
			k.plate([[-1.5, 1.0], [1.5, 1.0], [1.5, -1.0], [-1.5, -1.0]], 0, .1, Color("0e0a16"), 1.0)
			L.digits(k, {"queue0": "904", "queue1": "-17", "queue2": "000"}[key], 0, .14, 0, 1.1, Color("3c3350"))
		"post":
			k.outline = 0.0
			k.tube(Vector3(0, .6, 0), .12, .12, 1.8, Color("0e0a16"), "y", 6)
			k.tube(Vector3(0, -.3, 0), .5, .5, .14, Color("0e0a16"), "y", 10)
			S.path(k, [[0, 0], [2.0, .35], [4.0, 0]], 1.3, .14, Color("561a3c"))
	_m[key] = k.mesh()
	return _m[key]

static func _isle(k: Kit, under: Color, top: Color) -> void:
	top = top.darkened(.28)
	k.rock(Vector3(0, -1.3, 0), Vector3(3.1, 2.0, 2.9), under.darkened(.2), 21, 9, 4)
	k.plate([[-3.1, .6], [-2.0, 2.5], [.4, 3.0], [2.6, 2.1], [3.2, -.2], [2.2, -2.4], [-.4, -3.0], [-2.6, -1.9]], -.3, .35, top, .96)

func _many(n: Node3D, key: String, xf: Array) -> void:
	if not xf.is_empty(): scatter(n, _mesh(key), xf)

func _at(r: RandomNumberGenerator, p: Vector3, s0: float, s1: float, tumble := 1.0) -> Transform3D:
	return Transform3D(Basis.from_euler(Vector3(r.randf_range(-1, 1) * tumble, r.randf() * TAU, r.randf_range(-1, 1) * tumble)).scaled(Vector3.ONE * r.randf_range(s0, s1)), p)

func build_chunk(sc: String, r: RandomNumberGenerator, i: int) -> Node3D:
	var n := Node3D.new()
	match sc:
		"office": _office(n, r, i)
		"noodle": _noodle(n, r, i)
		"shards": _shards(n, r, i)
		"void": _void(n, r)
		_: _disc(n, r)
	LEAN.lean(n)
	return n

func _disc(n: Node3D, r: RandomNumberGenerator) -> void:
	for q in [["rock", 9], ["rock2", 8], ["beam", 2], ["panel", 3]]:
		var xf := []
		for j in q[1]:
			var x := r.randf_range(-34, 34)
			xf.append(_at(r, Vector3(x, r.randf_range(-9, 2) if absf(x) < 13 else r.randf_range(-5, 5), -r.randf() * LEN), .5, 1.5 if absf(x) < 13 else 2.4, 1.0))
		_many(n, q[0], xf)
	var sheets := []
	for j in 8: sheets.append(_at(r, Vector3(r.randf_range(-24, 24), r.randf_range(-4, 4), -r.randf() * LEN), .8, 1.3))
	_many(n, "sheet", sheets)

func _office(n: Node3D, r: RandomNumberGenerator, i: int) -> void:
	var cub := []; var chairs := []; var clerks := []; var sheets := []; var cool := []; var clocks := []
	for row in 4:
		for c in range(-4, 5):
			if c == 0: continue
			var p := Vector3(c * 6.7 + signf(c) * 2.4, 0, -row * 8.0 - 3.4)
			if r.randf() < .1:
				if absi(c) < 4: clocks.append(Transform3D(Basis(Vector3.UP, r.randf_range(-.4, .4)), p + Vector3(0, .2, 0)))
				continue
			cub.append(Transform3D(Basis(), p))
			var w := r.randf_range(-.5, .5)
			chairs.append(Transform3D(Basis(Vector3.UP, w), p + Vector3(.2 + r.randf_range(-.3, .3), 0, -.7)))
			if r.randf() < .55: clerks.append(Transform3D(Basis(Vector3.UP, w * .5), p + Vector3(.2, 0, -.75)))
	for j in 2: cool.append(Transform3D(Basis(Vector3.UP, r.randf() * TAU), Vector3([-4.4, 4.4][j], 0, -6.0 - r.randf() * 20.0)))
	if i % 2: clocks.append(Transform3D(Basis(Vector3.UP, r.randf_range(-.3, .3)).scaled(Vector3.ONE * 1.3), Vector3(0, .1, -12)))
	for j in 26: sheets.append(_at(r, Vector3(r.randf_range(-26, 26), r.randf_range(2.4, 5), -r.randf() * LEN), .8, 1.2, .8))
	for q in [["cubicle", cub], ["chair", chairs], ["clerk", clerks], ["sheet", sheets], ["cooler", cool], ["wallclock", clocks]]: _many(n, q[0], q[1])

func _noodle(n: Node3D, r: RandomNumberGenerator, _i: int) -> void:
	var xf := {"tower": [], "tower2": [], "tower3": [], "car": [], "sheet": []}
	for row in 4:
		var x := -46.0 + r.randf() * 7.0
		while x < 40.0:
			var key: String = ["tower", "tower2", "tower3"][r.randi() % 3]
			xf[key].append(Transform3D(Basis(Vector3.UP, r.randf_range(-.06, .06)).scaled(Vector3(1, r.randf_range(.8, 1.05), r.randf_range(.8, 1.15))), Vector3(x, .6, -row * 8.0 - 6.4 - x * .10 - sin(x * .05) * 3.0 + 3.0)))
			x += r.randf_range(11.0, 19.0)
		for j in 2: xf.car.append(_at(r, Vector3(r.randf_range(-24, 24), r.randf_range(1, 4.5), -row * 8.0 - r.randf() * 6.0), .7, 1.1, .35))
	for q in xf.car.size():
		var o: Vector3 = xf.car[q].origin
		xf.car[q] = Transform3D(Basis.from_euler(Vector3(r.randf_range(-.4, .4), r.randf_range(-.2, .2), r.randf_range(-.2, .3))), o)
	for q in xf: _many(n, q, xf[q])

func _shards(n: Node3D, r: RandomNumberGenerator, i: int) -> void:
	var kinds := ["earth", "moon", "mars", "ledger"]
	var spots := [[-17.0, -6.0], [16.0, -10.0], [-7.0 if i % 2 else 7.0, -17.0], [-21.0, -22.0], [20.0, -26.0], [2.0 if i % 2 else -3.0, -30.0]]
	var by := {"earth": [], "moon": [], "mars": [], "ledger": []}
	for j in spots.size():
		var mid := absf(spots[j][0]) < 12.0
		var b := Basis.from_euler(Vector3(r.randf_range(-.2, .2), r.randf() * TAU, r.randf_range(-.2, .2))).scaled(Vector3.ONE * (r.randf_range(.8, 1.0) if mid else r.randf_range(1.2, 1.7)))
		by[kinds[(i + j) % 4]].append(Transform3D(b, Vector3(spots[j][0] + r.randf_range(-2, 2), r.randf_range(-6, -3) if mid else r.randf_range(-3, 1.5), spots[j][1] + r.randf_range(-1.5, 1.5))))
	for q in by: _many(n, q, by[q])
	var c := []
	for j in 20: c.append(_at(r, Vector3(r.randf_range(-32, 32), r.randf_range(-10, 3), -r.randf() * LEN), .3, 1.3))
	_many(n, "crumb", c)

func _void(n: Node3D, r: RandomNumberGenerator) -> void:
	for q in [["slab", 5], ["pyramid", 4], ["queue0", 1], ["queue1", 1], ["queue2", 1]]:
		var xf := []
		for j in q[1]:
			var x: float = r.randf_range(11, 32) * (1.0 if (j + int(q[1])) % 2 else -1.0) if q[1] > 1 else r.randf_range(-16, 16)
			var b := Basis.from_euler(Vector3(r.randf_range(-.35, .35), r.randf_range(-.5, .5), r.randf_range(-.35, .35))).scaled(Vector3.ONE * r.randf_range(.8, 1.6))
			xf.append(Transform3D(b, Vector3(x, r.randf_range(-6, 3), -r.randf() * LEN)))
		_many(n, q[0], xf)
	var rope := []                       # the queue, still in order
	for j in 8: rope.append(Transform3D(Basis(Vector3.UP, PI / 2 + .25 * sin(j * PI / 4)), Vector3(-9.5 + sin(j * PI / 4) * 1.5, -1.0, -j * 4.0)))
	for j in 8: rope.append(Transform3D(Basis(Vector3.UP, PI / 2 - .25 * sin(j * PI / 4)), Vector3(9.5 - sin(j * PI / 4) * 1.5, -1.0, -j * 4.0)))
	_many(n, "post", rope)
