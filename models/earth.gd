## Earth: a leased army. Plum-dark hulls, one loud colour per type, orange/red neon. Noses to +z.
const NO := Color("d04408")     # neon orange (the glow shader brightens)
const NR := Color("c81420")
const NM := Color("c01860")
const NY := Color("c08410")
const HULL := Color("2c2032")
const HULL2 := Color("493248")
const RED := Color("b03a2a")
const RED2 := Color("742430")
const CREAM := Color("d0b48c")
const STEEL := Color("75677a")
const GUN := Color("292430")
const OLIVE := Color("7a7440")
const OLIVE2 := Color("4e4c2e")
const GLASS := Color("7a3410")
const WOOD := Color("a86a38")

static func build(name: String) -> Node3D:
	var k := Kit.new()
	k.outline = 0.05
	match name:
		"drone": _drone(k)
		"dart": _dart(k)
		"paper": _paper(k)
		"wasp": _wasp(k)
		"cam": _cam(k)
		"heli": _heli(k)
		"jet": _jet(k)
		"desk": _desk(k)
		"bomber": _bomber(k)
		"blimp": _blimp(k)
		"tank": _tank(k)
		"tank_gun": _tank_gun(k)
		"aa": _aa(k)
		"aa_gun": _aa_gun(k)
		"fuel": _fuel(k)
		"barge": _barge(k)
		"boat": _boat(k)
		"boat_gun": _boat_gun(k)
		"truck": _truck(k)
		"silo": _silo(k)
		"harvester": _harvester(k)
		"hv_reel": _hv_reel(k)
		"hv_chute": _hv_chute(k)
		"severance": _severance(k)
		"sv_rotor": _sv_rotor(k)
		"sv_gun": _sv_gun(k)
		"sv_box": _sv_box(k)
		"public": _public(k)
		"gp_fan": _gp_fan(k)
		"gp_gun": _gp_gun(k)
		"gp_hangar": _gp_hangar(k)
		"gp_cigar": _gp_cigar(k)
		_: return null
	return preload("res://models/thrift.gd").lean(k.build(), 1.3)

# ---------- shared pieces ----------
static func ln(k: Kit, a: Vector3, b: Vector3, w := 0.06, col := NO) -> void:
	var d := b - a
	var l := d.length()
	if l < 0.001: return
	var dir := d / l
	var side := Vector3.UP.cross(dir).normalized() * w * 0.5 if absf(dir.y) < 0.95 else Vector3.RIGHT * w * 0.5
	var up := dir.cross(side).normalized() * 0.025
	var e := dir * w * 0.25
	var g := k.glow
	k.glow = true
	k.solid([a - side - up - e, a + side - up - e, a + side + up - e, a - side + up - e, b - side - up + e, b + side - up + e, b + side + up + e, b - side + up + e],
		[[0, 1, 2, 3], [4, 5, 6, 7], [0, 1, 5, 4], [1, 2, 6, 5], [2, 3, 7, 6], [3, 0, 4, 7]], col)
	k.glow = g

static func path(k: Kit, pts: Array, y: float, w := 0.06, col := NO) -> void:
	for i in pts.size() - 1:
		ln(k, Vector3(pts[i][0], y, pts[i][1]), Vector3(pts[i + 1][0], y, pts[i + 1][1]), w, col)

static func dot(k: Kit, p: Vector3, r := 0.08, col := NO, h := 0.06) -> void:
	var g := k.glow
	k.glow = true
	k.tube(p, r, r, h, col, "y", 8)
	k.glow = g

## Flat ring of n neon segments.
static func ring(k: Kit, p: Vector3, r: float, w := 0.07, col := NO, n := 12) -> void:
	for i in n:
		var a := TAU * i / n
		var b := TAU * (i + 1) / n
		ln(k, p + Vector3(cos(a), 0, sin(a)) * r, p + Vector3(cos(b), 0, sin(b)) * r, w, col)

## Exhaust towards -z.
static func jet(k: Kit, p: Vector3, r: float, l: float, body: Color, hot := NO) -> void:
	k.tube(p, r, r * 0.8, l, body, "z", 8)
	k.tube(p + Vector3(0, 0, -l * 0.5), r * 1.12, r * 1.12, 0.14, STEEL, "z", 8)
	k.glow = true
	k.tube(p + Vector3(0, 0, -l * 0.5 - 0.1), r * 0.4, r * 0.75, 0.2, hot, "z", 8)
	k.cone(p + Vector3(0, 0, -l * 0.5 - 0.35), r * 0.45, 0.5, Color("e8a040"), "z", 6)
	k.glow = false

## Glow-only rotor in its own spinning part (one draw call). Build last.
static func rotor(k: Kit, nm: String, p: Vector3, r: float, blades: int, spin: float, col := NO, w := 0.14) -> void:
	k.part(nm, p, Vector3(0, spin, 0))
	k.glow = true
	for i in blades:
		var a := 180.0 * i / blades
		k.box(Vector3.ZERO, Vector3(r * 2.0, 0.03, w), Color(col.r * 0.42, col.g * 0.42, col.b * 0.42 + 0.05), Vector3(0, a, 0))
		for s in [-1.0, 1.0]:
			k.box(Basis.from_euler(Vector3(0, deg_to_rad(a), 0)) * Vector3(s * r * 0.92, 0.01, 0), Vector3(r * 0.16, 0.05, w * 1.15), col, Vector3(0, a, 0))
	k.glow = false

static func barrel(k: Kit, p: Vector3, l: float, r := 0.09, tip := NO) -> void:
	k.tube(p + Vector3(0, 0, l * 0.5), r, r, l, STEEL, "z", 6)
	k.tube(p + Vector3(0, 0, l), r * 1.6, r * 1.6, r * 2.4, GUN, "z", 6)
	k.glow = true
	k.tube(p + Vector3(0, 0, l + r * 1.3), r * 0.9, r * 0.9, 0.05, tip, "z", 6)
	k.glow = false

## 3x5 pixel letters, one number of three bits per row.
const GLYPH := {
	"A": [2, 5, 7, 5, 5], "B": [6, 5, 6, 5, 6], "C": [7, 4, 4, 4, 7], "D": [6, 5, 5, 5, 6], "E": [7, 4, 6, 4, 7], "F": [7, 4, 6, 4, 4], "G": [7, 4, 5, 5, 7],
	"H": [5, 5, 7, 5, 5], "I": [7, 2, 2, 2, 7], "J": [1, 1, 1, 5, 7], "K": [5, 5, 6, 5, 5], "L": [4, 4, 4, 4, 7], "M": [5, 7, 7, 5, 5], "N": [6, 5, 5, 5, 5], "O": [7, 5, 5, 5, 7],
	"P": [7, 5, 7, 4, 4], "R": [6, 5, 6, 5, 5], "S": [7, 4, 7, 1, 7], "T": [7, 2, 2, 2, 2], "U": [5, 5, 5, 5, 7], "V": [5, 5, 5, 5, 2], "W": [5, 5, 7, 7, 5], "X": [5, 5, 2, 5, 5], "Y": [5, 5, 2, 2, 2],
	"0": [7, 5, 5, 5, 7], "1": [2, 6, 2, 2, 7], "4": [5, 5, 7, 1, 1], "5": [7, 4, 7, 1, 7], "7": [7, 1, 1, 2, 2], "9": [7, 5, 7, 1, 7], "%": [5, 1, 2, 4, 5], "+": [0, 2, 7, 2, 0], "!": [2, 2, 2, 0, 2], "$": [3, 6, 2, 3, 6], " ": [0, 0, 0, 0, 0], "-": [0, 0, 7, 0, 0]}

## Pixel letters lying flat, readable from above. px = pixel size, p = centre.
static func text(k: Kit, s: String, p: Vector3, px: float, col: Color, lit := true) -> void:
	var g := k.glow
	var mr := k.mirror
	k.mirror = false
	k.glow = lit
	var x0 := p.x - (s.length() * 4 - 1) * px * 0.5
	for i in s.length():
		var rows: Array = GLYPH.get(s[i], GLYPH[" "])
		for y in 5:
			var bits: int = rows[y]
			var x := 0
			while x < 3:
				if bits & (4 >> x):
					var n := 1
					while x + n < 3 and bits & (4 >> (x + n)): n += 1
					k.box(Vector3(x0 + (i * 4 + x + n * 0.5) * px, p.y, p.z + (y - 2) * px), Vector3(n * px, 0.05, px * 1.02), col)
					x += n
				else: x += 1
	k.glow = g
	k.mirror = mr

# ---------- popcorn ----------
static func _drone(k: Kit) -> void:
	k.plate([[-.3, .5], [.3, .5], [.44, 0], [.3, -.5], [-.3, -.5], [-.44, 0]], -.16, .16, RED, .75)
	k.plate([[-.16, .3], [.16, .3], [.2, -.3], [-.2, -.3]], .15, .24, CREAM, .8)
	for a in [45.0, -45.0]: k.box(Vector3(0, -.03, 0), Vector3(1.75, .1, .14), HULL2, Vector3(0, a, 0))
	for q in [[-.62, -.62], [.62, -.62], [-.62, .62], [.62, .62]]:
		k.tube(Vector3(q[0], .02, q[1]), .13, .1, .2, STEEL, "y", 6)
	k.glow = true
	k.ball(Vector3(0, .06, .5), Vector3(.17, .15, .15), NR, 6, 4)
	k.glow = false
	dot(k, Vector3(0, .26, -.06), .08)
	k.mirror = true
	for z in [-.62, .62]:          # rotors as a blur: four spinning parts per drone were four draw calls
		ring(k, Vector3(.62, .16, z), .4, .07, Color("8a2c06"), 8)
		k.glow = true
		k.box(Vector3(.62, .17, z), Vector3(.74, .03, .1), Color("a83406"), Vector3(0, 35.0 if z > 0 else -20.0, 0))
		k.glow = false
	k.mirror = false

static func _dart(k: Kit) -> void:
	k.plate([[0, 1.25], [.2, .4], [.24, -.85], [-.24, -.85], [-.2, .4]], -.13, .14, CREAM, .7)
	k.mirror = true
	k.plate([[.18, .45], [.95, -.75], [.9, -.98], [.2, -.7]], -.08, .03, RED, .92)
	k.plate([[.3, .05], [.7, -.62], [.3, -.6]], .02, .07, RED2, .85)
	k.box(Vector3(.2, .24, -.72), Vector3(.05, .34, .42), RED, Vector3(0, 0, -18))
	path(k, [[.26, .22], [.86, -.72]], .06, .055)
	k.mirror = false
	k.plate([[-.09, .55], [.09, .55], [.1, .1], [-.1, .1]], .1, .24, GLASS, .6)
	jet(k, Vector3(0, .02, -.85), .19, .4, HULL2)

## An unpaid invoice, folded and furious.
static func _paper(k: Kit) -> void:
	var pw := Color("dcd2c0"); var pd := Color("a89a90")
	k.mirror = true
	k.solid([Vector3(0, .02, 1.2), Vector3(.95, .16, -.8), Vector3(.1, .1, -.8), Vector3(0, -.03, -.75)], [[0, 1, 2], [0, 1, 3], [0, 2, 3], [1, 2, 3]], pw)
	k.solid([Vector3(0, .06, 1.1), Vector3(.1, .12, -.8), Vector3(0, -.42, -.7), Vector3(0, -.3, -.6)], [[0, 1, 2], [0, 1, 3], [0, 2, 3], [1, 2, 3]], pd)
	for i in 3: k.box(Vector3(.3 + i * .05, .155 + i * .006, -.18 - i * .2), Vector3(.24 + i * .1, .02, .055), Color("5a4a58"), Vector3(0, 0, 6))
	k.mirror = false
	text(k, "$", Vector3(-.42, .2, -.42), .09, NR)
	k.glow = true
	k.cone(Vector3(0, -.05, -1.0), .16, .5, NO, "z", 6)
	k.glow = false
	ln(k, Vector3(0, .1, 1.0), Vector3(0, .12, -.76), .05, NR)

static func _wasp(k: Kit) -> void:
	var y := Color("c08a20")
	k.ball(Vector3(0, 0, .3), Vector3(.4, .34, .55), y, 8, 4)
	k.ball(Vector3(0, .1, .58), Vector3(.27, .24, .32), GLASS, 7, 4)
	k.tube(Vector3(0, .04, -.55), .07, .2, 1.0, HULL2, "z", 6)
	for i in 3: k.tube(Vector3(0, .04, -.25 - i * .28), .2 - i * .035, .2 - i * .035, .1, y, "z", 6)
	k.box(Vector3(0, .22, -1.05), Vector3(.05, .42, .3), RED)
	k.box(Vector3(0, .06, -1.0), Vector3(.7, .05, .2), RED)
	k.mirror = true
	k.box(Vector3(.42, -.12, .15), Vector3(.5, .06, .24), HULL2)
	barrel(k, Vector3(.6, -.12, .1), .45, .06)
	k.mirror = false
	k.tube(Vector3(0, .38, .1), .06, .06, .22, STEEL, "y", 6)
	rotor(k, "r", Vector3(0, .5, .1), 1.05, 2, 17.0, NY, .13)

## Compliance camera: a lens in a halo.
static func _cam(k: Kit) -> void:
	k.ball(Vector3.ZERO, Vector3(.46, .36, .46), HULL2, 8, 4)
	k.tube(Vector3(0, .05, .42), .26, .32, .4, STEEL, "z", 8)
	k.glow = true
	k.tube(Vector3(0, .05, .64), .2, .2, .06, NR, "z", 8)
	k.tube(Vector3(0, .05, .68), .08, .08, .06, Color.WHITE, "z", 6)
	k.glow = false
	k.box(Vector3(-.18, .36, -.05), Vector3(.12, .1, .3), CREAM)
	dot(k, Vector3(.18, .36, -.1), .08, NR)
	k.part("halo", Vector3.ZERO, Vector3(0, 3.0, 0))
	for i in 8:
		var a := TAU * i / 8
		k.box(Vector3(cos(a) * .86, 0, sin(a) * .86), Vector3(.18, .16, .6), RED if i % 2 else HULL2, Vector3(0, -rad_to_deg(a), 0))
	ring(k, Vector3(0, .1, 0), .86, .07, NM, 8)

# ---------- medium ----------
static func _heli(k: Kit) -> void:
	k.plate([[-.45, 1.0], [-.28, 1.6], [.28, 1.6], [.45, 1.0], [.55, -.2], [.3, -.95], [-.3, -.95], [-.55, -.2]], -.4, .25, OLIVE, .78)
	k.plate([[-.26, 1.42], [.26, 1.42], [.34, .75], [-.34, .75]], .16, .42, GLASS, .7)
	k.plate([[-.3, .6], [.3, .6], [.34, -.5], [-.34, -.5]], .2, .5, OLIVE2, .75)
	k.tube(Vector3(0, .05, -1.65), .1, .26, 1.7, OLIVE, "z", 6)
	k.box(Vector3(0, .35, -2.4), Vector3(.08, .8, .5), RED, Vector3(-15, 0, 0))
	k.box(Vector3(0, .1, -2.15), Vector3(1.1, .07, .3), OLIVE2)
	k.mirror = true
	k.plate([[.45, .45], [1.35, .2], [1.35, -.2], [.45, -.3]], -.2, -.08, OLIVE2, .95)
	k.tube(Vector3(1.0, -.22, .1), .2, .2, .75, HULL2, "z", 8)
	k.glow = true
	k.tube(Vector3(1.0, -.22, .5), .15, .15, .05, NR, "z", 8)
	k.glow = false
	k.tube(Vector3(1.4, -.18, .2), .07, .1, 1.0, STEEL, "z", 6)
	jet(k, Vector3(.42, .3, -.35), .17, .7, HULL2)
	path(k, [[.42, .75], [.48, -.1], [.28, -.75]], .24, .06)
	k.mirror = false
	barrel(k, Vector3(0, -.28, 1.45), .5, .08)
	path(k, [[0, -1.0], [0, -2.1]], .3, .06)
	k.tube(Vector3(0, .6, 0), .13, .1, .3, STEEL, "y", 6)
	rotor(k, "main", Vector3(0, .78, 0), 2.05, 2, 13.0, NO, .2)
	rotor(k, "tail", Vector3(.12, .42, -2.4), .42, 1, 22.0, NO, .1)

static func _jet(k: Kit) -> void:
	k.plate([[0, 2.0], [.28, 1.1], [.42, -.4], [.36, -1.35], [-.36, -1.35], [-.42, -.4], [-.28, 1.1]], -.24, .22, RED, .72)
	k.plate([[-.13, 1.2], [.13, 1.2], [.2, .55], [-.2, .55]], .16, .4, GLASS, .6)
	k.plate([[-.18, .45], [.18, .45], [.24, -1.1], [-.24, -1.1]], .18, .34, RED2, .8)
	k.mirror = true
	k.plate([[.36, -.95], [.36, .1], [1.75, .75], [1.95, .45], [1.8, .1]], -.12, .04, RED, .95)       # forward swept
	k.plate([[.6, -.6], [.6, .0], [1.5, .45], [1.55, .15]], .03, .09, CREAM, .9)
	k.plate([[.25, 1.25], [.85, .95], [.8, .75], [.28, .8]], -.04, .05, RED2, .9)
	k.box(Vector3(.46, .34, -1.2), Vector3(.07, .62, .6), RED2, Vector3(0, 0, -24), Vector2(1, .6))
	k.tube(Vector3(1.88, -.05, .5), .05, .08, .9, STEEL, "z", 6)
	jet(k, Vector3(.3, 0, -1.35), .24, .7, HULL2)
	path(k, [[.44, .02], [1.72, .62]], .07, .07, NO)
	barrel(k, Vector3(.62, -.1, .3), .55, .07)
	k.mirror = false
	ln(k, Vector3(0, .24, 1.75), Vector3(0, .3, 1.25), .06)

## Middle management. He has jets now.
static func _desk(k: Kit) -> void:
	k.box(Vector3(0, .1, .35), Vector3(3.0, .16, 1.35), WOOD)
	k.box(Vector3(0, .19, .35), Vector3(1.5, .03, .8), HULL2)
	k.mirror = true
	k.box(Vector3(1.12, -.28, .3), Vector3(.7, .62, 1.2), WOOD.darkened(.3))
	jet(k, Vector3(1.12, -.2, -.45), .27, .6, HULL2)
	k.box(Vector3(1.12, -.25, .92), Vector3(.5, .16, .06), CREAM)
	k.box(Vector3(1.12, -.02, .92), Vector3(.5, .12, .06), CREAM)
	path(k, [[1.42, -.25], [1.42, .95], [.2, .95]], .2, .06)
	k.mirror = false
	# monitor, keyboard, paperwork, lamp, stapler gun
	k.box(Vector3(0, .5, .62), Vector3(.85, .55, .1), GUN, Vector3(-28, 0, 0))
	k.glow = true
	k.box(Vector3(0, .53, .54), Vector3(.72, .42, .03), NM, Vector3(-28, 0, 0))
	k.glow = false
	dot(k, Vector3(0, .66, .74), .12, NO, .1)
	k.box(Vector3(0, .23, .16), Vector3(.7, .06, .24), CREAM)
	k.box(Vector3(-1.0, .24, .2), Vector3(.45, .14, .6), Color("ddd4c4"), Vector3(0, 8, 0))
	k.box(Vector3(-1.02, .33, .22), Vector3(.45, .05, .6), Color("ece6da"), Vector3(0, -9, 0))
	k.box(Vector3(1.0, .28, .5), Vector3(.2, .18, .7), RED, Vector3(0, 0, 0))
	barrel(k, Vector3(1.0, .28, .85), .35, .08)
	k.tube(Vector3(.75, .3, .0), .13, .13, .2, CREAM, "y", 8)
	dot(k, Vector3(.75, .41, .0), .09, Color("5a2408"))
	# the manager: chair, shoulders, bald spot, tie
	k.box(Vector3(0, .0, -.85), Vector3(1.0, .3, .3), GUN, Vector3(12, 0, 0))
	k.box(Vector3(0, .2, -.5), Vector3(.95, .3, .42), HULL2)
	k.ball(Vector3(0, .55, -.45), Vector3(.27, .27, .27), Color("d8a080"), 8, 5)
	k.box(Vector3(0, .5, -.6), Vector3(.5, .2, .2), Color("4a3428"))
	k.box(Vector3(0, .37, -.25), Vector3(.12, .05, .22), NR)

# ---------- large ----------
static func _bomber(k: Kit) -> void:
	k.plate([[-.7, 2.4], [.7, 2.4], [.9, 1.0], [.75, -2.2], [-.75, -2.2], [-.9, 1.0]], -.6, .35, HULL2, .75)
	k.plate([[-.5, 2.2], [.5, 2.2], [.6, 1.5], [-.6, 1.5]], .25, .6, GLASS, .7)
	k.plate([[-.55, 1.2], [.55, 1.2], [.5, -1.8], [-.5, -1.8]], .3, .55, RED2, .85)
	k.mirror = true
	k.plate([[.7, 1.3], [3.3, .1], [3.4, -.6], [.7, -.7]], -.3, .06, HULL2, .95)
	k.plate([[.95, .95], [3.0, .0], [3.05, -.45], [.95, -.45]], .05, .16, RED, .94)
	k.plate([[.5, -1.6], [1.7, -2.1], [1.7, -2.5], [.5, -2.4]], -.05, .08, RED2, .94)
	k.box(Vector3(1.6, .4, -2.25), Vector3(.1, .9, .6), RED, Vector3(0, 0, -8))
	for x in [1.45, 2.5]:
		k.tube(Vector3(x, -.12, .55 - x * .22), .3, .24, 1.3, STEEL, "z", 8)
		k.glow = true
		k.tube(Vector3(x, -.12, 1.24 - x * .22), .2, .2, .06, NO, "z", 8)
		k.glow = false
		jet(k, Vector3(x, -.12, -.35 - x * .1), .22, .6, GUN)
	path(k, [[.95, 1.05], [3.2, .02], [3.2, -.5]], .19, .08)
	# hazard stripes over the bomb bay
	for i in 4: k.box(Vector3(.22, .57, .8 - i * .62), Vector3(.34, .04, .16), NY.darkened(.1), Vector3(0, 28, 0))
	k.mirror = false
	text(k, "BULK", Vector3(-2.0, .2, -.12), .1, Color("6a5638"))
	text(k, "-50%", Vector3(2.0, .2, -.12), .1, Color("6a5638"))
	k.ball(Vector3(0, .5, -1.7), Vector3(.3, .25, .3), GUN, 7, 4)
	barrel(k, Vector3(0, -.3, 2.2), .5, .1)

## Signature: advertising on a bag of hydrogen.
static func _blimp(k: Kit) -> void:
	var skin := Color("a8405a"); var skin2 := Color("7c2c4c")
	k.outline = 0.07
	k.ball(Vector3(0, 0, 0), Vector3(2.0, 1.35, 3.7), skin, 12, 8)
	k.tube(Vector3(0, 0, 3.35), .75, .3, .4, CREAM, "z", 10)
	k.mirror = true
	k.plate([[.3, -2.5], [2.1, -3.2], [2.1, -4.1], [.3, -3.6]], -.08, .08, skin2, .94)
	k.tube(Vector3(2.15, -.6, .4), .3, .24, 1.1, HULL2, "z", 8)
	k.box(Vector3(1.8, -.55, .4), Vector3(.8, .1, .3), STEEL)
	path(k, [[.6, -3.0], [1.95, -3.4], [1.95, -4.0]], .12, .08, NM)
	k.mirror = false
	k.box(Vector3(0, .9, -3.3), Vector3(.12, 1.7, 1.2), skin2, Vector3(-12, 0, 0), Vector2(1, .8))
	# ad board on top
	k.box(Vector3(0, 1.36, 0), Vector3(2.5, .14, 2.7), GUN)
	path(k, [[-1.2, -1.3], [1.2, -1.3], [1.2, 1.3], [-1.2, 1.3], [-1.2, -1.3]], 1.46, .08, NM)
	text(k, "WAR+", Vector3(0, 1.45, -.6), .145, NY)
	text(k, "1ST KILL", Vector3(0, 1.45, .25), .072, NO)
	text(k, "FREE!", Vector3(0, 1.45, .85), .1, NR)
	k.part("p1", Vector3(2.15, -.6, 1.05), Vector3(0, 0, 18))
	k.glow = true
	k.box(Vector3.ZERO, Vector3(1.3, .12, .05), NO)
	k.part("p2", Vector3(-2.15, -.6, 1.05), Vector3(0, 0, -18))
	k.box(Vector3.ZERO, Vector3(1.3, .12, .05), NO)
	k.glow = false

# ---------- ground (y 0 = the ground) ----------
static func _tank(k: Kit) -> void:
	k.mirror = true
	k.box(Vector3(.72, .25, 0), Vector3(.42, .5, 2.2), GUN)
	for i in 5: k.box(Vector3(.72, .52, -.88 + i * .44), Vector3(.44, .06, .16), STEEL)
	k.mirror = false
	k.plate([[-.6, 1.05], [.6, 1.05], [.62, -.95], [-.62, -.95]], .2, .62, OLIVE, .85)
	k.box(Vector3(0, .64, -.72), Vector3(.8, .08, .34), GUN)
	path(k, [[-.5, .92], [.5, .92]], .64, .09, NO)
	path(k, [[-.3, -.72], [.3, -.72]], .7, .09, NR)

static func _tank_gun(k: Kit) -> void:
	k.plate([[-.36, .5], [.36, .5], [.52, -.1], [.36, -.6], [-.36, -.6], [-.52, -.1]], .1, .48, OLIVE.lightened(.12), .78)
	barrel(k, Vector3(0, .28, .4), 1.15, .1)
	k.tube(Vector3(-.18, .52, -.15), .16, .14, .12, OLIVE2, "y", 8)
	dot(k, Vector3(.2, .5, -.2), .09, NR)

static func _aa(k: Kit) -> void:
	k.tube(Vector3(0, .12, 0), 1.25, 1.15, .24, Color("565060"), "y", 8)
	k.tube(Vector3(0, .34, 0), .85, .7, .25, HULL2, "y", 8)
	ring(k, Vector3(0, .26, 0), 1.0, .08, NO, 8)

static func _aa_gun(k: Kit) -> void:
	k.box(Vector3(0, .3, -.1), Vector3(.62, .5, .9), RED)
	k.box(Vector3(0, .58, -.2), Vector3(.4, .12, .5), RED2)
	k.mirror = true
	k.box(Vector3(.44, .32, 0), Vector3(.26, .34, .7), HULL2)
	barrel(k, Vector3(.44, .38, .25), .95, .07)
	k.mirror = false
	dot(k, Vector3(0, .66, -.2), .1, NY)

static func _fuel(k: Kit) -> void:
	k.plate([[-1.15, 1.0], [1.15, 1.0], [1.15, -1.0], [-1.15, -1.0]], 0, .14, Color("4e4856"), .96)
	for q in [[-.5, -.35, .52, 1.0], [.58, -.38, .44, .8], [.12, .48, .46, .7]]:
		var big: bool = q[2] > .5
		k.tube(Vector3(q[0], q[3] * .5 + .1, q[1]), q[2], q[2], q[3], RED if big else CREAM, "y", 10)
		k.tube(Vector3(q[0], q[3] + .15, q[1]), q[2] * .92, q[2] * .4, .14, RED2 if big else Color("a88c68"), "y", 10)
		dot(k, Vector3(q[0], q[3] + .25, q[1]), .13, NO)
	for x in [-.9, -.3, .3, .9]: k.box(Vector3(x, .15, .92), Vector3(.3, .05, .12), NY, Vector3(0, 30, 0))

static func _barge(k: Kit) -> void:
	k.plate([[-1.1, 1.3], [-.6, 1.75], [.6, 1.75], [1.1, 1.3], [1.1, -1.6], [-1.1, -1.6]], -.2, .3, HULL2, 1.04)
	k.plate([[-.9, 1.2], [.9, 1.2], [.9, -1.4], [-.9, -1.4]], .28, .36, STEEL)
	k.mirror = true
	for z in [.62, -.3]:
		k.tube(Vector3(.44, .72, z), .4, .4, .7, RED, "y", 9)
		k.tube(Vector3(.44, 1.1, z), .36, .2, .1, CREAM, "y", 9)
		dot(k, Vector3(.44, 1.17, z), .12, NO)
	k.mirror = false
	k.box(Vector3(0, .65, -1.15), Vector3(.9, .6, .45), CREAM)
	k.box(Vector3(0, 1.0, -1.15), Vector3(1.05, .1, .6), RED2)
	for x in [-.7, 0.0, .7]: k.box(Vector3(x, .38, 1.35), Vector3(.35, .05, .13), NY, Vector3(0, 30, 0))

static func _boat(k: Kit) -> void:
	k.plate([[0, 2.0], [.62, .9], [.7, -1.5], [-.7, -1.5], [-.62, .9]], -.25, .34, HULL2, 1.08)
	k.plate([[0, 1.75], [.5, .8], [.56, -1.35], [-.56, -1.35], [-.5, .8]], .32, .4, STEEL)
	k.box(Vector3(0, .68, -.75), Vector3(.8, .6, .85), CREAM)
	k.box(Vector3(0, .8, -.32), Vector3(.7, .2, .06), GLASS)
	k.box(Vector3(0, 1.02, -.8), Vector3(.9, .08, .95), RED)
	k.tube(Vector3(0, 1.3, -.9), .03, .03, .6, STEEL, "y", 5)
	dot(k, Vector3(0, 1.1, -.6), .1, NR)
	k.mirror = true
	path(k, [[.08, 1.8], [.56, .8], [.62, -1.35]], .43, .07)
	k.mirror = false
	k.glow = true      # wake
	k.plate([[-.5, -1.6], [.5, -1.6], [.95, -3.0], [-.95, -3.0]], -.02, .02, Color("1c3444"), 1.0)
	k.glow = false

static func _boat_gun(k: Kit) -> void:
	k.tube(Vector3(0, .16, 0), .34, .28, .3, RED, "y", 8)
	barrel(k, Vector3(0, .2, .15), .75, .08)

static func _truck(k: Kit) -> void:
	for z in [.75, -.3, -.85]: k.box(Vector3(0, .18, z), Vector3(1.05, .36, .36), GUN)
	k.box(Vector3(0, .5, .85), Vector3(.9, .5, .62), RED)
	k.box(Vector3(0, .62, 1.12), Vector3(.76, .22, .1), GLASS)
	k.box(Vector3(0, .62, -.38), Vector3(1.05, .75, 1.6), OLIVE)
	for z in [.2, -.38, -.96]: k.box(Vector3(0, 1.0, z), Vector3(1.1, .08, .14), OLIVE2)
	k.mirror = true
	k.glow = true
	k.box(Vector3(.3, .45, 1.2), Vector3(.18, .12, .06), NY)
	k.glow = false
	k.mirror = false
	text(k, "!", Vector3(0, 1.05, -.1), .1, NO)

static func _silo(k: Kit) -> void:
	k.plate([[-1.4, 1.4], [1.4, 1.4], [1.4, -1.4], [-1.4, -1.4]], 0, .2, Color("565060"), .94)
	for x in [-.62, .62]:
		for z in [-.62, .62]:
			k.tube(Vector3(x, .3, z), .5, .46, .3, HULL2, "y", 8)
			k.tube(Vector3(x, .5, z), .3, .3, .3, CREAM, "y", 8)
			k.tube(Vector3(x, .8, z), .3, .02, .36, RED, "y", 8)
	path(k, [[-1.2, -1.2], [1.2, -1.2], [1.2, 1.2], [-1.2, 1.2], [-1.2, -1.2]], .22, .1, NR)
	path(k, [[0, -1.2], [0, 1.2]], .22, .07, NR)

# ---------- mini-boss 1: the Harvester ----------
static func _harvester(k: Kit) -> void:
	var g := Color("8a9a2c"); var g2 := Color("56641e")
	k.outline = 0.08
	k.plate([[-2.4, 1.9], [2.4, 1.9], [2.6, -.5], [2.0, -3.2], [-2.0, -3.2], [-2.6, -.5]], -.9, .3, g, .9)
	k.plate([[-1.9, .3], [1.9, .3], [1.8, -2.4], [-1.8, -2.4]], .25, 1.0, g2, .88)
	k.glow = true
	k.plate([[-1.4, .0], [1.4, .0], [1.35, -2.0], [-1.35, -2.0]], .98, 1.08, Color("9a6408"), .94)       # the grain (ammunition)
	k.glow = false
	for i in 5: k.box(Vector3(0, 1.1, -.25 - i * .4), Vector3(2.7, .07, .08), g2)
	k.plate([[-.8, 1.8], [.8, 1.8], [.9, .55], [-.9, .55]], .25, 1.15, CREAM, .85)          # cab
	k.plate([[-.62, 1.72], [.62, 1.72], [.66, 1.0], [-.66, 1.0]], .8, 1.22, GLASS, .9)
	dot(k, Vector3(0, 1.22, .75), .2, NR, .16)
	k.mirror = true
	k.box(Vector3(2.0, -.35, 2.5), Vector3(.35, .4, 2.0), STEEL, Vector3(0, 6, 0))            # arms to the reel
	k.tube(Vector3(2.95, -.3, .5), 1.05, 1.05, .8, GUN, "x", 12)                             # wheels
	k.tube(Vector3(3.38, -.3, .5), .5, .5, .1, NY.darkened(.1), "x", 8)
	for i in 7: k.box(Vector3(2.95, .74 - absf(i - 3) * .1, .5 + (i - 3) * .27), Vector3(.86, .1, .1), STEEL)
	k.tube(Vector3(2.7, -.3, -2.1), .65, .65, .6, GUN, "x", 10)
	jet(k, Vector3(1.0, 0, -3.3), .45, .8, HULL2)
	path(k, [[2.35, 1.6], [2.42, -.5], [1.9, -2.9], [.4, -2.9]], .32, .1, NO)
	k.box(Vector3(1.4, .5, 1.0), Vector3(.5, .3, 1.1), g2)
	k.mirror = false
	text(k, "SUBSIDISED", Vector3(0, .34, -2.75), .085, Color("6a5638"))

static func _hv_reel(k: Kit) -> void:
	k.outline = 0.06
	k.mirror = true
	k.box(Vector3(4.3, 0, -.2), Vector3(.25, 1.3, 1.6), Color("8a9a2c"))
	path(k, [[4.3, -.9], [4.3, .55]], .68, .1)
	for i in 8: k.tube(Vector3(.3 + i * .54, -.3, 1.15), .13, .0, .7, STEEL, "z", 5)
	k.mirror = false
	k.box(Vector3(0, -.45, .5), Vector3(8.6, .25, .8), GUN)
	k.part("reel", Vector3(0, .05, 0), Vector3(7, 0, 0))
	k.tube(Vector3.ZERO, .22, .22, 8.4, STEEL, "x", 6)
	for i in 5:
		var a := TAU * i / 5
		k.box(Vector3(0, cos(a) * .8, sin(a) * .8), Vector3(8.3, .12, .2), RED, Vector3(rad_to_deg(a), 0, 0))
		for x in [-3.6, -1.2, 1.2, 3.6]: k.box(Vector3(x, cos(a) * .42, sin(a) * .42), Vector3(.1, .8, .1), STEEL, Vector3(rad_to_deg(a), 0, 0))
		ln(k, Vector3(-4.0, cos(a) * .9, sin(a) * .9), Vector3(4.0, cos(a) * .9, sin(a) * .9), .09, NO)

static func _hv_chute(k: Kit) -> void:
	k.tube(Vector3(0, .1, 0), .7, .6, .5, Color("56641e"), "y", 8)
	k.box(Vector3(0, .45, .2), Vector3(.7, .5, 1.1), Color("8a9a2c"))
	k.tube(Vector3(0, .5, 1.1), .26, .36, 1.3, STEEL, "z", 8)
	k.glow = true
	k.tube(Vector3(0, .5, 1.78), .27, .27, .06, NY, "z", 8)
	k.glow = false
	dot(k, Vector3(0, .74, .0), .16, NR)

# ---------- mini-boss 2: the Severance Package ----------
static func _severance(k: Kit) -> void:
	k.outline = 0.08
	k.plate([[-.9, 3.6], [.9, 3.6], [1.5, 2.2], [1.4, -2.4], [.6, -4.2], [-.6, -4.2], [-1.4, -2.4], [-1.5, 2.2]], -.8, .5, HULL2, .82)
	k.plate([[-.75, 3.35], [.75, 3.35], [1.05, 2.3], [-1.05, 2.3]], .35, .85, GLASS, .75)
	k.plate([[-.8, -1.6], [.8, -1.6], [.4, -3.8], [-.4, -3.8]], .4, .8, RED2, .8)
	k.box(Vector3(0, 1.1, -3.9), Vector3(.18, 1.7, 1.1), RED, Vector3(-14, 0, 0))
	k.box(Vector3(0, .3, -4.0), Vector3(3.6, .14, .7), RED)
	k.mirror = true
	k.plate([[1.2, 1.3], [4.6, .9], [4.6, -.6], [1.2, -1.1]], -.2, .15, HULL2, .95)
	k.plate([[1.5, .95], [4.2, .65], [4.2, -.25], [1.5, -.7]], .12, .26, RED, .95)
	path(k, [[1.3, 1.15], [4.5, .75]], .3, .1)
	path(k, [[1.0, 2.2], [1.05, -2.2], [.45, -3.9]], .55, .09)
	k.tube(Vector3(4.6, -.1, .1), .75, .6, 2.6, GUN, "z", 8)
	jet(k, Vector3(4.6, -.1, -1.4), .5, .7, HULL2)
	k.box(Vector3(2.4, -.4, .9), Vector3(.7, .4, 1.4), STEEL)
	k.glow = true
	for x in [2.2, 2.6]: k.tube(Vector3(x, -.4, 1.62), .13, .13, .06, NR, "z", 7)
	k.glow = false
	k.mirror = false
	text(k, "HR", Vector3(0, .84, -2.6), .16, Color("6a5638"))

static func _sv_rotor(k: Kit) -> void:
	k.outline = 0.07
	k.tube(Vector3(0, .5, 0), .55, .35, .6, STEEL, "y", 8)
	dot(k, Vector3(0, .84, 0), .24, NR, .12)
	k.part("blades", Vector3(0, .75, 0), Vector3(0, 7.0, 0))
	for i in 3:
		k.box(Vector3.ZERO, Vector3(6.4, .09, .42), HULL, Vector3(0, i * 60.0, 0))
		var b := Basis.from_euler(Vector3(0, deg_to_rad(i * 60.0), 0))
		for s in [-1.0, 1.0]:
			ln(k, b * Vector3(s * .6, .07, 0), b * Vector3(s * 3.1, .07, 0), .12, NO)

static func _sv_gun(k: Kit) -> void:
	k.ball(Vector3(0, .1, 0), Vector3(.62, .5, .62), RED, 8, 4)
	k.mirror = true
	barrel(k, Vector3(.22, .15, .35), .9, .11)
	k.mirror = false
	dot(k, Vector3(0, .6, -.1), .16, NY)

static func _sv_box(k: Kit) -> void:
	var bow := Color("d8307c")
	k.outline = 0.07
	k.box(Vector3(0, .35, 0), Vector3(2.2, 1.2, 2.2), Color("b98a58"))
	k.box(Vector3(0, .97, 0), Vector3(.4, .06, 2.24), bow)
	k.box(Vector3(0, .97, 0), Vector3(2.24, .06, .4), bow)
	k.mirror = true
	k.plate([[0, 0], [.75, -.55], [.95, 0], [.75, .4]], .98, 1.25, bow, .7)
	k.box(Vector3(.35, 1.02, .6), Vector3(.24, .06, .8), bow, Vector3(0, 25, 0))
	k.mirror = false
	k.ball(Vector3(0, 1.15, 0), Vector3(.24, .2, .24), NM, 7, 4)
	k.mirror = true      # straps up to the nose of the aircraft
	k.box(Vector3(.75, .3, -1.6), Vector3(.14, .14, 1.3), STEEL, Vector3(0, -12, 0))
	ln(k, Vector3(.75, .42, -2.1), Vector3(.85, .42, -1.1), .08, NM)
	k.mirror = false

# ---------- chapter boss: THE GENERAL PUBLIC ----------
## A flying carrier whose bridge is an enormous general's cap. With moustache. The cigar is a separate budget item.
static func _public(k: Kit) -> void:
	var deck := Color("3a3040"); var deck2 := Color("51435a"); var cap := Color("6e7440"); var cap2 := Color("4a5030"); var gold := Color("d8a030")
	k.outline = 0.09
	# keel and main deck
	k.plate([[-3.6, -5.2], [3.6, -5.2], [5.0, -2.5], [5.0, 1.5], [3.4, 4.4], [-3.4, 4.4], [-5.0, 1.5], [-5.0, -2.5]], -1.5, -.35, HULL, 1.02)
	k.plate([[-3.4, -4.9], [3.4, -4.9], [4.7, -2.4], [4.7, 1.4], [3.2, 4.0], [-3.2, 4.0], [-4.7, 1.4], [-4.7, -2.4]], -.4, -.1, deck2, .98)
	k.mirror = true
	# flight decks
	k.plate([[4.3, -4.7], [7.3, -4.1], [7.6, 3.6], [6.4, 5.4], [4.6, 4.4]], -1.1, -.3, HULL, 1.02)
	k.plate([[4.5, -4.4], [7.1, -3.9], [7.35, 3.5], [6.3, 5.1], [4.75, 4.2]], -.32, -.15, deck, .98)
	for i in 5: k.box(Vector3(5.95, -.12, -3.4 + i * 1.75), Vector3(.14, .05, .9), CREAM)
	path(k, [[4.75, -4.1], [4.95, 3.9]], -.11, .1, NO)
	path(k, [[6.9, -3.7], [7.12, 3.4], [6.25, 4.8]], -.11, .1, NO)
	# parked jets
	for z in [-.4, 1.0]:
		k.plate([[6.6, z + .5], [7.0, z - .3], [6.6, z - .1], [6.2, z - .3]], -.1, .08, RED, .8)
	# outriggers to the fans
	k.box(Vector3(8.0, -.7, -1.7), Vector3(2.4, .4, .5), STEEL, Vector3(0, -12, 0))
	k.box(Vector3(8.0, -.7, .5), Vector3(2.4, .4, .5), STEEL, Vector3(0, 12, 0))
	# aft towers and chimneys
	k.plate([[1.8, -2.9], [3.8, -2.6], [3.6, -4.4], [1.8, -4.6]], -.1, .7, deck, .85)
	k.tube(Vector3(2.7, 1.0, -3.6), .5, .42, 1.0, GUN, "y", 8)
	dot(k, Vector3(2.7, 1.5, -3.6), .32, NO, .08)
	k.box(Vector3(3.9, .1, -1.2), Vector3(.9, .5, 1.3), HULL2)
	k.box(Vector3(3.9, .1, .3), Vector3(.9, .4, 1.0), HULL2)
	for i in 3: dot(k, Vector3(3.9, .4, -1.6 + i * .42), .12, NY)
	jet(k, Vector3(1.4, -.7, -5.4), .75, 1.0, HULL2)
	jet(k, Vector3(5.8, -.7, -4.8), .6, .9, HULL2)
	path(k, [[2.6, -2.2], [4.5, -2.2]], -.07, .1, NM)
	path(k, [[2.7, 3.7], [4.3, 1.3]], -.07, .1, NM)
	k.mirror = false
	text(k, "SMILE", Vector3(0, -.05, -4.3), .16, Color("6a5638"))
	# medals along the bow
	for i in 5:
		k.box(Vector3(-1.9 + i * .95, -.02, 4.2), Vector3(.5, .08, .34), [RED, NY, Color("4a5a8a"), RED, NY][i])
	# THE CAP: band, crown, badge, visor
	k.tube(Vector3(0, .35, -.4), 2.05, 1.95, .9, RED, "y", 14)
	k.tube(Vector3(0, .95, -.55), 1.95, 2.75, .7, cap, "y", 14)
	k.tube(Vector3(0, 1.42, -.6), 2.75, 2.2, .3, cap, "y", 14)
	k.tube(Vector3(0, 1.6, -.65), 1.9, 1.7, .12, cap2, "y", 14)
	k.plate([[-2.0, .7], [2.0, .7], [1.7, 1.9], [.8, 2.5], [-.8, 2.5], [-1.7, 1.9]], .1, .42, GUN, .92)
	path(k, [[-1.75, 1.7], [-.8, 2.3], [.8, 2.3], [1.75, 1.7]], .46, .12, NY)
	k.ball(Vector3(0, 1.45, 1.2), Vector3(.62, .4, .5), gold, 8, 4)
	for a in [0.0, 60.0, 120.0]: k.box(Vector3(0, 1.72, 1.2), Vector3(1.0, .06, .16), gold.lightened(.2), Vector3(0, a, 0))
	dot(k, Vector3(0, 1.88, 1.2), .2, NR, .1)
	ring(k, Vector3(0, 1.6, -.6), 2.25, .1, NO, 14)
	# eyes below the visor, nose, moustache
	k.mirror = true
	k.glow = true
	k.box(Vector3(.8, .1, 2.65), Vector3(.7, .3, .2), NR, Vector3(0, 12, 0))
	k.glow = false
	var hair := Color("dcd4cc")
	k.plate([[.1, 2.95], [1.4, 2.8], [2.2, 3.1], [2.2, 4.0], [1.0, 4.0], [.1, 3.6]], .05, .55, hair, .8)
	k.plate([[2.0, 3.1], [3.1, 2.4], [3.1, 3.3], [2.2, 4.0]], .05, .5, hair, .8)
	k.box(Vector3(1.4, .56, 3.4), Vector3(1.6, .06, .1), Color("a89ca0"), Vector3(0, -8, 0))
	k.mirror = false
	k.ball(Vector3(0, .35, 2.85), Vector3(.5, .45, .45), Color("d09878"), 8, 4)
	k.part("radar", Vector3(0, 1.75, -1.6), Vector3(0, 1.6, 0))
	k.box(Vector3(0, .25, 0), Vector3(1.7, .35, .14), STEEL)
	ln(k, Vector3(-.8, .45, 0), Vector3(.8, .45, 0), .08, NR)

static func _gp_fan(k: Kit) -> void:
	k.outline = 0.08
	for i in 12:
		var a := TAU * i / 12
		k.box(Vector3(cos(a) * 1.95, 0, sin(a) * 1.95), Vector3(.35, .8, 1.08), HULL2 if i % 3 else RED, Vector3(0, -rad_to_deg(a), 0))
	ring(k, Vector3(0, .44, 0), 1.95, .12, NO, 12)
	k.box(Vector3(0, -.2, 0), Vector3(3.6, .16, .24), STEEL)
	k.box(Vector3(0, -.2, 0), Vector3(.24, .16, 3.6), STEEL)
	k.tube(Vector3(0, .1, 0), .45, .35, .6, RED2, "y", 8)
	dot(k, Vector3(0, .44, 0), .22, NR, .1)
	k.part("blades", Vector3(0, .12, 0), Vector3(0, 11.0, 0))
	for i in 3: k.box(Vector3.ZERO, Vector3(3.4, .08, .4), CREAM.darkened(.35), Vector3(10, i * 60.0, 0))

static func _gp_gun(k: Kit) -> void:
	k.outline = 0.07
	k.tube(Vector3(0, .1, 0), .95, .8, .4, GUN, "y", 10)
	k.plate([[-.55, .7], [.55, .7], [.75, -.2], [.5, -.85], [-.5, -.85], [-.75, -.2]], .25, .8, RED, .78)
	k.mirror = true
	barrel(k, Vector3(.28, .5, .5), 1.3, .13)
	path(k, [[.42, .5], [.55, -.2], [.36, -.65]], .82, .08)
	k.mirror = false
	dot(k, Vector3(0, .84, -.2), .18, NY)

static func _gp_hangar(k: Kit) -> void:
	k.outline = 0.07
	k.box(Vector3(0, .1, 0), Vector3(2.0, .8, 2.1), HULL2)
	for i in 4: k.box(Vector3(0, .53, -.78 + i * .5), Vector3(1.8, .1, .2), RED2)
	k.glow = true
	k.box(Vector3(0, .05, 1.06), Vector3(1.5, .45, .05), NO)
	k.glow = false
	k.mirror = true
	k.tube(Vector3(.75, .62, .5), .17, .17, .9, STEEL, "z", 7)
	k.glow = true
	k.tube(Vector3(.75, .62, .98), .11, .11, .05, NR, "z", 6)
	k.glow = false
	k.mirror = false
	path(k, [[-.95, -.95], [.95, -.95], [.95, .95], [-.95, .95], [-.95, -.95]], .54, .09)

static func _gp_cigar(k: Kit) -> void:
	k.outline = 0.08
	k.tube(Vector3(0, 0, -.2), .42, .5, 2.4, Color("7a4a2a"), "z", 9)
	k.tube(Vector3(0, 0, -.7), .5, .53, .35, NY, "z", 9)
	k.tube(Vector3(0, 0, 1.0), .52, .46, .3, Color("8a8288"), "z", 9)
	k.glow = true
	k.tube(Vector3(0, 0, 1.2), .42, .3, .2, NR, "z", 9)
	k.tube(Vector3(0, 0, 1.33), .2, .1, .12, Color("f0c060"), "z", 7)
	k.glow = false
	ring(k, Vector3(0, .5, -.7), .2, .07, NR, 6)
