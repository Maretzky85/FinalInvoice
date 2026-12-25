extends "res://terrain/sunset.gd"
## OPEN BETA. Scenes: blockout (missing textures, prototype grids, grey boxes that say what they will be one day, holes in the floor),
## heightmap (wireframe hills around a half-textured valley, trees that never landed, a crowd of residents in T-pose).
const M := preload("res://models/beta.gd")
const BLOCK := "	float z = -q.y; vec2 cell = vec2(floor(q.x / 8.0 + 0.5), floor(z / 8.0)); float v = h2(cell + vec2(vr * 7.0 + 3.0, vr * 3.0));
	vec2 g = vec2(q.x + 4.0, z);
	float l1 = max(line(g.x, 1.0, 0.035), line(g.y, 1.0, 0.035)); float l4 = max(line(g.x, 4.0, 0.08), line(g.y, 4.0, 0.08));
	float ck = mod(floor(g.x) + floor(g.y), 2.0); float ck4 = mod(floor(g.x / 4.0) + floor(g.y / 4.0), 2.0);
	c = mix(vec3(0.125, 0.125, 0.16), vec3(0.15, 0.15, 0.19), ck4); c = mix(c, vec3(0.21, 0.21, 0.27), l1 * 0.6); c = mix(c, vec3(0.31, 0.31, 0.39), l4);
	if (v > 0.80) c = mix(vec3(0.05, 0.02, 0.055), vec3(0.215, 0.04, 0.225), ck);
	else if (v > 0.66) { c = mix(vec3(0.20, 0.115, 0.075), vec3(0.23, 0.135, 0.085), ck4); c = mix(c, vec3(0.40, 0.25, 0.16), max(l1 * 0.5, l4)); }
	else if (v > 0.56) { c = vec3(0.015, 0.01, 0.03) + vec3(0.35, 0.32, 0.45) * step(0.985, h2(floor(q * 4.0))); vec2 e = min(fract(vec2(q.x / 8.0 + 0.5, z / 8.0)), 1.0 - fract(vec2(q.x / 8.0 + 0.5, z / 8.0))) * 8.0; c = mix(c, vec3(0.42, 0.20, 0.46), smoothstep(0.16, 0.08, min(e.x, e.y))); }
	else if (v > 0.50) { float f = step(0.5, fract((q.x + z * 1.5) * 0.45 + sin(q.x * 1.7 + clock * 2.0) * 0.25)); c = mix(c, vec3(0.10, 0.20, 0.22), f); }
	ALBEDO = c; }"
const HILL := "	float z = -q.y; float ax = abs(q.x); vec2 g = vec2(q.x, z);
	vec3 nn = normalize(cross(dFdx(wv), dFdy(wv))); float sl = clamp(0.62 + nn.x * 0.5 * sign(nn.y), 0.25, 1.0);
	float gl = max(line(g.x, 4.0, 0.12), line(g.y, 4.0, 0.12)); float dg = smoothstep(0.12, 0.05, abs(fract(g.x / 4.0) - fract(g.y / 4.0)) * 2.8);
	c = vec3(0.085, 0.075, 0.16) * sl * 1.5; c = mix(c, vec3(0.33, 0.20, 0.50), max(gl, dg * 0.6));
	vec2 cell = floor(g / 8.0 + vec2(0.5, 0.0)); float v = h2(cell + vec2(vr * 5.0 + 1.0, vr * 2.0));
	float in_ = 1.0 - smoothstep(14.9, 15.1, ax);
	vec3 grass = mix(vec3(0.10, 0.19, 0.17), vec3(0.125, 0.23, 0.195), step(0.5, wn(q, 0.8))); grass *= mix(1.0, 0.85, step(0.55, h2(floor(q * 2.0))));
	vec3 low = mix(vec3(0.10, 0.18, 0.17), vec3(0.14, 0.24, 0.20), step(0.5, h2(floor(q / 2.0))));
	vec3 gray = mix(vec3(0.14, 0.14, 0.18), vec3(0.165, 0.165, 0.21), mod(floor(g.x / 2.0) + floor(g.y / 2.0), 2.0));
	vec3 miss = mix(vec3(0.05, 0.02, 0.055), vec3(0.215, 0.04, 0.225), mod(floor(g.x) + floor(g.y), 2.0));
	vec3 t = v < 0.42 ? grass : (v < 0.66 ? low : (v < 0.9 ? gray : miss)); c = mix(c, t, in_);
	float px = sin(z * 0.19635) * 3.0; float d = abs(q.x - px); c = mix(c, vec3(0.19, 0.16, 0.20), step(d, 1.5) * in_); c = mix(c, vec3(0.62, 0.42, 0.14), step(d, 0.11) * step(0.5, fract(z / 2.0)) * in_);
	c = mix(c, vec3(0.45, 0.24, 0.50), smoothstep(0.2, 0.1, abs(ax - 15.0)));
	ALBEDO = c; }"
static var _bm := {}

func look(sc: String) -> Dictionary:
	if sc == "heightmap": return {"sky": Color("140a22"), "ambient": Color("9890c8"), "ambient_energy": .65, "sun": Color("e8e0ff"), "sun_energy": 1.05, "sun_dir": Vector3(-.6, -1, -.35)}
	return {"sky": Color("0c0814"), "ambient": Color("9a98b8"), "ambient_energy": .6, "sun": Color("fff4f0"), "sun_energy": 1.1, "sun_dir": Vector3(.55, -1, -.45)}

static func floor_mat(sc: String, v: int) -> ShaderMaterial:
	var key := sc + str(v)
	if not _bm.has(key):
		if not _bm.has(sc):
			var sh := Shader.new()
			var head := HEAD.replace("varying vec2 q;", "uniform float vr = 0.0; varying vec2 q; varying vec3 wv;")
			if sc == "heightmap": head = head.replace("{ q = VERTEX.xz; }", "{ q = VERTEX.xz; float a = smoothstep(14.0, 26.0, abs(q.x)); float z = q.y * 0.19635; VERTEX.y += a * (2.6 + 2.2 * sin(z + q.x * 0.55) + 1.6 * sin(z * 2.0 - q.x * 0.31)); wv = VERTEX; }")
			sh.code = head + (HILL if sc == "heightmap" else BLOCK)
			_bm[sc] = sh
		_bm[key] = ShaderMaterial.new()
		_bm[key].shader = _bm[sc]
		_bm[key].set_shader_parameter("vr", float(v))
	return _bm[key]

func tick(dt: float) -> void:
	super(dt)
	for v in 3:
		if _bm.has("blockout%d" % v): _bm["blockout%d" % v].set_shader_parameter("clock", t)

static func bit(key: String) -> Kit:
	if _p.has("b_" + key): return _p["b_" + key]
	var k := Kit.new()
	var a := Color("3e3c4c"); var b := Color("4c4a5c"); var ink := Color("15131c"); var warn := Color("5c3a26"); var wire := Color("2c6a5a")
	var label := key.begins_with("=")
	if label:                    # =WORD:w:h:l  a grey box that will be something, one day
		var q := key.substr(1).split(":")
		var w := float(q[1]); var h := float(q[2]); var l := float(q[3])
		var c := warn if q.size() > 4 else a
		k.box(Vector3(0, h / 2, 0), Vector3(w, h, l), c)
		k.box(Vector3(0, h + .03, 0), Vector3(w - .3, .06, l - .3), c.lightened(.1))
		X.text(k, q[0], 0, h + .1, 0, minf(l * .6, (w - .6) * 5.0 / (q[0].length() * 4 - 1)), ink)
	match key:
		"checker":
			k.box(Vector3(0, 1.4, 0), Vector3(3.2, 2.8, 3.2), Color("16080f"))
			for i in 16: 
				if (i + i / 4) % 2: 
					k.box(Vector3(-1.2 + (i % 4) * .8, 2.82, -1.2 + (i / 4) * .8), Vector3(.8, .06, .8), Color("4a1048"))
					k.box(Vector3(-1.2 + (i % 4) * .8, .4 + (i / 4) * .7, 1.62), Vector3(.8, .7, .06), Color("4a1048"))
		"tree":              # never landed
			k.outline = .06
			k.box(Vector3(0, 2.4, 0), Vector3(.5, 1.6, .5), Color("5c4030"))
			k.ball(Vector3(0, 4.0, 0), Vector3(1.5, 1.4, 1.5), Color("26503e"), 7, 4)
			k.box(Vector3(0, 1.5, 0), Vector3(1.6, .3, 1.6), Color("4a3a32"))        # with its own piece of ground
			k.box(Vector3(0, .02, 0), Vector3(2.2, .04, 2.2), Color("0e0c14"))        # and a square shadow
		"cone":
			k.cone(Vector3(0, 2.2, 0), 1.3, -3.2, Color("356a50"), "y", 5)
			k.box(Vector3(0, .4, 0), Vector3(.4, .8, .4), Color("5c4030"))
		"npc":
			k.box(Vector3(0, 1.3, 0), Vector3(.8, 1.2, .45), b)
			k.box(Vector3(0, 1.65, 0), Vector3(2.8, .3, .32), b)
			k.ball(Vector3(0, 2.3, 0), Vector3(.36, .4, .36), b.lightened(.08), 7, 4)
			for s in [-1, 1]:
				k.box(Vector3(s * .22, .35, 0), Vector3(.3, .75, .34), a)
				k.ball(Vector3(s * .5, 1.65, .05), Vector3(.2, .2, .2), warn, 6, 3)
		"stairs":
			for i in 7: k.box(Vector3(0, .25 + i * .25, 3.0 - i * .9), Vector3(2.6, .5 + i * .5, .9), warn if i % 2 else warn.lightened(.1))
		"door":              # opens onto the same place
			for s in [-1, 1]: k.box(Vector3(s * 1.0, 1.3, 0), Vector3(.3, 2.6, .4), b)
			k.box(Vector3(0, 2.7, 0), Vector3(2.4, .3, .5), b)
			k.box(Vector3(.55, 1.2, .7), Vector3(.14, 2.3, 1.5), Color("4e6a78"))
			X.text(k, "OUT?", 0, .08, 1.9, .7, b)
		"wire":              # collision box without a thing in it
			k.outline = 0.0
			for s in [-1, 1]:
				for u in [-1, 1]:
					k.box(Vector3(s * 1.8, 1.4, u * 1.4), Vector3(.1, 2.8, .1), wire)
					k.box(Vector3(0, 1.4 + s * 1.4, u * 1.4), Vector3(3.6, .1, .1), wire)
					k.box(Vector3(s * 1.8, 1.4 + u * 1.4, 0), Vector3(.1, .1, 2.8), wire)
			for s in [-1, 1]: k.box(Vector3(0, 2.8, 0), Vector3(4.4, .08, .08), wire, Vector3(0, s * 37.9, 0))
			X.text(k, "NULL", 0, .06, 0, .8, wire)
		"fun": 
			k.outline = 0.0
			X.text(k, "TODO", 0, .06, -.9, 1.3, Color("7a7888"))
			X.text(k, "FUN HERE", 0, .06, .9, 1.0, Color("7a7888"))
		"city": 
			k.outline = 0.0
			X.text(k, "INSERT", 0, .06, -.9, 1.1, Color("7a7888"))
			X.text(k, "CITY", 0, .06, .9, 1.3, Color("7a7888"))
		"spawn":
			k.outline = 0.0
			for i in 12: k.box(Vector3(cos(TAU * i / 12) * 1.5, .06, sin(TAU * i / 12) * 1.5), Vector3(.14, .08, .5), Color("7a5a2a"), Vector3(0, -i * 30.0, 0))
			X.text(k, "SPAWN", 0, .06, 0, .55, Color("7a7888"))
		"load":              # 99%
			k.box(Vector3(0, .3, 0), Vector3(7.0, .5, 1.3), ink)
			k.box(Vector3(-.15, .58, 0), Vector3(6.4, .08, .9), Color("4a5a7a"))
			X.text(k, "LOADING 99%", 0, .65, 0, .5, Color("a8a6b4"))
		"pile":              # physics test, failed
			var r := RandomNumberGenerator.new()
			r.seed = 6
			for i in 9: k.box(Vector3(r.randf_range(-1.6, 1.6), .5 + (i / 4) * .8, r.randf_range(-1.6, 1.6)), Vector3.ONE * r.randf_range(.8, 1.3), [a, b, warn][i % 3], Vector3(r.randf() * 60, r.randf() * 90, r.randf() * 60))
	_p["b_" + key] = k
	return k

const HOUSES := ["=HOUSE:6:3.2:5", "=BANK:5.5:2.6:5.5", "=SHOP:5:2.2:4.5", "=HOUSE 2:6.4:2.4:4:o", "=???:4:3.6:4", "=CAR:3.4:1.1:2", "=TREE:3:3:3", "=VERY TALL:6:4.4:5", "=ROCK:3:1.4:2.6:o"]

func build_chunk(sc: String, r: RandomNumberGenerator, i: int) -> Node3D:
	var n := Node3D.new()
	var k := Kit.new()
	k.outline = .06
	var mv := Kit.new()
	var hills := sc == "heightmap"
	ground(n, floor_mat(sc, i % 3))
	if hills:
		(n.get_child(0).mesh as PlaneMesh).subdivide_width = 23
		(n.get_child(0).mesh as PlaneMesh).subdivide_depth = 7
		n.get_child(0).custom_aabb = AABB(Vector3(-WIDTH / 2, -1, -LEN), Vector3(WIDTH, 9, LEN))
		for s in [-1, 1]:
			for j in 5: stamp(k, bit("tree" if j % 2 else "cone"), xf(s * (r.randf_range(16.5, 18) if j % 2 else r.randf_range(8, 14)), 0, -3.0 - j * 6.2 + r.randf_range(-1, 1), r.randf() * 360, r.randf_range(.7, 1.0) if j % 2 else .6))
			for j in 4: stamp(k, bit("tree"), xf(s * r.randf_range(18, 32), r.randf_range(2.5, 5.0), -r.randf() * 30.0 - 1.0, r.randf() * 360, r.randf_range(.7, 1.1)))
		match i % 3:
			0:                # the crowd: eighteen residents, one pose
				for y in 3:
					for x in 5: stamp(k, bit("npc"), xf((x - 2) * 3.1 + (y % 2) * .8 + 6.0 * (1 if i % 2 else -1) * .4, 0, -12.0 - y * 3.0, 0 if (x * y) % 5 != 3 else 180, .9))
				stamp(k, bit("spawn"), xf(0, 0, -26, 0, 1.4))
			1:
				stamp(k, bit("city"), xf(5.5, 0, -10, 0, 1.0))
				stamp(k, bit("=TOWN:4.4:1.2:3"), xf(-7.5, 0, -18))
				stamp(k, bit("load"), xf(1.0, 0, -26))
			2:
				stamp(k, bit("stairs"), xf(-6.5, 0, -11, 160))
				stamp(k, bit("door"), xf(6.0, 0, -15, 8))
				stamp(k, bit("fun"), xf(-3.5, 0, -25))
		stamp(mv, bit("npc"), xf(sin(i * 2.0) * 3.0, 0, -8, 90, 1.0))
	else:
		for s in [-1, 1]:
			for c in 2:
				for j in 4:
					if r.randf() < .12: continue
					var key: String = HOUSES[r.randi() % HOUSES.size()] if r.randf() < .72 else ["checker", "wire", "stairs", "pile", "tree"][r.randi() % 5]
					stamp(k, bit(key), xf(s * (18.0 + c * 8.0), 0, -4.0 - j * 8.0, 0 if r.randf() < .8 else r.randf_range(-20, 20)))
			for j in 2: stamp(k, bit("tree"), xf(s * r.randf_range(13.5, 14.5), 0, -7.0 - j * 15.0 - r.randf() * 6.0, r.randf() * 360, .85))
		match i % 4:
			0:
				stamp(k, bit("fun"), xf(0, 0, -10, 0, 1.2))
				stamp(k, bit("wire"), xf(-5.5, 0, -20)); stamp(k, bit("pile"), xf(6.0, 0, -25, 30, .8))
			1:
				stamp(k, bit("door"), xf(-4.0, 0, -9)); stamp(k, bit("spawn"), xf(5.0, 0, -15, 0, 1.3)); stamp(k, bit("=ROCK:3:1.4:2.6:o"), xf(-2.0, 0, -25))
			2:
				stamp(k, bit("load"), xf(0, 0, -9)); stamp(k, bit("checker"), xf(-6.0, -1.0, -20, 0, .8)); stamp(k, bit("wire"), xf(6.0, 0, -22, 0, .9))
			3:
				stamp(k, bit("stairs"), xf(5.0, -.4, -12, 180, .9)); stamp(k, bit("=CAR:3.4:1.1:2"), xf(-3.0, 0, -13, 90)); stamp(k, bit("=CAR:3.4:1.1:2"), xf(-2.2, .9, -15, 60))
				stamp(k, bit("city"), xf(-3.0, 0, -25))
		stamp(mv, bit("npc"), xf(-12.0 if i % 2 else 12.0, 0, -8, 0 if i % 2 else 180))
	n.add_child(k.build())
	mover(n, mv, 1.3 if i % 2 else -1.3)
	LEAN.lean(n)
	return n
