extends Terrain
## LOST & FOUND. Scenes: belts (the baggage hall that never stops), socks (a sea of odd socks under drifting umbrellas).
const M := preload("res://models/lost.gd")
const LEAN := preload("res://models/thrift.gd")
const CODE := "shader_type spatial; render_mode unshaded, shadows_disabled;
uniform int mode = 0; uniform float scroll = 0.0; uniform float clock = 0.0;
varying vec2 q;
float h2(vec2 p) { return fract(sin(dot(p, vec2(127.1, 311.7))) * 43758.5); }
float ns(vec2 p) { vec2 i = floor(p); vec2 f = fract(p); f = f * f * (3.0 - 2.0 * f); return mix(mix(h2(i), h2(i + vec2(1, 0)), f.x), mix(h2(i + vec2(0, 1)), h2(i + vec2(1, 1)), f.x), f.y); }
void vertex() { q = VERTEX.xz; }
void fragment() {
	vec2 p = vec2(q.x, q.y - scroll); vec3 c;
	if (mode == 0) {                      // terrazzo tiles, worn paths, hazard lines
		vec2 t = floor(p / 4.0); vec2 g = abs(fract(p / 4.0) - 0.5) * 4.0;
		c = mix(vec3(0.098, 0.080, 0.112), vec3(0.118, 0.096, 0.126), mod(t.x + t.y, 2.0)) * (0.9 + 0.2 * h2(t));
		c *= mix(1.0, 0.68, smoothstep(1.92, 1.97, max(g.x, g.y)));
		c = mix(c, vec3(0.16, 0.12, 0.09), 0.5 * smoothstep(0.55, 0.75, ns(p * vec2(0.10, 0.05))));
		vec2 l = (fract(p / 16.0) - 0.5) * 16.0; c += vec3(0.055, 0.036, 0.012) * (step(length(l), 6.0) + step(length(l), 4.0));
	} else {                              // knitted ground: rows of V stitches, stripes
		vec2 s = p / vec2(1.5, 1.1); float cx = floor(s.x); float v = fract(s.y + abs(fract(s.x) - 0.5) * 1.1);
		float band = floor(ns(vec2(floor(s.y / 6.0) * 0.7, 3.0)) * 4.0);
		vec3 a = band < 1.0 ? vec3(0.155, 0.075, 0.125) : (band < 2.0 ? vec3(0.115, 0.085, 0.155) : (band < 3.0 ? vec3(0.17, 0.105, 0.105) : vec3(0.095, 0.10, 0.15)));
		c = a * (0.85 + 0.3 * h2(vec2(cx, floor(s.y))) );
		c *= mix(1.0, 0.62, smoothstep(0.80, 0.90, v)) * mix(0.7, 1.0, smoothstep(0.02, 0.10, min(fract(s.x), 1.0 - fract(s.x))));
	}
	ALBEDO = c;
}"
const BAGS := [Color(.42, .24, .17), Color(.24, .27, .38), Color(.34, .18, .26), Color(.36, .31, .22), Color(.20, .30, .31), Color(.31, .29, .35)]
const WOOLS := [Color(.30, .14, .21), Color(.20, .18, .31), Color(.31, .22, .19), Color(.16, .22, .29), Color(.27, .19, .30), Color(.21, .23, .23)]
const REP := 24.0          ## the bags on a belt repeat after this distance
static var _shader: Shader
var pm: ShaderMaterial
var plane: MeshInstance3D
var gone := 0.0

func look(sc: String) -> Dictionary:
	if sc == "socks": return {"sky": Color("140c1a"), "ambient": Color("a890c0"), "ambient_energy": .5, "sun": Color("ffc6a0"), "sun_energy": 1.0, "sun_dir": Vector3(-.9, -1, -.3)}
	return {"sky": Color("0e0a12"), "ambient": Color("9a94b4"), "ambient_energy": .5, "sun": Color("ffe0b0"), "sun_energy": 1.0, "sun_dir": Vector3(-.4, -1, -.4)}

func change_scene(sc: String) -> void:
	if plane: plane.queue_free()
	super(sc)
	if _shader == null:
		_shader = Shader.new()
		_shader.code = CODE
	pm = ShaderMaterial.new()
	pm.shader = _shader
	pm.set_shader_parameter("mode", 1 if sc == "socks" else 0)
	plane = MeshInstance3D.new()
	var mesh := PlaneMesh.new()
	mesh.size = Vector2(220, 170)
	plane.mesh = mesh
	plane.material_override = pm
	plane.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	plane.position = Vector3(0, GROUND - .05, -20)
	add_child(plane)

func tick(dt: float) -> void:
	gone += speed * dt
	if pm == null: return
	pm.set_shader_parameter("scroll", gone)
	for c in live:
		for n in c.get_children():
			if n.has_meta("belt"): n.position.x = fposmod(t * float(n.get_meta("belt")), REP) - REP
			elif n.has_meta("turn"): n.rotation.y = t * float(n.get_meta("turn"))
			elif n.has_meta("float"):
				n.position.x = sin(t * .35 + float(n.get_meta("float"))) * 2.4
				n.position.y = sin(t * .8 + float(n.get_meta("float"))) * .5

static func at(p: Vector3, turn := 0.0, s := 1.0) -> Transform3D: return Transform3D(Basis(Vector3.UP, turn).scaled(Vector3.ONE * s), p)

func build_chunk(sc: String, r: RandomNumberGenerator, i: int) -> Node3D:
	var n := Node3D.new()
	if sc == "socks": _socks(n, r, i)
	else: _belts(n, r, i)
	LEAN.lean(n)
	return n

func _belts(n: Node3D, r: RandomNumberGenerator, i: int) -> void:
	var rails := []; var tun := []
	var rows := [-5.0, -27.0] if i % 2 else [-5.0, -16.0, -27.0]
	for j in rows.size():
		var z: float = rows[j]
		for x in range(-5, 6): rails.append(at(Vector3(x * 8.0, 0, z)))
		tun.append(at(Vector3(r.randf_range(-20, 20), 0, z)))
		var xf := []; var cols := []; var x := 0.0
		while x < REP - 1.6:
			var turn := r.randf_range(-.35, .35) + (PI if r.randf() < .5 else 0.0)
			var c: Color = BAGS[r.randi() % BAGS.size()]
			for k in range(-1, 4): 
				xf.append(at(Vector3(x + k * REP - 24.0 + 1.2, .45, z + r.randf_range(-.1, .1)), turn, 1.0))
				cols.append(c)
			x += r.randf_range(2.9, 5.2)
		var b := scatter(n, M.piece(["suitcase", "duffel", "suitcase"][(i + j) % 3]), xf, cols)
		b.set_meta("belt", (2.6 + .7 * j) * (1.0 if (i + j) % 2 else -1.0))
	scatter(n, M.piece("rail"), rails)
	scatter(n, M.piece("tunnel"), tun)
	if i % 2:          # carousel four, round and round
		var cx: float = [-13.0, 0.0, 13.0][(i / 2) % 3]
		var wheel := Node3D.new()
		wheel.position = Vector3(cx, 0, -16)
		wheel.set_meta("turn", .22 if i % 4 == 1 else -.22)
		n.add_child(wheel)
		scatter(n, M.piece("ring"), [at(Vector3(cx, 0, -16), 0, .86)])
		scatter(wheel, M.piece("plates"), [at(Vector3.ZERO, 0, .86)])
		var xf := []; var cols := []
		for k in 11:
			if r.randf() < .15: continue
			var a := TAU * k / 11 + r.randf_range(-.1, .1)
			xf.append(at(Vector3(cos(a), 0, sin(a)) * 6.2 + Vector3(0, .5, 0), -a + r.randf_range(-.5, .5), .95))
			cols.append(BAGS[r.randi() % BAGS.size()])
		scatter(wheel, M.piece("suitcase"), xf, cols)
	var heap := []; var hc := []
	for k in 16:       # nobody came for these
		var side := 1.0 if r.randf() < .5 else -1.0
		var z: float = [-10.5, -21.5, -.0][r.randi() % 3] + r.randf_range(-1.6, 1.6)
		heap.append(at(Vector3(side * r.randf_range(17, 38), 0, minf(z, -.6)), r.randf() * TAU, r.randf_range(.9, 1.2)))
		hc.append(BAGS[r.randi() % BAGS.size()])
	scatter(n, M.piece("case"), heap, hc)

func _socks(n: Node3D, r: RandomNumberGenerator, i: int) -> void:
	var xf := []; var cols := []
	for k in 115:
		var x := r.randf_range(-42, 42)
		xf.append(Transform3D(Basis.from_euler(Vector3(r.randf_range(-.25, .25), r.randf() * TAU, r.randf_range(-.25, .25))).scaled(Vector3.ONE * r.randf_range(1.0, 1.6)), Vector3(x, r.randf_range(-.2, .3), -r.randf() * LEN)))
		cols.append(WOOLS[r.randi() % WOOLS.size()])
	var hills := []
	for k in 6:
		var h := at(Vector3([-26.0, -14.0, 15.0, 27.0, -33.0, 34.0][k] + r.randf_range(-3, 3), 0, -4.0 - r.randf() * 24.0), r.randf() * TAU, r.randf_range(.8, 1.35))
		hills.append(h)
		for j in 7:
			var a := r.randf() * TAU
			xf.append(Transform3D(Basis.from_euler(Vector3(r.randf_range(-.4, .4), r.randf() * TAU, r.randf_range(-.4, .4))).scaled(Vector3.ONE * 1.3), h.origin + Vector3(cos(a) * 2.6, 1.3, sin(a) * 1.9)))
			cols.append(WOOLS[r.randi() % WOOLS.size()].lightened(.06))
	scatter(n, M.piece("woolly"), xf, cols)
	scatter(n, M.piece("dune"), hills)
	scatter(n, M.piece("line"), [at(Vector3([-9.0, 10.0, 0.0][i % 3], 0, -9), r.randf_range(-.3, .3)), at(Vector3([20.0, -21.0, 24.0][i % 3], 0, -24), r.randf_range(-.5, .5))])
	if i % 2 == 0: scatter(n, M.piece("yarn"), [at(Vector3([-15.0, 14.0, -4.0][i / 2], 0, -20), r.randf() * TAU, 1.3)], [WOOLS[(i / 2) % 6].lightened(.05)])
	var um := []; var uc := []
	for k in 7:
		um.append(Transform3D(Basis.from_euler(Vector3(r.randf_range(-.35, .35), r.randf() * TAU, r.randf_range(-.35, .35))).scaled(Vector3.ONE * r.randf_range(.9, 1.35)), Vector3(r.randf_range(-24, 24), r.randf_range(3.0, 4.6), -k * 4.5 - 1.0)))
		uc.append(WOOLS[r.randi() % WOOLS.size()] * 1.35)
	scatter(n, M.piece("brolly"), um, uc).set_meta("float", r.randf() * TAU)
