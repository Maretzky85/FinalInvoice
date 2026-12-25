extends Terrain
## NO FIXED ADDRESS. Scenes: raft (four hundred stolen ships welded together, washing between them), bazaar (the night market on the lower decks).
const M := preload("res://models/nofix.gd")
const LEAN := preload("res://models/thrift.gd")
const CODE := "shader_type spatial; render_mode unshaded, shadows_disabled;
uniform int mode = 0; uniform float scroll = 0.0; uniform float clock = 0.0;
varying vec2 q;
float h2(vec2 p) { return fract(sin(dot(p, vec2(127.1, 311.7))) * 43758.5); }
float ns(vec2 p) { vec2 i = floor(p); vec2 f = fract(p); f = f * f * (3.0 - 2.0 * f); return mix(mix(h2(i), h2(i + vec2(1, 0)), f.x), mix(h2(i + vec2(0, 1)), h2(i + vec2(1, 1)), f.x), f.y); }
void vertex() { q = VERTEX.xz; }
void fragment() {
	vec2 p = vec2(q.x, q.y - scroll); vec3 c;
	if (mode == 0) {                      // space, seen between the hulls; loose plates
		vec2 s = vec2(q.x, q.y - scroll * 0.5);
		c = mix(vec3(0.020, 0.012, 0.034), vec3(0.075, 0.022, 0.050), smoothstep(0.35, 0.8, ns(s * 0.07)));
		vec2 i = floor(s / 1.7); vec2 f = fract(s / 1.7) - 0.5;
		c += vec3(0.50, 0.42, 0.55) * step(0.86, h2(i)) * smoothstep(0.08, 0.03, length(f - (vec2(h2(i + 3.0), h2(i + 7.0)) - 0.5) * 0.6));
		vec2 t = floor(p / vec2(5.0, 4.0)); vec2 g = fract(p / vec2(5.0, 4.0)); float on = step(0.5, h2(t + 11.0));
		vec3 m = vec3(0.085, 0.070, 0.095) * (0.8 + 0.4 * h2(t)); vec2 e = min(g, 1.0 - g) * vec2(5.0, 4.0);
		m *= mix(0.55, 1.0, smoothstep(0.05, 0.12, min(e.x, e.y)));
		c = mix(c, m, on);
	} else {                              // deck boards, nailed over somebody's name
		float row = floor(p.y / 1.3); float x = p.x + h2(vec2(row, 1.0)) * 9.0; vec2 b = vec2(floor(x / 9.0), row);
		c = mix(vec3(0.074, 0.048, 0.056), vec3(0.102, 0.066, 0.062), h2(b)) * (0.88 + 0.24 * ns(vec2(p.x * 0.5, p.y * 6.0)));
		float fy = fract(p.y / 1.3); float fx = fract(x / 9.0) * 9.0;
		c *= mix(0.55, 1.0, smoothstep(0.04, 0.10, min(fy, 1.0 - fy))) * mix(0.55, 1.0, smoothstep(0.05, 0.12, min(fx, 9.0 - fx)));
		vec2 l = (fract((p + vec2(4.0, 0.0)) / vec2(16.0, 16.0)) - 0.5) * 16.0; float r = length(l * vec2(0.62, 1.0));
		c += vec3(0.070, 0.030, 0.012) * (step(r, 5.0) + step(r, 3.2));
	}
	ALBEDO = c;
}"
const HULLS := [Color(.30, .25, .34), Color(.36, .22, .24), Color(.24, .27, .35), Color(.35, .28, .21), Color(.27, .21, .28), Color(.23, .29, .29)]
const CLOTHS := [Color(.36, .12, .16), Color(.34, .23, .13), Color(.27, .13, .28), Color(.16, .20, .32), Color(.33, .18, .14)]
static var _shader: Shader
var pm: ShaderMaterial
var plane: MeshInstance3D
var gone := 0.0

func look(sc: String) -> Dictionary:
	if sc == "bazaar": return {"sky": Color("100810"), "ambient": Color("9c86b0"), "ambient_energy": .5, "sun": Color("ffbf88"), "sun_energy": 1.0, "sun_dir": Vector3(-.5, -1, -.5)}
	return {"sky": Color("0a0610"), "ambient": Color("8c84b8"), "ambient_energy": .5, "sun": Color("ffd0b8"), "sun_energy": 1.0, "sun_dir": Vector3(-.8, -1, -.35)}

func change_scene(sc: String) -> void:
	if plane: plane.queue_free()
	super(sc)
	if _shader == null:
		_shader = Shader.new()
		_shader.code = CODE
	pm = ShaderMaterial.new()
	pm.shader = _shader
	pm.set_shader_parameter("mode", 1 if sc == "bazaar" else 0)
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
			if n.has_meta("swing"): n.rotation.y = float(n.get_meta("swing")) + sin(t * .3 + float(n.get_meta("swing"))) * 1.1

static func at(p: Vector3, turn := 0.0, s := 1.0) -> Transform3D: return Transform3D(Basis(Vector3.UP, turn).scaled(Vector3.ONE * s), p)

func _crane(n: Node3D, p: Vector3, a: float) -> void:
	scatter(n, M.piece("mast"), [at(p)])
	var c := scatter(n, M.piece("arm"), [at(Vector3.ZERO)])
	c.position = p
	c.set_meta("swing", a)

func build_chunk(sc: String, r: RandomNumberGenerator, i: int) -> Node3D:
	var n := Node3D.new()
	if sc == "bazaar": _bazaar(n, r, i)
	else: _raft(n, r, i)
	LEAN.lean(n)
	return n

func _raft(n: Node3D, r: RandomNumberGenerator, i: int) -> void:
	var xf := {}; var cols := {}
	var kinds := ["freighter", "saucer", "liner", "delta", "cruiser"]
	var last := ""
	for row in 3:
		for c in range(-4, 5):
			var key: String = kinds[r.randi() % kinds.size()]
			if key == last or (key == "cruiser" and r.randf() < .5): key = kinds[r.randi() % 4]
			last = key
			if not xf.has(key):
				xf[key] = []; cols[key] = []
			var turn: float = [0.0, PI, PI / 2, -PI / 2][r.randi() % 4] + r.randf_range(-.3, .3)
			xf[key].append(at(Vector3(c * 8.6 + (4.3 if row % 2 else 0.0) + r.randf_range(-.8, .8), r.randf_range(-.5, .2), -5.4 - row * 10.6 + r.randf_range(-.8, .8)), turn, r.randf_range(.86, 1.02)))
			cols[key].append(HULLS[r.randi() % HULLS.size()])
	for k in xf: scatter(n, M.piece(k), xf[k], cols[k])
	var w := []
	for k in 9: w.append(at(Vector3(r.randf_range(-26, 26), 0, -r.randf() * LEN), [0.0, PI / 2][k % 2] + r.randf_range(-.4, .4), r.randf_range(.8, 1.1)))
	scatter(n, M.piece("weld"), w)
	scatter(n, M.piece("line"), [at(Vector3([-10.0, 9.0, 1.0][i % 3], 0, -8), r.randf_range(-.4, .4)), at(Vector3([15.0, -16.0, -13.0][i % 3], 0, -24), r.randf_range(-.4, .4))])
	if i % 2: _crane(n, Vector3([-15.0, 14.0, 2.0][i / 2], 0, -18), r.randf_range(0, TAU))
	else: scatter(n, M.piece("flag"), [at(Vector3([12.0, -14.0, 5.0][i / 2], 1.0, -14), r.randf_range(-.2, .2), 1.15)])

func _bazaar(n: Node3D, r: RandomNumberGenerator, i: int) -> void:
	var st := []; var sc := []; var folk := []; var fc := []; var loot := []
	for row in 3:
		var z := -3.6 - row * 10.6
		var gap := r.randi_range(-3, 3)
		for c in range(-5, 6):
			if c == gap or r.randf() < .12:
				loot.append(at(Vector3(c * 7.4, 0, z), r.randf() * TAU, r.randf_range(.85, 1.05)))
				continue
			var p := Vector3(c * 7.4 + r.randf_range(-.5, .5), 0, z + r.randf_range(-.7, .7))
			st.append(at(p, r.randf_range(-.1, .1) + (PI if (row + i) % 2 else 0.0), r.randf_range(.92, 1.08)))
			sc.append(CLOTHS[r.randi() % CLOTHS.size()])
		for k in 16:
			folk.append(at(Vector3(r.randf_range(-32, 32), 0, z - 5.4 + r.randf_range(-1.3, 1.3)), r.randf() * TAU, r.randf_range(.9, 1.15)))
			fc.append(HULLS[r.randi() % HULLS.size()] * 1.15)
	scatter(n, M.piece("stall"), st, sc)
	scatter(n, M.piece("crook"), folk, fc)
	scatter(n, M.piece("loot"), loot)
	scatter(n, M.piece("lamps"), [at(Vector3(-9, 0, -9), .12), at(Vector3(9, 0, -19.6), -.1), at(Vector3([-7, 8, 22][i % 3], 0, -30), .06)])
	if i % 2: _crane(n, Vector3([-17.0, 16.0, -6.0][i / 2], 0, -19.6), r.randf_range(0, TAU))
	else: scatter(n, M.piece("flag"), [at(Vector3([14.0, -17.0, 4.0][i / 2], 0, -9), r.randf_range(-.2, .2), 1.1)])
