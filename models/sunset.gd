## SUNSET CLAUSE: the retirement home for mercenaries. Everything is upholstered and everything is loaded.
## Plum hulls, cream crochet, orange and magenta light. Noses to +z. text() is a small pixel font, also used by haven and beta.
const S := preload("res://models/ships.gd")
const L := preload("res://models/ledger.gd")
const H0 := Color("1a1022")
const H1 := Color("34203e")
const H2 := Color("553660")
const H3 := Color("8a6a90")
const CREAM := Color("d8c8a8")
const SKIN := Color("b08060")
const HAIR := Color("c8c4cc")
const ROSE := Color("8a3458")
const TEAL := Color("2a5a62")
const PLAID := Color("7a3a2a")
const OR := Color("c24a00")
const MG := Color("b3085a")
const AM := Color("b87800")
const HOT := Color("ffd8c0")
const FONT := {"A": "25755", "B": "65656", "C": "34443", "D": "65556", "E": "74647", "F": "74644", "G": "34553", "H": "55755", "I": "72227", "J": "11152", "K": "55655", "L": "44447", "M": "57755", "N": "65555", "O": "75557", "P": "65644", "Q": "25563", "R": "65655", "S": "34216", "T": "72222", "U": "55557", "V": "55552", "W": "55775", "X": "55255", "Y": "55222", "Z": "71247",
	"0": "75557", "1": "26227", "2": "71747", "3": "71717", "4": "55711", "5": "74717", "6": "74757", "7": "71111", "8": "75757", "9": "75717", "?": "71202", "!": "22202", ".": "00002", "_": "00007", "-": "00700", ":": "02020", "/": "11244", "%": "51245", "=": "07070", "#": "57575", "$": "36236", "<": "12421", ">": "42124"}

## Pixel letters lying on a surface, centred on x, z; h = height of a letter.
static func text(k: Kit, s: String, x: float, y: float, z: float, h: float, c: Color, thick := .05) -> void:
	var u := h / 5.0
	var x0 := x - (s.length() * 4 - 1) * u * .5
	for i in s.length():
		var g: String = FONT.get(s[i], "00000")
		for row in 5:
			var bits := int(g[row])
			var col := 0
			while col < 3:
				var n := 0
				while col + n < 3 and bits & (4 >> (col + n)): n += 1
				if n > 0: k.box(Vector3(x0 + (i * 4 + col + n * .5) * u, y, z + (row - 2) * u), Vector3(n * u, thick, u), c)
				col += maxi(1, n)

static func build(name: String) -> Node3D:
	var k := Kit.new()
	k.outline = .06
	match name:
		"gnome": _gnome(k)
		"ball": _ball(k)
		"flamingo": _flamingo(k)
		"scooter": _scooter(k)
		"knit": _knit(k)
		"coach": _coach(k)
		"mine": _mine(k)
		"tank": _tank(k)
		"tank_gun": _tank_gun(k)
		"caller": _caller(k)
		"lady_l": _lady(k, 1.0)
		"lady_r": _lady(k, -1.0)
		"chute": _chute(k)
		_: return null
	return preload("res://models/thrift.gd").lean(k.build(), 1.3)

static func gb(k: Kit, p: Vector3, s: Vector3, c: Color, rot := Vector3.ZERO) -> void: L.gb(k, p, s, c, rot)

static func pensioner(k: Kit, p: Vector3, coat: Color, s := 1.0) -> void:
	k.box(p, Vector3(.85, .5, .5) * s, coat)
	k.ball(p + Vector3(0, .42, .05) * s, Vector3(.32, .32, .32) * s, SKIN, 8, 4)
	k.ball(p + Vector3(0, .52, -.1) * s, Vector3(.36, .3, .32) * s, HAIR, 7, 3)
	gb(k, p + Vector3(0, .5, .34) * s, Vector3(.44, .12, .08) * s, OR)      # reading glasses, targeting grade

# ---------- popcorn ----------
static func _gnome(k: Kit) -> void:   # came with the lawn, left with a rocket
	k.tube(Vector3(0, -.15, -.1), .34, .4, 1.7, H1, "z", 8)
	k.cone(Vector3(0, -.15, 1.0), .4, -.5, ROSE, "z", 8)
	k.mirror = true
	k.plate([[.3, -.3], [.95, -.95], [.95, -1.2], [.3, -.95]], -.2, -.08, H2)
	gb(k, Vector3(.37, .02, 0), Vector3(.05, .06, 1.2), MG)
	k.box(Vector3(.42, .3, .15), Vector3(.2, .2, .6), TEAL, Vector3(0, -20, 0))
	k.mirror = false
	k.box(Vector3(0, .32, -.15), Vector3(.75, .5, .6), TEAL)
	k.plate([[-.36, .15], [.36, .15], [0, .95]], .42, .66, Color("e8e4e0"), .8)       # the beard points at you
	k.ball(Vector3(0, .68, .05), Vector3(.28, .26, .28), SKIN, 8, 4)
	k.cone(Vector3(0, .78, -.55), .42, -1.15, Color("a82a20"), "z", 8)
	gb(k, Vector3(0, .86, .16), Vector3(.36, .1, .08), OR)
	L.thruster(k, 0, -.15, -1.0, .3, OR)

static func _ball(k: Kit) -> void:   # number 17: old enough to fly, too old to care
	k.part("ball", Vector3.ZERO, Vector3(0, 1.6, 0))
	k.ball(Vector3.ZERO, Vector3(.95, .8, .95), Color("b04a1c"), 12, 6)
	k.tube(Vector3(0, .62, 0), .66, .6, .2, CREAM, "y", 12)
	text(k, "17", 0, .76, 0, .72, H0, .1)
	L.circle(k, 0, 0, .98, .02, .09, MG, 12, 3)
	k.mirror = true
	k.box(Vector3(1.05, 0, 0), Vector3(.35, .16, .4), H2)
	k.mirror = false

static func _flamingo(k: Kit) -> void:   # lawn ornament, no longer ornamental
	k.ball(Vector3(0, 0, -.35), Vector3(.6, .42, .9), ROSE, 9, 4)
	k.plate([[-.3, -1.0], [.3, -1.0], [0, -1.65]], .05, .2, ROSE.darkened(.25))
	k.mirror = true
	k.plate([[.35, .1], [1.35, -.55], [1.15, -1.05], [.35, -.85]], .05, .18, ROSE.darkened(.15), .9)
	S.path(k, [[.42, .12], [1.32, -.52], [1.12, -1.0]], .22, .08, OR)
	k.box(Vector3(.2, -.3, -1.55), Vector3(.08, .08, 1.3), H3)
	k.mirror = false
	var N := [[0, .3], [.34, .62], [.3, 1.0], [-.05, 1.12], [-.18, 1.42]]
	for i in N.size() - 1:
		var a := Vector3(N[i][0], .2 + i * .1, N[i][1]); var b := Vector3(N[i + 1][0], .3 + i * .1, N[i + 1][1])
		k.box((a + b) / 2, Vector3(.24, .24, (b - a).length() + .14), ROSE.lightened(.12), Vector3(0, rad_to_deg(atan2(b.x - a.x, b.z - a.z)), 0))
	k.ball(Vector3(-.18, .62, 1.45), Vector3(.26, .22, .28), ROSE.lightened(.12), 7, 4)
	k.cone(Vector3(-.18, .58, 1.85), .17, -.5, H0, "z", 6)
	gb(k, Vector3(-.18, .84, 1.45), Vector3(.3, .06, .08), HOT)

# ---------- medium ----------
static func _scooter(k: Kit) -> void:   # top speed: four. Then somebody found the other gear
	k.plate([[-.9, 1.4], [.9, 1.4], [1.05, -1.3], [-1.05, -1.3]], -.35, 0, PLAID, .92)
	k.mirror = true
	k.tube(Vector3(1.1, -.3, -1.0), .5, .5, .34, H0, "x", 9)
	k.tube(Vector3(1.0, -.3, 1.25), .4, .4, .3, H0, "x", 9)
	gb(k, Vector3(1.3, -.3, -1.0), Vector3(.06, .5, .5), MG)
	S.path(k, [[.8, 1.3], [.95, -1.2]], .04, .09, OR)
	k.box(Vector3(.62, .55, -.6), Vector3(.2, .16, 1.0), H2)
	k.tube(Vector3(.55, .35, 2.05), .13, .11, 1.3, H3, "z", 7)       # basket: shopping, two barrels
	gb(k, Vector3(.55, .35, 2.72), Vector3(.18, .18, .06), HOT)
	k.box(Vector3(.75, .75, .8), Vector3(.4, .12, .12), H0)
	L.thruster(k, .5, -.1, -1.6, .26, OR)
	k.mirror = false
	k.box(Vector3(0, .3, -.6), Vector3(1.3, .4, 1.2), H1)
	k.box(Vector3(0, .7, -1.25), Vector3(1.35, 1.1, .28), H2, Vector3(-10, 0, 0))
	k.box(Vector3(0, .45, .85), Vector3(.18, .8, .18), H3, Vector3(20, 0, 0))
	k.box(Vector3(0, .3, 1.6), Vector3(1.5, .5, .75), CREAM.darkened(.25))
	for i in 3: k.box(Vector3(-.5 + i * .5, .6, 1.6), Vector3(.4, .2, .5), [ROSE, TEAL, Color("a87a30")][i], Vector3(0, i * 20 - 20, 0))
	pensioner(k, Vector3(0, .85, -.55), TEAL, 1.25)
	k.box(Vector3(-.95, .9, -1.4), Vector3(.05, 1.6, .05), H3)
	k.plate([[-1.0, -1.4], [-1.0, -1.9], [-1.75, -1.65]], 1.6, 1.68, OR)

static func _knit(k: Kit) -> void:   # knit one, purl one, launch one
	k.ball(Vector3.ZERO, Vector3(1.05, .95, 1.05), ROSE, 11, 6)
	for i in 3: L.circle(k, 0, 0, .35 + i * .3, .98 - i * i * .1, .08, [HOT, MG, OR][i], 10, 5)
	for i in 6: k.box(Vector3(sin(i * 1.1) * .3, -.1, -1.25 - i * .42), Vector3(.95 - i * .05, .1, .44), [CREAM, TEAL][i % 2], Vector3(0, sin(i * 1.1 + 1) * 14, 0))
	k.part("needles", Vector3(0, .1, 0), Vector3(0, 2.6, 0))
	for i in 3:
		var a := 60.0 * i
		var v := Vector3(sin(deg_to_rad(a)), 0, cos(deg_to_rad(a)))
		k.tube(Vector3(0, (i - 1) * .16, 0), .1, .1, 4.0, H3, "z", 6, Vector3(0, a, 0))
		k.ball(v * 2.05 + Vector3(0, (i - 1) * .16, 0), Vector3(.24, .24, .24), AM, 7, 4)
		k.glow = true
		k.cone(-v * 2.2 + Vector3(0, (i - 1) * .16, 0), .13, .5, OR, "z", 6, Vector3(0, a, 0))
		k.glow = false

# ---------- large ----------
static func _coach(k: Kit) -> void:   # a coach trip. Lunch is not included, and neither is the way back
	k.plate([[-1.5, 3.3], [1.5, 3.3], [1.65, 2.6], [1.65, -3.2], [-1.65, -3.2], [-1.65, 2.6]], -.7, .55, Color("6a2c4a"), .95)
	k.box(Vector3(0, .62, -.1), Vector3(2.5, .2, 5.9), CREAM.darkened(.3))
	k.box(Vector3(0, .1, 3.3), Vector3(2.5, .7, .2), H0)
	gb(k, Vector3(0, .5, 3.38), Vector3(2.0, .28, .1), AM)
	text(k, "TOUR", 0, .76, 2.25, .8, H0, .08)
	k.mirror = true
	for i in 5: gb(k, Vector3(1.62, .2, 1.7 - i * 1.0), Vector3(.12, .36, .66), AM if i % 3 else OR)
	k.plate([[1.6, .9], [3.3, -.5], [3.3, -1.5], [1.6, -1.5]], -.35, -.1, H2, .92)
	S.path(k, [[1.7, .85], [3.25, -.5], [3.25, -1.45]], -.06, .1, MG)
	k.tube(Vector3(2.7, -.3, -.6), .42, .36, 1.8, H1, "z", 8)
	L.thruster(k, 2.7, -.3, -1.7, .38, OR)
	k.box(Vector3(2.0, .15, 3.0), Vector3(.12, .12, .8), H3, Vector3(0, -30, 0))
	k.box(Vector3(2.25, .2, 3.4), Vector3(.45, .5, .12), H0)
	k.tube(Vector3(1.0, -.4, 3.5), .2, .16, .7, H3, "z", 7)
	gb(k, Vector3(1.0, -.4, 3.88), Vector3(.24, .24, .06), HOT)
	L.thruster(k, .8, -.1, -3.4, .4, OR)
	k.mirror = false
	var B := [[-.6, 1.1, .9, .7, PLAID], [.5, 1.0, 1.0, .8, TEAL], [-.1, .1, 1.3, .7, H2], [-.7, -.8, .7, .9, TEAL], [.6, -.9, .9, .6, ROSE], [0, -1.9, 1.5, .8, PLAID]]
	for q in B:
		k.box(Vector3(q[0], .95, q[1]), Vector3(q[2], .5, q[3]), q[4])
		k.box(Vector3(q[0], 1.22, q[1]), Vector3(q[2] * .3, .06, .1), H0)
	k.box(Vector3(.2, 1.25, -.4), Vector3(1.1, .08, .08), H3, Vector3(0, 30, 0))      # one walking frame
	k.box(Vector3(.45, 1.25, -.05), Vector3(1.1, .08, .08), H3, Vector3(0, 30, 0))

# ---------- on the lawn ----------
static func _mine(k: Kit) -> void:   # KEEP OFF THE GRASS. It is not a request
	k.tube(Vector3(0, .25, 0), 1.0, .8, .5, H1, "y", 10)
	k.tube(Vector3(0, .55, 0), .5, .42, .2, Color("a82a20"), "y", 8)
	gb(k, Vector3(0, .7, 0), Vector3(.36, .1, .36), HOT)
	L.circle(k, 0, 0, .82, .53, .1, OR, 10)
	for i in 6: k.tube(Vector3(cos(TAU * i / 6) * .98, .3, sin(TAU * i / 6) * .98), .12, .1, .36, CREAM, "y", 6)
	k.box(Vector3(0, .9, -1.0), Vector3(.12, 1.6, .12), H3)
	k.box(Vector3(0, 1.6, -.95), Vector3(1.7, .14, .85), CREAM, Vector3(35, 0, 0))
	k.box(Vector3(0, 1.7, -.92), Vector3(1.3, .1, .16), Color("a82a20"), Vector3(35, 0, 0))

static func _tank(k: Kit) -> void:   # one tank each, says the brochure. With a doily
	k.mirror = true
	k.box(Vector3(1.2, .35, 0), Vector3(.7, .7, 3.4), H0)
	for i in 5: k.box(Vector3(1.2, .74, -1.3 + i * .65), Vector3(.72, .08, .2), H3)
	gb(k, Vector3(1.58, .5, 0), Vector3(.06, .14, 2.9), MG)
	k.mirror = false
	k.box(Vector3(0, .65, 0), Vector3(1.9, .7, 3.1), Color("5a4a34"))
	k.tube(Vector3(0, 1.04, 0), 1.25, 1.2, .1, CREAM, "y", 14)
	for i in 14: k.tube(Vector3(cos(TAU * i / 14) * 1.22, 1.03, sin(TAU * i / 14) * 1.22), .2, .2, .08, CREAM.darkened(.1), "y", 6)
	k.box(Vector3(0, 1.1, -1.5), Vector3(1.6, .5, .4), PLAID)

static func _tank_gun(k: Kit) -> void:
	k.tube(Vector3(0, .3, 0), .85, .7, .6, Color("7a6440"), "y", 9)
	k.tube(Vector3(0, .35, 1.3), .2, .18, 1.9, H3, "z", 8)
	k.tube(Vector3(0, .35, 2.2), .28, .28, .35, H0, "z", 8)
	gb(k, Vector3(0, .35, 2.4), Vector3(.24, .24, .06), HOT)
	L.circle(k, 0, 0, .66, .63, .08, OR, 10)
	pensioner(k, Vector3(0, .75, -.1), ROSE, .95)

# ---------- mini-boss: THE CALLER ----------
static func _caller(k: Kit) -> void:   # a bingo machine and the man who has never called your number
	k.plate([[-3.4, 1.6], [3.4, 1.6], [3.9, 0], [3.2, -2.9], [-3.2, -2.9], [-3.9, 0]], -1.0, -.3, H1, .95)
	k.plate([[-3.0, 1.3], [3.0, 1.3], [3.4, 0], [2.8, -2.5], [-2.8, -2.5], [-3.4, 0]], -.32, -.18, Color("6a2c4a"), .97)
	L.loop(k, [[-3.2, 1.45], [3.2, 1.45], [3.65, 0], [3.0, -2.7], [-3.0, -2.7], [-3.65, 0]], -.12, .12, MG)
	k.mirror = true
	for i in 6: gb(k, Vector3(.45 + i * .5, -.1, 1.65), Vector3(.2, .2, .1), AM if i % 2 else HOT)
	k.box(Vector3(2.55, .6, 0), Vector3(.35, 1.9, .5), Color("9a7430"))
	k.tube(Vector3(2.8, 1.0, 0), .5, .5, .2, Color("9a7430"), "x", 10)
	L.thruster(k, 1.9, -.6, -3.0, .5, OR)
	k.plate([[1.4, -2.0], [3.4, -2.4], [3.6, -3.6], [1.4, -3.4]], .3, .5, CREAM, .96)      # the score boards
	for r in 3:
		for c in 4: k.box(Vector3(1.75 + c * .45, .55, -3.15 + r * .4 - c * .05), Vector3(.32, .08, .26), H0 if (r + c) % 3 else Color("a82a20"))
	k.mirror = false
	k.box(Vector3(0, .3, -2.6), Vector3(2.0, 1.0, .9), H2)
	pensioner(k, Vector3(0, 1.0, -2.5), Color("9a7430"), 2.0)
	k.tube(Vector3(.75, 1.3, -1.75), .1, .16, .9, H0, "z", 6)
	k.ball(Vector3(.75, 1.3, -1.25), Vector3(.22, .22, .22), H3, 7, 4)
	k.part("balls", Vector3(0, 1.0, 0), Vector3(-1.5, 0, 0))
	var rng := RandomNumberGenerator.new()
	rng.seed = 88
	for i in 16:
		var a := rng.randf() * TAU
		k.ball(Vector3(rng.randf_range(-1.7, 1.7), cos(a) * rng.randf_range(.4, 1.05), sin(a) * rng.randf_range(.4, 1.05)), Vector3(.38, .38, .38), [Color("b04a1c"), CREAM, ROSE, TEAL, Color("a87a30")][i % 5], 7, 4)
	k.part("cage", Vector3(0, 1.0, 0), Vector3(.8, 0, 0))
	for i in 10:
		var a := TAU * i / 10
		k.box(Vector3(0, cos(a) * 1.65, sin(a) * 1.65), Vector3(4.7, .1, .1), Color("b89040"))
	for x in [-2.3, -.8, .8, 2.3]:
		for i in 12:
			var a := TAU * (i + .5) / 12
			k.box(Vector3(x, cos(a) * 1.65, sin(a) * 1.65), Vector3(.14, .14, .92), Color("b89040"), Vector3(rad_to_deg(a), 0, 0))

static func _lady(k: Kit, s: float) -> void:   # eighty-eight, half of it each
	var gown := Color("6a2450") if s > 0 else Color("3a2a6a")
	k.tube(Vector3(0, -.3, 0), 1.75, 1.35, .7, gown, "y", 14)
	k.tube(Vector3(0, .2, 0), 1.3, .9, .5, gown.lightened(.12), "y", 14)
	L.circle(k, 0, 0, 1.6, .06, .12, OR, 16)
	k.ball(Vector3(0, .7, .1), Vector3(.95, .5, .7), gown.lightened(.2), 9, 4)
	k.mirror = true
	k.box(Vector3(1.15, .75, .65), Vector3(.36, .36, 1.3), SKIN, Vector3(0, 28, 0))
	k.cone(Vector3(.75, 1.5, 0), .22, 1.0, CREAM, "x", 6)
	k.mirror = false
	k.ball(Vector3(0, 1.2, .25), Vector3(.5, .5, .5), SKIN, 9, 4)
	k.ball(Vector3(0, 1.4, .05), Vector3(.56, .42, .5), Color("9a7430"), 9, 4)
	gb(k, Vector3(0, 1.32, .72), Vector3(.34, .3, .14), HOT)       # the high C
	k.box(Vector3(0, .5, 1.35), Vector3(.9, .1, .9), CREAM)
	text(k, "8", 0, .6, 1.35, .75, Color("a82a20"), .1)
	k.box(Vector3(s * -2.0, -.3, 0), Vector3(1.0, .3, .6), H3)

static func _chute(k: Kit) -> void:   # balls out here. Winnings: see reverse
	k.plate([[-1.2, -1.0], [1.2, -1.0], [.8, 1.1], [-.8, 1.1]], -.4, .1, H2, .92)
	k.mirror = true
	k.box(Vector3(.85, .25, 0), Vector3(.2, .4, 2.0), Color("b89040"), Vector3(0, -9, 0))
	k.mirror = false
	for i in 3:
		k.ball(Vector3(0, .35, -.6 + i * .7), Vector3(.42, .36, .42), [ROSE, CREAM, Color("b04a1c")][i], 8, 4)
	gb(k, Vector3(0, .05, 1.12), Vector3(1.3, .3, .1), OR)
