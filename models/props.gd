class_name PropModels
## Things on the ground that fall to pieces (play/props.gd). About 1.5 to 3.5 units wide, standing on y 0. White parts take the tint of the scene.
## INFO: radius, height, hit points (one starter bolt does 3), boom = takes the neighbours with it.
const INFO := {
	"barn": [1.7, 2.0, 26], "silo": [0.95, 3.0, 20], "shed": [1.1, 1.1, 10], "hay": [0.7, 0.8, 5], "tower": [1.0, 3.4, 16], "gas": [1.1, 1.5, 9, true], "drums": [0.8, 0.9, 5, true],
	"depot": [2.0, 1.5, 34], "office": [1.5, 2.6, 34], "kiosk": [0.8, 1.2, 8], "board": [1.3, 2.3, 9], "aircon": [0.9, 0.8, 8], "dish": [1.2, 1.8, 14], "crates": [1.0, 1.3, 10],
	"rig": [2.0, 3.2, 38, true], "boat": [1.3, 1.1, 14], "buoy": [0.55, 1.1, 4], "dome": [1.6, 1.5, 28], "solar": [1.5, 0.9, 9], "hut": [1.2, 1.2, 14], "derrick": [1.1, 3.6, 18, true],
	"pump": [1.2, 1.5, 14], "rack": [0.9, 2.3, 20], "cubes": [1.2, 1.7, 16], "pylon": [0.8, 3.2, 14], "cell": [0.9, 1.4, 9, true], "stall": [1.2, 1.3, 9], "crypt": [1.3, 1.6, 22]}
static var made := {}

static func mesh(id: String) -> ArrayMesh:
	if made.has(id): return made[id]
	var k := Kit.new()
	k.outline = 0.06
	var W := Color("c8c4c0")
	var D := Color("5a5a66")
	var R := Color("b04034")
	var Y := Color("c89a3a")
	match id:
		"barn":
			k.box(Vector3(0, .6, 0), Vector3(2.2, 1.2, 2.8), Color("a04a3a"))
			_roof(k, 1.25, 1.6, 1.15, .85, Color("6a5a56"))
			k.box(Vector3(0, .5, 1.42), Vector3(1.0, 1.0, .06), W)
		"silo":
			k.tube(Vector3(0, 1.2, 0), .85, .85, 2.4, W, "y", 9)
			k.tube(Vector3(0, 2.7, 0), .9, .15, .6, Color("8a3a34"), "y", 9)
			for q in 2: k.tube(Vector3(0, .7 + q, 0), .9, .9, .1, D, "y", 9)
		"shed":
			k.box(Vector3(0, .45, 0), Vector3(1.6, .9, 1.3), W)
			k.box(Vector3(0, .98, 0), Vector3(1.8, .14, 1.5), Color("7a4a3c"), Vector3(0, 0, 5))
		"hay":
			k.tube(Vector3(0, .5, 0), .55, .55, 1.1, Color("c0a050"), "x", 9)
			k.tube(Vector3(.57, .5, 0), .3, .3, .04, Color("8a7038"), "x", 9)
		"tower":
			for q in [[-.6, -.6], [.6, -.6], [-.6, .6], [.6, .6]]: k.box(Vector3(q[0], .9, q[1]), Vector3(.13, 1.8, .13), D)
			k.tube(Vector3(0, 2.3, 0), .9, .9, 1.1, W, "y", 9)
			k.tube(Vector3(0, 3.1, 0), .98, .1, .5, Color("a04a3a"), "y", 9)
		"gas":
			for x in [-.48, .48]:
				k.tube(Vector3(x, .65, 0), .42, .42, 1.7, R, "z", 8)
				k.tube(Vector3(x, .65, 0), .44, .44, .3, Color("e8e0d0"), "z", 8)
			for z in [-.55, .55]: k.box(Vector3(0, .15, z), Vector3(1.8, .3, .2), D)
			k.box(Vector3(0, 1.15, 0), Vector3(1.0, .12, .12), Y)
		"drums":
			for q in [[-.4, -.3, 0], [.4, -.35, 0], [0, .35, 0], [0, -.1, .8]]:
				k.tube(Vector3(q[0], .4 + q[2], q[1]), .33, .33, .78, R, "y", 8)
				k.tube(Vector3(q[0], .42 + q[2], q[1]), .35, .35, .14, Y, "y", 8)
		"depot":
			k.box(Vector3(0, .6, 0), Vector3(3.4, 1.2, 2.6), W)
			for q in 3: _roof(k, 1.25, .62, 1.35, .4, D, Vector3(-1.14 + q * 1.14, 0, 0))
			for q in 2: k.box(Vector3(-.8 + q * 1.6, .45, 1.32), Vector3(.9, .9, .06), D)
		"office":
			k.box(Vector3(0, 1.15, 0), Vector3(2.4, 2.3, 2.2), W)
			k.box(Vector3(0, 2.38, 0), Vector3(2.6, .16, 2.4), D)
			k.box(Vector3(.5, 2.65, -.3), Vector3(.7, .5, .7), D)
			k.glow = true
			for q in 3:
				for y in 2: k.box(Vector3(-.75 + q * .75, .75 + y * .85, 1.12), Vector3(.45, .45, .04), Color("d8a848"))
			k.glow = false
		"kiosk":
			k.box(Vector3(0, .5, 0), Vector3(1.2, 1.0, 1.0), W)
			for q in 4: k.box(Vector3(-.6 + q * .4, 1.08, .1), Vector3(.4, .14, 1.4), R if q % 2 else Color("e8e0d0"))
		"board":
			for x in [-.8, .8]: k.box(Vector3(x, .7, 0), Vector3(.14, 1.4, .14), D)
			k.box(Vector3(0, 1.6, 0), Vector3(2.6, 1.3, .16), W, Vector3(-55, 0, 0))
			k.box(Vector3(-.3, 1.72, .08), Vector3(1.5, .25, .16), R, Vector3(-55, 0, 0))
		"aircon":
			k.box(Vector3(0, .35, 0), Vector3(1.6, .7, 1.1), W)
			for x in [-.4, .4]: k.tube(Vector3(x, .74, 0), .32, .32, .08, D, "y", 8)
		"dish":
			k.box(Vector3(0, .3, 0), Vector3(1.0, .6, 1.0), D)
			k.tube(Vector3(0, 1.2, 0), .3, 1.15, .5, W, "y", 10, Vector3(25, 0, 15))
			k.box(Vector3(.12, 1.7, .2), Vector3(.12, .7, .12), R, Vector3(25, 0, 15))
		"crates":
			var c := [Color("9a6a3c"), Color("7a5a44"), Color("a88048")]
			for q in [[-.5, 0, -.4], [.5, 0, -.35], [-.45, 0, .55], [.5, 0, .55], [0, .72, 0]]: k.box(Vector3(q[0], .36 + q[1], q[2]), Vector3(.8, .7, .75), c[int(absf(q[0] * 7) + q[1] * 3) % 3], Vector3(0, q[2] * 14, 0))
		"rig":
			for q in [[-1.2, -1.2], [1.2, -1.2], [-1.2, 1.2], [1.2, 1.2]]: k.tube(Vector3(q[0], .6, q[1]), .26, .26, 1.5, D, "y", 6)
			k.box(Vector3(0, 1.4, 0), Vector3(3.3, .35, 3.3), Y)
			k.box(Vector3(-.8, 1.95, -.7), Vector3(1.2, .8, 1.3), W)
			k.tube(Vector3(.8, 2.5, .6), .55, .12, 2.0, R, "y", 5)
		"boat":
			k.plate([[-.6, 1.3], [.6, 1.3], [.7, -.4], [0, -1.5], [-.7, -.4]], 0, .5, W, 1.1)
			k.box(Vector3(0, .75, .4), Vector3(.8, .6, .9), Color("8a5a40"))
			k.box(Vector3(0, 1.1, .4), Vector3(.95, .1, 1.05), R)
		"buoy":
			k.tube(Vector3(0, .25, 0), .5, .4, .5, R, "y", 8)
			k.tube(Vector3(0, .8, 0), .25, .08, .8, W, "y", 6)
		"dome":
			k.tube(Vector3(0, .15, 0), 1.6, 1.6, .3, D, "y", 10)
			k.ball(Vector3(0, .3, 0), Vector3(1.4, 1.2, 1.4), W, 9, 5)
			k.box(Vector3(0, .4, 1.4), Vector3(.7, .7, .6), D)
		"solar":
			for x in [-.8, .8]:
				k.box(Vector3(x, .3, 0), Vector3(.12, .6, .12), D)
				k.box(Vector3(x, .65, 0), Vector3(1.4, .08, 1.7), Color("2c4a86"), Vector3(18, 0, 0))
				k.box(Vector3(x, .7, 0), Vector3(.08, .08, 1.7), W, Vector3(18, 0, 0))
		"hut":
			k.tube(Vector3(0, .6, 0), 1.0, 1.0, 2.0, W, "z", 8)
			k.box(Vector3(0, .5, 1.02), Vector3(.6, .8, .08), D)
			k.box(Vector3(.5, 1.5, -.4), Vector3(.12, .7, .12), D)
		"derrick":
			for q in [[-1, -1], [1, -1], [-1, 1], [1, 1]]: k.box(Vector3(q[0] * .45, 1.6, q[1] * .45), Vector3(.13, 3.3, .13), Y, Vector3(q[1] * -8, 0, q[0] * 8))
			for y in 3: k.box(Vector3(0, .7 + y, 0), Vector3(1.5 - y * .42, .1, 1.5 - y * .42), D)
			k.box(Vector3(0, 3.3, 0), Vector3(.5, .3, .5), R)
			k.box(Vector3(0, .2, 0), Vector3(2.0, .3, 2.0), D)
		"pump":
			k.box(Vector3(0, .15, 0), Vector3(1.0, .3, 2.4), D)
			k.box(Vector3(0, .8, .1), Vector3(.3, 1.2, .5), D)
			k.box(Vector3(0, 1.4, 0), Vector3(.26, .26, 2.4), Y, Vector3(12, 0, 0))
			k.box(Vector3(0, 1.2, -1.15), Vector3(.4, .7, .35), Y)
		"rack", "cubes", "pylon", "cell":
			var N := Color("12141e")
			var boxes: Array = {"rack": [[0, 1.1, 0, 1.5, 2.2, 1.1]], "cubes": [[-.5, .5, -.4, 1, 1, 1], [.55, .4, .45, .8, .8, .8], [-.2, 1.3, -.2, .7, .7, .7]], "pylon": [[0, .2, 0, 1.3, .4, 1.3], [0, 1.6, 0, .4, 2.6, .4]], "cell": [[0, .6, 0, 1.2, 1.2, 1.2]]}[id]
			for q in boxes: k.box(Vector3(q[0], q[1], q[2]), Vector3(q[3], q[4], q[5]), N)
			k.outline = 0.0
			k.glow = true
			for q in boxes:
				var top: float = q[1] + q[4] * .5 + .02
				for s in [-1, 1]:
					k.box(Vector3(q[0], top, q[2] + s * q[5] * .5), Vector3(q[3], .06, .06), Color.WHITE)
					k.box(Vector3(q[0] + s * q[3] * .5, top, q[2]), Vector3(.06, .06, q[5]), Color.WHITE)
					k.box(Vector3(q[0] + s * q[3] * .5, q[1], q[2] + q[5] * .5), Vector3(.06, q[4], .06), Color.WHITE)
			if id == "rack": for y in 4: k.box(Vector3(0, .4 + y * .45, .57), Vector3(1.0, .12, .04), Color(.7, .7, .7))
			if id == "cell": k.ball(Vector3(0, 1.35, 0), Vector3(.35, .35, .35), Color.WHITE, 6, 4)
			if id == "pylon": k.box(Vector3(0, 2.3, 0), Vector3(1.5, .1, .1), Color.WHITE)
		"stall":
			k.box(Vector3(0, .4, 0), Vector3(1.8, .7, .9), Color("7a5a44"))
			for x in [-.9, .9]: k.box(Vector3(x, .6, .5), Vector3(.1, 1.2, .1), D)
			for q in 5: k.box(Vector3(-.88 + q * .44, 1.25, 0), Vector3(.44, .1, 1.7), W if q % 2 else R, Vector3(12, 0, 0))
		"crypt":
			k.box(Vector3(0, .1, 0), Vector3(2.4, .2, 2.6), D)
			k.box(Vector3(0, .75, 0), Vector3(1.7, 1.2, 1.9), W)
			_roof(k, 1.35, 1.05, 1.1, .5, D)
		"rubble":       # what is left: scorched ground, stumps of walls, embers. One unit in radius
			k.outline = 0.03
			var r := RandomNumberGenerator.new()
			r.seed = 8
			var o := []
			for q in 9: o.append([cos(TAU * q / 9.0) * r.randf_range(.95, 1.25), sin(TAU * q / 9.0) * r.randf_range(.95, 1.25)])
			k.plate(o, 0, .05, Color("16141a"), .95)
			for q in 9:
				var a := TAU * q / 9.0 + r.randf() * .4
				var h := r.randf_range(.12, .5)
				k.box(Vector3(cos(a) * .7, h * .5, sin(a) * .7), Vector3(r.randf_range(.18, .42), h, .16), Color("4a4448").lerp(Color("2a262c"), r.randf()), Vector3(r.randf_range(-15, 15), rad_to_deg(-a) + 90, r.randf_range(-15, 15)))
			for q in 6: k.box(Vector3(r.randf_range(-.5, .5), .1, r.randf_range(-.5, .5)), Vector3.ONE * r.randf_range(.14, .3), Color("38323a"), Vector3(r.randf() * 80, r.randf() * 80, 0))
			k.glow = true
			for q in 5: k.box(Vector3(r.randf_range(-.6, .6), .07, r.randf_range(-.6, .6)), Vector3(.14, .06, .1), Color("c04a18"), Vector3(0, r.randf() * 90, 0))
	made[id] = k.mesh()
	return made[id]

static func _roof(k: Kit, y: float, hx: float, hz: float, h: float, col: Color, at := Vector3.ZERO) -> void:
	hz += .4
	k.solid([at + Vector3(-hx, y, -hz), at + Vector3(hx, y, -hz), at + Vector3(0, y + h, -hz), at + Vector3(-hx, y, hz), at + Vector3(hx, y, hz), at + Vector3(0, y + h, hz)], [[0, 1, 2], [3, 4, 5], [0, 2, 5, 3], [1, 2, 5, 4], [0, 1, 4, 3]], col)
