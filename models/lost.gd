extends RefCounted
## LOST & FOUND: everything that was ever left on a train, armed. Leather, wool and wire; orange tags, red light. Noses to +z.
## Pieces for the scenery (terrain/lost.gd) are in piece().
const S := preload("res://models/ships.gd")
const L := preload("res://models/ledger.gd")
const LEAN := preload("res://models/thrift.gd")
const DARK := Color("241a1c")
const LEATHER := Color("7a4326")
const LEATHER2 := Color("a0622e")
const STRAP := Color("3a2219")
const BRASS := Color("c09040")
const STEEL := Color("8b8792")
const GREY := Color("4b4652")
const CREAM := Color("e2d3b4")
const WOOL := Color("b8324a")
const WOOL2 := Color("e6cfae")
const PLUM := Color("5b2a55")
const OR := Color("c24a00")
const RD := Color("c00824")
const MG := Color("b3085a")
const AM := Color("b87800")
const HOT := Color("ffd8c0")

static func build(name: String) -> Node3D:
	var k := Kit.new()
	k.outline = .06
	match name:
		"case": _case(k)
		"umbrella": _umbrella(k)
		"sock": _sock(k)
		"washer": _washer(k)
		"trunk": _trunk(k)
		"bag": _bag(k)
		"xray": _xray(k)
		"xray_gun": _xray_gun(k)
		"right": _right(k)
		"right_eye": _right_eye(k)
		"right_needle_l": _needle(k, -1.0)
		"right_needle_r": _needle(k, 1.0)
		"right_yarn": _yarn(k)
		_: return null
	return LEAN.lean(k.build(), 1.3)

static func gb(k: Kit, p: Vector3, s: Vector3, c: Color, rot := Vector3.ZERO) -> void: L.gb(k, p, s, c, rot)

# ---------- popcorn ----------
static func _case(k: Kit) -> void:       # a cabin bag with somewhere to be
	k.box(Vector3(0, 0, 0), Vector3(1.75, .6, 1.25), LEATHER2)
	k.box(Vector3(0, .02, 0), Vector3(1.85, .12, 1.35), BRASS)
	k.mirror = true
	k.box(Vector3(.5, .02, 0), Vector3(.18, .68, 1.32), STRAP)
	k.plate([[.9, .3], [1.7, -.45], [1.6, -.75], [.9, -.45]], -.05, .07, STRAP)      # little wings: airline stickers
	S.path(k, [[.95, .24], [1.66, -.5]], .1, .08, OR)
	k.tube(Vector3(.62, -.1, -.76), .17, .17, .14, DARK, "x", 8)
	k.box(Vector3(.3, .1, .82), Vector3(.1, .14, .4), DARK)
	k.mirror = false
	k.box(Vector3(0, .1, 1.0), Vector3(.7, .16, .14), DARK)
	k.box(Vector3(.05, .34, -.1), Vector3(.62, .05, .5), CREAM, Vector3(0, 14, 0))
	gb(k, Vector3(.05, .38, -.1), Vector3(.42, .03, .1), RD, Vector3(0, 14, 0))
	L.thruster(k, 0, 0, -.8, .22, OR)

static func _umbrella(k: Kit) -> void:   # open indoors, as a policy
	k.tube(Vector3(0, -.2, .75), .07, .07, 1.3, DARK, "z", 6)
	k.ball(Vector3(0, -.1, 0), Vector3(.4, .34, .4), GREY, 8, 4)
	gb(k, Vector3(0, -.1, 1.4), Vector3(.16, .1, .12), HOT)
	k.part("canopy", Vector3(0, .2, 0), Vector3(0, 3.2, 0))
	for i in 8:
		var a := TAU * i / 8; var b := TAU * (i + 1) / 8
		var p := Vector3(cos(a) * 1.35, 0, sin(a) * 1.35); var q := Vector3(cos(b) * 1.35, 0, sin(b) * 1.35)
		var top := Vector3(0, .62, 0); var low := Vector3(0, .1, 0)
		k.solid([p, q, top, low], [[0, 1, 2], [0, 1, 3], [1, 2, 3], [0, 2, 3]], WOOL if i % 2 else CREAM)
		k.ball(p, Vector3(.09, .09, .09), DARK, 5, 3)
	L.circle(k, 0, 0, 1.36, .02, .07, OR, 8)
	k.cone(Vector3(0, .78, 0), .1, .4, BRASS, "y", 6, Vector3(180, 0, 0))

static func _sock(k: Kit) -> void:       # half a pair and furious
	k.box(Vector3(0, 0, -.55), Vector3(.8, .5, 1.3), WOOL)
	k.box(Vector3(0, .02, -.95), Vector3(.86, .52, .22), WOOL2)
	k.box(Vector3(0, .02, -.45), Vector3(.86, .52, .2), WOOL2)
	k.ball(Vector3(0, 0, .25), Vector3(.52, .4, .6), WOOL, 8, 4)
	k.box(Vector3(0, 0, -1.25), Vector3(1.0, .58, .3), WOOL2)
	k.ball(Vector3(0, .0, .72), Vector3(.45, .34, .42), WOOL2, 8, 4)
	gb(k, Vector3(0, -.02, 1.05), Vector3(.5, .12, .14), RD)
	k.mirror = true
	k.ball(Vector3(.24, .42, .38), Vector3(.2, .16, .2), CREAM, 7, 4)
	k.ball(Vector3(.24, .55, .44), Vector3(.09, .07, .09), DARK, 5, 3)
	k.mirror = false
	for i in 4: k.box(Vector3(sin(i * 1.7) * .16, 0, -1.55 - i * .25), Vector3(.1, .08, .32), WOOL, Vector3(0, cos(i * 1.7) * 34, 0))
	gb(k, Vector3(0, -.12, -1.6), Vector3(.34, .06, .5), OR)

# ---------- medium ----------
static func _washer(k: Kit) -> void:     # where the socks go. It has been asked about this. It fired.
	k.box(Vector3(0, -.15, 0), Vector3(2.7, .9, 2.7), Color("8f8c98"))
	k.box(Vector3(0, .33, -1.02), Vector3(2.7, .14, .6), GREY)
	for i in 3: k.tube(Vector3(-.95 + i * .42, .44, -1.02), .14, .12, .12, CREAM, "y", 8)
	gb(k, Vector3(.7, .42, -1.02), Vector3(.85, .05, .26), RD)
	k.tube(Vector3(0, .34, .28), 1.05, 1.05, .16, DARK, "y", 16)
	L.circle(k, 0, .28, 1.08, .45, .1, OR, 16)
	k.mirror = true
	k.box(Vector3(1.55, -.2, -.1), Vector3(.45, .5, 1.5), GREY)
	k.tube(Vector3(1.55, -.15, .9), .12, .16, .7, DARK, "z", 7)
	gb(k, Vector3(1.55, .08, -.1), Vector3(.1, .05, 1.2), MG)
	L.thruster(k, .8, -.1, -1.45, .26, OR)
	k.mirror = false
	k.part("drum", Vector3(0, .5, .28), Vector3(0, -5.0, 0))
	k.tube(Vector3.ZERO, .85, .85, .06, Color("33405e"), "y", 14)
	for i in 5:
		var a := TAU * i / 5
		k.box(Vector3(cos(a) * .48, .07, sin(a) * .48), Vector3(.62, .1, .24), [WOOL, CREAM, AM, WOOL, PLUM][i], Vector3(0, -rad_to_deg(a) + 50, 0))
	gb(k, Vector3(0, .1, 0), Vector3(.22, .06, .22), HOT, Vector3(0, 45, 0))

# ---------- large ----------
static func _trunk(k: Kit) -> void:      # oversized item. It came with a surcharge and a crew
	k.box(Vector3(0, -.1, 0), Vector3(5.4, 1.3, 3.4), LEATHER)
	k.box(Vector3(0, .62, 0), Vector3(5.1, .2, 3.1), LEATHER.lightened(.07))
	k.box(Vector3(0, .1, 0), Vector3(5.6, .2, 3.6), BRASS)
	for x in [-1.7, 0.0, 1.7]: k.box(Vector3(x, .02, 0), Vector3(.34, 1.62, 3.56), STRAP)
	for x in [-1.7, 1.7]: k.box(Vector3(x, .87, .5), Vector3(.5, .1, .42), BRASS)
	k.mirror = true
	for z in [-1.6, 1.6]: k.box(Vector3(2.55, .1, z), Vector3(.62, 1.5, .5), BRASS)
	k.box(Vector3(3.05, .1, 0), Vector3(.5, .3, 1.2), DARK)
	k.tube(Vector3(3.15, -.25, .5), .34, .34, 1.7, GREY, "z", 8)
	k.glow = true
	k.tube(Vector3(3.15, -.25, 1.38), .24, .24, .06, RD, "z", 8)
	k.glow = false
	L.thruster(k, 1.5, -.1, -1.8, .4, OR)
	S.path(k, [[2.25, -1.3], [2.25, 1.3], [1.95, 1.3]], .76, .08, MG)
	k.mirror = false
	# stickers from places that deny everything
	k.box(Vector3(-.85, .75, -.5), Vector3(.95, .05, .7), CREAM, Vector3(0, 12, 0))
	gb(k, Vector3(-.85, .8, -.5), Vector3(.6, .03, .14), RD, Vector3(0, 12, 0))
	k.tube(Vector3(.85, .75, -.6), .5, .5, .06, Color("a8551e"), "y", 12)
	k.box(Vector3(.85, .8, -.6), Vector3(.16, .04, .6), CREAM)
	k.box(Vector3(.8, .75, .65), Vector3(.9, .05, .55), WOOL, Vector3(0, -9, 0))
	k.tube(Vector3(-.85, .76, .65), .42, .42, .06, AM, "y", 3)
	k.box(Vector3(0, .1, 1.95), Vector3(2.4, .7, .5), DARK)      # the lock is a gun port
	gb(k, Vector3(0, .1, 2.22), Vector3(1.9, .2, .06), HOT)

# ---------- ground ----------
static func _bag(k: Kit) -> void:        # unattended. Please stand near it
	k.tube(Vector3(0, .62, 0), .75, .62, 2.3, Color("8a2c26"), "x", 9)
	k.mirror = true
	k.tube(Vector3(.62, .62, 0), .78, .78, .2, STRAP, "x", 9)
	k.tube(Vector3(1.2, .62, 0), .52, .4, .2, DARK, "x", 9)
	k.mirror = false
	k.box(Vector3(0, 1.36, 0), Vector3(1.4, .14, .2), DARK)
	k.box(Vector3(0, 1.34, .32), Vector3(.7, .12, .4), DARK)
	gb(k, Vector3(0, 1.42, .32), Vector3(.52, .06, .22), OR)       # a timer; surely an alarm clock
	k.box(Vector3(.25, .1, 1.2), Vector3(.6, .06, .9), CREAM, Vector3(0, 22, 0))
	L.circle(k, 0, 0, 1.75, .08, .12, RD, 14, 2)

static func _xray(k: Kit) -> void:       # a scanner that has selected you, randomly, again
	k.box(Vector3(0, .25, 0), Vector3(2.9, .5, 2.2), GREY)
	k.box(Vector3(0, .53, 0), Vector3(1.1, .08, 2.9), DARK)
	k.mirror = true
	k.box(Vector3(1.15, .75, 0), Vector3(.5, .7, 2.0), Color("6d6874"))
	gb(k, Vector3(1.15, 1.13, 0), Vector3(.12, .05, 1.7), RD)
	k.box(Vector3(1.5, .15, 1.0), Vector3(.5, .3, .5), DARK)
	k.mirror = false

static func _xray_gun(k: Kit) -> void:
	k.tube(Vector3(0, .5, 0), .78, .66, .5, Color("a8662c"), "y", 10)
	k.box(Vector3(0, .62, .75), Vector3(.62, .4, 1.1), DARK)
	k.box(Vector3(0, .66, 1.32), Vector3(.95, .5, .2), STEEL)
	gb(k, Vector3(0, .66, 1.45), Vector3(.7, .22, .06), HOT)
	L.circle(k, 0, 0, .5, .78, .09, OR, 10)

# ---------- the right sock ----------
static func _right(k: Kit) -> void:      # everything left. This one was right all along
	var w := WOOL.darkened(.12)
	for i in 6:                              # the leg, ribbed, coming down the screen
		var z := -4.3 + i * .92
		k.box(Vector3(sin(i * .9) * .25, 0, z), Vector3(3.5, 1.5, .96), w if i % 2 else WOOL2.darkened(.1))
	k.box(Vector3(0, 0, -4.95), Vector3(4.2, 1.7, .8), PLUM)
	for i in 8: k.box(Vector3(-1.75 + i * .5, .1, -4.95), Vector3(.14, 1.75, .84), PLUM.lightened(.12))
	k.ball(Vector3(0, .1, 1.5), Vector3(2.5, 1.25, 2.3), w, 12, 6)
	k.ball(Vector3(0, .0, 3.1), Vector3(1.95, .95, 1.35), WOOL2.darkened(.05), 12, 5)
	k.plate([[-1.5, 3.5], [1.5, 3.5], [.9, 4.5], [-.9, 4.5]], -.2, .25, DARK, .9)          # mouth
	for i in 5: k.cone(Vector3(-.9 + i * .45, .3, 4.0 - absf(i - 2) * .12), .2, .55, CREAM, "z", 4, Vector3(0, 180, 0))
	gb(k, Vector3(0, .28, 3.62), Vector3(2.2, .06, .16), RD)
	k.box(Vector3(-1.2, .9, -1.6), Vector3(1.1, .14, 1.0), Color("7a7440"), Vector3(0, 12, 0))      # a patch by Nanny
	for i in 4: k.box(Vector3(-1.75 + i * .36, 1.0, -1.05 - i * .02), Vector3(.08, .08, .34), CREAM, Vector3(0, 12, 0))
	for i in 4: k.box(Vector3(-1.6 + i * .36, 1.0, -2.1 - i * .02), Vector3(.08, .08, .34), CREAM, Vector3(0, 12, 0))
	k.mirror = true
	k.box(Vector3(1.05, 1.2, .72), Vector3(1.1, .22, .26), DARK, Vector3(0, 24, 0))      # eyebrows
	S.path(k, [[1.55, -4.4], [1.55, -1.2], [2.1, .2]], .84, .1, MG)
	k.mirror = false
	L.thruster(k, -1.0, 0, -5.5, .5, OR)
	L.thruster(k, 1.0, 0, -5.5, .5, OR)

static func _right_eye(k: Kit) -> void:  # a button, sewn on in anger
	k.tube(Vector3.ZERO, .85, .78, .3, Color("c9a24a"), "y", 14)
	k.tube(Vector3(0, .16, 0), .6, .6, .06, DARK, "y", 12)
	L.circle(k, 0, 0, .7, .2, .08, OR, 12)
	k.mirror = true
	for z in [-.18, .18]: gb(k, Vector3(.18, .22, z), Vector3(.16, .06, .16), RD)
	k.mirror = false
	gb(k, Vector3(0, .24, 0), Vector3(.5, .04, .08), HOT, Vector3(0, 45, 0))
	gb(k, Vector3(0, .24, 0), Vector3(.5, .04, .08), HOT, Vector3(0, -45, 0))
	k.tube(Vector3(0, .05, .85), .14, .18, .4, DARK, "z", 7)

static func _needle(k: Kit, s: float) -> void:   # knitting needle, calibre 9
	var r := Vector3(0, s * 14, 0)
	var b := Basis.from_euler(r * PI / 180.0)
	k.tube(b * Vector3(0, 0, .2), .24, .2, 5.0, STEEL, "z", 8, r)
	k.tube(b * Vector3(0, 0, 3.1), .2, .02, .9, CREAM, "z", 8, r)
	k.ball(b * Vector3(0, 0, -2.5), Vector3(.6, .6, .6), Color("c9a24a"), 9, 5)
	for i in 4: k.tube(b * Vector3(0, 0, -1.4 + i * .5), .42, .42, .4, WOOL2 if i % 2 else WOOL, "z", 9, r)
	gb(k, b * Vector3(0, .24, 1.7), Vector3(.08, .05, 1.9), OR, r)
	gb(k, b * Vector3(0, .6, -2.5), Vector3(.4, .1, .4), RD, r)

static func _yarn(k: Kit) -> void:       # the ball. It is attached to everything
	k.part("ball", Vector3.ZERO, Vector3(0, 1.6, 0))
	k.ball(Vector3.ZERO, Vector3(1.15, .95, 1.15), PLUM, 12, 6)
	for j in 3:
		for i in 7:
			var x := -.78 + i * .26
			var b := Basis(Vector3.UP, j * TAU / 3)
			var h := sqrt(maxf(0.0, 1.0 - x * x)) * .92
			k.box(b * Vector3(x, h * .85 + .02 * j, .0) * .98, Vector3(.13, .14, .85), [MG.lightened(.1), PLUM.lightened(.2), Color("8a2c4a")][j], Vector3(0, j * 120, 0))
	gb(k, Vector3(0, 1.0, 0), Vector3(.5, .1, .5), HOT, Vector3(0, 45, 0))

# ---------- scenery ----------
static var _p := {}
static func piece(key: String) -> ArrayMesh:
	if _p.has(key): return _p[key]
	var k := Kit.new()
	k.outline = .06
	match key:
		"suitcase":                    # pale: takes the colour of its instance
			k.box(Vector3(0, .5, 0), Vector3(2.2, 1.0, 1.5), Color(.92, .92, .92))
			k.box(Vector3(0, .5, 0), Vector3(2.28, .12, 1.58), Color(.6, .6, .6))
			for x in [-.6, .6]: k.box(Vector3(x, .5, 0), Vector3(.2, 1.08, 1.56), Color(.45, .4, .4))
			k.box(Vector3(0, .62, .9), Vector3(.7, .14, .2), Color(.3, .3, .3))
			k.box(Vector3(.05, 1.02, -.1), Vector3(.6, .04, .4), Color(1.5, 1.45, 1.3), Vector3(0, 17, 0))
		"duffel":
			k.tube(Vector3(0, .5, 0), .62, .62, 2.1, Color(.9, .9, .9), "x", 7)
			for x in [-.5, .5]: k.tube(Vector3(x, .5, 0), .66, .66, .18, Color(.5, .5, .5), "x", 7)
			k.box(Vector3(0, 1.12, 0), Vector3(1.1, .1, .18), Color(.4, .4, .4))
		"case":                        # an instrument, never played
			k.tube(Vector3(-.6, .3, 0), .9, .9, .6, Color(.9, .9, .9), "y", 10)
			k.tube(Vector3(.5, .3, 0), .65, .65, .6, Color(.85, .85, .85), "y", 10)
			k.box(Vector3(1.9, .3, 0), Vector3(2.0, .5, .5), Color(.8, .8, .8))
		"rail":                        # side of a belt, 8 wide
			for z in [-1.75, 1.75]:
				k.box(Vector3(0, .5, z), Vector3(8, .9, .35), Color("40394a"))
				k.box(Vector3(0, .98, z), Vector3(8, .08, .42), Color("5d5468"))
			for x in [-3.0, 1.0]: k.box(Vector3(x, .5, 1.94), Vector3(.9, .4, .06), Color("7a6030"))
		"tunnel":                      # the belt goes in. Bags come out, mostly
			k.box(Vector3(0, 1.6, 0), Vector3(4.6, 3.0, 5.0), Color("393645"))
			k.box(Vector3(0, 3.15, 0), Vector3(4.0, .2, 4.4), Color("4a4658"))
			k.box(Vector3(0, 3.3, .2), Vector3(1.6, .16, 2.0), Color("2a2834"))
			for i in 5: for s in [-1, 1]: k.box(Vector3(s * 2.36, 1.2, -1.3 + i * .65), Vector3(.12, 1.8, .5), Color("1f1b26"))
			k.glow = true
			k.box(Vector3(0, 3.27, -1.6), Vector3(3.0, .06, .22), Color("5a3608"))
			k.box(Vector3(0, 3.42, .2), Vector3(1.2, .06, 1.5), Color("123840"))
		"ring":                        # the great carousel: rim and hub
			for i in 18:
				var a := TAU * i / 18
				k.box(Vector3(cos(a) * 9.3, .5, sin(a) * 9.3), Vector3(.5, .9, 3.4), Color("4b4356"), Vector3(0, -rad_to_deg(a), 0))
				k.box(Vector3(cos(a) * 5.1, .6, sin(a) * 5.1), Vector3(.4, .9, 1.9), Color("4b4356"), Vector3(0, -rad_to_deg(a), 0))
			k.tube(Vector3(0, .7, 0), 5.0, 4.6, 1.4, Color("2e2a3a"), "y", 18)
			k.tube(Vector3(0, 1.8, 0), 2.6, 2.0, 1.0, Color("3d374b"), "y", 12)
			k.box(Vector3(0, 2.6, 0), Vector3(3.2, .8, 3.0), Color("1d1a26"))
			k.glow = true
			for i in 18: if i % 3: k.box(Vector3(cos(TAU * i / 18) * 4.2, 1.42, sin(TAU * i / 18) * 4.2), Vector3(.12, .05, 1.0), Color("5a3a10"), Vector3(0, -i * 20.0, 0))
			L.digits(k, "4", 0, 3.05, 0, 1.9, Color("8a5a14"))
		"plates":                      # the turning part under the bags
			for i in 24: k.box(Vector3(cos(TAU * i / 24) * 7.2, .45, sin(TAU * i / 24) * 7.2), Vector3(3.7, .16, 1.75), Color("1b1922") if i % 2 else Color("24212d"), Vector3(0, -i * 15.0, 0))
		"brolly":                      # pale, coloured per instance; seen from above
			for i in 8:
				var a := TAU * i / 8; var b := TAU * (i + 1) / 8
				var p := Vector3(cos(a) * 1.7, 0, sin(a) * 1.7); var q := Vector3(cos(b) * 1.7, 0, sin(b) * 1.7)
				k.solid([p, q, Vector3(0, .8, 0), Vector3(0, .15, 0)], [[0, 1, 2], [0, 1, 3], [1, 2, 3], [0, 2, 3]], Color(.95, .95, .95) if i % 2 else Color(.62, .62, .66))
			k.tube(Vector3(0, -.8, 0), .07, .07, 2.6, Color(.3, .3, .3), "y", 5)
		"woolly":                      # one sock of the sea; pale stripes, round heel and toe
			var lo := Color(.85, .85, .85); var hi := Color(1.55, 1.5, 1.4)
			k.box(Vector3(0, .3, -1.05), Vector3(.92, .5, .5), lo)
			k.box(Vector3(0, .32, -1.45), Vector3(1.1, .56, .36), hi)
			k.box(Vector3(0, .31, -.68), Vector3(.94, .5, .26), hi)
			k.box(Vector3(0, .3, -.25), Vector3(.92, .5, .62), lo)
			k.ball(Vector3(-.02, .3, .32), Vector3(.54, .3, .52), hi, 6, 2)
			k.box(Vector3(.6, .28, .42), Vector3(1.0, .46, .84), lo, Vector3(0, 8, 0))
			k.ball(Vector3(1.2, .28, .34), Vector3(.54, .3, .5), hi, 6, 2)
		"dune":                        # a hill of the older layers
			k.rock(Vector3(0, -.6, 0), Vector3(5.4, 2.6, 3.9), Color("38243a"), 5, 11, 5)
			for i in 9: k.box(Vector3(sin(i * 2.4) * 3.2, 1.0 + .5 * cos(i * 1.3) - absf(sin(i * 2.4)) * .6, cos(i * 2.4) * 2.2), Vector3(1.7, .3, .7), [Color("52324a"), Color("443854"), Color("543c38")][i % 3], Vector3(0, i * 47.0, 0))
		"yarn":
			k.ball(Vector3(0, 1.6, 0), Vector3(2.0, 1.9, 2.0), Color(.85, .85, .85), 12, 6)
			for j in 3:
				for i in 5:
					var x := -1.0 + i * .5; var b := Basis(Vector3.UP, j * TAU / 3)
					k.box(Vector3(0, 1.6, 0) + b * Vector3(x, sqrt(4.0 - x * x) * .93, 0), Vector3(.2, .16, 1.9), Color(1.1, 1.1, 1.1) if j % 2 else Color(.65, .65, .65), Vector3(0, j * 120, 0))
			for q in [-1, 1]:
				k.tube(Vector3(q * 1.2, 3.0, .4), .15, .15, 7.0, Color(.75, .7, .6), "z", 6, Vector3(18, q * 28, 0))
				k.ball(Vector3(q * 1.2, 3.0, .4) + Basis.from_euler(Vector3(18, q * 28, 0) * PI / 180.0) * Vector3(0, 0, -3.5), Vector3(.4, .4, .4), Color(1.1, 1.0, .7), 7, 4)
		"line":                        # washing, 12 wide, always one of each
			for x in [-6.0, 6.0]:
				k.tube(Vector3(x, 2.2, 0), .16, .2, 4.4, Color("4a3428"), "y", 6)
				k.box(Vector3(x, 4.3, 0), Vector3(.2, .2, 1.8), Color("5e4434"))
			for z in [-.7, .7]: k.box(Vector3(0, 4.3, z), Vector3(12, .06, .06), Color("8c8494"))
			for i in 8:
				var z: float = -.7 if i % 2 else .7
				var c: Color = [Color("7a3a48"), Color("6d6a80"), Color("7d6a48"), Color("4d5c70")][(i * 3) % 4]
				k.box(Vector3(-5.0 + i * 1.42, 3.9, z + .25), Vector3(.6, .16, 1.0), c, Vector3(-30, 0, 0))
				k.box(Vector3(-4.75 + i * 1.42, 3.55, z + .85), Vector3(1.0, .16, .5), c, Vector3(-30, 0, 0))
	_p[key] = k.mesh()
	return _p[key]
