extends RefCounted
## The Moon's enemies. Noses to +z. Plum hulls, mustard and orange machinery, hot magenta/orange circuits.
const HULL := Color("2b2140")
const PLUM := Color("56386e")
const PLUM2 := Color("7a4f8f")
const MUST := Color("d09a2c")
const RUST := Color("c4552a")
const BONE := Color("cfc4b4")
const STEEL := Color("6f6a86")
const GUN := Color("353048")
const INK := Color("120d1e")
const FOIL := Color("c78a34")
const PANEL := Color("332a72")
const PINK := Color("d6648c")
const NO := Color("d02c00")      # neon orange (the glow shader brightens)
const NM := Color("c80034")      # neon red-magenta
const NA := Color("c86a00")      # amber lamps

static func build(name: String) -> Node3D:
	var k := Kit.new()
	k.outline = 0.05
	match name:
		"hopper": _hopper(k)
		"slip": _slip(k)
		"sat": _sat(k)
		"mag": _mag(k)
		"o2": _o2(k)
		"buggy": _buggy(k)
		"dome": _dome(k)
		"dome_gun": _dome_gun(k)
		"miner": _miner(k)
		"tether": _tether(k)
		"crab": _crab(k)
		"hauler": _hauler(k)
		"condo": _condo(k)
		"ghost": _ghost(k)
		"loco": _loco(k)
		"wagon": _wagon(k)
		"harvester": _harvester(k)
		"care_core": _care_core(k)
		"care_arm_l": _care_arm(k, -1.0)
		"care_arm_r": _care_arm(k, 1.0)
		"care_mower": _care_mower(k)
		"care_coffin": _care_coffin(k)
		"night_core": _night_core(k)
		"night_wing_l": _night_wing(k, -1.0)
		"night_wing_r": _night_wing(k, 1.0)
		"night_lamp": _night_lamp(k)
		"rig_core": _rig_core(k)
		"rig_leg_fl": _rig_leg(k, -1.0, 1.0)
		"rig_leg_fr": _rig_leg(k, 1.0, 1.0)
		"rig_leg_bl": _rig_leg(k, -1.0, -1.0)
		"rig_leg_br": _rig_leg(k, 1.0, -1.0)
		"rig_laser": _rig_laser(k)
		"rig_drill": _rig_drill(k)
		"rig_tank": _rig_tank(k)
		_: return null
	return preload("res://models/thrift.gd").lean(k.build(), 1.3)

# ---------- helpers ----------
## Beam between two points, w wide and h thick.
static func bar(k: Kit, a: Vector3, b: Vector3, w: float, h: float, col: Color, w2 := -1.0) -> void:
	var d := b - a
	if d.length() < 0.001: return
	var dir := d.normalized()
	var side := Vector3.UP.cross(dir)
	side = Vector3.RIGHT if side.length() < 0.05 else side.normalized()
	var up := dir.cross(side).normalized() * h * 0.5
	var s1 := side * w * 0.5
	var s2 := side * (w if w2 < 0.0 else w2) * 0.5
	k.solid([a - s1 - up, a + s1 - up, a + s1 + up, a - s1 + up, b - s2 - up, b + s2 - up, b + s2 + up, b - s2 + up],
		[[0, 1, 2, 3], [4, 5, 6, 7], [0, 1, 5, 4], [1, 2, 6, 5], [2, 3, 7, 6], [3, 0, 4, 7]], col)

static func ln(k: Kit, a: Vector3, b: Vector3, w := 0.06, col := NO) -> void:
	k.glow = true
	bar(k, a, b, w, 0.04, col)
	k.glow = false

static func path(k: Kit, pts: Array, y: float, w := 0.06, col := NO) -> void:
	for i in pts.size() - 1: ln(k, Vector3(pts[i][0], y, pts[i][1]), Vector3(pts[i + 1][0], y, pts[i + 1][1]), w, col)

static func lamp(k: Kit, p: Vector3, r := 0.09, col := NA) -> void:
	k.glow = true
	k.tube(p, r, r * 0.7, 0.07, col, "y", 6)
	k.glow = false

static func ring(k: Kit, p: Vector3, r: float, w := 0.07, col := NO, n := 12) -> void:
	for i in n:
		var a := TAU * i / n
		var b := TAU * (i + 1) / n
		ln(k, p + Vector3(cos(a) * r, 0, sin(a) * r), p + Vector3(cos(b) * r, 0, sin(b) * r), w, col)

static func engine(k: Kit, p: Vector3, r: float, l: float, col := GUN, hot := NO) -> void:   # exhaust to -z
	k.tube(p, r, r * 0.85, l, col, "z", 8)
	k.tube(p + Vector3(0, 0, -l * 0.5), r * 1.15, r * 1.15, 0.14, STEEL, "z", 8)
	k.glow = true
	k.tube(p + Vector3(0, 0, -l * 0.5 - 0.12), r * 0.6, r * 0.8, 0.16, hot, "z", 8)
	k.glow = false

static func gun(k: Kit, p: Vector3, l: float, r := 0.1, tip := NM) -> void:   # muzzle to +z
	k.box(p + Vector3(0, 0, -l * 0.3), Vector3(r * 3.4, r * 3.2, l * 0.45), GUN)
	k.tube(p + Vector3(0, 0, l * 0.12), r, r, l * 0.75, STEEL, "z", 6)
	k.tube(p + Vector3(0, 0, l * 0.48), r * 1.5, r * 1.5, 0.16, GUN, "z", 6)
	k.glow = true
	k.tube(p + Vector3(0, 0, l * 0.48 + 0.1), r * 0.85, r * 0.85, 0.05, tip, "z", 6)
	k.glow = false

## Hazard stripes on top of something, along x.
static func hazard(k: Kit, p: Vector3, w: float, d: float, n := 5) -> void:
	k.box(p, Vector3(w, 0.05, d), MUST)
	for i in n: k.box(p + Vector3((i + 0.5) / n * w - w * 0.5, 0.02, 0), Vector3(w / n * 0.42, 0.05, d * 0.98), INK, Vector3(0, 24, 0))

static func ngon(r: float, n: int, off := 0.5, c := Vector2.ZERO) -> Array:
	var a := []
	for i in n: a.append([c.x + cos(TAU * (i + off) / n) * r, c.y + sin(TAU * (i + off) / n) * r])
	return a

static func sphere_tank(k: Kit, p: Vector3, r: float, col: Color, band := NO) -> void:
	k.ball(p, Vector3(r, r, r), col, 10, 6)
	k.tube(p, r * 1.05, r * 1.05, r * 0.22, GUN, "y", 10)
	k.tube(p + Vector3(0, r * 0.95, 0), r * 0.3, r * 0.22, r * 0.25, STEEL, "y", 6)
	ring(k, p + Vector3(0, r * 0.62, 0), r * 0.8, 0.07, band, 8)

# ---------- popcorn ----------
## A cricket on a pogo contract: long folded back legs, two huge lamps for eyes.
static func _hopper(k: Kit) -> void:
	k.plate([[-.42, .55], [.42, .55], [.5, .0], [.25, -.85], [-.25, -.85], [-.5, .0]], -.25, .1, HULL)
	k.plate([[-.4, .4], [.4, .4], [.44, -.05], [.2, -.75], [-.2, -.75], [-.44, -.05]], .08, .38, RUST, .6)
	k.plate([[-.3, .66], [.3, .66], [.36, .4], [-.36, .4]], .0, .3, MUST, .8)
	k.mirror = true
	bar(k, Vector3(.4, .1, -.1), Vector3(1.05, .45, -.75), .24, .22, MUST, .14)
	bar(k, Vector3(1.05, .45, -.75), Vector3(1.0, -.2, .45), .13, .13, STEEL)
	k.box(Vector3(1.0, -.25, .62), Vector3(.3, .1, .4), GUN)
	bar(k, Vector3(.4, .0, .3), Vector3(.72, -.2, .9), .11, .11, STEEL)
	k.glow = true
	k.ball(Vector3(.24, .2, .66), Vector3(.17, .17, .17), NA, 6, 4)
	k.glow = false
	bar(k, Vector3(.12, .3, .6), Vector3(.4, .5, 1.15), .04, .04, GUN)
	lamp(k, Vector3(1.05, .58, -.75), .08, NM)
	k.mirror = false
	path(k, [[0, .3], [0, -.6]], .4, .07, NM)

## Termination notice, folded into a paper plane. In triplicate.
static func _slip(k: Kit) -> void:
	k.solid([Vector3(0, .05, 1.15), Vector3(-1.0, .28, -.85), Vector3(-.16, .12, -.7), Vector3(0, -.1, .2)], [[0, 1, 2], [0, 1, 3], [1, 2, 3], [0, 2, 3]], PINK)
	k.solid([Vector3(0, .05, 1.15), Vector3(1.0, .28, -.85), Vector3(.16, .12, -.7), Vector3(0, -.1, .2)], [[0, 1, 2], [0, 1, 3], [1, 2, 3], [0, 2, 3]], Color("b84a74"))
	k.solid([Vector3(0, .08, 1.0), Vector3(-.16, .14, -.75), Vector3(.16, .14, -.75), Vector3(0, -.5, -.7)], [[0, 1, 2], [0, 1, 3], [1, 2, 3], [0, 2, 3]], BONE)
	for i in 3: k.box(Vector3(-.5 + i * .05, .3 - i * .055, -.5 + i * .22), Vector3(.42 - i * .1, .03, .06), INK, Vector3(0, 12, 13))
	k.tube(Vector3(.52, .27, -.5), .2, .2, .04, RUST, "y", 8, Vector3(0, 0, -13))
	k.box(Vector3(.52, .31, -.5), Vector3(.24, .03, .06), BONE, Vector3(0, 30, -13))
	engine(k, Vector3(0, .02, -.85), .15, .35)
	k.mirror = true
	ln(k, Vector3(.08, .12, .95), Vector3(.98, .3, -.82), .05, NM)
	k.mirror = false

## Nuisance satellite: foil, two solar wings, a dish that hears everything.
static func _sat(k: Kit) -> void:
	k.tube(Vector3(0, 0, 0), .5, .5, 1.1, FOIL, "z", 8)
	k.box(Vector3(0, .42, -.1), Vector3(.5, .2, .7), PLUM)
	k.tube(Vector3(0, .1, .75), .32, .62, .3, BONE, "z", 10)
	k.glow = true
	k.tube(Vector3(0, .1, .93), .12, .12, .06, NM, "z", 6)
	k.glow = false
	k.tube(Vector3(0, .1, .95), .03, .03, .5, STEEL, "z", 4)
	k.mirror = true
	k.tube(Vector3(.7, .05, 0), .07, .07, .5, STEEL, "x", 5)
	for i in 2:
		var x := 1.16 + i * .72
		k.box(Vector3(x, .05, 0), Vector3(.64, .09, 1.35), GUN)
		k.box(Vector3(x, .11, 0), Vector3(.56, .04, 1.24), PANEL)
		ln(k, Vector3(x, .15, -.6), Vector3(x, .15, .6), .035, NO)
		for j in 3: ln(k, Vector3(x - .27, .15, -.32 + j * .32), Vector3(x + .27, .15, -.32 + j * .32), .035, NO)
	lamp(k, Vector3(2.2, .1, .62), .08, NM)
	k.mirror = false
	bar(k, Vector3(.12, .5, -.3), Vector3(.4, .9, -.7), .04, .04, STEEL)

## Magnetic mine. Very attached to you.
static func _mag(k: Kit) -> void:
	k.ball(Vector3.ZERO, Vector3(.72, .6, .72), HULL, 8, 5)
	k.tube(Vector3(0, .42, 0), .46, .34, .3, RUST, "y", 8)
	k.glow = true
	k.tube(Vector3(0, .6, 0), .24, .18, .1, NM, "y", 8)
	k.glow = false
	k.part("spikes", Vector3.ZERO, Vector3(0, 2.6, 0))
	for i in 4:
		var a := TAU * i / 4.0
		var d := Vector3(cos(a), 0, sin(a))
		var s := Vector3(-d.z, 0, d.x)
		# horseshoe magnets, red with bone tips
		for q in [-1.0, 1.0]:
			bar(k, d * .6 + s * .24 * q, d * .98 + s * .24 * q, .17, .24, RUST)
			bar(k, d * .98 + s * .24 * q, d * 1.2 + s * .24 * q, .17, .25, BONE)
		bar(k, d * .62 - s * .3, d * .62 + s * .3, .2, .24, RUST)
	ring(k, Vector3(0, .3, 0), .66, .06, NO, 8)

## Previous tenant: an empty suit made of light. Still paying.
static func _ghost(k: Kit) -> void:
	k.outline = 0.07
	k.ball(Vector3(0, .25, .55), Vector3(.62, .5, .58), Color("8d7bb0"), 10, 6)
	k.ball(Vector3(0, .42, .78), Vector3(.44, .36, .4), INK, 8, 5)
	k.glow = true
	k.mirror = true
	k.ball(Vector3(.18, .74, .9), Vector3(.1, .07, .13), NM, 6, 4)
	k.mirror = false
	k.glow = false
	k.plate([[-.55, .3], [.55, .3], [.75, -.35], [.42, -1.0], [-.42, -1.0], [-.75, -.35]], -.15, .25, Color("5d4a86"), .7)
	k.box(Vector3(0, .32, -.25), Vector3(.5, .14, .4), BONE)
	k.mirror = true
	bar(k, Vector3(.55, .1, .1), Vector3(1.15, .15, .45), .26, .24, Color("5d4a86"), .16)
	k.ball(Vector3(1.22, .15, .52), Vector3(.17, .15, .17), BONE, 6, 4)
	for i in 3:
		var x := .12 + i * .24
		path(k, [[x, -.9], [x + .13, -1.25], [x - .04, -1.6], [x + .1, -1.95 + i * .2]], .1, .08, NM)
	path(k, [[.66, .3], [.8, -.35], [.46, -.95]], .3, .07, NM)
	k.mirror = false
	ring(k, Vector3(0, .5, .55), .6, .06, NM, 10)

# ---------- medium ----------
## Freelance mining laser: excavator yellow, one long lens, zero supervision.
static func _miner(k: Kit) -> void:
	k.plate([[-.8, .9], [.8, .9], [1.05, .1], [.8, -1.1], [-.8, -1.1], [-1.05, .1]], -.35, .2, HULL)
	k.plate([[-.7, .7], [.7, .7], [.9, .05], [.66, -.9], [-.66, -.9], [-.9, .05]], .18, .5, MUST, .84)
	k.tube(Vector3(0, .15, 1.2), .52, .4, .9, GUN, "z", 8)
	k.tube(Vector3(0, .15, 1.68), .56, .56, .16, MUST, "z", 8)
	k.glow = true
	k.tube(Vector3(0, .15, 1.8), .34, .2, .16, NM, "z", 8)
	k.tube(Vector3(0, .58, -.1), .3, .3, .1, NM, "y", 8)
	k.glow = false
	k.tube(Vector3(0, .56, -.1), .42, .4, .1, GUN, "y", 8)
	hazard(k, Vector3(0, .53, .5), 1.0, .22, 5)
	k.mirror = true
	bar(k, Vector3(.8, .1, .3), Vector3(1.75, .3, .8), .3, .26, MUST, .22)
	bar(k, Vector3(.8, .1, -.4), Vector3(1.75, .3, -.9), .3, .26, MUST, .22)
	k.tube(Vector3(1.8, .15, .85), .3, .24, .6, GUN, "y", 8)
	k.tube(Vector3(1.8, .15, -.95), .3, .24, .6, GUN, "y", 8)
	lamp(k, Vector3(1.8, .48, .85), .15, NO)
	lamp(k, Vector3(1.8, .48, -.95), .15, NO)
	path(k, [[.34, -.1], [.62, -.1], [.62, -.72], [.2, -.72]], .54, .06, NO)
	k.box(Vector3(.45, .2, -1.2), Vector3(.35, .4, .3), GUN)
	k.mirror = false

## Joint account: two pylons, one shared liability.
static func _tether(k: Kit) -> void:
	k.mirror = true
	k.tube(Vector3(4, 0, 0), .95, .8, .5, HULL, "y", 8)
	k.tube(Vector3(4, .34, 0), .72, .5, .34, PLUM2, "y", 8)
	k.box(Vector3(4, .1, 0), Vector3(2.3, .16, .4), MUST, Vector3(0, 45, 0))
	k.box(Vector3(4, .1, 0), Vector3(2.3, .16, .4), MUST, Vector3(0, -45, 0))
	k.tube(Vector3(4, .66, 0), .24, .15, .5, STEEL, "y", 6)
	k.glow = true
	k.ball(Vector3(4, 1.0, 0), Vector3(.28, .28, .28), NM, 8, 4)
	k.glow = false
	k.box(Vector3(3.2, .1, 0), Vector3(.5, .4, .55), GUN)
	engine(k, Vector3(4, .0, -.95), .22, .4)
	# the tether: zigzag current around a straight core
	var z := 1.0
	for i in 5:
		ln(k, Vector3(i * .62, .1, .2 * z * (0.0 if i == 0 else 1.0)), Vector3((i + 1) * .62, .1, -.2 * z), .07, NO)
		z = -z
	k.mirror = false
	ln(k, Vector3(-3, .1, 0), Vector3(3, .1, 0), .13, NM)

## Repo crab: two claws and a warrant.
static func _crab(k: Kit) -> void:
	k.ball(Vector3(0, 0, -.1), Vector3(1.05, .5, .85), RUST, 10, 5)
	k.plate(ngon(.62, 8, .5, Vector2(0, -.15)), .3, .56, PLUM, .75)
	k.glow = true
	k.box(Vector3(0, .58, -.15), Vector3(.5, .05, .1), NA)
	k.box(Vector3(0, .58, -.15), Vector3(.1, .05, .5), NA)
	k.glow = false
	k.mirror = true
	bar(k, Vector3(.8, .1, .3), Vector3(1.5, .2, .55), .24, .24, GUN)
	bar(k, Vector3(1.5, .2, .55), Vector3(1.25, .2, 1.15), .26, .26, RUST)
	k.solid([Vector3(1.0, .05, 1.1), Vector3(1.65, .05, 1.2), Vector3(1.75, .15, 1.75), Vector3(1.3, .15, 2.25), Vector3(1.0, .4, 1.1), Vector3(1.65, .4, 1.2), Vector3(1.7, .35, 1.7), Vector3(1.3, .25, 2.25)], [[0, 1, 2, 3], [4, 5, 6, 7], [0, 1, 5, 4], [1, 2, 6, 5], [2, 3, 7, 6], [3, 0, 4, 7]], MUST)
	bar(k, Vector3(1.05, .2, 1.2), Vector3(.72, .2, 1.95), .2, .24, MUST, .06)
	for i in 3:
		bar(k, Vector3(.85, 0, -.1 - i * .25), Vector3(1.55, .15, -.35 - i * .4), .13, .13, GUN)
		bar(k, Vector3(1.55, .15, -.35 - i * .4), Vector3(1.75, -.35, -.2 - i * .5), .1, .1, STEEL)
	k.tube(Vector3(.28, .3, .75), .05, .05, .35, STEEL, "y", 5)
	k.glow = true
	k.ball(Vector3(.28, .52, .75), Vector3(.14, .14, .14), NM, 6, 4)
	k.glow = false
	path(k, [[.5, .4], [.8, .0], [.6, -.6]], .42, .06, NM)
	k.mirror = false
	engine(k, Vector3(0, .05, -1.0), .26, .4)

# ---------- large ----------
## Helium hauler: a truss with six very explosive balloons.
static func _hauler(k: Kit) -> void:
	k.box(Vector3(0, -.1, -.3), Vector3(.7, .4, 5.6), GUN)
	for i in 5: k.box(Vector3(0, .12, -2.7 + i * 1.15), Vector3(1.6, .12, .16), STEEL)
	path(k, [[0, -2.8], [0, 1.9]], .16, .1, NO)
	k.mirror = true
	for i in 3: sphere_tank(k, Vector3(1.35, .1, -2.0 + i * 1.75), .86, [BONE, MUST, BONE][i], [NO, NM, NO][i])
	bar(k, Vector3(2.3, .1, -2.4), Vector3(2.3, .1, 1.9), .12, .12, STEEL)
	engine(k, Vector3(.7, .0, -3.3), .38, .8)
	gun(k, Vector3(.95, .0, 2.75), 1.0, .11)
	k.mirror = false
	k.plate([[-.95, 2.1], [.95, 2.1], [.75, 3.2], [.35, 3.6], [-.35, 3.6], [-.75, 3.2]], -.3, .35, RUST, .85)
	k.plate([[-.5, 2.75], [.5, 2.75], [.3, 3.4], [-.3, 3.4]], .33, .6, INK, .75)
	k.glow = true
	k.box(Vector3(0, .62, 3.02), Vector3(.5, .04, .12), NA)
	k.glow = false
	hazard(k, Vector3(0, .38, 2.4), 1.4, .28, 6)

## Air condo: penthouse, pool, four lift engines, armed balconies.
static func _condo(k: Kit) -> void:
	var W := Color("8b7f9c")
	k.box(Vector3(0, -.5, 0), Vector3(4.4, .7, 3.8), HULL)
	k.box(Vector3(0, .15, 0), Vector3(3.9, .7, 3.3), W)
	k.box(Vector3(-.75, .75, -.35), Vector3(2.0, .7, 2.2), Color("a497b4"))
	k.box(Vector3(-.75, 1.15, -.35), Vector3(1.7, .14, 1.9), PLUM)
	k.box(Vector3(-1.1, 1.35, -.7), Vector3(.6, .35, .6), GUN)          # air conditioning, a lie
	k.tube(Vector3(-.4, 1.3, .1), .2, .2, .25, STEEL, "y", 8)
	# pool and parasols
	k.box(Vector3(1.15, .53, .35), Vector3(1.15, .08, 1.9), BONE)
	k.box(Vector3(1.15, .58, .35), Vector3(.92, .06, 1.65), Color("35648c"))
	k.tube(Vector3(1.1, .85, -1.1), .5, .04, .22, PINK, "y", 8)
	k.tube(Vector3(-.1, .85, 1.2), .42, .04, .2, MUST, "y", 8)
	# lit windows on the two visible fronts and the rims
	k.glow = true
	for i in 6: k.box(Vector3(-1.6 + i * .64, .22, 1.67), Vector3(.34, .3, .05), NA if i % 3 != 1 else Color("5a2030"))
	for i in 4: k.box(Vector3(-1.5 + i * .5, .8, .77), Vector3(.28, .3, .05), NA if i != 2 else Color("5a2030"))
	k.glow = false
	path(k, [[-1.9, 1.6], [1.9, 1.6], [1.9, -1.6], [-1.9, -1.6], [-1.9, 1.6]], .53, .08, NM)
	k.mirror = true
	for z in [-1.9, 1.7]:
		k.tube(Vector3(2.55, -.1, z), .72, .6, .8, GUN, "y", 10)
		k.tube(Vector3(2.55, .3, z), .78, .78, .12, RUST, "y", 10)
		k.glow = true
		k.tube(Vector3(2.55, .38, z), .42, .42, .06, NO, "y", 8)
		k.glow = false
		k.box(Vector3(2.55, .43, z), Vector3(1.2, .05, .1), GUN)
	gun(k, Vector3(1.3, -.3, 2.2), 1.0, .13)
	k.mirror = false
	k.box(Vector3(0, .1, 1.95), Vector3(1.3, .3, .5), RUST)
	k.glow = true
	k.box(Vector3(0, .27, 1.98), Vector3(1.0, .05, .2), NM)
	k.glow = false

# ---------- ground ----------
static func _pad(k: Kit, r: float, n := 8, col := GUN) -> void:
	k.plate(ngon(r, n), -.6, .1, col, .94)

## Oxygen, metered. Explodes free of charge.
static func _o2(k: Kit) -> void:
	_pad(k, 1.45, 6)
	for q in [Vector3(-.5, 0, .35), Vector3(.5, 0, .35), Vector3(0, 0, -.5)]:
		k.tube(q + Vector3(0, .75, 0), .44, .44, 1.35, BONE, "y", 10)
		k.tube(q + Vector3(0, .85, 0), .47, .47, .3, RUST, "y", 10)
		k.ball(q + Vector3(0, 1.42, 0), Vector3(.42, .28, .42), BONE, 10, 4)
		k.tube(q + Vector3(0, 1.75, 0), .13, .1, .2, STEEL, "y", 6)
		lamp(k, q + Vector3(0, 1.88, 0), .13, NO)
	ring(k, Vector3(0, .14, 0), 1.22, .08, NM, 6)

## Mobility buggy: striped canopy, four wheels, one grudge.
static func _buggy(k: Kit) -> void:
	k.mirror = true
	for z in [-.95, .95]:
		k.tube(Vector3(1.0, .3, z), .5, .5, .38, GUN, "x", 10)
		k.tube(Vector3(1.2, .3, z), .26, .26, .06, STEEL, "x", 6)
	k.mirror = false
	k.box(Vector3(0, .4, 0), Vector3(1.4, .3, 2.7), PLUM2)
	k.box(Vector3(0, .6, .95), Vector3(1.2, .3, .7), RUST, Vector3(12, 0, 0))
	for x in [-.55, .55]:
		for z in [-.95, .35]: k.tube(Vector3(x, 1.0, z), .04, .04, .9, STEEL, "y", 4)
	for i in 5: k.box(Vector3(-.64 + i * .32, 1.48, -.3), Vector3(.32, .1, 1.75), PINK if i % 2 == 0 else BONE)
	gun(k, Vector3(0, 1.0, 1.0), 1.1, .1)
	k.glow = true
	k.box(Vector3(-.45, .62, 1.34), Vector3(.22, .16, .06), NA)
	k.box(Vector3(.45, .62, 1.34), Vector3(.22, .16, .06), NA)
	k.box(Vector3(0, .62, -1.36), Vector3(1.0, .08, .05), NM)
	k.glow = false
	k.tube(Vector3(.5, 1.2, -1.25), .02, .02, 1.4, STEEL, "y", 4)
	k.box(Vector3(.5, 1.85, -1.42), Vector3(.03, .2, .34), RUST)

## Security dome. Protects the residents from leaving.
static func _dome(k: Kit) -> void:
	_pad(k, 2.05, 8)
	k.tube(Vector3(0, .35, 0), 1.65, 1.5, .5, PLUM, "y", 12)
	for i in 8:
		var a := TAU * (i + .5) / 8
		k.box(Vector3(cos(a) * 1.72, .3, sin(a) * 1.72), Vector3(.24, .5, .4), MUST, Vector3(0, -rad_to_deg(a), 0))
	ring(k, Vector3(0, .63, 0), 1.42, .1, NM, 12)
	k.tube(Vector3(0, .7, 0), 1.2, 1.1, .3, GUN, "y", 10)

static func _dome_gun(k: Kit) -> void:
	k.ball(Vector3(0, .35, 0), Vector3(.95, .6, .95), RUST, 10, 6)
	k.box(Vector3(0, .8, -.1), Vector3(.3, .22, 1.0), HULL)
	k.mirror = true
	gun(k, Vector3(.42, .4, 1.2), 1.5, .13)
	k.mirror = false
	lamp(k, Vector3(0, .95, .2), .16, NM)

static func _bogie(k: Kit, l: float) -> void:
	k.box(Vector3(0, .25, 0), Vector3(2.0, .3, l), GUN)
	k.mirror = true
	ln(k, Vector3(1.05, .3, -l * .48), Vector3(1.05, .3, l * .48), .08, NO)
	k.mirror = false

## The 09:15 helium express. Late since 2069.
static func _loco(k: Kit) -> void:
	_bogie(k, 4.4)
	k.plate([[-.95, -2.1], [.95, -2.1], [.95, 1.0], [.5, 2.4], [-.5, 2.4], [-.95, 1.0]], .4, 1.3, RUST, .84)
	k.plate([[-.55, .8], [.55, .8], [.3, 1.8], [-.3, 1.8]], 1.28, 1.5, INK, .8)
	k.box(Vector3(0, 1.4, -.7), Vector3(.5, .25, 2.2), MUST)
	for i in 3: k.box(Vector3(0, 1.45, -1.5 + i * .7), Vector3(1.3, .12, .2), GUN)
	k.glow = true
	k.box(Vector3(0, 1.56, 1.2), Vector3(.7, .05, .12), NA)
	k.mirror = true
	k.ball(Vector3(.4, .9, 2.2), Vector3(.18, .18, .18), NA, 6, 4)
	k.glow = false
	gun(k, Vector3(.75, 1.4, .2), .9, .1)
	k.mirror = false

static func _wagon(k: Kit) -> void:
	_bogie(k, 3.4)
	k.tube(Vector3(0, 1.1, 0), .85, .85, 2.7, BONE, "z", 12)
	for z in [-1.0, 0.0, 1.0]: k.tube(Vector3(0, 1.1, z), .9, .9, .2, RUST if z == 0.0 else GUN, "z", 12)
	k.tube(Vector3(0, 1.1, 1.5), .8, .45, .3, STEEL, "z", 10)
	k.tube(Vector3(0, 1.1, -1.5), .45, .8, .3, STEEL, "z", 10)
	k.tube(Vector3(0, 2.0, .5), .25, .2, .2, STEEL, "y", 6)
	lamp(k, Vector3(0, 2.02, -.5), .16, NM)

## Regolith harvester: eats the view, twenty square metres at a time.
static func _harvester(k: Kit) -> void:
	k.mirror = true
	k.box(Vector3(1.9, .45, -.5), Vector3(.8, .9, 4.6), GUN)
	for i in 6: k.box(Vector3(1.9, .93, -2.4 + i * .78), Vector3(.86, .1, .3), STEEL)
	k.mirror = false
	k.plate([[-1.6, 1.3], [1.6, 1.3], [1.6, -2.4], [-1.6, -2.4]], .5, 1.7, MUST, .88)
	k.plate([[-1.0, .9], [.2, .9], [.2, -.2], [-1.0, -.2]], 1.68, 2.4, RUST, .8)
	k.box(Vector3(-.4, 2.0, .9), Vector3(.9, .4, .1), INK)
	k.box(Vector3(.8, 1.9, -1.2), Vector3(1.1, .5, 1.9), PLUM)
	k.tube(Vector3(-.7, 2.2, -1.4), .3, .24, 1.1, GUN, "y", 8)
	k.tube(Vector3(-.7, 2.2, -2.0), .3, .24, 1.1, GUN, "y", 8)
	lamp(k, Vector3(-.7, 2.8, -1.4), .2, NO)
	lamp(k, Vector3(-.7, 2.8, -2.0), .2, NO)
	path(k, [[.45, -.4], [1.2, -.4], [1.2, -2.0], [.45, -2.0], [.45, -.4]], 2.18, .08, NM)
	hazard(k, Vector3(0, 1.72, 1.15), 2.6, .3, 9)
	k.mirror = true
	bar(k, Vector3(1.5, 1.0, 1.0), Vector3(1.9, .9, 2.6), .3, .35, RUST)
	k.mirror = false
	k.part("wheel", Vector3(0, .95, 2.7), Vector3(5, 0, 0))
	k.tube(Vector3.ZERO, .55, .55, 3.5, STEEL, "x", 8)
	for i in 6:
		var a := TAU * i / 6
		for x in [-1.3, 0.0, 1.3]: k.box(Vector3(x + (.3 if i % 2 else -.3), cos(a) * .7, sin(a) * .7), Vector3(.6, .32, .5), RUST, Vector3(rad_to_deg(a), 0, 0))

# ---------- mini-boss: the perpetual care unit ----------
static func _care_core(k: Kit) -> void:
	k.plate([[-1.9, 2.0], [1.9, 2.0], [2.3, .4], [1.9, -2.9], [-1.9, -2.9], [-2.3, .4]], -.8, .1, HULL)
	k.plate([[-1.7, 1.7], [1.7, 1.7], [2.0, .3], [1.6, -2.6], [-1.6, -2.6], [-2.0, .3]], .08, .75, PLUM, .88)
	# chapel cabin with a pitched roof and a lit rose window
	k.solid([Vector3(-1.0, .7, 1.0), Vector3(1.0, .7, 1.0), Vector3(1.0, .7, -1.4), Vector3(-1.0, .7, -1.4), Vector3(-1.0, 1.3, 1.0), Vector3(1.0, 1.3, 1.0), Vector3(1.0, 1.3, -1.4), Vector3(-1.0, 1.3, -1.4), Vector3(0, 2.1, 1.0), Vector3(0, 2.1, -1.4)],
		[[0, 1, 5, 8, 4], [3, 2, 6, 9, 7], [0, 3, 7, 4], [1, 2, 6, 5], [4, 7, 9, 8], [5, 6, 9, 8], [0, 1, 2, 3]], RUST)
	for i in 5: k.box(Vector3(0, 2.05, 0.8 - i * .5), Vector3(.24, .24, .16), MUST)
	k.glow = true
	k.tube(Vector3(0, 1.35, 1.04), .4, .4, .08, NA, "z", 8)
	k.glow = false
	k.box(Vector3(0, 1.35, 1.1), Vector3(.8, .07, .06), INK)
	k.box(Vector3(0, 1.35, 1.1), Vector3(.07, .8, .06), INK)
	k.mirror = true
	# wreath racks and headstone armour along the flanks
	for i in 3:
		k.plate([[1.35, .9 - i * 1.15], [1.95, .9 - i * 1.15], [1.95, .2 - i * 1.15], [1.35, .2 - i * 1.15]], .7, 1.15, BONE, .8)
		k.box(Vector3(1.65, 1.17, .55 - i * 1.15), Vector3(.3, .03, .06), INK)
	engine(k, Vector3(1.0, .1, -3.1), .5, .9)
	ln(k, Vector3(2.15, .4, .4), Vector3(1.75, .5, -2.6), .1, NM)
	ln(k, Vector3(1.8, .5, 1.75), Vector3(2.15, .4, .4), .1, NM)
	k.tube(Vector3(2.4, .1, .6), .45, .45, .8, GUN, "y", 8)
	lamp(k, Vector3(2.4, .55, .6), .22, NO)
	k.mirror = false
	path(k, [[-1.2, -2.0], [-1.2, -2.4], [1.2, -2.4], [1.2, -2.0]], .8, .09, NO)

static func _care_arm(k: Kit, s: float) -> void:
	# from the shoulder (inwards) to a gravedigger's shovel at the front
	bar(k, Vector3(-1.5 * s, .1, -.9), Vector3(.5 * s, .5, -1.1), .5, .5, MUST)
	k.tube(Vector3(.5 * s, .4, -1.1), .5, .5, .8, GUN, "y", 8)
	lamp(k, Vector3(.5 * s, .84, -1.1), .24, NM)
	bar(k, Vector3(.5 * s, .5, -1.0), Vector3(.35 * s, .1, .9), .5, .45, MUST, .36)
	bar(k, Vector3(.82 * s, .6, -.8), Vector3(.55 * s, .3, .8), .15, .15, STEEL)
	k.plate([[.35 * s - 1.0, .9], [.35 * s + 1.0, .9], [.35 * s + 1.05, 1.7], [.35 * s + .5, 2.3], [.35 * s - .5, 2.3], [.35 * s - 1.05, 1.7]], -.2, .25, STEEL, .85)
	hazard(k, Vector3(.35 * s, .27, 1.15), 1.6, .3, 6)
	path(k, [[.35 * s - .8, 1.6], [.35 * s, 2.1], [.35 * s + .8, 1.6]], .27, .09, NO)

static func _care_mower(k: Kit) -> void:
	k.box(Vector3(0, 0, 0), Vector3(3.4, .5, .9), RUST)
	k.box(Vector3(0, .3, -.1), Vector3(3.0, .1, .5), GUN)
	path(k, [[-1.5, .3], [1.5, .3]], .28, .1, NM)
	k.part("blade", Vector3(0, .0, .65), Vector3(14, 0, 0))
	k.tube(Vector3.ZERO, .16, .16, 3.3, STEEL, "x", 6)
	for i in 5:
		for x in 4: k.box(Vector3(-1.2 + x * .8, cos(TAU * i / 5 + x * .4) * .42, sin(TAU * i / 5 + x * .4) * .42), Vector3(.7, .06, .3), BONE, Vector3(rad_to_deg(TAU * i / 5 + x * .4), 0, 0))

static func _care_coffin(k: Kit) -> void:
	k.box(Vector3(0, -.2, 0), Vector3(2.8, .4, 2.0), GUN)
	k.mirror = true
	k.plate([[.2, .9], [1.0, .9], [1.25, .3], [.95, -1.0], [.25, -1.0], [-.02, .3]], 0, .5, Color("6b3f2e"), .84)
	k.box(Vector3(.6, .54, .1), Vector3(.1, .05, 1.1), MUST)
	k.box(Vector3(.6, .54, .3), Vector3(.5, .05, .1), MUST)
	lamp(k, Vector3(.6, .1, 1.02), .15, NM)
	k.mirror = false

# ---------- mini-boss: the night manager ----------
static func _night_core(k: Kit) -> void:
	# a lighthouse without a sea: moth-shaped satellite around a socket for the lamp (at z = +1.4)
	k.plate(ngon(2.1, 10, .5, Vector2(0, .6)), -.7, .15, HULL, .92)
	k.plate(ngon(1.95, 10, .5, Vector2(0, .6)), .13, .5, PLUM, .8)
	k.plate([[-.9, -.7], [.9, -.7], [.55, -4.2], [-.55, -4.2]], -.5, .45, PLUM2, .75)
	for i in 5: k.box(Vector3(0, .42, -1.3 - i * .62), Vector3(1.5 - i * .18, .24, .26), MUST if i % 2 == 0 else GUN)
	k.mirror = true
	bar(k, Vector3(.4, .3, 2.2), Vector3(1.3, .7, 3.7), .12, .12, STEEL, .06)
	lamp(k, Vector3(1.35, .75, 3.75), .22, NM)
	bar(k, Vector3(1.4, .0, .2), Vector3(3.0, .1, -.2), .5, .4, GUN)
	bar(k, Vector3(.6, .0, -1.6), Vector3(2.6, .1, -2.2), .35, .3, GUN)
	engine(k, Vector3(.35, .05, -4.3), .28, .6)
	path(k, [[1.7, .4], [1.4, -.6], [.7, -1.0], [.45, -3.8]], .55, .09, NO)
	# manager's tie, seen from above
	k.mirror = false
	k.plate([[-.18, -.75], [.18, -.75], [.3, -2.6], [0, -3.1], [-.3, -2.6]], .5, .62, RUST)
	ring(k, Vector3(0, .5, .6), 1.62, .1, NM, 14)

static func _night_wing(k: Kit, s: float) -> void:
	var a := [[-2.0 * s, -.4], [-1.6 * s, 1.0], [1.6 * s, 2.2], [2.5 * s, .9], [2.2 * s, -1.2], [-.4 * s, -1.5]]
	k.plate(a, -.12, .1, GUN)
	k.plate([[-1.5 * s, -.2], [-1.2 * s, .8], [.1 * s, 1.3], [.1 * s, -1.2], [-.4 * s, -1.2]], .08, .18, PANEL, .95)
	k.plate([[.3 * s, 1.35], [1.5 * s, 1.85], [2.2 * s, .8], [1.95 * s, -.95], [.3 * s, -1.15]], .08, .18, Color("5b2a68"), .95)
	for i in 3: ln(k, Vector3((.6 + i * .45) * s, .21, -1.0), Vector3((.6 + i * .45) * s, .21, 1.35), .05, NO)
	for i in 3: ln(k, Vector3((-1.2 + i * .42) * s, .21, -.3 - i * .2), Vector3((-1.2 + i * .42) * s, .21, .7 + i * .15), .05, NO)
	# the moth's false eye
	k.tube(Vector3(1.15 * s, .22, .4), .62, .55, .12, BONE, "y", 10)
	k.tube(Vector3(1.15 * s, .3, .4), .38, .34, .08, INK, "y", 8)
	lamp(k, Vector3(1.15 * s, .37, .4), .18, NM)

static func _night_lamp(k: Kit) -> void:
	k.tube(Vector3(0, .1, 0), 1.1, 1.0, .5, GUN, "y", 12)
	k.tube(Vector3(0, .4, -.3), .85, .7, .3, MUST, "y", 10)
	k.tube(Vector3(0, .35, .7), .55, 1.0, .9, STEEL, "z", 12)
	k.glow = true
	k.tube(Vector3(0, .35, 1.18), .82, .7, .1, NA, "z", 12)
	k.glow = false
	k.box(Vector3(0, .9, .6), Vector3(.2, .3, 1.0), RUST)
	lamp(k, Vector3(0, .58, -.3), .3, NO)

# ---------- chapter boss: the head of lunar resources ----------
static func _rig_core(k: Kit) -> void:
	# abdomen, waist and cab of a mining spider in management colours
	k.plate([[-2.6, 2.2], [2.6, 2.2], [3.4, .6], [3.0, -1.8], [-3.0, -1.8], [-3.4, .6]], -1.2, -.1, HULL, .95)
	k.plate([[-2.4, 1.9], [2.4, 1.9], [3.0, .5], [2.6, -1.6], [-2.6, -1.6], [-3.0, .5]], -.12, .7, MUST, .85)
	k.plate([[-1.4, -1.5], [1.4, -1.5], [2.1, -3.2], [1.6, -5.2], [-1.6, -5.2], [-2.1, -3.2]], -1.0, .3, PLUM, .85)
	for i in 4: k.box(Vector3(0, .3, -2.0 - i * .95), Vector3(3.0 - absf(i - 1.0) * .4, .3, .3), GUN)
	# the head: bald, purple, glaring
	k.tube(Vector3(0, .8, .3), 1.75, 1.6, .5, GUN, "y", 14)
	k.ball(Vector3(0, 1.0, .3), Vector3(1.4, 1.1, 1.4), Color("6d479a"), 12, 6)
	k.plate(ngon(.6, 10, .5, Vector2(-.3, .1)), 2.0, 2.1, Color("a789d8"), .6)
	k.mirror = true
	k.glow = true
	k.box(Vector3(.52, 1.75, 1.05), Vector3(.5, .12, .22), NM, Vector3(35, -18, -18))      # eyes under a stern brow
	k.glow = false
	k.box(Vector3(.55, 1.95, .8), Vector3(.75, .14, .16), INK, Vector3(25, -20, -18))
	k.mirror = false
	ring(k, Vector3(0, 1.08, .3), 1.68, .1, NO, 14)
	# collar and tie down the front plate
	k.mirror = true
	k.plate([[.05, 1.35], [.9, 1.2], [.75, 1.95], [.3, 2.0]], .7, .95, BONE, .85)
	k.mirror = false
	k.plate([[-.2, 1.55], [.2, 1.55], [.42, 2.6], [0, 3.15], [-.42, 2.6]], .75, .98, RUST, .85)
	k.box(Vector3(0, 1.0, 2.15), Vector3(.62, .05, .12), MUST, Vector3(0, 25, 0))
	k.box(Vector3(0, 1.0, 2.5), Vector3(.62, .05, .12), MUST, Vector3(0, 25, 0))
	# hips for four legs, shoulders for the lasers
	k.mirror = true
	k.tube(Vector3(3.1, 0, 1.0), .75, .65, 1.1, GUN, "y", 10)
	k.tube(Vector3(2.8, 0, -1.6), .75, .65, 1.1, GUN, "y", 10)
	lamp(k, Vector3(3.1, .6, 1.0), .3, NO)
	lamp(k, Vector3(2.8, .6, -1.6), .3, NO)
	bar(k, Vector3(1.9, .1, 1.8), Vector3(2.7, .2, 3.6), .6, .5, STEEL)
	for i in 3:
		k.tube(Vector3(2.15, .85, .9 - i * .75), .17, .14, .5, STEEL, "y", 6)
		lamp(k, Vector3(2.15, 1.12, .9 - i * .75), .13, NO)
	path(k, [[1.9, 1.5], [2.6, .45], [2.25, -1.35], [1.2, -1.35]], .74, .1, NM)
	engine(k, Vector3(.8, -.3, -5.4), .55, .9)
	ln(k, Vector3(1.1, .4, -1.8), Vector3(1.6, .33, -3.2), .1, NM)
	ln(k, Vector3(1.6, .33, -3.2), Vector3(1.2, .33, -4.9), .1, NM)
	k.mirror = false
	hazard(k, Vector3(0, .74, -1.15), 3.6, .4, 9)
	# drill mount
	k.box(Vector3(0, -.3, 2.7), Vector3(2.0, .7, 1.4), GUN)

static func _rig_leg(k: Kit, s: float, f: float) -> void:
	# hip side is inwards; knee high, foot outwards. Origin = middle of the thigh.
	var hip := Vector3(-3.0 * s, .0, -.6 * f)
	var knee := Vector3(.6 * s, 1.5, .5 * f)
	var foot := Vector3(2.4 * s, -1.4, 3.2 * f)
	bar(k, hip, knee, .7, .7, MUST, .95)
	bar(k, hip.lerp(knee, .15) + Vector3(0, .42, 0), knee + Vector3(0, .42, 0), .32, .2, PLUM)
	ln(k, hip.lerp(knee, .15) + Vector3(0, .56, 0), knee + Vector3(0, .56, 0), .1, NM)
	k.tube(knee, .75, .75, .95, GUN, "y", 10)
	k.tube(knee + Vector3(0, .5, 0), .5, .42, .25, RUST, "y", 8)
	lamp(k, knee + Vector3(0, .68, 0), .26, NO)
	bar(k, knee, foot, .75, .7, RUST, .4)
	bar(k, knee.lerp(foot, .15) + Vector3(.45 * s, .25, 0), knee.lerp(foot, .75) + Vector3(.3 * s, .2, 0), .16, .16, STEEL)
	ln(k, knee.lerp(foot, .2) + Vector3(0, .42, 0), knee.lerp(foot, .9) + Vector3(0, .36, 0), .09, NO)
	k.cone(foot + Vector3(.1 * s, -.1, .5 * f), .42, 1.2, STEEL, "z", 6, Vector3(0, 0 if f < 0.0 else 180, 0))

static func _rig_laser(k: Kit) -> void:
	k.tube(Vector3(0, .1, 0), .95, .85, .6, GUN, "y", 10)
	k.box(Vector3(0, .45, -.1), Vector3(1.1, .7, 1.5), RUST)
	k.box(Vector3(0, .85, -.2), Vector3(.7, .14, 1.0), MUST)
	k.tube(Vector3(0, .45, 1.2), .42, .34, 1.4, STEEL, "z", 8)
	for i in 3: k.tube(Vector3(0, .45, .8 + i * .42), .52, .52, .14, GUN, "z", 8)
	k.glow = true
	k.tube(Vector3(0, .45, 1.96), .3, .22, .16, NM, "z", 8)
	k.box(Vector3(0, .94, -.2), Vector3(.14, .05, .8), NM)
	k.glow = false

static func _rig_drill(k: Kit) -> void:
	k.tube(Vector3(0, 0, -.6), 1.05, 1.05, .8, GUN, "z", 10)
	k.tube(Vector3(0, 0, -.35), 1.2, 1.2, .25, MUST, "z", 10)
	k.part("bit", Vector3.ZERO, Vector3(0, 0, 9))
	for i in 4:
		var r := 1.05 - i * .27
		k.tube(Vector3(0, 0, .1 + i * .62), r, maxf(.05, r - .27), .62, STEEL if i % 2 == 0 else RUST, "z", 8)
		for j in 3:
			var a := TAU * j / 3 + i * .7
			k.box(Vector3(cos(a) * r, sin(a) * r, i * .62), Vector3(.24, .24, .5), BONE, Vector3(0, 0, rad_to_deg(a)))
	k.glow = true
	k.tube(Vector3(0, 0, 2.55), .16, .02, .3, NM, "z", 6)
	k.glow = false

static func _rig_tank(k: Kit) -> void:
	k.box(Vector3(0, -.2, 0), Vector3(2.8, .4, 2.4), GUN)
	k.mirror = true
	sphere_tank(k, Vector3(.75, .5, .0), .85, BONE, NO)
	k.mirror = false
	bar(k, Vector3(-1.4, .9, -.95), Vector3(1.4, .9, -.95), .2, .2, STEEL)
	k.glow = true
	k.box(Vector3(0, 1.0, .75), Vector3(.8, .08, .2), NM)
	k.glow = false
