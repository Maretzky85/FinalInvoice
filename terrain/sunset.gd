extends Terrain
## SUNSET CLAUSE. Scenes: lawn (bungalows, one tank each, mined lawns, shuffleboard), bingo (the hall by night: carpet, long tables, the big card).
## Every chunk is one merged mesh (stamp), one ground plane with a shader and at most one mover, so a scene costs about 30 draw calls.
## stamp(), ground() and mover() are also used by terrain/haven.gd and terrain/beta.gd.
const X := preload("res://models/sunset.gd")
const LEAN := preload("res://models/thrift.gd")
const HEAD := "shader_type spatial; render_mode specular_disabled;
uniform float clock = 0.0; varying vec2 q;
float h2(vec2 p) { return fract(sin(dot(p, vec2(127.1, 311.7))) * 43758.5); }
float ns(vec2 p) { vec2 i = floor(p); vec2 f = fract(p); f = f * f * (3.0 - 2.0 * f); return mix(mix(h2(i), h2(i + vec2(1, 0)), f.x), mix(h2(i + vec2(0, 1)), h2(i + vec2(1, 1)), f.x), f.y); }
float wn(vec2 p, float s) { p.y = mod(-p.y, 32.0); float f = p.y / 32.0; return mix(ns(p * s), ns((p - vec2(0.0, 32.0)) * s), smoothstep(0.75, 1.0, f)); }
float line(float v, float cell, float w) { return smoothstep(w, w * 0.4, abs(fract(v / cell + 0.5) - 0.5) * cell); }
void vertex() { q = VERTEX.xz; }
void light() { DIFFUSE_LIGHT += mix(0.4, 1.0, ATTENUATION) * LIGHT_COLOR / PI; }
void fragment() { vec3 c = vec3(0.0); ROUGHNESS = 1.0;
"
const LAWN := "	float ax = abs(q.x); float z = -q.y; float cr = step(z, 4.0);
	float mow = step(0.5, fract((q.x + z) / 8.0)); float mow2 = step(0.5, fract((q.x - z) / 8.0));
	c = mix(vec3(0.085, 0.19, 0.17), vec3(0.11, 0.235, 0.20), abs(mow - mow2)) * (0.9 + 0.2 * wn(q, 0.9));
	float road = max(step(9.0, ax) * step(ax, 12.6), cr);
	vec3 rc = vec3(0.17, 0.11, 0.24); rc = mix(rc, vec3(0.42, 0.13, 0.38), max(line(q.x + 0.2, 2.0, 0.07), line(z, 2.0, 0.07)) * 0.8);
	c = mix(c, rc, road);
	float kerb = max(smoothstep(0.16, 0.08, min(abs(ax - 9.0), abs(ax - 12.6))) * (1.0 - cr), smoothstep(0.16, 0.08, min(abs(z - 4.0), z)) * (1.0 - step(9.0, ax) * step(ax, 12.6)));
	c = mix(c, vec3(0.52, 0.27, 0.34), kerb);
	ALBEDO = c; }"
const HALL := "	float ax = abs(q.x); float z = -q.y;
	vec2 g = vec2(q.x + 4.0 * mod(floor(z / 4.0), 2.0) , z); vec2 f = (fract(g / vec2(8.0, 4.0)) - 0.5) * vec2(8.0, 4.0);
	float r = length(f); c = vec3(0.17, 0.07, 0.15);
	c = mix(c, vec3(0.24, 0.10, 0.19), step(r, 1.8)); c = mix(c, vec3(0.34, 0.23, 0.13), smoothstep(0.10, 0.05, abs(r - 1.5)));
	c = mix(c, vec3(0.10, 0.17, 0.24), step(r, 0.9)); c = mix(c, vec3(0.34, 0.23, 0.13), step(abs(f.x) + abs(f.y), 0.4));
	float sw = abs(sin(q.x * 0.7854 + sin(z * 0.7854) * 1.2)); c = mix(c, vec3(0.30, 0.13, 0.13), smoothstep(0.08, 0.03, sw) * step(1.8, r));
	float aisle = step(ax, 6.0); c = mix(c, mix(vec3(0.115, 0.09, 0.19), vec3(0.14, 0.11, 0.225), mod(floor(q.x / 2.0) + floor(z / 2.0), 2.0)), aisle);
	c = mix(c, vec3(0.55, 0.38, 0.18), smoothstep(0.16, 0.08, abs(ax - 6.0)));
	c *= 0.9 + 0.2 * wn(q, 0.4); ALBEDO = c; }"
static var _p := {}
static var _mat := {}

func look(sc: String) -> Dictionary:
	if sc == "bingo": return {"sky": Color("0c0814"), "ambient": Color("a090c8"), "ambient_energy": .6, "sun": Color("ffd0a0"), "sun_energy": .95, "sun_dir": Vector3(.35, -1, -.4)}
	return {"sky": Color("2a1040"), "ambient": Color("9a70c8"), "ambient_energy": .7, "sun": Color("ffa070"), "sun_energy": 1.25, "sun_dir": Vector3(-1.0, -.9, .25)}

# ---------- shared tools ----------
## Copies a prop (a Kit with one part) into dst. Native array maths, so hundreds of props cost a few milliseconds and no extra draw calls.
static func stamp(dst: Kit, src: Kit, xf: Transform3D) -> void:
	var a: Dictionary = src.parts[0]; var b: Dictionary = dst.parts[0]
	var rot := Transform3D(xf.basis.orthonormalized(), Vector3.ZERO)
	for g in ["", "g"]:
		if a[g + "v"].is_empty(): continue
		var v: PackedVector3Array = b[g + "v"]; var n: PackedVector3Array = b[g + "n"]; var s: PackedVector3Array = b[g + "s"]; var c: PackedColorArray = b[g + "c"]
		v.append_array(xf * (a[g + "v"] as PackedVector3Array)); n.append_array(rot * (a[g + "n"] as PackedVector3Array)); s.append_array(rot * (a[g + "s"] as PackedVector3Array)); c.append_array(a[g + "c"])
		b[g + "v"] = v; b[g + "n"] = n; b[g + "s"] = s; b[g + "c"] = c

static func xf(x: float, y: float, z: float, deg := 0.0, s := 1.0) -> Transform3D:
	return Transform3D(Basis(Vector3.UP, deg_to_rad(deg)).scaled(Vector3.ONE * s), Vector3(x, y, z))

static func material(key: String, code: String) -> ShaderMaterial:
	if not _mat.has(key):
		var sh := Shader.new()
		sh.code = HEAD + code
		_mat[key] = ShaderMaterial.new()
		_mat[key].shader = sh
	return _mat[key]

static func ground(n: Node3D, mat: Material, y := 0.0) -> void:
	var p := PlaneMesh.new()
	p.size = Vector2(WIDTH, LEN)
	p.center_offset = Vector3(0, 0, -LEN / 2)
	var mi := MeshInstance3D.new()
	mi.mesh = p
	mi.material_override = mat
	mi.position.y = y
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	n.add_child(mi)

## A group that drives along the chunk by itself; vz in units per second, wraps after LEN.
static func mover(n: Node3D, k: Kit, vz: float) -> void:
	var b := k.build()
	b.name = "mover"
	b.set_meta("vz", vz)
	n.add_child(b)

## Hundreds of small flat things: no ink, no shadow, one draw call and a third of the triangles.
static func flat(n: Node3D, k: Kit) -> void:
	k.outline = 0.0
	var b := k.build()
	for c in b.get_children(): c.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	n.add_child(b)

func tick(_dt: float) -> void:
	for c in live:
		var b: Node3D = c.get_node_or_null("mover")
		if b: b.position.z = fposmod(t * float(b.get_meta("vz")) + LEN / 2, LEN) - LEN / 2

# ---------- props ----------
static func prop(key: String) -> Kit:
	if _p.has(key): return _p[key]
	var k := Kit.new()
	var wood := Color("6a4838")
	match key:
		"house0", "house1", "house2":
			var j := int(key[-1])
			var wall: Color = [Color("7a5068"), Color("4e5a80"), Color("7a6050")][j]
			var roof: Color = [Color("5a2850"), Color("3a2c62"), Color("4c2634")][j]
			k.box(Vector3(0, 1.1, 0), Vector3(6.4, 2.2, 5.2), wall)
			for s in [-1, 1]:
				k.box(Vector3(s * 1.75, 2.85, 0), Vector3(4.1, .25, 6.0), roof, Vector3(0, 0, -s * 27))
				k.box(Vector3(s * 3.5, 2.02, 0), Vector3(.14, .16, 6.1), Color("c4567e"))
				for i in 3: k.box(Vector3(s * 1.75, 3.0, -1.8 + i * 1.8), Vector3(3.9, .06, .1), roof.lightened(.12), Vector3(0, 0, -s * 27))
			k.box(Vector3(0, 3.75, 0), Vector3(.3, .2, 6.1), Color("e08a6a"))
			k.box(Vector3(1.7, 3.6, -1.4), Vector3(.8, 1.5, .8), Color("6a3a3a"))
			k.box(Vector3(0, .25, 3.4), Vector3(4.6, .3, 1.7), wood)                 # the porch and its rocking chair
			k.box(Vector3(-1.2, .8, 3.5), Vector3(.8, .15, .8), Color("9a7050"))
			k.box(Vector3(-1.2, 1.2, 3.1), Vector3(.8, .8, .12), Color("9a7050"))
			k.box(Vector3(.6, 1.0, 2.65), Vector3(.9, 1.6, .1), Color("d89a50"))
		"tank":      # resting
			k.mirror = true
			k.box(Vector3(.95, .4, 0), Vector3(.5, .7, 3.0), Color("241a30"))
			k.mirror = false
			k.box(Vector3(0, .7, 0), Vector3(1.5, .6, 2.8), Color("4a4648"))
			k.tube(Vector3(0, 1.2, -.1), .75, .6, .5, Color("565254"), "y", 8)
			k.box(Vector3(0, 1.2, 1.4), Vector3(.2, .2, 2.0), Color("38343c"))
			k.plate([[-.7, .5], [.7, .5], [.7, -.8], [-.7, -.8]], 1.46, 1.52, Color("a07a8a"))
			k.box(Vector3(.4, 1.55, .9), Vector3(1.0, .05, .7), Color("8a8a90"), Vector3(0, 30, 0))
		"palm":
			for i in 4: k.box(Vector3(i * i * .07, .6 + i * 1.1, 0), Vector3(.34, 1.25, .34), wood, Vector3(0, 0, -i * 7))
			for i in 7:
				var a := TAU * i / 7
				k.plate([[.65 + cos(a) * .1, sin(a) * .1], [.65 + cos(a + .28) * 1.5, sin(a + .28) * 1.5], [.65 + cos(a) * 2.9, sin(a) * 2.9], [.65 + cos(a - .28) * 1.5, sin(a - .28) * 1.5]], 4.6 - .12 * (i % 3), 4.75 - .12 * (i % 3), Color("1f5a56") if i % 2 else Color("2a6c60"), .8)
			k.ball(Vector3(.65, 4.5, 0), Vector3(.4, .35, .4), Color("8a5038"), 6, 3)
		"gnome":
			k.box(Vector3(0, .35, 0), Vector3(.5, .6, .4), Color("3a5a80"))
			k.cone(Vector3(0, 1.15, 0), .34, -1.0, Color("8a3028"), "y", 6)
			k.box(Vector3(0, .5, .22), Vector3(.36, .4, .1), Color("b0aab0"))
		"flamingo":
			k.box(Vector3(0, .5, 0), Vector3(.08, 1.0, .08), Color("5a4a58"))
			k.ball(Vector3(0, 1.1, 0), Vector3(.35, .3, .6), Color("6e3654"), 6, 3)
			k.box(Vector3(0, 1.5, .5), Vector3(.14, .8, .14), Color("6e3654"), Vector3(20, 0, 0))
		"mine":
			k.tube(Vector3(0, .06, 0), .7, .6, .2, Color("3a2a48"), "y", 8)
			k.tube(Vector3(0, .2, 0), .2, .2, .1, Color("a84838"), "y", 6)
		"sign":
			k.box(Vector3(0, .6, 0), Vector3(.14, 1.2, .14), wood)
			k.box(Vector3(0, 1.2, .1), Vector3(4.2, .14, 1.9), Color("9a8a78"), Vector3(30, 0, 0))
			for q in [["KEEP", -.42], ["OFF", .42]]: 
				var w := Kit.new()
				X.text(w, q[0], 0, .1, q[1], .66, Color("3a1a28"))
				stamp(k, w, Transform3D(Basis.from_euler(Vector3(deg_to_rad(30), 0, 0)), Vector3(0, 1.2, .1)))
		"fence":
			for i in 7: k.box(Vector3(-3.0 + i, .4, 0), Vector3(.3, .8, .1), Color("8a7484"))
			k.box(Vector3(0, .5, 0), Vector3(7.0, .12, .08), Color("8a7484"))
		"court":         # shuffleboard, live rounds
			k.outline = 0.0
			k.box(Vector3(0, .04, 0), Vector3(5.4, .1, 24), Color("2a3a5c"))
			for s in [-1, 1]:
				k.box(Vector3(s * 2.75, .12, 0), Vector3(.24, .24, 24.2), Color("a05a72"))
				k.plate([[0, s * 3.4], [2.3, s * 10.6], [-2.3, s * 10.6]], .08, .12, Color("4c3a72"))
				for i in 3: k.box(Vector3(0, .14, s * (5.6 + i * 1.9)), Vector3(1.4 + i * 1.2, .04, .14), Color("a08a98"))
				k.box(Vector3(0, .12, s * 11.3), Vector3(4.6, .04, .9), Color("5a2c4c"))
			X.text(k, "10", 0, .15, -4.7, .8, Color("a08a98")); X.text(k, "8", 0, .15, -6.6, 1.1, Color("a08a98")); X.text(k, "7", 0, .15, -8.5, 1.1, Color("a08a98"))
			X.text(k, "10", 0, .15, 4.9, .8, Color("a08a98")); X.text(k, "8", 0, .15, 6.6, 1.1, Color("a08a98")); X.text(k, "OFF", 0, .15, 8.5, 1.1, Color("a08a98"))
			for q in [[-.8, -6.0], [.9, -8.7], [.2, 2.0], [-1.1, 7.6], [1.3, 5.4]]: k.tube(Vector3(q[0], .22, q[1]), .42, .38, .24, Color("8a3a30") if q[0] > 0 else Color("3a3040"), "y", 9)
		"pool":          # kidney shaped, like the donor
			for q in [[-1.8, -2.4, 3.6], [1.2, 1.8, 4.2]]: k.tube(Vector3(q[0], .05, q[1]), q[2] + .5, q[2] + .5, .12, Color("9a7a88"), "y", 16)
			for q in [[-1.8, -2.4, 3.6], [1.2, 1.8, 4.2]]: k.tube(Vector3(q[0], .13, q[1]), q[2], q[2], .08, Color("1c5a78"), "y", 16)
			for q in [[-2.0, -2.8, 2.4], [1.4, 2.1, 2.9]]: k.tube(Vector3(q[0], .2, q[1]), q[2], q[2], .04, Color("246c88"), "y", 14)
			for i in 3:
				var c := Vector3([-2.4, 1.0, 2.6][i], .3, [-3.0, .6, 3.4][i])
				k.tube(c, .8, .8, .2, [Color("8a4a60"), Color("9a7a40"), Color("5a4a80")][i], "y", 10)
				k.ball(c + Vector3(0, .3, 0), Vector3(.32, .3, .32), Color("a07860"), 6, 3)
				k.ball(c + Vector3(0, .45, -.08), Vector3(.3, .22, .3), Color("9a96a0"), 6, 3)
			for i in 3: 
				k.box(Vector3(-6.0, .3, -1.0 + i * 1.8), Vector3(2.0, .16, .9), Color("8a5a70"))
				k.box(Vector3(-6.9, .6, -1.0 + i * 1.8), Vector3(.8, .14, .9), Color("8a5a70"), Vector3(0, 0, -40))
		"green":         # the last hole
			k.tube(Vector3(0, .04, 0), 5.0, 4.8, .1, Color("2c5a4a"), "y", 16)
			k.tube(Vector3(-1.4, .1, 1.0), .3, .3, .06, Color("0c0a14"), "y", 8)
			k.box(Vector3(-1.4, 1.3, 1.0), Vector3(.1, 2.6, .1), Color("a898a0"))
			k.plate([[-1.4, .9], [-1.4, 1.1], [-3.0, 1.0]], 2.0, 2.5, Color("a84838"))
			for q in [[3.4, -4.4, 1.7], [-4.6, -3.2, 1.3]]: k.tube(Vector3(q[0], .08, q[1]), q[2] * 1.2, q[2], .1, Color("8a7060"), "y", 10)
			for i in 5: k.tube(Vector3(-3 + i * 1.7, .14, 5.8 + (i % 2) * .7), .55, .5, .12, Color("3a2a48"), "y", 8)
		"plot":          # the resort has a second lawn, for permanent residents
			for i in 6:
				var p := Vector3((i % 3 - 1) * 3.4, 0, (i / 3) * 5.2 - 3.0)
				k.box(p + Vector3(0, .1, 1.2), Vector3(1.5, .2, 2.6), Color("4a3648"))
				k.box(p + Vector3(0, .8, -.4), Vector3(1.5, 1.6, .35), Color("7a708a"))
				k.box(p + Vector3(0, 1.1, -.18), Vector3(.8, .14, .1), Color("40384c"))
				k.ball(p + Vector3(.2, .35, 1.6), Vector3(.28, .22, .28), [Color("a05068"), Color("a87a40"), Color("7060a0")][i % 3], 6, 3)
		"scooter":
			k.box(Vector3(0, .5, 0), Vector3(1.0, .5, 1.9), Color("7a3a40"))
			k.box(Vector3(0, 1.1, -.6), Vector3(.9, .9, .2), Color("4a3a5a"))
			k.box(Vector3(0, .8, .9), Vector3(.9, .5, .4), Color("a08c78"))
			for q in [[-.55, -.7], [.55, -.7], [-.5, .8], [.5, .8]]: k.box(Vector3(q[0], .3, q[1]), Vector3(.2, .6, .6), Color("1c1424"))
			_elder(k, Vector3(0, 1.1, -.2), Color("4a6a78"))
			k.glow = true
			k.box(Vector3(0, .85, 1.12), Vector3(.5, .14, .06), Color("6a4020"))
		"table":         # ten residents, sixty cards, no mercy
			k.box(Vector3(0, .9, 0), Vector3(2.6, .16, 12.4), Color("5a3c34"))
			for z in [-5.4, 0, 5.4]: k.box(Vector3(0, .45, z), Vector3(1.8, .8, .3), Color("2c2030"))
			for i in 6:
				for s in [-1, 1]:
					var z := -5.0 + i * 2.0
					k.box(Vector3(s * 2.45, 1.0, z), Vector3(.12, .9, .9), Color("7a4a3a"))
					if (i * 3 + s * 2) % 5 != 0: _elder(k, Vector3(s * 1.95, 1.0, z), [Color("6a4a78"), Color("4a6a78"), Color("7a4a50"), Color("6a6a4a")][(i + s + 1) % 4])
		"cards":         # flat and without ink: see flat()
			for i in 6:
				for s in [-1, 1]:
					var z := -5.0 + i * 2.0
					k.box(Vector3(s * .62, 1.0, z), Vector3(1.0, .06, 1.3), Color("5c5670"))
					for j in 3: k.box(Vector3(s * (.36 + j * .26), 1.05, z - .35 + ((i + j) % 3) * .35), Vector3(.2, .04, .26), [Color("7a3450"), Color("34346a"), Color("7a5a34")][(i + j + s + 1) % 3])
		"card":          # B I N G O
			k.outline = 0.0
			k.box(Vector3(0, .05, 0), Vector3(9.6, .1, 11.4), Color("6c6478"))
			for i in 5: X.text(k, "BINGO"[i], -3.6 + i * 1.8, .14, -4.7, 1.3, Color("9a3a50"))
			var rng := RandomNumberGenerator.new()
			rng.seed = 5
			for y in 5:
				for x in 5:
					var p := Vector3(-3.6 + x * 1.8, .1, -2.7 + y * 1.8)
					k.box(p, Vector3(1.64, .06, 1.64), Color("373048"))
					if x == 2 and y == 2: X.text(k, "FREE", p.x, .17, p.z, .5, Color("a87a48"))
					else: X.text(k, str(x * 15 + rng.randi_range(1, 15)), p.x, .17, p.z, .8, Color("8d8398"))
					if rng.randf() < .3: k.tube(p + Vector3(.1, .11, .1), .6, .6, .03, Color("5e2440"), "y", 10)
		"slots":         # they take pensions
			for i in 5:
				var x := -4.4 + i * 2.2
				k.box(Vector3(x, 1.2, 0), Vector3(1.7, 2.4, 1.5), [Color("6a2c4a"), Color("3c3468")][i % 2])
				k.box(Vector3(x, 2.42, -.2), Vector3(1.5, .2, .9), Color("6a5036"))
				k.box(Vector3(x, 1.2, 1.0), Vector3(1.6, .2, .6), Color("5e4a38"))
				k.box(Vector3(x + .95, 1.8, .3), Vector3(.1, .9, .1), Color("8a8090"))
				k.ball(Vector3(x + .95, 2.35, .3), Vector3(.17, .17, .17), Color("a83a38"), 6, 3)
				k.box(Vector3(x, 1.8, .8), Vector3(1.2, .8, .1), Color("6c5e50"))
				if i % 2 == 0: _elder(k, Vector3(x, 1.0, 2.0), Color("5a5a80"))
		"trolley":
			k.box(Vector3(0, .8, 0), Vector3(1.4, .12, 2.2), Color("8a8090"))
			k.box(Vector3(0, .35, 0), Vector3(1.4, .12, 2.2), Color("8a8090"))
			for i in 6: k.tube(Vector3(-.4 + (i % 2) * .8, 1.0, -.7 + (i / 2) * .7), .2, .24, .24, Color("6e6676"), "y", 7)
			k.ball(Vector3(0, 1.2, .9), Vector3(.36, .34, .36), Color("8a6a40"), 7, 4)
			_elder(k, Vector3(0, 1.2, -1.7), Color("7a7a90"))
		"stage":
			k.box(Vector3(0, .4, 0), Vector3(10.5, .8, 5.5), Color("4a2c3c"))
			k.box(Vector3(0, .82, 0), Vector3(10.1, .08, 5.1), Color("6a4044"))
			k.box(Vector3(0, 1.9, -1.7), Vector3(8.4, .2, 3.2), Color("241a34"), Vector3(28, 0, 0))
			for i in 30: k.box(Vector3(-3.7 + (i % 10) * .82, 2.35 - (i / 10) * .48, -2.4 + (i / 10) * .9), Vector3(.6, .1, .62), Color("a87840") if (i * 7) % 11 < 3 else Color("443a5c"), Vector3(28, 0, 0))
			k.box(Vector3(-2.6, 1.5, 1.4), Vector3(1.0, 1.4, .7), Color("7a5a3a"))
			_elder(k, Vector3(-2.6, 1.8, .7), Color("a07a38"))
			k.tube(Vector3(1.8, 1.7, 1.2), .9, .9, 1.7, Color("8a6c3c"), "x", 10)
	_p[key] = k
	return k

static func _elder(k: Kit, p: Vector3, coat: Color) -> void:
	k.box(p, Vector3(.7, .7, .5), coat)
	k.ball(p + Vector3(0, .55, 0), Vector3(.28, .3, .28), Color("a07860"), 5, 2)
	k.ball(p + Vector3(0, .68, 0), Vector3(.31, .24, .31), Color("7c788a"), 5, 3)

func build_chunk(sc: String, r: RandomNumberGenerator, i: int) -> Node3D:
	var n := Node3D.new()
	var k := Kit.new()
	k.outline = .06
	var mv := Kit.new()
	if sc == "bingo":
		ground(n, material("hall", HALL))
		var fl := Kit.new()
		for s in [-1, 1]:
			for c in 3: 
				if c == 0 and i % 3 == 1: 
					for z in [-7.0, -14.0, -26.0]: stamp(k, prop("slots"), xf(s * 13.0, 0, z, -s * 90 if z == -14.0 else 0.0, .9))
					continue
				for z in [-8.2, -24.2]:
					stamp(fl, prop("cards"), xf(s * (9.6 + c * 7.4), -.6, z))
					stamp(k, prop("table"), xf(s * (9.6 + c * 7.4), -.6, z))      # sunk a little, so mines and tanks stand out between them
		stamp(k, prop("stage" if i % 3 == 2 else "card"), xf(0, 0, -9.0, 0, 1.0))
		if i % 2: stamp(k, prop("card"), xf(0, 0, -24.5, 0, .9))
		else:
			for j in 5: 
				var q := Vector3(r.randf_range(-4.5, 4.5), .3, -19.0 - j * 2.4)
				k.ball(q, Vector3(.8, .6, .8), [Color("4a2c30"), Color("332a52"), Color("4a243c"), Color("443e54")][j % 4], 9, 4)
				X.text(k, str(r.randi_range(1, 90)), q.x, .92, q.z, .5, Color("7a7080"))
		flat(n, fl)
		stamp(mv, prop("trolley"), xf(-6.9 if i % 2 else 6.9, 0, -8, 0 if i % 2 else 180))
	else:
		ground(n, material("lawn", LAWN))
		for s in [-1, 1]:
			for c in 3:
				for z in [-11.5, -24.5]:
					var x: float = s * (18.2 + c * 10.5)
					var turn: float = 90.0 * -s if c == 0 else 0.0
					stamp(k, prop("house%d" % (r.randi() % 3)), xf(x, 0, z, turn))
					if c < 2:
						stamp(k, prop("tank"), xf(x - s * 1.0, 0, z + 5.6, 90.0 * -s + r.randf_range(-12, 12)))
						stamp(k, prop("flamingo" if r.randf() < .5 else "gnome"), xf(x - s * 4.2, 0, z - 3.6, r.randf() * 360, 1.2))
			for z in [-6.5, -17.5, -30.0]: stamp(k, prop("palm"), xf(s * (13.6 + r.randf() * .5), 0, z + r.randf_range(-.6, .6), r.randf() * 360, r.randf_range(.85, 1.05)))
			for j in 2: stamp(k, prop("gnome"), xf(s * 8.0, 0, -9.0 - j * 11.0 - r.randf() * 5.0, r.randf() * 360, 1.1))
		match i % 4:
			0: stamp(k, prop("court"), xf(0, 0, -18))
			1:
				stamp(k, prop("pool"), xf(1.0, 0, -13))
				stamp(k, prop("sign"), xf(-3.4, 0, -24.5))
				for j in 9: stamp(k, prop("mine"), xf(-6.0 + (j % 3) * 3.0 + r.randf() * 1.4 + 3.0, 0, -22.0 - (j / 3) * 3.0 + r.randf()))
			2:
				stamp(k, prop("green"), xf(0, 0, -12))
				stamp(k, prop("plot"), xf(0, 0, -25.5))
			3:
				for z in [-9.0, -28.0]: stamp(k, prop("fence"), xf(0, 0, z))
				stamp(k, prop("sign"), xf(0, 0, -7.2))
				for j in 16: stamp(k, prop("mine" if j % 4 else "flamingo"), xf(-6.0 + (j % 4) * 4.0 + r.randf_range(-.9, .9), 0, -12.0 - (j / 4) * 4.4 + r.randf_range(-.9, .9), r.randf() * 360))
		var s := 1.0 if i % 2 else -1.0
		for j in 1 + i % 3: stamp(mv, prop("scooter"), xf(s * (10.0 + (j % 2) * 1.6), 0, -4.0 - j * 3.2, 0 if s < 0 else 180, .95))
	n.add_child(k.build())
	mover(n, mv, (1.6 if i % 2 == 0 else -1.6) * (1.0 if sc == "lawn" else .8))
	LEAN.lean(n)
	return n
