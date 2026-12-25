extends Terrain
## THE QUEUE. Scenes: barriers (the line itself: it moves one step now and then), matchday (the queue's own football ground, second division).
const M := preload("res://models/queue.gd")
const LEAN := preload("res://models/thrift.gd")
const CODE := "shader_type spatial; render_mode unshaded, shadows_disabled;
uniform int mode = 0; uniform float scroll = 0.0; uniform float clock = 0.0;
varying vec2 q;
float h2(vec2 p) { return fract(sin(dot(p, vec2(127.1, 311.7))) * 43758.5); }
float ns(vec2 p) { vec2 i = floor(p); vec2 f = fract(p); f = f * f * (3.0 - 2.0 * f); return mix(mix(h2(i), h2(i + vec2(1, 0)), f.x), mix(h2(i + vec2(0, 1)), h2(i + vec2(1, 1)), f.x), f.y); }
float ln(float d, float w) { return smoothstep(w, w * 0.6, abs(d)); }
void vertex() { q = VERTEX.xz; }
void fragment() {
	vec2 p = vec2(q.x, q.y - scroll); vec3 c;
	if (mode == 0) {                      // lino, worn by forty years of shoes; arrows both ways
		vec2 t = floor(p / 2.6667);
		c = mix(vec3(0.052, 0.068, 0.118), vec3(0.062, 0.080, 0.135), mod(t.x + t.y, 2.0)) * (0.92 + 0.16 * h2(t));
		float lane = floor(p.y / 5.3333); float y = (fract(p.y / 5.3333) - 0.5) * 5.3333; float dir = mod(lane, 2.0) * 2.0 - 1.0;
		c = mix(c, vec3(0.088, 0.092, 0.125), 0.7 * smoothstep(1.4, 0.6, abs(y + ns(p * 0.4) - 0.5)));
		float x = (fract(p.x * dir / 10.667 + lane * 0.37) - 0.5) * 10.667;
		float a = step(abs(y), 0.16) * step(abs(x + 0.5), 1.0) + step(abs(y), 0.62 * (1.4 - x)) * step(0.5, x) * step(x, 1.4);
		c = mix(c, vec3(0.21, 0.155, 0.045), 0.75 * min(a, 1.0) * step(0.25, ns(p * 1.7)));
	} else {                              // the pitch: 64 long, stripes, lines, a worn centre
		float y = (fract(p.y / 64.0) - 0.5) * 64.0; float ax = abs(p.x); float g = 32.0 - abs(y);
		float s = mod(floor(p.y / 4.0), 2.0);
		c = mix(vec3(0.040, 0.098, 0.092), vec3(0.050, 0.116, 0.104), s) * (0.9 + 0.2 * ns(p * 0.8));
		c = mix(c, vec3(0.10, 0.085, 0.075), 0.7 * smoothstep(0.62, 0.72, ns(p * 0.13 + 7.0)));
		float l = ln(ax - 14.0, 0.14) + ln(y, 0.14) * step(ax, 14.0) + ln(length(vec2(p.x, y)) - 5.0, 0.14) + ln(g - 1.0, 0.14) * step(ax, 14.0);
		l += ln(g - 8.0, 0.14) * step(ax, 7.5) + ln(ax - 7.5, 0.14) * step(1.0, g) * step(g, 8.0) + step(length(vec2(p.x, y)), 0.35);
		c = mix(c, vec3(0.26, 0.31, 0.34), min(l, 1.0) * (0.55 + 0.45 * ns(p * 2.0)));
		c = mix(c, vec3(0.055, 0.062, 0.095), step(15.6, ax));
	}
	ALBEDO = c;
}"
const COATS := [Color(.24, .28, .40), Color(.38, .20, .24), Color(.36, .30, .20), Color(.20, .32, .34), Color(.32, .24, .38), Color(.34, .34, .38)]
const REP := 12.0
static var _shader: Shader
var pm: ShaderMaterial
var plane: MeshInstance3D
var gone := 0.0

func look(sc: String) -> Dictionary:
	if sc == "matchday": return {"sky": Color("060a12"), "ambient": Color("8498c4"), "ambient_energy": .5, "sun": Color("f0f0ff"), "sun_energy": 1.0, "sun_dir": Vector3(-.45, -1, -.45)}
	return {"sky": Color("080c16"), "ambient": Color("8a9cc8"), "ambient_energy": .5, "sun": Color("fff0d0"), "sun_energy": 1.0, "sun_dir": Vector3(-.35, -1, -.5)}

func change_scene(sc: String) -> void:
	if plane: plane.queue_free()
	super(sc)
	if _shader == null:
		_shader = Shader.new()
		_shader.code = CODE
	pm = ShaderMaterial.new()
	pm.shader = _shader
	pm.set_shader_parameter("mode", 1 if sc == "matchday" else 0)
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
	pm.set_shader_parameter("scroll", gone - 16.0)
	var beat := t / 1.6
	var steps := floorf(beat) + smoothstep(0.0, .3, fposmod(beat, 1.0))      # everybody: one step. And wait
	for c in live:
		for n in c.get_children():
			if n.has_meta("walk"):
				n.position.x = fposmod(steps * float(n.get_meta("walk")), REP) - REP * .5
				n.position.y = .18 * sin(minf(fposmod(beat, 1.0) / .3, 1.0) * PI)
			elif n.has_meta("cheer"): n.position.y = maxf(0.0, sin(t * 2.6 + float(n.get_meta("cheer")) + c.position.z * .06)) * .7

static func at(p: Vector3, turn := 0.0, s := 1.0) -> Transform3D: return Transform3D(Basis(Vector3.UP, turn).scaled(Vector3.ONE * s), p)

func build_chunk(sc: String, r: RandomNumberGenerator, i: int) -> Node3D:
	var n := Node3D.new()
	if sc == "matchday": _match(n, r, i)
	else: _line(n, r, i)
	LEAN.lean(n)
	return n

func _line(n: Node3D, r: RandomNumberGenerator, i: int) -> void:
	const LANE := LEN / 6.0
	var tape := []
	var wall := i % 3 == 1
	for k in 6:
		for x in range(-5, 6):
			if (x == 2 and k % 2 == 0) or (x == -2 and k % 2 == 1): continue       # where it turns round
			if wall and k == 3: continue
			tape.append(at(Vector3(x * 8.0, 0, -k * LANE)))
	scatter(n, M.piece("tape"), tape)
	for d in 2:
		var xf := []; var cols := []
		for k in 3:
			var z := -(k * 2 + d + .5) * LANE
			var x := 0.0
			while x < REP - 1.2:
				var c: Color = COATS[r.randi() % COATS.size()]
				var s := r.randf_range(.92, 1.15)
				var dz := r.randf_range(-.45, .45)
				var a := r.randf_range(-.3, .3) + (PI if d else 0.0)
				for q in range(-3, 4):
					xf.append(at(Vector3(x + q * REP, 0, z + dz), a, s))
					cols.append(c)
				x += r.randf_range(1.7, 3.3)
		scatter(n, M.piece("waiter2" if d else "waiter"), xf, cols).set_meta("walk", -1.5 if d else 1.5)
	if wall: scatter(n, M.piece("windows"), [at(Vector3(-26, 0, -16)), at(Vector3(-13.5, 0, -16)), at(Vector3(13.5, 0, -16)), at(Vector3(26, 0, -16))])
	elif i % 3 == 0: scatter(n, M.piece("now"), [at(Vector3([-9.0, 10.0][i / 3], 0, -14))])
	var tents := []; var tc := []
	for k in 6:
		tents.append(at(Vector3([-20.0, 19.0, -8.0, 9.0, -30.0, 31.0][k] + r.randf_range(-3, 3), 0, -([0.5, 1.5, 4.5, 5.5, 2.5, 4.5][k]) * LANE), r.randf_range(-.2, .2), r.randf_range(.85, 1.0)))
		tc.append(COATS[(k + i) % COATS.size()] * 1.1)
	scatter(n, M.piece("tent"), tents, tc)

func _match(n: Node3D, r: RandomNumberGenerator, i: int) -> void:
	var st := []
	for k in 3:
		for s in 2: st.append(at(Vector3(17.2 if s else -17.2, 0, -5.33 - k * 10.667), PI if s == 0 else 0.0))
	scatter(n, M.piece("stand"), st)
	for s in 2:
		var xf := []; var cols := []
		var sg := 1.0 if s else -1.0
		for row in 6:
			for k in 20:
				if r.randf() < .28 or k in [6, 13]: continue
				xf.append(at(Vector3(sg * (18.3 + row * 2.3), .95 + row * .84, -k * 1.6 - .8 + r.randf_range(-.2, .2)), (PI if s else 0.0) + r.randf_range(-.4, .4) + PI, r.randf_range(.9, 1.1)))
				cols.append(COATS[r.randi() % COATS.size()] if r.randf() < .5 else (COATS[1] if s else COATS[0]))
		scatter(n, M.piece("fan"), xf, cols).set_meta("cheer", s * 1.7)
	var pl := []; var pc := []
	for k in 7:
		pl.append(at(Vector3(r.randf_range(-12, 12), 0, -r.randf_range(2, 30)), r.randf() * TAU, 1.15))
		pc.append(Color(.42, .20, .24) if k % 2 else Color(.24, .32, .50))
	scatter(n, M.piece("player"), pl, pc)
	var tape := []                       # the queue goes straight through the match. Neither will move
	var z := -9.0 - (i % 3) * 6.0
	for x in [-10.0, -2.0, 6.0, 14.0]:
		for q in [0.0, 4.6]: tape.append(at(Vector3(x, 0, z - q)))
	if i % 2 == 0:
		scatter(n, M.piece("tape"), tape)
		var xf := []; var cols := []
		for k in 9:
			xf.append(at(Vector3(-12.5 + k * 3.0 + r.randf_range(-.6, .6), 0, z - 2.3 + r.randf_range(-.3, .3)), r.randf_range(-.3, .3), 1.05))
			cols.append(COATS[r.randi() % COATS.size()])
		scatter(n, M.piece("waiter"), xf, cols)
	else: scatter(n, M.piece("bunting"), [at(Vector3(0, 0, -6), .1), at(Vector3(0, 0, -23), -.12)])
	scatter(n, M.piece("flood"), [at(Vector3(-16.2, 0, -16)), at(Vector3(16.2, 0, -16))])
