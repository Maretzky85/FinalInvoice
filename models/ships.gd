## The player's ships. Nose to -z, about 2.6 wide, origin in the hit centre. Names = ship ids.
## Everything is built from layered plates: dark base, lighter armour on top, neon circuit lines (Tron) in the grooves.
const CY := Color("00a2dc")        # the glow shader brightens by 1.7 and adds a white core: shows as #28e6ff
const CY2 := Color("0fa5d8")
const WH := Color("c3d2dc")
const INK := Color("0b1020")
const HULL := Color("18223a")
const HULL2 := Color("26344f")
const STEEL := Color("5b6c86")
const GUN := Color("2c3444")
const GLASS := Color("0f6f9c")

static func build(name: String) -> Node3D:
	var k := Kit.new()
	k.outline = 0.04
	match name:
		"sparrow": _sparrow(k)
		"pickpocket": _pickpocket(k)
		"mule": _mule(k)
		"stiletto": _stiletto(k)
		"dynamo": _dynamo(k)
		"committee": _committee(k)
		"bottomline": _bottomline(k)
		_: return null
	return k.build()

# ---------- shared pieces ----------
## Neon strip between two points.
static func ln(k: Kit, a: Vector3, b: Vector3, w := 0.045, col := CY) -> void:
	var d := b - a
	var l := d.length()
	if l < 0.001: return
	var dir := d / l
	var side := Vector3.UP.cross(dir).normalized() * w * 0.5 if absf(dir.y) < 0.95 else Vector3.RIGHT * w * 0.5
	var up := dir.cross(side).normalized() * 0.02
	var e := dir * w * 0.25
	var p := [a - side - up - e, a + side - up - e, a + side + up - e, a - side + up - e, b - side - up + e, b + side - up + e, b + side + up + e, b - side + up + e]
	var g := k.glow
	k.glow = true
	k.solid(p, [[0, 1, 2, 3], [4, 5, 6, 7], [0, 1, 5, 4], [1, 2, 6, 5], [2, 3, 7, 6], [3, 0, 4, 7]], col)
	k.glow = g

## Neon polyline at height y through [x, z] points.
static func path(k: Kit, pts: Array, y: float, w := 0.045, col := CY) -> void:
	for i in pts.size() - 1:
		ln(k, Vector3(pts[i][0], y, pts[i][1]), Vector3(pts[i + 1][0], y, pts[i + 1][1]), w, col)

static func dot(k: Kit, p: Vector3, r := 0.05, col := CY) -> void:
	var g := k.glow
	k.glow = true
	k.tube(p, r, r, 0.05, col, "y", 6)
	k.glow = g

## Engine: housing, ring, bell and the glowing throat, exhaust towards +z.
static func engine(k: Kit, p: Vector3, r: float, l: float, body: Color, ring: Color, hot := CY) -> void:
	k.tube(p, r * 0.82, r, l, body, "z", 8)
	k.tube(p + Vector3(0, 0, l * 0.5 - 0.02), r * 1.14, r * 1.14, 0.12, ring, "z", 8)
	k.tube(p + Vector3(0, 0, l * 0.5 + 0.14), r * 0.95, r * 0.72, 0.22, GUN, "z", 8)
	k.glow = true
	k.tube(p + Vector3(0, 0, l * 0.5 + 0.22), r * 0.62, r * 0.5, 0.14, hot, "z", 8)
	k.tube(p + Vector3(0, 0, l * 0.5 + 0.3), r * 0.34, r * 0.05, 0.22, Color.WHITE, "z", 6)
	k.glow = false

## Gun: breech, barrel, muzzle with a lit bore.
static func gun(k: Kit, p: Vector3, l: float, r := 0.06, col := GUN, tip := CY) -> void:
	k.box(p + Vector3(0, 0, l * 0.32), Vector3(r * 3.2, r * 3.0, l * 0.5), col)
	k.tube(p + Vector3(0, 0, -l * 0.15), r, r, l * 0.7, STEEL, "z", 6)
	k.tube(p + Vector3(0, 0, -l * 0.5), r * 1.55, r * 1.55, 0.13, col, "z", 6)
	k.glow = true
	k.tube(p + Vector3(0, 0, -l * 0.5 - 0.07), r * 0.8, r * 0.8, 0.04, tip, "z", 6)
	k.glow = false

## Faceted canopy with a frame and a comic highlight.
static func canopy(k: Kit, z: float, y: float, w: float, l: float, h: float, frame: Color, glass := GLASS) -> void:
	k.plate([[-w * 0.62, z + l * 0.5], [w * 0.62, z + l * 0.5], [w * 0.68, z], [w * 0.3, z - l * 0.62], [-w * 0.3, z - l * 0.62], [-w * 0.68, z]], y - 0.06, y + 0.05, frame)
	k.plate([[-w * 0.46, z + l * 0.38], [w * 0.46, z + l * 0.38], [w * 0.52, z], [w * 0.18, z - l * 0.52], [-w * 0.18, z - l * 0.52], [-w * 0.52, z]], y + 0.03, y + h, glass, 0.55)
	k.box(Vector3(0, y + h * 0.78, z + l * 0.13), Vector3(w * 0.62, h * 0.6, 0.055), frame)
	k.glow = true
	k.plate([[-w * 0.26, z - l * 0.02], [-w * 0.1, z - l * 0.02], [-w * 0.05, z - l * 0.24], [-w * 0.13, z - l * 0.24]], y + h - 0.01, y + h + 0.012, Color("b8f4ff"))
	k.glow = false

static func bolts(k: Kit, pts: Array, y: float, col := STEEL) -> void:
	for q in pts: k.tube(Vector3(q[0], y, q[1]), 0.035, 0.028, 0.04, col, "y", 5)

# ---------- ships ----------
## A lovable wreck: three donors, one van door, tape, and a smoking engine that does not match the other one.
static func _sparrow(k: Kit) -> void:
	var rust := Color("a4532c"); var rust2 := Color("6e3620"); var cream := Color("bfae84"); var teal := Color("2f7f86")
	var tape := Color("a9b0ba"); var mustard := Color("d99a28")
	# belly and hull
	k.plate([[-.34, 1.15], [.34, 1.15], [.42, .2], [.2, -1.16], [-.2, -1.16], [-.42, .2]], -.26, .06, HULL)
	k.plate([[-.36, 1.0], [.36, 1.0], [.4, .35], [-.4, .35]], .04, .27, cream, .84)
	k.plate([[-.36, .3], [.36, .3], [.28, -.72], [-.28, -.72]], .04, .22, mustard, .88)
	# stubby nose cap, slightly crooked
	k.plate([[-.29, -.74], [.29, -.74], [.17, -1.36], [-.1, -1.4]], -.14, .16, rust, .8)
	k.box(Vector3(.03, .16, -1.02), Vector3(.3, .05, .1), tape, Vector3(0, 9, 0))
	k.box(Vector3(.02, .17, -.8), Vector3(.5, .05, .08), tape, Vector3(0, -5, 0))
	canopy(k, -.3, .22, .46, .78, .25, rust2)
	# left wing: the original, long and rusty
	k.plate([[-.36, .75], [-.36, -.3], [-1.2, .18], [-1.32, .5], [-1.25, .8]], -.12, .04, rust, .96)
	k.plate([[-.45, .62], [-.45, -.1], [-.82, .12], [-.82, .64]], .03, .1, rust2, .92)
	k.plate([[-.88, .66], [-.88, .16], [-1.1, .28], [-1.14, .66]], .03, .09, mustard, .9)
	# right wing: from something smaller and teal, plus the van door
	k.plate([[.36, .8], [.36, -.12], [1.02, -.02], [1.22, .3], [1.18, .72]], -.12, .04, teal, .96)
	k.plate([[.46, .68], [.46, .05], [.96, .1], [.98, .62]], .03, .11, cream, .93)
	k.plate([[.56, .32], [.56, .1], [.86, .12], [.86, .32]], .1, .13, GLASS, .9)     # its window
	k.box(Vector3(.86, .14, .48), Vector3(.14, .04, .05), GUN)                        # its handle
	k.box(Vector3(1.05, .06, .2), Vector3(.07, .05, .5), tape, Vector3(0, 32, 0))
	k.box(Vector3(1.08, .07, .42), Vector3(.07, .05, .42), tape, Vector3(0, -38, 0))
	# wing tip lamps
	dot(k, Vector3(-1.27, .06, .62), .055)
	dot(k, Vector3(1.16, .06, .6), .055, Color("ffe9a8"))
	# struts
	k.mirror = true
	k.box(Vector3(.55, -.14, .3), Vector3(.5, .07, .09), STEEL, Vector3(0, -18, 0))
	k.box(Vector3(.4, .2, .62), Vector3(.07, .1, .55), GUN)
	k.mirror = false
	# guns: one proper, one plumbing
	gun(k, Vector3(-.62, .02, -.32), .85, .06)
	k.tube(Vector3(.62, .02, -.4), .055, .055, .8, Color("b87a4a"), "z", 6)
	k.tube(Vector3(.62, .02, -.74), .085, .085, .1, STEEL, "z", 6)
	k.box(Vector3(.62, .02, -.08), Vector3(.2, .18, .28), rust2)
	k.box(Vector3(.62, .1, -.42), Vector3(.17, .06, .09), tape, Vector3(0, 8, 0))
	k.glow = true
	k.tube(Vector3(.62, .02, -.8), .04, .04, .04, CY, "z", 6)
	k.glow = false
	# engines: big left, small right
	engine(k, Vector3(-.27, .08, 1.02), .27, .62, rust2, cream)
	engine(k, Vector3(.3, .06, .98), .2, .55, STEEL, teal)
	k.box(Vector3(.3, .25, .95), Vector3(.24, .05, .1), tape, Vector3(0, 6, 0))
	# exhaust pipe, fin, aerial with a rag
	k.tube(Vector3(.06, .3, .82), .055, .055, .5, STEEL, "z", 6, Vector3(-14, 0, 0))
	k.box(Vector3(-.02, .42, .82), Vector3(.05, .42, .42), rust, Vector3(-12, 0, 6), Vector2(1, .5))
	k.tube(Vector3(-.3, .5, .42), .014, .014, .6, STEEL, "y", 4, Vector3(20, 0, 8))
	k.box(Vector3(-.33, .76, .56), Vector3(.02, .1, .2), CY2, Vector3(0, 15, 0))
	# scars and a riveted patch over the last customer's opinion
	k.plate([[-.27, .92], [-.02, .98], [-.06, .7], [-.25, .66]], .255, .285, rust, .92)
	k.box(Vector3(-1.0, .1, .36), Vector3(.16, .02, .035), INK, Vector3(0, 35, 0))
	k.box(Vector3(-.98, .1, .3), Vector3(.1, .02, .03), INK, Vector3(0, -40, 0))
	k.box(Vector3(.2, .23, .12), Vector3(.14, .02, .03), rust2, Vector3(0, 30, 0))
	# circuits: half of them still work
	path(k, [[-.42, -.02], [-.62, .34], [-1.02, .44], [-1.2, .5]], .115)
	path(k, [[.42, -.04], [.42, .34], [.54, .44]], .125)
	path(k, [[.7, .44], [.78, .44]], .125)
	path(k, [[-.2, .42], [-.2, .85]], .285)
	path(k, [[.2, .42], [.2, .58]], .285)
	path(k, [[.2, .7], [.2, .74]], .285)
	ln(k, Vector3(-.16, .22, -.68), Vector3(-.09, .13, -1.2), .04)
	bolts(k, [[-.5, .54], [-.76, .56], [-.5, .06], [-.76, .2]], .11)
	bolts(k, [[.5, .62], [.92, .56], [.92, .16]], .12)
	bolts(k, [[-.28, .22], [.28, .22], [-.24, -.62], [.24, -.62]], .23, cream)

## Small, sharp and quick: forward-swept claws with a grabbing look. Lime accents.
static func _pickpocket(k: Kit) -> void:
	var lime := Color("b8e03a"); var lime2 := Color("6f9420"); var gr := Color("303c52")
	k.plate([[-.2, 1.0], [.2, 1.0], [.34, .3], [.26, -.6], [.09, -1.42], [-.09, -1.42], [-.26, -.6], [-.34, .3]], -.2, .08, HULL, .92)
	k.plate([[-.17, -.62], [.17, -.62], [.06, -1.32], [-.06, -1.32]], .06, .17, lime, .75)
	k.plate([[-.22, .95], [.22, .95], [.27, .32], [-.27, .32]], .06, .24, gr, .8)
	k.plate([[-.12, .9], [.12, .9], [.15, .42], [-.15, .42]], .22, .31, lime, .75)
	canopy(k, -.16, .1, .46, .82, .26, INK)
	k.mirror = true
	# shoulders
	k.plate([[.24, .72], [.24, -.3], [.62, -.12], [.7, .52]], -.14, .1, gr, .9)
	k.plate([[.32, .56], [.32, -.1], [.56, .02], [.6, .44]], .08, .17, lime2, .86)
	# forward-swept claw wings
	k.plate([[.6, .55], [.6, -.02], [1.12, -.42], [1.3, -.3], [1.12, .28]], -.12, .03, HULL2, .95)
	k.plate([[.7, .4], [.7, .06], [1.1, -.28], [1.18, -.18], [1.04, .18]], .02, .09, lime, .9)
	k.plate([[1.1, -.2], [1.32, -.28], [1.22, -1.0], [1.12, -1.12]], -.09, .06, lime2, .85)
	k.plate([[1.14, -.36], [1.27, -.42], [1.2, -.86], [1.145, -.92]], .05, .1, WH, .8)
	k.box(Vector3(.66, .02, .28), Vector3(.1, .2, .5), GUN)
	# tail fins, canted
	k.box(Vector3(.36, .3, .86), Vector3(.05, .42, .46), gr, Vector3(-14, 0, -24), Vector2(1, .45))
	k.box(Vector3(.45, .46, .96), Vector3(.06, .1, .3), lime, Vector3(-14, 0, -24))
	k.plate([[.2, 1.0], [.2, .7], [.72, .92], [.66, 1.1]], -.06, .02, lime2, .9)
	gun(k, Vector3(.45, -.02, -.5), .72, .05)
	k.box(Vector3(.3, -.04, -.34), Vector3(.12, .12, .3), GUN)       # intake
	engine(k, Vector3(.24, .02, .92), .17, .5, GUN, lime)
	path(k, [[.29, -.2], [.62, -.02], [.72, .02], [1.1, -.34], [1.17, -.4]], .125, .04)
	path(k, [[.29, .62], [.64, .5], [1.06, .22]], .115, .04)
	ln(k, Vector3(1.3, .02, -.34), Vector3(1.21, .02, -1.0), .04)
	dot(k, Vector3(1.17, .05, -1.05), .045)
	path(k, [[.2, .4], [.17, .88]], .255, .035)
	bolts(k, [[.38, .46], [.54, .36], [.38, .02]], .18)
	k.mirror = false
	ln(k, Vector3(0, .185, -.7), Vector3(0, .15, -1.24), .035)
	k.glow = true
	k.box(Vector3(0, .33, .66), Vector3(.05, .03, .3), CY)
	k.glow = false

## A warehouse with thrusters: containers, bull bar, hazard stripes.
static func _mule(k: Kit) -> void:
	var yel := Color("f0b429"); var yel2 := Color("a87414"); var grey := Color("46536a"); var red := Color("8d9bb0")
	k.plate([[-.62, 1.3], [.62, 1.3], [.7, .6], [.66, -.8], [.42, -1.15], [-.42, -1.15], [-.66, -.8], [-.7, .6]], -.34, .04, HULL)
	# bull bar / ram
	k.plate([[-.66, -1.02], [.66, -1.02], [.44, -1.42], [-.44, -1.42]], -.26, .14, grey, .82)
	k.plate([[-.5, -1.12], [.5, -1.12], [.36, -1.34], [-.36, -1.34]], .12, .2, yel, .9)
	for i in 4: k.box(Vector3(-.33 + i * .22, .2, -1.22), Vector3(.07, .03, .24), INK, Vector3(0, 28, 0))
	# cab
	k.plate([[-.36, -.5], [.36, -.5], [.32, -1.04], [-.32, -1.04]], .02, .26, yel, .86)
	k.plate([[-.27, -.72], [.27, -.72], [.22, -1.0], [-.22, -1.0]], .24, .4, GLASS, .72)
	k.box(Vector3(0, .36, -.62), Vector3(.5, .12, .16), yel2)
	k.glow = true
	k.plate([[-.18, -.78], [-.08, -.78], [-.06, -.9], [-.13, -.9]], .4, .415, Color("b8f4ff"))
	k.mirror = true
	k.box(Vector3(.17, .44, -.62), Vector3(.12, .05, .08), Color("fff2c0"))
	k.mirror = false
	k.glow = false
	# spine
	k.box(Vector3(0, .12, .4), Vector3(.24, .24, 1.62), grey)
	for i in 5: k.box(Vector3(0, .25, -.24 + i * .3), Vector3(.17, .05, .1), STEEL)
	path(k, [[0, -.34], [0, 1.12]], .285, .045)
	k.mirror = true
	# cargo containers, two per side, with ribs
	var cols := [Color("2a7794"), Color("aab3bd")]
	for i in 2:
		var z := -.18 + i * .74
		var c: Color = cols[i]
		k.box(Vector3(.46, .16, z), Vector3(.6, .42, .66), c)
		for j in 3: k.box(Vector3(.46, .385, z - .21 + j * .21), Vector3(.56, .04, .07), c.darkened(.28))
		k.box(Vector3(.78, .16, z), Vector3(.05, .34, .1), GUN)
		k.box(Vector3(.2, .38, z), Vector3(.05, .05, .6), c.lightened(.25))
	path(k, [[.26, .19], [.74, .19]], .4, .04)
	# outriggers
	k.plate([[.68, .92], [.68, -.42], [1.0, -.3], [1.0, .86]], -.24, .02, HULL2, .95)
	k.plate([[.98, 1.0], [.98, -.62], [1.12, -.86], [1.36, -.7], [1.4, 1.0]], -.26, .12, yel, .88)
	k.plate([[1.05, .8], [1.05, .2], [1.32, .2], [1.33, .8]], .1, .19, grey, .88)
	for i in 3: k.box(Vector3(1.19, .135, -.1 - i * .17), Vector3(.3, .03, .065), INK, Vector3(0, 26, 0))
	gun(k, Vector3(1.18, -.04, -.88), .7, .07)
	k.box(Vector3(1.19, .2, .5), Vector3(.12, .08, .4), STEEL)
	path(k, [[.86, -.3], [.86, .82]], .045, .05)
	path(k, [[1.01, -.52], [1.01, .92]], .13, .035)
	path(k, [[1.12, .28], [1.12, .74], [1.27, .74], [1.27, .28]], .205, .03)
	dot(k, Vector3(1.24, .14, -.66), .05)
	engine(k, Vector3(1.19, -.02, .98), .24, .42, GUN, yel2)
	engine(k, Vector3(.34, -.04, 1.26), .28, .5, GUN, grey)
	bolts(k, [[.58, -.98], [1.06, .88], [1.34, .88]], .15)
	k.mirror = false

## All engine, all gun: a needle with razor wings. White, violet, no margin.
static func _stiletto(k: Kit) -> void:
	var vio := Color("7a4dff"); var vio2 := Color("40279a"); var pale := Color("b4bdd4")
	k.plate([[-.16, 1.1], [.16, 1.1], [.24, .3], [.13, -.95], [.03, -1.95], [-.03, -1.95], [-.13, -.95], [-.24, .3]], -.16, .08, HULL, .9)
	k.plate([[-.105, -.8], [.105, -.8], [.025, -1.8], [-.025, -1.8]], .06, .15, pale, .7)
	k.plate([[-.15, 1.05], [.15, 1.05], [.19, .42], [-.19, .42]], .06, .3, pale, .72)
	canopy(k, -.12, .1, .36, .95, .24, vio2, Color("1486b8"))
	k.mirror = true
	# engine nacelles hugging the spine
	k.plate([[.2, 1.05], [.2, -.32], [.32, -.62], [.46, -.3], [.52, 1.05]], -.16, .14, HULL2, .86)
	k.plate([[.26, .7], [.26, -.2], [.33, -.42], [.41, -.2], [.44, .7]], .12, .21, vio, .8)
	k.box(Vector3(.34, .02, -.6), Vector3(.14, .16, .14), INK)
	engine(k, Vector3(.36, 0, 1.02), .21, .5, GUN, pale, Color("3a14d0"))
	# razor wings swept back, in three layers
	k.plate([[.46, .5], [.46, -.22], [1.2, .78], [1.32, 1.3], [1.16, 1.12]], -.1, .02, HULL, .97)
	k.plate([[.5, .36], [.5, -.08], [1.1, .74], [1.2, 1.08]], .01, .07, pale, .9)
	k.plate([[.52, .46], [.52, .3], [1.02, .86], [1.1, 1.06]], .05, .1, vio, .9)
	k.plate([[1.14, .72], [1.3, 1.34], [1.36, .7], [1.24, .1]], -.06, .05, vio2, .85)
	# canards
	k.plate([[.12, -.72], [.12, -.98], [.5, -.62], [.52, -.5]], -.04, .03, pale, .9)
	# twin long rails
	gun(k, Vector3(.6, -.04, -.62), 1.35, .045, vio2, Color.WHITE)
	k.box(Vector3(.6, .05, -.2), Vector3(.1, .08, .44), GUN)
	for i in 3: k.box(Vector3(.6, -.03, -.62 - i * .16), Vector3(.13, .1, .05), GUN)
	# fins
	k.box(Vector3(.5, .3, .84), Vector3(.045, .46, .6), pale, Vector3(-18, 0, -16), Vector2(1, .35))
	k.box(Vector3(.56, .46, .98), Vector3(.055, .1, .3), vio, Vector3(-18, 0, -16))
	path(k, [[.47, -.19], [1.17, .76], [1.29, 1.24]], .06, .045)
	path(k, [[.33, -.36], [.33, .66]], .225, .04, Color("4a22d8"))
	ln(k, Vector3(1.25, .06, .16), Vector3(1.33, .06, .72), .04)
	path(k, [[.14, -.95], [.48, -.62]], .045, .03)
	path(k, [[.205, .3], [.205, .95]], .15, .03)
	k.mirror = false
	ln(k, Vector3(0, .16, -.86), Vector3(0, .13, -1.8), .035)
	path(k, [[0, .52], [0, .98]], .315, .05)

## A reactor with a seat bolted on: open ring, spinning core, copper coils.
static func _dynamo(k: Kit) -> void:
	var cop := Color("c8743a"); var cop2 := Color("7d4320"); var blu := Color("4b8dff"); var pl := Color("3a4762")
	# reactor bed
	k.tube(Vector3(0, -.14, .28), .78, .84, .24, HULL, "y", 12)
	# segmented ring
	for i in 12:
		var a := TAU * i / 12.0
		var p := Vector3(cos(a) * .82, .06, .28 + sin(a) * .82)
		var rot := Vector3(0, -rad_to_deg(a), 0)
		k.box(p, Vector3(.26, .3 if i % 2 == 0 else .22, .36), cop if i % 2 == 0 else pl, rot)
		if i % 2 == 0: k.box(p + Vector3(0, .17, 0), Vector3(.16, .06, .22), cop2, rot)
		else:
			k.glow = true
			k.box(p + Vector3(0, .12, 0), Vector3(.18, .03, .05), CY, rot)
			k.glow = false
	k.tube(Vector3(0, -.01, .28), .64, .62, .04, Color("0b2a5c"), "y", 12)
	k.tube(Vector3(0, .02, .28), .44, .42, .03, Color("114a94"), "y", 12)
	k.glow = true
	for i in 12:
		var a := TAU * (i + .5) / 12.0
		var b := TAU * (i + 1.5) / 12.0
		ln(k, Vector3(cos(a) * .55, .03, .28 + sin(a) * .55), Vector3(cos(b) * .55, .03, .28 + sin(b) * .55), .035)
	k.ball(Vector3(0, .1, .28), Vector3(.24, .22, .24), Color("d8fbff"), 8, 4)
	k.glow = false
	# nose cockpit on a boom
	k.plate([[-.28, -.42], [.28, -.42], [.26, -1.0], [.12, -1.42], [-.12, -1.42], [-.26, -1.0]], -.2, .1, pl, .9)
	k.plate([[-.15, -1.0], [.15, -1.0], [.07, -1.36], [-.07, -1.36]], .08, .17, cop, .8)
	canopy(k, -.74, .1, .44, .62, .24, cop2)
	ln(k, Vector3(0, .185, -1.06), Vector3(0, .17, -1.3), .035)
	k.mirror = true
	# arms from the cockpit to the shoulders
	k.box(Vector3(.36, .02, -.56), Vector3(.14, .2, .5), HULL2, Vector3(0, -38, 0))
	k.box(Vector3(.38, .13, -.55), Vector3(.05, .04, .44), STEEL, Vector3(0, -38, 0))
	# capacitor wings
	k.plate([[.86, .82], [.86, -.18], [1.12, -.46], [1.36, -.2], [1.38, .74], [1.2, .98]], -.16, .08, HULL2, .92)
	k.plate([[.98, .68], [.98, -.08], [1.13, -.26], [1.27, -.08], [1.28, .64]], .06, .14, cop, .88)
	for i in 3:
		k.tube(Vector3(1.13, .2, .06 + i * .22), .1, .1, .12, pl, "y", 8)
		dot(k, Vector3(1.13, .27, .06 + i * .22), .06, blu if i != 1 else CY)
	gun(k, Vector3(1.12, -.03, -.56), .7, .065, cop2)
	path(k, [[.9, .78], [.9, -.14], [1.12, -.38], [1.33, -.16], [1.34, .7]], .105, .035)
	# engines with coils
	engine(k, Vector3(.42, .02, 1.14), .24, .5, cop2, pl)
	k.tube(Vector3(.42, .02, 1.04), .265, .265, .06, cop, "z", 8)
	k.tube(Vector3(.42, .02, 1.18), .275, .275, .06, cop, "z", 8)
	k.box(Vector3(.62, .26, .94), Vector3(.05, .3, .34), pl, Vector3(-16, 0, -22), Vector2(1, .5))
	k.mirror = false
	k.box(Vector3(0, .08, 1.18), Vector3(.3, .28, .34), HULL2)
	path(k, [[-.1, 1.1], [.1, 1.1]], .235, .04)
	# the rotor: three arms around the core
	k.part("rotor", Vector3(0, .16, .28), Vector3(0, 5, 0))
	for i in 3:
		var a := TAU * i / 3.0
		var d := Vector3(cos(a), 0, sin(a))
		k.box(d * .4, Vector3(.34, .08, .12), STEEL, Vector3(0, -rad_to_deg(a), 0))
		k.box(d * .55, Vector3(.12, .16, .2), cop, Vector3(0, -rad_to_deg(a), 0))
		ln(k, d * .27 + Vector3(0, .05, 0), d * .46 + Vector3(0, .05, 0), .04)
	k.tube(Vector3.ZERO, .15, .11, .12, cop2, "y", 6)
	dot(k, Vector3(0, .08, 0), .07, Color.WHITE)

## Two hulls that disagree: the left one is white and rounded, the right one is black and angular. No front gun, big drone docks.
static func _committee(k: Kit) -> void:
	var wh := Color("bccad3"); var wh2 := Color("8696a4"); var bk := Color("1c2230"); var bk2 := Color("343d52"); var jade := Color("19b890"); var jade2 := Color("0d6b58")
	# left hull: committee member A
	k.plate([[-.86, 1.1], [-.4, 1.1], [-.36, -.5], [-.46, -1.08], [-.63, -1.28], [-.8, -1.08], [-.9, -.5]], -.22, .06, wh2, .95)
	k.plate([[-.8, .96], [-.46, .96], [-.43, -.4], [-.51, -.96], [-.63, -1.12], [-.75, -.96], [-.83, -.4]], .05, .2, wh, .82)
	k.ball(Vector3(-.63, .22, -.42), Vector3(.17, .17, .34), GLASS, 8, 4)
	k.box(Vector3(-.63, .26, -.2), Vector3(.32, .16, .06), wh2)
	k.plate([[-.74, .8], [-.52, .8], [-.52, .16], [-.74, .16]], .19, .27, jade, .85)
	k.glow = true
	k.box(Vector3(-.68, .385, -.5), Vector3(.045, .02, .14), Color("b8f4ff"))
	k.glow = false
	# right hull: committee member B, objecting, half a length ahead
	k.plate([[.38, .9], [.88, .9], [.94, -.5], [.7, -1.62], [.56, -1.62], [.34, -.5]], -.22, .06, bk, .97)
	k.plate([[.44, .8], [.82, .8], [.87, -.46], [.67, -1.42], [.59, -1.42], [.41, -.46]], .05, .19, bk2, .8)
	k.plate([[.5, -.32], [.78, -.32], [.7, -.98], [.57, -.98]], .17, .35, Color("0c9c7c"), .5)
	k.box(Vector3(.64, .25, -.4), Vector3(.3, .13, .06), bk)
	k.plate([[.5, .66], [.76, .66], [.76, .06], [.5, .06]], .18, .26, jade2, .85)
	# the table between them
	k.plate([[-.42, .62], [.42, .62], [.36, -.1], [-.36, -.1]], -.16, .02, HULL, .95)
	k.box(Vector3(0, .05, .26), Vector3(.86, .12, .16), STEEL)
	k.box(Vector3(0, .05, -.02), Vector3(.8, .1, .08), STEEL)
	k.tube(Vector3(0, .1, .26), .2, .16, .16, jade2, "y", 8)
	dot(k, Vector3(0, .2, .26), .1, Color("aaffee"))
	path(k, [[-.4, .12], [-.2, .12], [.2, .4], [.4, .4]], .04, .04)
	# drone docks: rounded left, square right
	k.plate([[-.86, .56], [-.86, -.2], [-1.12, -.42], [-1.34, -.22], [-1.38, .44], [-1.16, .66]], -.14, .06, wh2, .92)
	k.plate([[-.98, .4], [-.98, -.08], [-1.13, -.24], [-1.26, -.08], [-1.27, .32], [-1.14, .46]], .05, .12, jade, .88)
	k.plate([[.88, .7], [.88, -.3], [1.36, -.5], [1.36, .5]], -.14, .06, bk, .94)
	k.plate([[.98, .54], [.98, -.2], [1.28, -.32], [1.28, .4]], .05, .12, jade2, .9)
	for s in [-1.0, 1.0]:
		k.tube(Vector3(1.13 * s, .15, .1), .13, .11, .08, GUN, "y", 8)
		dot(k, Vector3(1.13 * s, .2, .1), .07)
		k.box(Vector3(1.13 * s, .02, -.5), Vector3(.1, .1, .3), GUN)
		k.box(Vector3(1.13 * s, .02, .68), Vector3(.14, .1, .2), GUN)
		k.tube(Vector3(1.13 * s, .02, -.68), .05, .05, .1, STEEL, "z", 6)
		dot(k, Vector3(1.13 * s, .08, -.5), .035, WH)
	# tails and engines
	k.box(Vector3(-.63, .4, .9), Vector3(.06, .42, .42), wh, Vector3(-16, 0, 8), Vector2(1, .5))
	k.box(Vector3(.64, .38, .74), Vector3(.05, .44, .5), bk2, Vector3(-22, 0, -10), Vector2(1, .25))
	engine(k, Vector3(-.63, 0, 1.08), .25, .5, wh2, jade)
	engine(k, Vector3(.52, 0, .92), .17, .5, bk2, jade2)
	engine(k, Vector3(.8, 0, .92), .17, .5, bk2, jade2)
	# circuits: curved manners on the left, right angles on the right
	path(k, [[-.47, .86], [-.45, -.38], [-.53, -.88], [-.63, -1.03], [-.73, -.88], [-.81, -.38], [-.79, .86]], .165, .04)
	path(k, [[.36, -.5], [.57, -1.56]], .07, .04)
	path(k, [[.92, -.5], [.69, -1.56]], .07, .04)
	path(k, [[.47, .74], [.47, -.06], [.42, -.14], [.42, -.42]], .185, .035)
	path(k, [[.8, .74], [.8, .3], [.84, .24], [.84, -.42]], .185, .035)
	path(k, [[1.02, .46], [1.02, -.16], [1.24, -.25], [1.24, .34]], .135, .03)
	path(k, [[-1.02, .34], [-1.02, -.06], [-1.13, -.17], [-1.22, -.05], [-1.22, .28]], .135, .03)
	bolts(k, [[-.56, .7], [-.7, .7], [-.56, .26], [-.7, .26], [.54, .58], [.72, .58], [.54, .14], [.72, .14]], .27)

## The masterpiece: a black blade drawn by a machine. Seamless, layered chevrons, light in every edge, a ring of money behind it.
static func _bottomline(k: Kit) -> void:
	var b0 := Color("080b14"); var b1 := Color("111828"); var b2 := Color("1d283e"); var ice := Color("cfeeff"); var gold := Color("e8bf52")
	# core blade
	k.plate([[-.2, 1.05], [.2, 1.05], [.36, .2], [.2, -1.0], [.02, -1.85], [-.02, -1.85], [-.2, -1.0], [-.36, .2]], -.18, .06, b0, .94)
	k.plate([[-.13, .98], [.13, .98], [.24, .2], [.13, -.95], [.01, -1.7], [-.01, -1.7], [-.13, -.95], [-.24, .2]], .05, .17, b2, .8)
	# seamless canopy
	k.plate([[-.1, .3], [.1, .3], [.16, -.12], [.04, -.95], [-.04, -.95], [-.16, -.12]], .15, .34, Color("0a4a78"), .5)
	k.glow = true
	k.plate([[-.055, -.1], [-.015, -.1], [-.008, -.52], [-.025, -.52]], .335, .35, Color.WHITE)
	k.glow = false
	k.mirror = true
	# three nested chevron wings, each higher and brighter
	k.plate([[.28, .55], [.2, -.72], [1.28, .5], [1.42, 1.22], [1.1, .92]], -.13, -.02, b0, .98)
	k.plate([[.3, .4], [.24, -.46], [1.06, .48], [1.16, .86]], -.03, .06, b1, .95)
	k.plate([[.3, .26], [.27, -.2], [.82, .43], [.88, .64]], .05, .13, b2, .92)
	# floating blade tips: detached, held on by light
	k.plate([[1.36, .38], [1.5, 1.05], [1.46, .1], [1.34, -.62]], -.08, .04, b2, .85)
	k.box(Vector3(1.33, -.03, .42), Vector3(.1, .04, .06), gold)
	# edges of light
	path(k, [[.22, -.72], [1.28, .5], [1.41, 1.18]], .0, .055)
	path(k, [[.26, -.44], [1.05, .49], [1.14, .82]], .075, .04, Color("20b4e4"))
	path(k, [[.29, -.17], [.81, .44], [.86, .6]], .145, .03, Color.WHITE)
	path(k, [[1.345, -.56], [1.45, .12], [1.485, .92]], .05, .04)
	path(k, [[.21, -.98], [.03, -1.8]], .065, .04)
	path(k, [[.17, .2], [.1, .9]], .175, .03, Color("20b4e4"))
	path(k, [[.17, .16], [.1, -.86]], .175, .03, Color("20b4e4"))
	# circuit traces ending in gold contacts
	path(k, [[.42, .28], [.56, .44], [.56, .56]], .14, .025)
	path(k, [[.62, .3], [.7, .4], [.7, .56]], .14, .025)
	path(k, [[.94, .56], [1.02, .66], [1.02, .74]], .07, .025)
	for q in [[.56, .6, .14], [.7, .6, .14], [1.02, .78, .07], [.42, .22, .14]]: k.tube(Vector3(q[0], q[2], q[1]), .04, .035, .04, gold, "y", 6)
	# recessed guns
	k.box(Vector3(.62, -.04, -.22), Vector3(.13, .1, .5), b2)
	k.tube(Vector3(.62, -.04, -.56), .045, .045, .4, ice, "z", 6)
	k.tube(Vector3(.62, -.04, -.74), .07, .07, .1, gold, "z", 6)
	k.box(Vector3(.96, -.05, .1), Vector3(.1, .09, .4), b2)
	k.tube(Vector3(.96, -.05, -.16), .035, .035, .26, ice, "z", 6)
	k.glow = true
	k.tube(Vector3(.62, -.04, -.81), .04, .04, .04, CY, "z", 6)
	k.tube(Vector3(.96, -.05, -.3), .03, .03, .04, CY, "z", 6)
	# slit engines
	k.box(Vector3(.36, 0, .98), Vector3(.34, .11, .08), CY)
	k.box(Vector3(.36, 0, 1.03), Vector3(.24, .05, .1), Color.WHITE)
	k.box(Vector3(.8, -.05, .92), Vector3(.3, .06, .06), CY, Vector3(0, -20, 0))
	k.glow = false
	k.plate([[.16, 1.0], [.16, .5], [.56, .62], [.6, 1.0]], -.1, -.01, b1, .95)
	k.plate([[.17, .98], [.17, .58], [.52, .68], [.55, .98]], .05, .14, b2, .85)
	k.box(Vector3(.36, .15, .8), Vector3(.24, .02, .05), gold)
	# fins like two drawn swords
	k.box(Vector3(.3, .32, .78), Vector3(.035, .44, .66), b1, Vector3(-20, 0, -20), Vector2(1, .15))
	ln(k, Vector3(.3, .26, .46), Vector3(.4, .6, .98), .035)
	k.mirror = false
	ln(k, Vector3(0, .19, .34), Vector3(0, .19, .96), .05, Color.WHITE)
	ln(k, Vector3(0, .165, -1.0), Vector3(0, .12, -1.68), .035, Color.WHITE)
	# the core and its halo of dashes
	k.part("halo", Vector3(0, .22, .62), Vector3(0, 2.2, 0))
	for i in 10:
		var a := TAU * i / 10.0
		var d := Vector3(cos(a), 0, sin(a)) * .3
		k.glow = true
		k.box(d, Vector3(.035, .025, .1), CY if i % 5 else gold, Vector3(0, -rad_to_deg(a), 0))
		k.glow = false
	k.tube(Vector3.ZERO, .13, .1, .08, gold, "y", 6)
	dot(k, Vector3(0, .05, 0), .07, Color.WHITE)
