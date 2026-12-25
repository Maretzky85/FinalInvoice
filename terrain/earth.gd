extends Terrain
## Earth. Scenes: coast (day), farms (sunset), city (night), blackout (city without power), outskirts (overcast suburbs), base (cold dawn), storm (boss: open sea, mostly spreadsheet).
## Ground targets stand anywhere in |x| < 16 (ground units), so everything tall stays outside that, or is low and flat.
const TEAL := Color("0a4c50")       # the digitised ground: dim, so that nobody mistakes it for a bullet
var water: MeshInstance3D
var water_mat: ShaderMaterial
var cars: ShaderMaterial
var clouds: Node3D
var spinners := []
var travelled := 0.0
var bolt := 0.0

func look(sc: String) -> Dictionary:
	match sc:
		"coast": return {"sky": Color("2c6478"), "ambient": Color("8fb4d0"), "ambient_energy": .55, "sun": Color("fff2d8"), "sun_energy": 1.2, "sun_dir": Vector3(-.55, -1, -.3), "fog": Color("2c6478"), "fog_near": 34.0, "fog_far": 72.0, "fog_density": .55}
		"farms": return {"sky": Color("6a3a3c"), "ambient": Color("8a7aa0"), "ambient_energy": .48, "sun": Color("ffbe88"), "sun_energy": .95, "sun_dir": Vector3(-1.0, -.85, .1), "fog": Color("6a3a3c"), "fog_near": 34.0, "fog_far": 74.0, "fog_density": .55}
		"city": return {"sky": Color("140f26"), "ambient": Color("6a66b0"), "ambient_energy": .6, "sun": Color("a8b4ff"), "sun_energy": .75, "sun_dir": Vector3(.5, -1, -.3), "fog": Color("1c1438"), "fog_near": 35.0, "fog_far": 70.0, "fog_density": .6}
		"blackout": return {"sky": Color("05070e"), "ambient": Color("6a80a8"), "ambient_energy": .8, "sun": Color("a0b8e0"), "sun_energy": .85, "sun_dir": Vector3(.5, -1, -.3), "fog": Color("060c16"), "fog_near": 35.0, "fog_far": 66.0, "fog_density": .7}
		"outskirts": return {"sky": Color("4a5866"), "ambient": Color("8898b0"), "ambient_energy": .5, "sun": Color("dce4f0"), "sun_energy": .75, "sun_dir": Vector3(.4, -1, -.45), "fog": Color("4a5866"), "fog_near": 34.0, "fog_far": 72.0, "fog_density": .6}
		"storm": return {"sky": Color("171430"), "ambient": Color("7a78b8"), "ambient_energy": .55, "sun": Color("c0b8ff"), "sun_energy": .9, "sun_dir": Vector3(.45, -1, -.35), "fog": Color("1c1838"), "fog_near": 35.0, "fog_far": 70.0, "fog_density": .6}
	return {"sky": Color("3a3c4a"), "ambient": Color("8a90b0"), "ambient_energy": .55, "sun": Color("ffd8b0"), "sun_energy": 1.0, "sun_dir": Vector3(.8, -1, -.25), "fog": Color("444252"), "fog_near": 34.0, "fog_far": 72.0, "fog_density": .55}

func change_scene(sc: String) -> void:
	for n in [water, clouds]:
		if n: n.queue_free()
	water = null
	clouds = null
	spinners.clear()
	super(sc)
	if sc in ["coast", "storm"]: _water(sc)
	if sc == "storm": _clouds()

func build_chunk(sc: String, r: RandomNumberGenerator, i: int) -> Node3D:
	var n := Node3D.new()
	match sc:
		"coast": _coast(n, r, i)
		"farms": _farms(n, r, i)
		"city": _city(n, r, i, true, false)
		"blackout": _city(n, r, i, false, false)
		"outskirts": _city(n, r, i, false, true)
		"storm": _storm(n, r, i)
		_: _base(n, r, i)
	return preload("res://models/thrift.gd").lean(n)

func tick(dt: float) -> void:
	travelled += speed * dt
	if water_mat:
		water_mat.set_shader_parameter("scroll", travelled)
		water_mat.set_shader_parameter("clock", t)
	if cars: cars.set_shader_parameter("clock", t)
	for s in spinners:
		if s[0].is_inside_tree(): s[0].rotation += s[1] * dt
	if clouds:
		for c in clouds.get_children():
			c.position.z += (speed + float(c.get_meta("v"))) * dt
			if c.position.z > 34.0: c.position.z -= 120.0
	if scene == "storm":
		bolt = maxf(0.0, bolt - dt * 2.5)
		if randf() < dt * .16: bolt = 1.0
		water_mat.set_shader_parameter("flash", bolt if fmod(bolt, .3) > .12 else 0.0)

# ---------- helpers ----------
## Flat polygon facing up; any winding, convex.
static func flat(k: Kit, pts: Array, y: float, col: Color) -> void:
	var v := []
	var mid := Vector3.ZERO
	for q in pts:
		v.append(Vector3(q[0], y, q[1]))
		mid += v[-1]
	v.append(mid / pts.size() - Vector3(0, 1, 0))     # tells the kit which side is up
	k.solid(v, [range(pts.size())], col)

static func rect(k: Kit, x0: float, x1: float, z0: float, z1: float, y: float, col: Color) -> void:
	flat(k, [[x0, z0], [x1, z0], [x1, z1], [x0, z1]], y, col)

static func blob(c: Vector2, rx: float, rz: float, r: RandomNumberGenerator, n := 9, rough := .2) -> Array:
	var out := []
	for i in n:
		var a := TAU * i / n
		var q := 1.0 + r.randf_range(-rough, rough)
		out.append([c.x + cos(a) * rx * q, c.y + sin(a) * rz * q])
	return out

static func grown(pts: Array, f: float) -> Array:
	var m := Vector2.ZERO
	for q in pts: m += Vector2(q[0], q[1])
	m /= pts.size()
	return pts.map(func(q): return [m.x + (q[0] - m.x) * f, m.y + (q[1] - m.y) * f])

static func at(x: float, y: float, z: float, s := 1.0, turn := 0.0) -> Transform3D:
	return Transform3D(Basis.from_euler(Vector3(0, turn, 0)).scaled(Vector3.ONE * s), Vector3(x, y, z))

static func kit(ink := 0.0) -> Kit:
	var k := Kit.new()
	k.outline = ink
	return k

static func put(n: Node3D, k: Kit) -> void:
	for d in k.parts:
		if d.v.is_empty() and d.gv.is_empty(): continue
		var mi := MeshInstance3D.new()
		mi.mesh = k.mesh_of(d)
		mi.position = d.pos
		if k.outline == 0.0: mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF      # flat things
		n.add_child(mi)

func spin(n: Node3D, k: Kit, p: Vector3, v: Vector3, rot := Vector3.ZERO) -> void:
	var mi := MeshInstance3D.new()
	mi.mesh = k.mesh()
	var hold := Node3D.new()
	hold.position = p
	hold.rotation = rot
	hold.add_child(mi)
	n.add_child(hold)
	spinners.append([mi, v])

## A patch where the world has already been converted to a spreadsheet.
static func grid(k: Kit, x0: float, x1: float, z0: float, z1: float, y: float, step := 2.0, col := TEAL) -> void:
	rect(k, x0, x1, z0, z1, y, Color("0a141c"))
	k.glow = true
	var x := x0
	while x <= x1 + .01:
		rect(k, x - .05, x + .05, z0, z1, y + .03, col.darkened(.35))
		x += step
	var z := z0
	while z <= z1 + .01:
		rect(k, x0, x1, z - .05, z + .05, y + .03, col.darkened(.35))
		z += step
	k.glow = false

static func tree_mesh(a: Color, b: Color) -> ArrayMesh:
	var k := kit(.05)
	k.tube(Vector3(0, .25, 0), .12, .1, .5, Color("3c2c2a"), "y", 5)
	k.ball(Vector3(0, .85, 0), Vector3(.65, .6, .65), a, 6, 4)
	k.ball(Vector3(.12, 1.2, -.08), Vector3(.42, .4, .42), b, 6, 3)
	return k.mesh()

# ---------- water ----------
func _water(sc: String) -> void:
	water_mat = ShaderMaterial.new()
	var sh := Shader.new()
	sh.code = """shader_type spatial;
render_mode unshaded;
uniform float scroll = 0.0;
uniform float clock = 0.0;
uniform float flash = 0.0;
uniform float digital = 0.1;
uniform vec3 deep : source_color;
uniform vec3 mid : source_color;
uniform vec3 crest : source_color;
varying vec3 w;
float h(vec2 p) { p = fract(p * vec2(0.1031, 0.1030)); p += dot(p, p.yx + 33.33); return fract((p.x + p.y) * p.x); }
float n(vec2 p) { vec2 i = floor(p), f = fract(p); f = f * f * (3.0 - 2.0 * f);
	return mix(mix(h(i), h(i + vec2(1, 0)), f.x), mix(h(i + vec2(0, 1)), h(i + vec2(1, 1)), f.x), f.y); }
void vertex() { w = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz; }
void fragment() {
	vec2 p = vec2(w.x, w.z - mod(scroll, 4096.0));
	float swell = n(p * vec2(0.10, 0.16) + vec2(clock * 0.12, clock * 0.2));
	float a = n(p * vec2(0.45, 0.9) + vec2(clock * 0.35, clock * 0.5) + swell * 3.0);
	float b = n(p * vec2(0.5, 1.1) - vec2(clock * 0.3, clock * -0.25) + 17.0);
	float line = 1.0 - smoothstep(0.02, 0.045, abs(a - b) + 0.04 * (1.0 - swell));
	vec3 c = mix(deep, mid, smoothstep(0.50, 0.53, swell) * 0.55 + smoothstep(0.66, 0.69, swell) * 0.45);
	c = mix(c, crest, line * smoothstep(0.35, 0.75, swell) * 0.75);
	float zone = smoothstep(1.0 - digital, 1.0 - digital + 0.05, n(p * 0.045 + 40.0));
	vec2 g = abs(fract(p / 2.0 + 0.5) - 0.5) * 2.0;
	float gl = 1.0 - smoothstep(0.05, 0.09, min(g.x, g.y));
	vec2 cell = floor(p / 2.0 + 0.0);
	float lit = step(0.93, h(cell + floor(clock * 0.8))) * 0.22;
	c = mix(c, c * 0.45 + vec3(0.02, 0.30, 0.34) * (gl * 0.75 + lit), zone);
	ALBEDO = c + vec3(0.13, 0.12, 0.22) * flash * (0.3 + 0.7 * swell);
}"""
	water_mat.shader = sh
	var c: Array = [Color("14394e"), Color("1b4a60"), Color("5c98a4"), .28] if sc == "coast" else [Color("14152c"), Color("1e2040"), Color("55588c"), .62]
	water_mat.set_shader_parameter("deep", c[0])
	water_mat.set_shader_parameter("mid", c[1])
	water_mat.set_shader_parameter("crest", c[2])
	water_mat.set_shader_parameter("digital", c[3])
	var pm := PlaneMesh.new()
	pm.size = Vector2(130, 150)
	pm.material = water_mat
	water = MeshInstance3D.new()
	water.mesh = pm
	water.position = Vector3(0, GROUND - .12, -35)
	water.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(water)

# ---------- coast ----------
func _coast(n: Node3D, r: RandomNumberGenerator, i: int) -> void:
	var g := kit()             # flat things
	var k := kit(.07)          # things with ink
	var trees := []
	var houses := []
	for s: float in [-1.0, 1.0]:
		var harbour: bool = (i == 1 and s > 0) or (i == 4 and s < 0)
		if harbour:
			_harbour(n, g, k, r, s)
			continue
		var cx: float = s * r.randf_range(22.0, 25.0)
		var cz := -LEN * .5 + r.randf_range(-3, 3)
		var rx := r.randf_range(6.0, 7.5)
		var rz := r.randf_range(8.0, 11.5)
		var o := blob(Vector2(cx, cz), rx, rz, r, 13, .13)
		flat(g, grown(o, 1.3), -.09, Color("1f5a68"))
		flat(g, grown(o, 1.12), -.06, Color("5f9aa0"))
		flat(g, grown(o, 1.07), -.04, Color("2a6a74"))
		k.plate(o, -.3, .22, Color("a08c62"), .95)
		k.plate(grown(o, .8), .1, .65, Color("4a6a3c"), .92)
		var hill := blob(Vector2(cx + s * 1.5, cz - 1.5), rx * .5, rz * .42, r, 8, .15)
		k.plate(hill, .5, 1.9, Color("3e5c38"), .72)
		k.plate(grown(hill, .55), 1.7, 3.1, Color("5e5a50"), .55)
		for j in 26:
			var a := r.randf() * TAU
			var d := sqrt(r.randf_range(.12, .5))
			trees.append(at(cx + cos(a) * rx * d, .6, cz + sin(a) * rz * d, r.randf_range(.7, 1.25), r.randf() * TAU))
		for j in 5: houses.append(at(cx - s * rx * .52 + r.randf_range(-.6, .6), .6, cz + rz * (.44 - j * .2), r.randf_range(.85, 1.1), r.randf_range(-.3, .3) + PI * .5))
		if i in [0, 3] and s < 0:       # lighthouse
			var lx := cx - s * (rx * .86)
			k.tube(Vector3(lx, .4, cz + 2.0), 1.3, 1.1, .8, Color("6a6460"), "y", 8)
			for q in 4: k.tube(Vector3(lx, 1.2 + q * .9, cz + 2.0), .66 - q * .07, .59 - q * .07, .9, Color("b4ac9c") if q % 2 else Color("8a3a34"), "y", 8)
			k.tube(Vector3(lx, 4.75, cz + 2.0), .55, .1, .45, Color("8a3a34"), "y", 8)
			k.glow = true
			k.tube(Vector3(lx, 4.4, cz + 2.0), .36, .36, .3, Color("a08840"), "y", 8)
			k.glow = false
			var beam := kit()
			beam.glow = true
			beam.solid([Vector3(.3, .1, 0), Vector3(.3, -.1, 0), Vector3(7, .02, -.8), Vector3(7, .02, .8), Vector3(7, -.05, 0)], [[0, 2, 3], [1, 2, 3], [0, 1, 2], [0, 1, 3]], Color("2a2814"))
			spin(n, beam, Vector3(lx, 4.4, cz + 2.0), Vector3(0, 1.3, 0))
		# jetty
		var jz := cz + rz * .5
		k.box(Vector3(cx - s * (rx + 1.2), .12, jz), Vector3(4.5, .16, .7), Color("6a5444"))
		k.plate([[cx - s * (rx + 2.6) - .4, jz + 2.2], [cx - s * (rx + 2.6) + .4, jz + 2.2], [cx - s * (rx + 2.6) + .4, jz + .7], [cx - s * (rx + 2.6), jz + .2], [cx - s * (rx + 2.6) - .4, jz + .7]], -.1, .3, Color("8a8478"), .9)
	# shallows and rocks in the channel
	for j in 3:
		var c := Vector2(r.randf_range(-12, 12), -r.randf_range(4, 28))
		var o := blob(c, r.randf_range(2, 4.5), r.randf_range(1.5, 3), r, 10, .22)
		flat(g, o, -.1, Color("1d5262"))
		flat(g, grown(o, .6), -.08, Color("27606c"))
		if j == 0:
			flat(g, blob(c, 1.5, 1.2, r, 9, .1), -.05, Color("5f9aa0"))
			k.rock(Vector3(c.x, 0, c.y), Vector3(1.0, .7, .8), Color("5a5a5c"), i + 3)
			k.rock(Vector3(c.x + 1.1, 0, c.y + .5), Vector3(.5, .4, .5), Color("4e4e52"), i + 13)
	match i:                 # one landmark per stretch, so that no two miles look alike
		2:                   # a sandbar with a wreck that nobody has invoiced yet
			var bar := blob(Vector2(-4, -17), 9.0, 3.4, r, 12, .16)
			flat(g, grown(bar, 1.25), -.1, Color("1f5a68"))
			flat(g, grown(bar, 1.08), -.07, Color("5f9aa0"))
			k.plate(bar, -.3, .14, Color("8a7854"), .95)
			k.plate([[-7.6, -15.6], [-3.4, -17.6], [-2.2, -18.9], [-4.0, -19.4], [-7.4, -17.8]], -.1, .75, Color("4a3438"), 1.06)
			for q in 4: k.box(Vector3(-6.6 + q * 1.1, .95, -17.0 - q * .5), Vector3(.12, .9 - q * .1, 1.9), Color("5c4640"), Vector3(0, 25, 14))
		3:                   # an atoll
			var o := blob(Vector2(5, -15), 7.6, 7.0, r, 14, .08)
			flat(g, grown(o, 1.18), -.1, Color("1f5a68"))
			flat(g, o, -.07, Color("5f9aa0"))
			flat(g, grown(o, .9), -.05, Color("8a7854"))
			flat(g, grown(o, .62), -.03, Color("2a7a80"))
			flat(g, grown(o, .4), -.01, Color("22606e"))
			for q in 9:
				var u := TAU * q / 9.0 + .3
				trees.append(at(5 + cos(u) * 5.7, -.05, -15 + sin(u) * 5.3, r.randf_range(.45, .7), r.randf() * TAU))
		5:                   # the sea has been converted to cells here
			for q in 5:
				var x := -12.0 + q * 4.0 + (q % 2) * 1.0
				grid(g, x, x + 6.0, -26.0 + q * 3.0, -20.0 + q * 3.0, -.1 + q * .004, 1.5, TEAL)
			for q in 6: k.tube(Vector3(-13 + q * 5.2, .1, -11.0 - (q % 2) * 7.0), .45, .2, .9, Color("7a3a30") if q % 2 else Color("8a8478"), "y", 6)
	# sails
	for j in 2:
		var x := r.randf_range(9, 14) * (1 if j else -1)
		var z := -r.randf_range(2, 30)
		k.plate([[x - .3, z + .8], [x + .3, z + .8], [x + .28, z - .4], [x, z - 1.1], [x - .28, z - .4]], -.1, .22, Color("5a4438"), 1.05)
		k.solid([Vector3(x, .3, z - .8), Vector3(x, 2.2, z), Vector3(x, .3, z + .7), Vector3(x + .5, .4, z + .3)], [[0, 1, 2], [0, 1, 3], [1, 2, 3], [0, 2, 3]], Color("a49c90"))
	put(n, g)
	put(n, k)
	if not trees.is_empty(): scatter(n, tree_mesh(Color("35582f"), Color("48703a")), trees, [Color.WHITE, Color(.85, .95, .8), Color(1.1, 1.05, .85)])
	if not houses.is_empty(): scatter(n, house_mesh(), houses, [Color.WHITE, Color(.85, .85, .95), Color(1, .92, .8)]).set_meta("break", [1.0, 1.4, 12])

static func house_mesh(roof := Color("84483a"), wall := Color("a09482")) -> ArrayMesh:
	var k := kit(.05)
	k.box(Vector3(0, .45, 0), Vector3(1.3, .9, 1.7), wall)
	k.solid([Vector3(-.8, .85, -1), Vector3(.8, .85, -1), Vector3(0, 1.55, -1), Vector3(-.8, .85, 1), Vector3(.8, .85, 1), Vector3(0, 1.55, 1)], [[0, 1, 2], [3, 4, 5], [0, 2, 5, 3], [1, 2, 5, 4], [0, 1, 4, 3]], roof)
	k.box(Vector3(.35, 1.4, -.5), Vector3(.22, .5, .22), Color("5a4844"))
	return k.mesh()

func _harbour(n: Node3D, g: Kit, k: Kit, r: RandomNumberGenerator, s: float) -> void:
	var con := Color("5c5e68"); var con2 := Color("4c4e58")
	k.box(Vector3(s * 32.0, -.1, -16), Vector3(23, 1.0, 28), con)
	rect(g, s * 32 - 11.3, s * 32 + 11.3, -29.6, -2.4, .42, con2)
	for z: float in [-7.0, -21.0]:
		k.box(Vector3(s * 18.6, -.1, z), Vector3(6, .9, 3.2), con)
		for j in 3: k.tube(Vector3(s * (16.4 + j * 1.8), .45, z + 1.9), .16, .16, .7, Color("2c2a30"), "y", 6)
	for j in 8: rect(g, s * 24 - .15, s * 24 + .15, -28.5 + j * 3.4, -26.8 + j * 3.4, .45, Color("9a8a50"))
	# containers
	var boxes := []; var cols := []
	var bk := kit(.05)
	bk.box(Vector3(0, .5, 0), Vector3(1.1, 1.0, 2.6), Color("a8a8a8"))
	for q in 4: bk.box(Vector3(0, 1.02, -.9 + q * .6), Vector3(.9, .06, .12), Color("8a8a8a"))
	for a in 6:
		for b in 4:
			if a == 3: continue
			for h in r.randi_range(0, 3):
				boxes.append(at(s * (26.0 + b * 1.25), .42 + h * 1.02, -4.5 - a * 3.9))
				cols.append([Color("9a4a3c"), Color("3c6474"), Color("8a7a3e"), Color("56704a"), Color("74688a")][r.randi() % 5])
	if not boxes.is_empty(): scatter(n, bk.mesh(), boxes, cols).set_meta("break", [0.9, 1.0, 10])
	# gantry crane
	for z: float in [-13.0, -15.6]:
		for x: float in [18.2, 24.0]: k.box(Vector3(s * x, 2.2, z), Vector3(.35, 4.4, .35), Color("8a6430"))
		k.box(Vector3(s * 20.0, 4.5, z), Vector3(11, .35, .35), Color("9a7034"))
	k.box(Vector3(s * 17.5, 4.3, -14.3), Vector3(1.4, .5, 2.4), Color("6a5a50"))
	k.box(Vector3(s * 24, 4.9, -14.3), Vector3(1.8, .9, 2.6), Color("8a6430"))
	# freighter at the quay
	var x := s * 17.0
	k.plate([[x - 1.7, -24.5], [x, -22.6], [x + 1.7, -24.5], [x + 1.7, -34.0], [x - 1.7, -34.0]].map(func(q): return [q[0], q[1] + 23.5 - 5.0]), -.2, .8, Color("50404c"), 1.04)
	for j in 2:
		for q in 3: k.box(Vector3(x - .95 + q * .95, 1.15, -7.6 - j * 2.3), Vector3(.85, .8, 2.0), [Color("7a4a40"), Color("3c5866"), Color("6e6640")][(j + q) % 3])
	k.box(Vector3(x, 1.8, -13.6), Vector3(2.8, 2.0, 1.4), Color("9a948a"))
	k.box(Vector3(x, 2.95, -13.5), Vector3(3.6, .3, 1.0), Color("7e7a74"))

# ---------- storm ----------
func _storm(n: Node3D, r: RandomNumberGenerator, i: int) -> void:
	var k := kit(.07)
	# dead oil platforms and half-digitised icebergs of debris, far to the sides
	var s := -1.0 if i % 2 else 1.0
	var x := s * r.randf_range(20, 24)
	var z := -r.randf_range(10, 22)
	if i % 3 == 0:
		for q in [[-2, -2], [2, -2], [-2, 2], [2, 2]]: k.tube(Vector3(x + q[0], .8, z + q[1]), .4, .4, 2.4, Color("3a3444"), "y", 6)
		k.box(Vector3(x, 2.1, z), Vector3(6, .5, 6), Color("4a4254"))
		k.box(Vector3(x - 1, 2.9, z - 1), Vector3(2.4, 1.2, 2.2), Color("5c4a54"))
		k.box(Vector3(x + 1.6, 3.6, z + 1), Vector3(.9, 2.6, .9), Color("3a3444"), Vector3.ZERO)
		k.glow = true
		k.box(Vector3(x + 1.6, 5.0, z + 1), Vector3(.3, .3, .3), Color("8a2030"))
		for q in 4: k.box(Vector3(x - 1.8 + q * .55, 2.95, z + .13), Vector3(.25, .3, .05), Color("7a5a20"))
		k.glow = false
	else:
		for q in 5:
			var c := Vector3(x + r.randf_range(-3, 3), r.randf_range(.0, .5), z + r.randf_range(-6, 6))
			var h := r.randf_range(.8, 2.2)
			k.box(c, Vector3(h, h, h), Color("20243e"), Vector3(r.randf() * 25, r.randf() * 90, r.randf() * 25))
			k.glow = true
			k.box(c + Vector3(0, h * .52, 0), Vector3(h * .5, .05, h * .5), TEAL.darkened(.3))
			k.glow = false
	put(n, k)

func _clouds() -> void:
	clouds = Node3D.new()
	add_child(clouds)
	var k := kit()
	k.ball(Vector3.ZERO, Vector3(2.6, 1.0, 2.0), Color("3a365c"), 9, 5)
	var m := k.mesh()
	var r := RandomNumberGenerator.new()
	r.seed = 5
	for i in 8:
		var c := Node3D.new()
		var xf := []
		var s := -1.0 if i % 2 else 1.0
		var spread := 9.0
		for j in 16:
			var d := r.randfn(0, .35)
			xf.append(at(r.randf_range(-spread, spread) * .55, r.randf_range(-.7, .7), d * 6.0 + r.randf_range(-3, 3), r.randf_range(.5, 1.25), r.randf() * TAU))
		scatter(c, m, xf, [Color.WHITE, Color(.85, .85, .92), Color(1.15, 1.1, 1.15)])
		c.position = Vector3(s * r.randf_range(19, 23), GROUND + r.randf_range(2.0, 4.0), 30.0 - i * 15.0)
		c.set_meta("v", r.randf_range(.5, 3.0))
		for q in c.get_children(): q.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		clouds.add_child(c)

# ---------- farms ----------
func _farms(n: Node3D, r: RandomNumberGenerator, i: int) -> void:
	var g := kit()
	var k := kit(.07)
	rect(g, -48, 48, -LEN, 0, 0, Color("38392c"))
	var soil := [Color("4e4a34"), Color("3c4832"), Color("564c36"), Color("443638"), Color("344232"), Color("504436"), Color("40383a"), Color("3a4436")]
	var hedge := []; var bales := []; var trees := []
	var xs := [-48.0, -37.0, -27.5, -15.0, -5.5, 2.6, 5.4, 15.5, 25.0, 35.0, 48.0]      # 2.6..5.4 is the road
	for a in xs.size() - 1:
		if a == 5: continue
		var cuts := [0.0, -r.randf_range(9, 13), -r.randf_range(19, 24), -LEN]
		for b in 3:
			var x0: float = xs[a] + .35; var x1: float = xs[a + 1] - .35
			var z0: float = cuts[b + 1] + .35; var z1: float = cuts[b] - .35
			var c: Color = soil[r.randi() % soil.size()]
			if (a + b * 3 + i * 5) % 23 == 0:
				grid(g, x0, x1, z0, z1, .06, 1.6)
				continue
			rect(g, x0, x1, z0, z1, .05, c)
			var d: Color = c.darkened(.16) if r.randf() < .6 else c.lightened(.07)
			if r.randf() < .5:
				var x := x0 + .4
				while x < x1 - .3:
					rect(g, x, x + .35, z0 + .3, z1 - .3, .08, d)
					x += .95
			else:
				var z := z0 + .4
				while z < z1 - .3:
					rect(g, x0 + .3, x1 - .3, z, z + .35, .08, d)
					z += .95
			if r.randf() < .2 and a != 2:
				for j in 4: bales.append(at(r.randf_range(x0 + 1, x1 - 1), .08, r.randf_range(z0 + 1, z1 - 1), 1.0, r.randf_range(-.4, .4)))
			var hx := x0
			while hx < x1:
				if r.randf() < .75: hedge.append(at(hx, .05, z0 - .3, r.randf_range(.6, 1.0), r.randf() * TAU))
				hx += .85
	match i:                 # landmarks: things farmers do when they are insured
		0:                   # crop circle, signed
			for q in 4: flat(g, blob(Vector2(-10.2, -15.5), 5.2 - q * 1.3, 5.2 - q * 1.3, r, 18, 0.0), .1 + q * .012, [Color("5e5838"), Color("33382a")][q % 2])
			for q in 5: flat(g, blob(Vector2(-10.2 + cos(q * 1.257) * 4.0, -15.5 + sin(q * 1.257) * 4.0), .9, .9, r, 10, 0.0), .15, Color("6a6040"))
		2:                   # duck pond, strategic
			var o := blob(Vector2(10.4, -14.0), 4.2, 5.6, r, 12, .14)
			flat(g, grown(o, 1.18), .1, Color("5a5444"))
			flat(g, o, .12, Color("234058"))
			flat(g, grown(o, .6), .135, Color("2c4e68"))
			for q in 6: k.ball(Vector3(8.6 + (q % 3) * 1.5, .25, -12.5 - (q / 3) * 2.4), Vector3(.24, .2, .34), Color("8a8478"), 6, 4)
		4:                   # this field is for rent
			rect(g, -14.6, -5.9, -21.0, -9.0, .1, Color("38402c"))
			var M := preload("res://models/earth.gd")
			M.text(g, "AD", Vector3(-10.2, .12, -17.4), .62, Color("6e6444"), false)
			M.text(g, "SPACE", Vector3(-10.2, .12, -12.6), .42, Color("6e6444"), false)
	# road, its line, and a crossing track
	rect(g, 2.6, 5.4, -LEN, 0, .06, Color("3a3436"))
	for j in 8: rect(g, 3.92, 4.08, -j * 4.0 - 2.6, -j * 4.0 - .6, .09, Color("7a6a50"))
	if i % 3 == 1:
		rect(g, -48, 48, -17.2, -15.4, .1, Color("4a4038"))
	# river on the left, same place at both ends
	var pts := []
	for j in 9:
		var u := j / 8.0
		pts.append(Vector2(-21.0 + sin(u * PI) * sin(u * TAU + i) * 3.0, -u * LEN))
	for j in 8:
		var a: Vector2 = pts[j]; var b: Vector2 = pts[j + 1]
		flat(g, [[a.x - 2.3, a.y], [a.x + 2.3, a.y], [b.x + 2.3, b.y], [b.x - 2.3, b.y]], .11, Color("5a5444"))
		flat(g, [[a.x - 1.8, a.y], [a.x + 1.8, a.y], [b.x + 1.8, b.y], [b.x - 1.8, b.y]], .14, Color("234058"))
		for q in 3:
			var c := a.lerp(b, .15 + q * .3) + Vector2(-1.0 + ((j + q * 2) % 4) * .6, 0)
			flat(g, [[c.x - .55, c.y], [c.x, c.y + .1], [c.x + .55, c.y], [c.x, c.y - .06]], .17, Color("4a7084"))
	# farmyard
	var s := 1.0 if i % 2 else -1.0
	var fx := s * 19.0 + (2.0 if s > 0 else -7.5)
	var fz := -r.randf_range(9, 22)
	k.box(Vector3(fx, 1.0, fz), Vector3(3.2, 2.0, 4.6), Color("7c3a34"))
	k.solid([Vector3(fx - 1.9, 1.95, fz - 2.5), Vector3(fx + 1.9, 1.95, fz - 2.5), Vector3(fx, 3.4, fz - 2.5), Vector3(fx - 1.9, 1.95, fz + 2.5), Vector3(fx + 1.9, 1.95, fz + 2.5), Vector3(fx, 3.4, fz + 2.5)], [[0, 1, 2], [3, 4, 5], [0, 2, 5, 3], [1, 2, 5, 4], [0, 1, 4, 3]], Color("5a3a40"))
	k.box(Vector3(fx, .9, fz + 2.33), Vector3(1.3, 1.6, .08), Color("a08c78"))
	for j in 2:
		k.tube(Vector3(fx + 2.8, 1.6, fz - 1.3 + j * 1.9), .8, .8, 3.2, Color("8a8280"), "y", 9)
		k.ball(Vector3(fx + 2.8, 3.2, fz - 1.3 + j * 1.9), Vector3(.8, .5, .8), Color("6c6468"), 9, 4)
	# windmills
	for j in 2:
		var wx := (18.0 + j * 7.5) * -s
		if s > 0.0: wx = -26.0 - j * 5.0
		var wz := -6.0 - j * 14.0
		k.tube(Vector3(wx, 2.2, wz), .34, .16, 4.4, Color("a49a98"), "y", 7)
		k.box(Vector3(wx, 4.5, wz), Vector3(.4, .4, 1.0), Color("a49a98"))
		var bl := kit(.05)
		for q in 3:
			bl.box(Basis.from_euler(Vector3(0, 0, TAU * q / 3)) * Vector3(0, 1.5, 0), Vector3(.32, 2.8, .1), Color("b8aca8"), Vector3(0, 0, 120.0 * q))
		bl.ball(Vector3.ZERO, Vector3(.25, .25, .25), Color("8a3a34"), 6, 4)
		spin(n, bl, Vector3(wx, 4.5, wz + .65), Vector3(0, 0, 1.8 + j * .4), Vector3(-.75, 0, 0))
	for j in 22:
		var x := r.randf_range(16.5, 34) * (1 if r.randf() < .5 else -1)
		if x < 0 and x > -25: x -= 9.0
		trees.append(at(x, 0, -r.randf() * LEN, r.randf_range(.8, 1.4), r.randf() * TAU))
	put(n, g)
	put(n, k)
	var hk := kit()
	hk.ball(Vector3(0, .25, 0), Vector3(.6, .42, .45), Color("34402a"), 6, 4)
	scatter(n, hk.mesh(), hedge, [Color.WHITE, Color(1.25, 1.1, .9), Color(.8, .85, .8)])
	if not bales.is_empty():
		var bk := kit(.04)
		bk.tube(Vector3(0, .38, 0), .4, .4, .7, Color("5c5040"), "x", 8)
		scatter(n, bk.mesh(), bales)
	scatter(n, tree_mesh(Color("4a5230"), Color("7a5a34")), trees, [Color.WHITE, Color(1.1, .9, .8), Color(.8, .95, .9)])

# ---------- city ----------
## Avenues at x = -15, 0, 15 (ground units) carry the ground targets; between them flat roofs, squares and car parks; towers outside.
func _city(n: Node3D, r: RandomNumberGenerator, i: int, lit: bool, low: bool) -> void:
	var g := kit()
	var k := kit(.07)
	var road := Color("1c1a2c") if not low else Color("3c3e46")
	var walk := Color("2a2742") if not low else Color("5a5c62")
	var paint := Color("5a5478") if not low else Color("8a8a84")
	var win: Array = [Color("8a5c1c"), Color("7a6a30"), Color("1c5a6a"), Color("7a3a50")]
	rect(g, -48, 48, -LEN, 0, 0, road)
	var cols := [[-48.0, -38.0], [-36.0, -27.0], [-25.5, -17.6], [-12.4, -4.6], [4.6, 12.4], [17.6, 25.5], [27.0, 36.0], [38.0, 48.0]]
	var rows := [[-14.6, -1.4], [-30.6, -17.4]]
	var towers := [[], [], []]
	var tints := [[], [], []]
	for c in cols.size():
		for q in 2:
			var x0: float = cols[c][0]; var x1: float = cols[c][1]; var z0: float = rows[q][0]; var z1: float = rows[q][1]
			rect(g, x0, x1, z0, z1, .08, walk)
			if c == 3 or c == 4:
				var sort := 1 if (i * 2 + q + c * 3) % 6 == 4 and (i + q) % 2 else (i * 2 + q + c * 3) % 6
				_square(g, k, r, x0, x1, z0, z1, sort, lit, low)
				if sort in [2, 5]: n.set_meta("keep", n.get_meta("keep", []) + [Rect2(x0, minf(z0, z1), x1 - x0, absf(z1 - z0))])      # no kiosk in the pond
			elif low:
				rect(g, x0 + .5, x1 - .5, z0 + .5, z1 - .5, .1, Color("4a5a40"))
				for a in 2:
					for b in 4:
						var kind := 0
						towers[kind].append(at(lerpf(x0 + 1.8, x1 - 1.8, a), .1, lerpf(z0 + 1.7, z1 - 1.7, b / 3.0), r.randf_range(1.1, 1.35), PI * .5 * (r.randi() % 2)))
						tints[kind].append([Color.WHITE, Color(.85, .88, .95), Color(1, .9, .82)][r.randi() % 3])
			else:
				for a in 2:
					for b in 3:
						var kind := r.randi() % 3
						var h := r.randf_range(.65, 1.0) * (1.0 if c in [2, 5] else 1.15)
						towers[kind].append(Transform3D(Basis.from_scale(Vector3(1, h, 1)), Vector3(lerpf(x0 + 2.0, x1 - 2.0, a), .08, lerpf(z0 + 2.1, z1 - 2.1, b / 2.0))))
						tints[kind].append(Color.WHITE.lerp([Color(.8, .85, 1.1), Color(1.1, .85, 1), Color(.9, 1, 1)][r.randi() % 3], .6))
	# markings
	for x: float in [-15.0, 0.0, 15.0]:
		var w := 4.6 if x == 0.0 else 2.6
		for j in 8: rect(g, x - .07, x + .07, -j * 4.0 - 2.8, -j * 4.0 - 1.0, .03, paint)
		for z: float in [-15.2, -16.8]:
			for j in int(w * 1.6): rect(g, x - w * .9 + j * 1.1, x - w * .9 + j * 1.1 + .55, z - .3, z + .3, .03, paint)
	if not low:       # street neon: the grid shines through where the power is gone
		g.glow = true
		var c := TEAL.darkened(.45) if lit else TEAL.darkened(.1)
		for x: float in [-17.3, -12.7, -4.3, 4.3, 12.7, 17.3]: rect(g, x - .05, x + .05, -LEN, 0, .1, c)
		if not lit:
			for z: float in [-1.1, -14.9, -17.1, -30.9]: rect(g, -48, 48, z - .05, z + .05, .1, c)
		g.glow = false
	put(n, g)
	put(n, k)
	if low:
		scatter(n, house_mesh(Color("6a4a46"), Color("8a8680")), towers[0], tints[0]).set_meta("break", [1.0, 1.4, 12])
		var tr := []
		for j in 26: tr.append(at([-26.2, -17.1, 17.1, 26.2][r.randi() % 4], .08, -r.randf() * LEN, r.randf_range(.7, 1.1), r.randf() * TAU))
		scatter(n, tree_mesh(Color("3e5038"), Color("506444")), tr)
	else:
		for q in 3:
			if not towers[q].is_empty(): scatter(n, tower_mesh(q, lit, win), towers[q], tints[q]).set_meta("break", [2.0, 5.0, 60])
	_traffic(n, lit, low)

## Low blocks between the avenues. Nothing above 0.5, so that tanks do not hide.
func _square(g: Kit, k: Kit, r: RandomNumberGenerator, x0: float, x1: float, z0: float, z1: float, kind: int, lit: bool, low: bool) -> void:
	var cx := (x0 + x1) * .5
	var cz := (z0 + z1) * .5
	var roof := Color("353050") if not low else Color("66686e")
	var roof2 := Color("433c60") if not low else Color("74767a")
	var glow := .0 if lit else .45
	match kind:
		0, 3:  # flat roofs with machinery and a helipad
			k.box(Vector3(cx, .22, cz - 3.2), Vector3(6.6, .4, 5.6), roof)
			k.box(Vector3(cx, .22, cz + 3.2), Vector3(6.6, .4, 5.6), roof2)
			g.glow = true
			for a in 16:
				var u := TAU * a / 16
				g.box(Vector3(cx + cos(u) * 2.1, .46, cz + 3.2 + sin(u) * 2.1), Vector3(.12, .04, .84), Color("6a4a18").darkened(glow), Vector3(0, -rad_to_deg(u), 0))
			for q in [[-.6, .2, 1.8], [.6, .2, 1.8], [0, 1.2, .2]]: g.box(Vector3(cx + q[0], .46, cz + 3.2), Vector3(q[1], .04, q[2]), Color("6a4a18").darkened(glow))
			g.glow = false
			for a in 6: k.box(Vector3(cx - 2.2 + (a % 3) * 2.2, .55, cz - 4.2 + (a / 3) * 2.0), Vector3(1.2, .3, .9), roof2)
		1:  # car park
			rect(g, x0 + .5, x1 - .5, z0 + .5, z1 - .5, .11, Color("24223a") if not low else Color("44464c"))
			for a in 2:
				for b in 9:
					var z := lerpf(z0 + 1.2, z1 - 1.2, b / 8.0)
					rect(g, cx - 3.2 + a * 3.8, cx - .6 + a * 3.8, z - .74, z - .66, .14, Color("5a5478"))
					if r.randf() < .65: k.box(Vector3(cx - 1.9 + a * 3.8, .3, z), Vector3(1.7, .35, .8), [Color("4a3a50"), Color("3a4a5e"), Color("5a4a44"), Color("50505c")][r.randi() % 4])
		2, 5:  # park with a pond
			rect(g, x0 + .5, x1 - .5, z0 + .5, z1 - .5, .11, Color("22382e") if not low else Color("46583c"))
			var o := blob(Vector2(cx, cz), 2.5, 3.6, r, 10, .15)
			flat(g, grown(o, 1.15), .13, Color("3c3c4a") if not low else Color("6a6a60"))
			flat(g, o, .15, Color("1a3450") if not low else Color("3c5460"))
			for a in 12: k.ball(Vector3(cx + 3.2 * (1 if a % 2 else -1), .35, lerpf(z0 + 1, z1 - 1, (a / 2) / 5.0)), Vector3(.5, .4, .5), Color("28463a") if not low else Color("40543a"), 6, 4)
		4:  # advertising. There is always advertising
			var M := preload("res://models/earth.gd")
			k.box(Vector3(cx, .2, cz), Vector3(7, .3, 12), roof)
			if low: grid(g, x0 + .8, x1 - .8, z0 + 1, z1 - 1, .4, 1.6)
			else:
				var dim := .5 if lit else .8
				var ad: Array = [["LIVE", "LAUGH", "LOAN"], ["WAR+", "KILL", "SAVE"], ["BUY", "NOW", "CRY"], ["FEAR", "IS", "TAX"], ["NEW", "OLD", "BOMB"], ["OBEY", "AND", "SAVE"]][r.randi() % 6]
				for q in 3: M.text(g, ad[q], Vector3(cx, .4, cz + (q - 1) * 3.5), .36, (Color("6a2048") if q == 0 else Color("6a4a18")).darkened(dim))

static func _pane(k: Kit, p: Vector3, h: Vector3, c: Color) -> void:
	var u := Vector3(0, .15, 0)
	k.solid([p - h - u, p + h - u, p + h + u, p - h + u, Vector3(0, p.y, 0)], [[0, 1, 2, 3]], c)

static func tower_mesh(kind: int, lit: bool, win: Array) -> ArrayMesh:
	var k := kit(.07)
	var body: Color = [Color("2c2a4a"), Color("382a48"), Color("26304c")][kind]
	var h: float = [4.6, 3.2, 3.9][kind]
	var w := 3.3
	if kind == 2:
		k.tube(Vector3(0, h * .5, 0), 1.7, 1.55, h, body, "y", 8)
		k.tube(Vector3(0, h + .15, 0), 1.2, 1.0, .3, body.lightened(.08), "y", 8)
	else:
		k.box(Vector3(0, h * .5, 0), Vector3(w, h, w), body)
		k.box(Vector3(0, h + .1, 0), Vector3(w * .82, .2, w * .82), body.lightened(.07))
		k.box(Vector3(.6, h + .4, -.5), Vector3(1.0, .5, .9), body.darkened(.15))
		if kind == 0:
			k.box(Vector3(0, h + .5, .3), Vector3(1.7, .8, 1.5), body.lightened(.04))
			k.tube(Vector3(-.9, h + 1.0, -.9), .05, .03, 1.6, Color("6a6880"), "y", 4)
	k.glow = true
	var rng := RandomNumberGenerator.new()
	rng.seed = kind + 4
	if lit:
		var y := .5
		while y < h - .3:
			for a in 5:
				var u := -1.2 + a * .6
				for f in 3:      # south, east, west
					if rng.randf() < .42: continue
					var c: Color = win[0 if rng.randf() < .6 else rng.randi() % win.size()]
					c = c.darkened(rng.randf() * .4)
					var d := w * .5 + .02 if kind != 2 else 1.6
					if kind == 2 and absf(u) > .7: continue
					if f == 0: _pane(k, Vector3(u, y, d), Vector3(.16, 0, 0), c)
					elif f == 1: _pane(k, Vector3(d, y, u), Vector3(0, 0, .16), c)
					else: _pane(k, Vector3(-d, y, u), Vector3(0, 0, .16), c)
			y += .62
		if kind == 0: k.box(Vector3(-.9, h + 1.8, -.9), Vector3(.16, .16, .16), Color("a01828"))
	else:      # blackout: only the wireframe is left
		var e := TEAL.darkened(.15)
		var m := w * .5 if kind != 2 else 1.1
		for s: float in [-1.0, 1.0]:
			k.box(Vector3(0, h, s * m), Vector3(m * 2, .06, .06), e)
			k.box(Vector3(s * m, h, 0), Vector3(.06, .06, m * 2), e)
			if kind != 2: k.box(Vector3(s * m, h * .5, m), Vector3(.06, h, .06), e)
	k.glow = false
	return k.mesh()

## Cars on a loop of one chunk; every chunk has the same cars, so they drive over the seams.
func _traffic(n: Node3D, lit: bool, low: bool) -> void:
	if cars == null:
		cars = ShaderMaterial.new()
		var sh := Shader.new()
		sh.code = """shader_type spatial;
render_mode unshaded, shadows_disabled;
uniform float clock = 0.0;
void vertex() {
	float v = INSTANCE_CUSTOM.x;
	float z = mod(INSTANCE_CUSTOM.y * 32.0 + clock * v, 32.0) - 32.0;
	VERTEX.z = VERTEX.z * (v < 0.0 ? -1.0 : 1.0) + z;
	COLOR.rgb = COLOR.a < 0.5 ? COLOR.rgb : COLOR.rgb * INSTANCE_CUSTOM.z;
}
void fragment() { ALBEDO = COLOR.rgb; }"""
		sh.code = sh.code.replace("render_mode unshaded, shadows_disabled;", "render_mode unshaded, shadows_disabled, cull_disabled;")
		cars.shader = sh
	var k := kit()
	k.box(Vector3(0, .25, 0), Vector3(.8, .32, 1.6), Color(.36, .32, .45))
	k.box(Vector3(0, .48, -.1), Vector3(.66, .2, .8), Color(.2, .18, .28))
	if not low:
		for s: float in [-.26, .26]:
			k.box(Vector3(s, .3, .84), Vector3(.18, .12, .08), Color("e8dcb0"))
			k.box(Vector3(s, .3, -.84), Vector3(.18, .12, .08), Color("c03038"))
			k.box(Vector3(s, .06, 1.7), Vector3(.24, .02, 1.6), Color("4a4448"))
	var mesh: ArrayMesh = k.mesh()
	mesh.surface_set_material(0, cars)
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.use_colors = true
	mm.use_custom_data = true
	mm.mesh = mesh
	var rng := RandomNumberGenerator.new()
	rng.seed = 77
	var lanes := [[-16.2, 6.0], [-13.8, -5.0], [-3.0, 8.0], [-1.4, 5.0], [1.4, -6.0], [3.0, -9.0], [13.8, 5.0], [16.2, -7.0], [-26.2, 5.0], [26.2, -5.0]]
	var per := 4 if lit or low else 2
	mm.instance_count = lanes.size() * per
	var q := 0
	for l in lanes:
		for j in per:
			mm.set_instance_transform(q, Transform3D(Basis(), Vector3(l[0], .02, 0)))
			mm.set_instance_color(q, [Color(1, 1, 1), Color(1.3, .9, .8), Color(.8, 1, 1.2), Color(.7, .7, .8)][rng.randi() % 4])
			mm.set_instance_custom_data(q, Color(l[1], (j + rng.randf() * .6) / per, 1.0, 0))
			q += 1
	mm.custom_aabb = AABB(Vector3(-30, 0, -LEN - 2), Vector3(60, 2, LEN + 4))
	var mi := MultiMeshInstance3D.new()
	mi.multimesh = mm
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	n.add_child(mi)

# ---------- military base ----------
func _base(n: Node3D, r: RandomNumberGenerator, i: int) -> void:
	var g := kit()
	var k := kit(.07)
	var dirt := Color("4a4640"); var con := Color("4e505c"); var con2 := Color("454754"); var paint := Color("8a8468")
	rect(g, -48, 48, -LEN, 0, 0, dirt)
	for j in 9: flat(g, blob(Vector2(r.randf_range(17, 44) * (1 if j % 2 else -1), -r.randf_range(4, 28)), r.randf_range(2, 5), r.randf_range(2, 4), r, 9, .2), .02, dirt.darkened(.1) if j % 3 else Color("4a4e3c"))
	for j in 7:       # shell craters, oil, tyre tracks
		var c := Vector2(r.randf_range(-15, 15), -r.randf_range(3, 29))
		var o := blob(c, r.randf_range(.8, 1.7), r.randf_range(.7, 1.4), r, 9, .18)
		flat(g, grown(o, 1.35), .1, Color("3c3936"))
		flat(g, o, .115, Color("292729"))
		flat(g, grown(o, .55), .13, Color("1e1d22"))
	for s: float in [-6.6, 7.8]:
		for j in 16: rect(g, s + sin(j * .2) * .4, s + sin(j * .2) * .4 + .3, -j * 2.0 - 1.4, -j * 2.0 - .2, .03, Color("3a3732"))
	# taxiway in the middle, tracks on the left, road on the right
	rect(g, -4.5, 4.5, -LEN, 0, .05, con)
	for j in 4:
		rect(g, -4.5, 4.5, -j * 8.0 - .06, -j * 8.0 + .06, .07, con2)
		rect(g, -.12, .12, -j * 8.0 - 6, -j * 8.0 - 2, .08, paint)
	for s: float in [-1.0, 1.0]: rect(g, s * 4.1 - .07, s * 4.1 + .07, -LEN, 0, .08, paint)
	rect(g, -13.2, -9.8, -LEN, 0, .04, Color("3a3634"))
	for j in 32: rect(g, -12.8, -10.2, -j - .7, -j - .3, .06, Color("50443c"))
	k.box(Vector3(-12.3, .1, -LEN / 2), Vector3(.14, .12, LEN), Color("74707a"))
	k.box(Vector3(-10.7, .1, -LEN / 2), Vector3(.14, .12, LEN), Color("74707a"))
	rect(g, 9.8, 13.2, -LEN, 0, .05, Color("3a3a40"))
	for j in 8: rect(g, 11.43, 11.57, -j * 4.0 - 2.8, -j * 4.0 - 1.0, .07, paint)
	# pads between
	for s: float in [-1.0, 1.0]:
		var kind := (i + (0 if s < 0 else 2)) % 4
		var cx: float = s * 7.15
		var cz := -LEN * .5
		match kind:
			0:
				rect(g, cx - 2.3, cx + 2.3, cz - 9, cz + 9, .06, con2)
				for q in 3:
					var z := cz - 6 + q * 6.0
					for a in 12:
						var u := TAU * a / 12
						g.box(Vector3(cx + cos(u) * 1.8, .09, z + sin(u) * 1.8), Vector3(.14, .03, .96), paint, Vector3(0, -rad_to_deg(u), 0))
					for e in [[-.5, .2, 1.5], [.5, .2, 1.5], [0, 1.0, .2]]: rect(g, cx + e[0] - e[1] / 2, cx + e[0] + e[1] / 2, z - e[2] / 2, z + e[2] / 2, .09, paint)
			1: grid(g, cx - 2.4, cx + 2.4, cz - 10, cz + 6, .06, 1.2)
			2:
				rect(g, cx - 2.3, cx + 2.3, cz - 11, cz + 11, .06, Color("5a5244"))
				for q in 8: k.box(Vector3(cx + (.9 if q % 2 else -.9), .28, cz - 9 + q * 2.5), Vector3(1.5, .4, 1.3), [Color("5a5c42"), Color("6a5a44"), Color("4c5244")][q % 3], Vector3(0, r.randf_range(-6, 6), 0))
			3:
				for q in 5:
					k.plate([[cx - 2.2, cz - 9 + q * 4.6], [cx + 2.2, cz - 8 + q * 4.6], [cx + 2.2, cz - 7.4 + q * 4.6], [cx - 2.2, cz - 8.4 + q * 4.6]], 0, .3, Color("64594a"), .9)
	# hangars, towers, dishes outside
	for s: float in [-1.0, 1.0]:
		var hz := -r.randf_range(8, 12)
		var x: float = s * 21.5
		if (i + int(s > 0)) % 2 == 0:
			for q in 2:
				var z := hz - q * 9.5
				rect(g, x - 5, x + 5, z - 4.3, z + 5.8, .06, con2)
				k.tube(Vector3(x, .3, z), 3.0, 3.0, 7.0, Color("565a4c"), "z", 12)
				for e in 4: k.tube(Vector3(x, .3, z - 2.9 + e * 1.95), 3.12, 3.12, .25, Color("474a42"), "z", 12)
				k.box(Vector3(x, 1.0, z + 3.52), Vector3(4.2, 2.0, .1), Color("28262e"))
				k.glow = true
				for e in 3: k.box(Vector3(x - 1.2 + e * 1.2, 2.5, z + 3.55), Vector3(.5, .14, .08), Color("7a5a28"))
				k.glow = false
		else:
			for q in 3:
				var z := -5.0 - q * 6.0
				k.box(Vector3(x - s * .8, .8, z), Vector3(4.6, 1.6, 3.0), Color("5c5a5c"))
				k.box(Vector3(x - s * .8, 1.7, z), Vector3(5.0, .24, 3.4), Color("6a4c44"))
				k.box(Vector3(x - s * .8 + 1.2, 2.0, z), Vector3(.8, .5, .8), Color("48464e"))
			var z := -24.5
			k.tube(Vector3(x, .9, z), 1.2, .8, 1.8, Color("5c5a64"), "y", 8)
			var d := kit(.07)
			d.tube(Vector3(0, .55, -.35), .5, 2.2, .7, Color("a09aa0"), "z", 12, Vector3(35, 0, 0))
			d.tube(Vector3(0, .85, -.75), .05, .05, 1.2, Color("6a6470"), "z", 5, Vector3(35, 0, 0))
			d.glow = true
			d.box(Vector3(0, 1.25, -1.3), Vector3(.2, .2, .2), Color("a02030"))
			spin(n, d, Vector3(x, 2.0, z), Vector3(0, .9, 0))
		# fence and watchtower
		var f: float = s * 15.9
		for j in 8: k.box(Vector3(f, .5, -j * 4.0 - 2.0), Vector3(.12, 1.0, .12), Color("5a5660"))
		k.box(Vector3(f, .85, -LEN / 2), Vector3(.05, .06, LEN), Color("6c6874"))
		k.box(Vector3(f, .5, -LEN / 2), Vector3(.05, .06, LEN), Color("6c6874"))
		if (i + int(s > 0)) % 3 == 0:
			var z := -20.0
			for q in [[-.6, -.6], [.6, -.6], [-.6, .6], [.6, .6]]: k.box(Vector3(f + s * 1.6 + q[0], 1.6, z + q[1]), Vector3(.16, 3.2, .16), Color("50483e"))
			k.box(Vector3(f + s * 1.6, 3.5, z), Vector3(1.8, .9, 1.8), Color("646050"))
			k.box(Vector3(f + s * 1.6, 4.1, z), Vector3(2.3, .2, 2.3), Color("54424a"))
			k.glow = true
			k.box(Vector3(f + s * 1.6, 4.3, z), Vector3(.25, .25, .25), Color("a02030"))
			k.glow = false
	put(n, g)
	put(n, k)
	var tr := []
	for j in 26: tr.append(at(r.randf_range(27, 44) * (1 if j % 2 else -1), 0, -r.randf() * LEN, r.randf_range(.8, 1.4), r.randf() * TAU))
	scatter(n, tree_mesh(Color("3c4636"), Color("4c5640")), tr, [Color.WHITE, Color(1.1, .95, .85)])
