extends "res://terrain/sunset.gd"
## TAX HAVEN. Scenes: beach (islands of letterboxes and shells, yachts, a rented sun on a barge), sorting (the inside of P.O. BOX 1: walls of little doors, one long conveyor belt).
const SEA := "	vec2 p = vec2(q.x, q.y); float z = -q.y;
	float a = wn(p + vec2(sin(z * 0.19635) * 1.5 + clock * 0.5, 0.0), 0.16) * 0.6 + wn(p - vec2(clock * 0.7, 0.0), 0.42) * 0.4;
	c = a > 0.60 ? vec3(0.075, 0.25, 0.30) : (a > 0.44 ? vec3(0.055, 0.195, 0.25) : vec3(0.04, 0.145, 0.205));
	c = mix(c, vec3(0.17, 0.38, 0.40), smoothstep(0.010, 0.004, abs(a - 0.605)) * 0.7);
	float led = max(line(q.x, 8.0, 0.06), line(z, 8.0, 0.06)); c = mix(c, vec3(0.30, 0.27, 0.16), led * step(0.5, wn(p, 0.09)));
	ALBEDO = c; }"
const MARB := "	float ax = abs(q.x); float z = -q.y;
	vec2 t = floor(vec2(q.x, z) / 4.0); float k = mod(t.x + t.y, 2.0);
	float v = abs(wn(q, 0.35) - 0.5 + (wn(q, 1.1) - 0.5) * 0.4);
	c = mix(vec3(0.13, 0.145, 0.20), vec3(0.17, 0.18, 0.235), k); c = mix(c, vec3(0.27, 0.27, 0.32), smoothstep(0.035, 0.0, v) * 0.6);
	c = mix(c, vec3(0.36, 0.27, 0.12), max(line(q.x, 4.0, 0.06), line(z, 4.0, 0.06)));
	c = mix(c, mix(vec3(0.075, 0.07, 0.10), vec3(0.095, 0.09, 0.125), step(0.5, fract((z - clock * 2.0) / 2.0))), step(ax, 3.6));
	ALBEDO = c; }"

func look(sc: String) -> Dictionary:
	if sc == "sorting": return {"sky": Color("0c0e18"), "ambient": Color("8c98c4"), "ambient_energy": .6, "sun": Color("ffdca0"), "sun_energy": 1.0, "sun_dir": Vector3(-.4, -1, -.45)}
	return {"sky": Color("0a2030"), "ambient": Color("80a4c0"), "ambient_energy": .6, "sun": Color("ffe4a8"), "sun_energy": 1.15, "sun_dir": Vector3(.6, -1, -.5)}

func tick(dt: float) -> void:
	super(dt)
	for key in ["sea", "marb"]:
		if _mat.has(key): _mat[key].set_shader_parameter("clock", t)

static func thing(key: String) -> Kit:
	if _p.has("h_" + key): return _p["h_" + key]
	var k := Kit.new()
	var sand := Color("5e5040"); var wet := Color("443f38"); var foam := Color("386a72")
	var red := Color("783028"); var brass := Color("74592c"); var paper := Color("8d8674")
	match key:
		"isle0", "isle1", "isle2":
			k.outline = 0.0
			var j := int(key[-1])
			var P: Array = [[[0, 0, 6.2], [4.0, 1.6, 4.2]], [[0, 0, 5.4], [-3.4, -2.4, 4.0]], [[0, 0, 4.4], [2.0, -3.2, 3.4], [-2.4, 2.4, 3.2]]][j]
			for l in 3:
				for q in P: k.tube(Vector3(q[0], [.0, .08, .18][l], q[1]), q[2] + [.9, .45, 0.0][l], q[2] + [.8, .3, -.2][l], .12, [foam, wet, sand][l], "y", 15)
		"box":          # a letterbox; four thousand companies live here
			k.box(Vector3(0, .55, 0), Vector3(.16, 1.1, .16), Color("4a3828"))
			k.box(Vector3(0, 1.35, 0), Vector3(.8, .7, 1.1), red)
			k.box(Vector3(0, 1.74, 0), Vector3(.6, .1, 1.1), red.lightened(.1))
			k.box(Vector3(0, 1.45, .57), Vector3(.5, .12, .06), Color("1a1418"))
			k.box(Vector3(.46, 1.6, -.1), Vector3(.06, .6, .14), brass)
		"shell":        # HQ
			for i in 15:
				var a := i * .62
				var u := i / 14.0
				var w := lerpf(1.9, .35, u)
				k.ball(Vector3(cos(a) * lerpf(2.1, 0, u), .6 + u * 2.6, sin(a) * lerpf(2.1, 0, u)), Vector3(w, w * .8, w), Color("8a6a64") if i % 2 else Color("6c464e"), 8, 4)
			k.box(Vector3(0, .9, 3.5), Vector3(1.5, 1.8, .8), Color("241c24"))
			k.box(Vector3(0, 1.95, 3.6), Vector3(2.4, .2, 1.0), brass)
			X.text(k, "LTD", 0, 2.08, 3.6, .7, Color("2c2020"))
		"scallop":
			for i in 9:
				var a := (i - 4) * .3
				k.box(Vector3(sin(a) * 1.5, .5 + cos(a) * .3, -cos(a) * 1.5), Vector3(.62, .3, 3.0), Color("8a6a70") if i % 2 else Color("6a5068"), Vector3(12, -rad_to_deg(a), 0), Vector2(1.3, 1))
			k.box(Vector3(0, .4, .4), Vector3(1.5, .5, .7), Color("6a5068"))
		"chairs":
			for s in [-1, 1]:
				k.box(Vector3(s * 1.0, .4, .3), Vector3(.9, .14, 1.7), Color("3a5a78"))
				k.box(Vector3(s * 1.0, .75, -.8), Vector3(.9, .14, 1.0), Color("3a5a78"), Vector3(40, 0, 0))
				k.box(Vector3(s * 1.0, .6, .1), Vector3(.5, .3, 1.2), Color("2a2c3c"))                 # sunbathing in a suit
				k.ball(Vector3(s * 1.0, .95, -.7), Vector3(.25, .25, .25), Color("8a6a54"), 6, 3)
			k.box(Vector3(0, 1.2, -.3), Vector3(.12, 2.4, .12), Color("6a5a4a"))
			for i in 8: k.solid([Vector3(0, 2.9, -.3), Vector3(cos(TAU * i / 8) * 1.7, 2.3, -.3 + sin(TAU * i / 8) * 1.7), Vector3(cos(TAU * (i + 1) / 8) * 1.7, 2.3, -.3 + sin(TAU * (i + 1) / 8) * 1.7), Vector3(0, 2.4, -.3)], [[0, 1, 2], [0, 1, 3], [0, 2, 3], [1, 2, 3]], red if i % 2 else paper)
		"yacht":
			k.plate([[0, 4.4], [1.2, 2.2], [1.4, -3.0], [-1.4, -3.0], [-1.2, 2.2]], 0, .7, Color("5a636e"), 1.05)
			k.plate([[0, 3.9], [1.0, 2.0], [1.2, -2.8], [-1.2, -2.8], [-1.0, 2.0]], .7, .8, Color("6a4c34"))
			k.plate([[-.8, .9], [.8, .9], [.9, -1.8], [-.9, -1.8]], .8, 1.6, Color("666f7a"), .9)
			k.box(Vector3(0, 1.3, .9), Vector3(1.4, .4, .1), Color("1a2434"))
			k.box(Vector3(0, 1.75, -.6), Vector3(1.1, .2, 1.1), Color("2e4a68"))
		"pier":
			for i in 8: k.box(Vector3(0, .5, -3.5 + i), Vector3(1.6, .14, .8), Color("5a4636") if i % 2 else Color("65503c"))
			for q in [[-.8, -3], [.8, -3], [-.8, 3], [.8, 3]]: k.box(Vector3(q[0], .5, q[1]), Vector3(.24, 1.4, .24), Color("40342c"))
		"lamp":         # the leased sun, spare
			k.plate([[-3.6, 3.0], [3.6, 3.0], [3.6, -3.0], [-3.6, -3.0]], -.1, .5, Color("44464e"))
			for q in [[-2.6, 0], [2.6, 0]]:
				for z in [-1.4, 1.4]: k.box(Vector3(q[0], 1.7, z), Vector3(.2, 2.6, .2), brass)
				k.box(Vector3(q[0], 2.9, 0), Vector3(.24, .2, 3.2), brass)
			k.tube(Vector3(0, 2.9, 0), 2.3, 2.2, .4, Color("5e4024"), "y", 18)
			k.tube(Vector3(0, 3.12, 0), 1.8, 1.8, .1, Color("74522a"), "y", 18)
			X.text(k, "SUN", 0, 3.2, -.35, .9, Color("4a2c14"))
			X.text(k, "RENTAL", 0, 3.2, .7, .5, Color("4a2c14"))
			k.box(Vector3(2.4, .9, 2.2), Vector3(1.2, .8, .8), Color("2c3040"))
		"plate":        # brass name plates, screwed to the beach
			k.box(Vector3(0, .5, 0), Vector3(3.0, .14, 1.7), brass, Vector3(24, 0, 0))
			for i in 4: k.box(Vector3(0, .84 - i * .17, -.5 + i * .36), Vector3(2.4 - (i * 7 % 3) * .4, .05, .14), Color("3a2c1c"), Vector3(24, 0, 0))
		"bank":         # forty doors, leaning back so they can see who is flying past
			var tilt := Vector3(9, 0, 0)        # nearly flat: the staff on the ground must stay visible
			var bs := Basis.from_euler(tilt * PI / 180.0)
			k.box(Vector3(0, .2, -.5), Vector3(9.0, .7, 5.6), Color("3c3244"), tilt)
			k.box(Vector3(0, .6, -3.5), Vector3(9.3, .9, .6), brass)
		"doors":
			var r := RandomNumberGenerator.new()
			r.seed = 11
			var tilt := Vector3(9, 0, 0)
			var bs := Basis.from_euler(tilt * PI / 180.0)
			for y in 5:
				for x in 8:
					var p := Vector3(0, .2, -.5) + bs * Vector3(-3.85 + x * 1.1, .38, -2.15 + y * 1.08)
					var open := r.randf() < .08
					k.box(p, Vector3(.98, .1, .94), Color("14121a") if open else (Color("54432e") if (x + y) % 2 else Color("493a2a")), tilt)
					k.box(p + bs * Vector3(0, .08, .1), Vector3(.5, .06, .12), paper if open else Color("261e1c"), tilt)
		"pile":
			var r := RandomNumberGenerator.new()
			r.seed = 4
			for i in 26:
				var a := r.randf() * TAU
				var d := r.randf() * 1.7
				k.box(Vector3(cos(a) * d, .1 + (1.7 - d) * r.randf() * .8, sin(a) * d), Vector3(.95, .06, .65), paper.darkened(r.randf() * .35), Vector3(r.randf_range(-20, 20), r.randf() * 180, r.randf_range(-20, 20)))
		"rail":
			k.box(Vector3(0, .5, -LEN / 2), Vector3(.5, 1.0, LEN), Color("4c4458"))
			k.box(Vector3(0, 1.04, -LEN / 2), Vector3(.56, .1, LEN), brass)
		"one":          # P.O. BOX 1 itself, in its own hall
			k.tube(Vector3(0, .2, 0), 3.4, 3.2, .4, Color("545468"), "y", 16)
			k.tube(Vector3(0, .5, 0), 2.7, 2.5, .3, Color("626276"), "y", 16)
			k.box(Vector3(0, 1.6, 0), Vector3(2.6, 2.0, 2.2), red)
			k.box(Vector3(0, 2.65, 0), Vector3(2.9, .2, 2.5), brass)
			X.text(k, "1", 0, 2.8, 0, 1.6, Color("2c2020"))
			k.box(Vector3(0, 2.0, 1.14), Vector3(1.6, .3, .1), Color("141014"))
		"seal":
			k.outline = 0.0
			for q in [[3.8, brass], [3.5, Color("20222e")], [2.7, brass], [2.55, Color("2a2c3a")]]: k.tube(Vector3(0, .03 + (3.8 - q[0]) * .02, 0), q[0], q[0], .04, q[1], "y", 22)
			X.text(k, "PAID", 0, .12, -.5, 1.0, brass)
			X.text(k, "TO SELF", 0, .12, .8, .6, brass)
		"parcel":
			k.box(Vector3(0, .45, 0), Vector3(1.4, .8, 1.1), Color("6e5438"))
			k.box(Vector3(0, .87, 0), Vector3(1.42, .04, .16), Color("4a3826"))
			k.box(Vector3(.35, .88, .3), Vector3(.4, .04, .3), paper)
		"mail": 
			k.box(Vector3(0, .12, 0), Vector3(1.2, .08, .8), Color("4e4a48"))
			k.box(Vector3(.4, .17, -.2), Vector3(.24, .03, .24), Color("4a2624"))
			k.box(Vector3(-.2, .17, .1), Vector3(.6, .03, .06), Color("3a3634"))
		"clerk":
			k.box(Vector3(0, .8, 0), Vector3(.8, .9, .55), Color("2e3450"))
			k.ball(Vector3(0, 1.45, 0), Vector3(.28, .3, .28), Color("8a6a54"), 6, 3)
			k.tube(Vector3(0, 1.7, 0), .34, .32, .12, Color("20243a"), "y", 8)
			k.box(Vector3(.1, 1.0, .5), Vector3(.7, .06, .5), paper)
	_p["h_" + key] = k
	return k

func build_chunk(sc: String, r: RandomNumberGenerator, i: int) -> Node3D:
	var n := Node3D.new()
	var k := Kit.new()
	k.outline = .06
	var mv := Kit.new()
	if sc == "sorting":
		ground(n, material("marb", MARB))
		var fl := Kit.new()
		for s in [-1, 1]:
			stamp(k, thing("rail"), xf(s * 3.9, 0, 0))
			for c in 2:
				for j in 4:
					var x: float = s * (12.2 + c * 11.4)
					if c == 0 and j == i % 4: 
						stamp(k, thing(["one", "seal"][(i + int(s > 0)) % 2]), xf(x, 0, -4.6 - j * 8.0, 0, 1.0))
						continue
					stamp(k, thing("bank"), xf(x, 0, -4.2 - j * 8.0))
					stamp(fl, thing("doors"), xf(x, 0, -4.2 - j * 8.0))
			for j in 3: stamp(k, thing("pile"), xf(s * r.randf_range(5.8, 7.0), 0, -3.0 - j * 10.5 - r.randf() * 5.0, r.randf() * 360, r.randf_range(.7, 1.1)))
			for j in 2: stamp(k, thing("clerk"), xf(s * 5.4, 0, -8.0 - j * 14.0 - r.randf() * 5.0, -s * 90))
		flat(n, fl)
		for j in 13: stamp(mv, thing("parcel" if (j * 5 + i) % 4 == 0 else "mail"), xf(r.randf_range(-2.3, 2.3), .05, -1.2 - j * 2.4, r.randf() * 360, 1.0))
	else:
		ground(n, material("sea", SEA))
		var spots := [[-1.0 if i % 2 else 3.0, -15.0], [-18.5, -8.5], [19.0, -22.5], [-21.0, -24.0] if i % 2 else [31.0, -9.0]]
		for j in spots.size():
			var kind := (i + j) % 4
			var o := Vector3(spots[j][0], 0, spots[j][1])
			if kind == 3 and j == 0 or (j > 0 and (i + j) % 3 == 0):
				stamp(k, thing("lamp"), xf(o.x, .2, o.z, r.randf_range(-10, 10), 1.05))
				stamp(k, thing("yacht"), xf(o.x + 7.5, 0, o.z + 2.0, r.randf_range(-30, 30)))
				stamp(k, thing("pier"), xf(o.x - 5.6, 0, o.z - 1.0, 90, .9))
				continue
			var turn := r.randf() * 360.0
			var at := xf(o.x, 0, o.z, turn)
			stamp(k, thing("isle%d" % (kind % 3)), at)
			match kind:
				0:      # letterboxes in rows: the business district
					for y in 5:
						for x in 6:
							if r.randf() < .85: stamp(k, thing("box"), xf(o.x - 3.6 + x * 1.45, .2, o.z - 3.6 + y * 1.7, r.randf_range(-9, 9), .95))
				1, 3:
					stamp(k, thing("shell"), xf(o.x, .2, o.z - .6, r.randf_range(-25, 25)) * Transform3D(Basis.from_scale(Vector3(1.05, .5, 1.05)), Vector3.ZERO))
					stamp(k, thing("plate"), xf(o.x - 3.4, .2, o.z + 3.4, 8))
				2:
					stamp(k, thing("scallop"), xf(o.x + 1.6, .2, o.z - 1.4, r.randf_range(-20, 20), 1.2))
					stamp(k, thing("chairs"), xf(o.x - 2.0, .2, o.z + 2.4, 12))
			for q in 2: stamp(k, prop("palm"), at * xf([4.4, -3.6][q], .1, [2.2, -3.0][q], r.randf() * 360, .85))
		for j in 3:
			var x := r.randf_range(9, 13) * (1.0 if j % 2 else -1.0)
			if j < 2: stamp(k, thing("yacht"), xf(x, 0, -28.5 + r.randf_range(-1, 1) if j else -29.0, r.randf_range(-60, 60), .9))
		stamp(mv, thing("yacht"), xf(9.0 if i % 2 else -9.5, 0, -10, 180 if i % 2 else 0, .8))
	n.add_child(k.build())
	mover(n, mv, 2.0 if sc == "sorting" else (1.8 if i % 2 == 0 else -1.8))
	LEAN.lean(n)
	return n
