extends RefCounted
## NO FIXED ADDRESS: pirates in other people's ships. Tarred wood, mismatched plates, bone and red cloth. Noses to +z.
## Pieces for the scenery (terrain/nofix.gd) are in piece().
const S := preload("res://models/ships.gd")
const L := preload("res://models/ledger.gd")
const LEAN := preload("res://models/thrift.gd")
const TAR := Color("1d161c")
const WOOD := Color("5e3a26")
const WOOD2 := Color("84532f")
const PLATE := Color("5a5266")
const PLATE2 := Color("8a8098")
const BONE := Color("e4d9c0")
const CLOTH := Color("b01f38")
const BLACK := Color("17131f")
const BRASS := Color("b98a38")
const OR := Color("c24a00")
const RD := Color("c00824")
const MG := Color("b3085a")
const HOT := Color("ffd8c0")

static func build(name: String) -> Node3D:
	var k := Kit.new()
	k.outline = .06
	match name:
		"dinghy": _dinghy(k)
		"parrot": _parrot(k)
		"hook": _hook(k)
		"broadside": _broadside(k)
		"home": _home(k)
		"rum": _rum(k)
		"gun": _gun(k)
		"gun_top": _gun_top(k)
		"policy": _policy(k)
		"policy_bat_l": _battery(k, -1.0)
		"policy_bat_r": _battery(k, 1.0)
		"policy_counter": _counter(k)
		"policy_nest": _nest(k)
		_: return null
	return LEAN.lean(k.build(), 1.3)

static func gb(k: Kit, p: Vector3, s: Vector3, c: Color, rot := Vector3.ZERO) -> void: L.gb(k, p, s, c, rot)

## Skull and bones, lying flat, chin to +z.
static func skull(k: Kit, p: Vector3, s: float, c := BONE, eye := RD) -> void:
	for a in [38.0, -38.0]:
		k.box(p + Vector3(0, 0, .25) * s, Vector3(2.0, .06, .2) * s, c.darkened(.12), Vector3(0, a, 0))
	k.tube(p + Vector3(0, .06, -.12) * s, .5 * s, .46 * s, .14 * s, c, "y", 10)
	k.box(p + Vector3(0, .06, .36) * s, Vector3(.5, .14, .4) * s, c)
	for x in [-1, 1]:
		var g := k.glow
		k.glow = eye != Color.BLACK
		k.box(p + Vector3(x * .2, .15, -.06) * s, Vector3(.2, .05, .22) * s, eye if k.glow else TAR)
		k.glow = g

static func cannon(k: Kit, p: Vector3, l: float, r := .16) -> void:
	k.tube(p + Vector3(0, 0, l * .5), r * 1.15, r * .85, l, TAR, "z", 8)
	k.tube(p + Vector3(0, 0, l), r * 1.2, r * 1.2, r * .8, BRASS, "z", 8)
	k.glow = true
	k.tube(p + Vector3(0, 0, l + r * .5), r * .7, r * .7, .05, OR, "z", 8)
	k.glow = false

# ---------- popcorn ----------
static func _dinghy(k: Kit) -> void:     # borrowed, in the sense of kept
	k.plate([[0, 1.5], [.6, .7], [.66, -.8], [.45, -1.15], [-.45, -1.15], [-.66, -.8], [-.6, .7]], -.35, .12, WOOD2, 1.0)
	k.plate([[0, 1.15], [.42, .55], [.46, -.85], [-.46, -.85], [-.42, .55]], .1, .16, TAR)
	for z in [-.55, .35]: k.box(Vector3(0, .2, z), Vector3(1.05, .08, .24), WOOD)
	k.mirror = true
	k.box(Vector3(.95, .2, -.1), Vector3(1.0, .08, .12), BONE, Vector3(0, 24, 0))       # oars, in space
	k.box(Vector3(1.45, .2, -.36), Vector3(.45, .08, .28), BONE, Vector3(0, 24, 0))
	S.path(k, [[.05, 1.35], [.58, .65], [.63, -.75]], .16, .07, OR)
	k.mirror = false
	k.ball(Vector3(0, .5, -.15), Vector3(.3, .3, .3), Color("c98c68"), 8, 4)
	k.box(Vector3(0, .72, -.2), Vector3(.95, .1, .3), BLACK)
	k.box(Vector3(0, .8, -.2), Vector3(.5, .12, .24), CLOTH)
	L.thruster(k, 0, -.1, -1.2, .24, OR)

static func _parrot(k: Kit) -> void:     # repeats everything, including the shooting
	k.ball(Vector3(0, 0, 0), Vector3(.42, .36, .8), CLOTH, 8, 4)
	k.ball(Vector3(0, .16, .72), Vector3(.36, .34, .36), CLOTH.lightened(.08), 8, 4)
	k.cone(Vector3(0, .1, 1.18), .2, .5, BRASS, "z", 6, Vector3(0, 180, 0))
	k.mirror = true
	k.plate([[.3, .4], [1.25, .5], [1.75, -.1], [1.3, -.25], [.35, -.4]], -.02, .1, Color("c4552a"), .95)
	k.plate([[.9, .1], [1.75, -.1], [1.55, -.7], [1.2, -.5], [.8, -.55]], -.08, .02, Color("7a2a6a"), .95)
	S.path(k, [[.35, .35], [1.2, .42], [1.65, -.08]], .14, .07, OR)
	k.ball(Vector3(.2, .38, .84), Vector3(.12, .1, .12), BONE, 6, 3)
	k.mirror = false
	k.box(Vector3(-.2, .47, .86), Vector3(.24, .06, .24), BLACK)       # eye patch
	k.plate([[-.2, -.6], [.2, -.6], [.34, -1.7], [0, -1.45], [-.34, -1.7]], -.06, .06, Color("7a2a6a"))
	gb(k, Vector3(0, .1, -1.15), Vector3(.08, .04, .8), MG)

static func _hook(k: Kit) -> void:       # grasping by nature
	k.tube(Vector3(0, 0, .1), .2, .2, 1.4, PLATE2, "z", 7)
	k.tube(Vector3(0, 0, -.55), .36, .36, .3, BRASS, "z", 8)
	for i in 4:
		var b := Basis(Vector3(0, 0, 1), TAU * i / 4 + PI / 4)
		var a := [b * Vector3(0, .05, .55), b * Vector3(0, .7, 1.0), b * Vector3(0, 1.0, .5), b * Vector3(0, .82, .05)]
		for j in 3:
			var m: Vector3 = (a[j] + a[j + 1]) * .5
			var d: Vector3 = a[j + 1] - a[j]
			var up := Vector3.UP if absf(d.normalized().y) < .9 else Vector3.RIGHT
			var e := Basis.looking_at(d, up).get_euler() * 180.0 / PI
			k.box(m, Vector3(.2 - j * .03, .2 - j * .03, d.length() + .1), PLATE2.lightened(.1), e)
	gb(k, Vector3(0, .02, .95), Vector3(.3, .3, .3), RD, Vector3(45, 45, 0))
	for i in 5: k.box(Vector3(sin(i * 1.5) * .12, 0, -.95 - i * .34), Vector3(.24 if i % 2 else .1, .1 if i % 2 else .24, .34), PLATE)
	gb(k, Vector3(0, .16, .1), Vector3(.08, .06, 1.1), OR)

# ---------- medium ----------
static func _broadside(k: Kit) -> void:  # sails sideways, because that is where the cannons are
	k.plate([[-3.0, .1], [-2.2, .75], [2.0, .75], [2.6, .45], [2.6, -.6], [2.0, -.85], [-2.2, -.7]], -.5, .25, WOOD, .95)
	k.plate([[-2.5, .1], [-1.9, .5], [1.8, .5], [2.3, .25], [2.3, -.4], [1.8, -.6], [-1.9, -.5]], .24, .32, WOOD2)
	for x in [-1.4, -.5, .4, 1.3]: k.box(Vector3(x, .34, 0), Vector3(.06, .04, 1.0), WOOD)
	k.box(Vector3(2.15, .5, -.05), Vector3(.9, .5, 1.1), PLATE)
	gb(k, Vector3(2.15, .78, -.05), Vector3(.5, .05, .7), MG)
	for i in 4: cannon(k, Vector3(-1.65 + i * 1.0, -.05, .6), .75, .17)
	S.path(k, [[-2.85, .15], [-2.15, .72], [2.0, .72]], .3, .08, OR)
	k.tube(Vector3(-.4, .9, -.1), .1, .1, 1.3, TAR, "y", 6)
	k.box(Vector3(-.4, 1.45, -.45), Vector3(2.5, .1, 1.35), BLACK, Vector3(12, 0, 0))       # the flag: black, borrowed
	skull(k, Vector3(-.4, 1.54, -.6), .52)
	for x in [-1.6, 1.4]: L.thruster(k, x, -.1, -.95, .24, OR)

# ---------- large ----------
static func _home(k: Kit) -> void:       # a mobile home. It was not mobile when they found it
	k.plate([[-3.2, 2.0], [3.2, 2.0], [3.5, 1.5], [3.5, -2.2], [-3.5, -2.2], [-3.5, 1.5]], -1.0, -.3, PLATE)
	k.box(Vector3(0, -.25, 0), Vector3(6.6, .12, 4.0), Color("3f3a2e"))
	k.box(Vector3(-.6, .35, -.35), Vector3(4.2, 1.2, 2.3), Color("a4906c"))
	k.box(Vector3(-.6, 1.15, -.95), Vector3(4.6, .2, 1.5), CLOTH.darkened(.15), Vector3(24, 0, 0))
	k.box(Vector3(-.6, 1.15, .25), Vector3(4.6, .2, 1.5), CLOTH, Vector3(-24, 0, 0))
	for i in 5: k.box(Vector3(-2.5 + i * .95, 1.2, .27), Vector3(.08, .14, 1.45), CLOTH.darkened(.3), Vector3(-24, 0, 0))
	k.box(Vector3(.9, 1.7, -.9), Vector3(.5, .9, .5), Color("7a4636"))
	gb(k, Vector3(.9, 2.17, -.9), Vector3(.3, .05, .3), OR)
	k.box(Vector3(-2.2, .3, .84), Vector3(.6, .9, .08), TAR)
	for x in [-1.1, .1, 1.0]: gb(k, Vector3(x, .45, .84), Vector3(.5, .4, .06), HOT)
	for i in 9: k.box(Vector3(-3.1 + i * .775, 0, 1.95), Vector3(.22, .7, .1), BONE)       # picket fence
	k.box(Vector3(0, .05, 1.95), Vector3(6.4, .1, .12), BONE)
	for z in [-1.6, 1.4]: k.tube(Vector3(2.9, .6, z), .07, .07, 1.8, TAR, "y", 5)
	k.box(Vector3(2.9, 1.45, -.1), Vector3(.05, .05, 3.0), BONE)
	for i in 3: k.box(Vector3(2.72, 1.3, -1.0 + i * .9), Vector3(.6, .1, .62), [BONE, CLOTH, PLATE2][i], Vector3(0, 0, 28))
	k.tube(Vector3(-3.0, .5, -1.5), .1, .8, .4, PLATE2, "y", 9, Vector3(30, 0, 20))
	for x in [-1.6, 1.6]: cannon(k, Vector3(x, -.65, 1.8), .9, .24)
	k.mirror = true
	S.path(k, [[3.45, -2.0], [3.45, 1.45], [3.1, 1.9]], -.24, .1, OR)
	L.thruster(k, 2.2, -.6, -2.4, .45, OR)
	k.mirror = false

# ---------- ground ----------
static func _rum(k: Kit) -> void:        # duty-free. Also fireproof, they were told
	for q in [[-.75, 0, .5], [.75, 0, .55], [0, 0, -.75]]:
		var p := Vector3(q[0], .75, q[2])
		k.tube(p, .62, .62, 1.4, Color("8c3a22"), "y", 9)
		for y in [-.45, .45]: k.tube(p + Vector3(0, y, 0), .68, .68, .16, BRASS, "y", 9)
		k.glow = true
		k.tube(p + Vector3(0, .73, 0), .3, .3, .05, OR, "y", 8)
		k.glow = false
	skull(k, Vector3(0, 1.55, .05), .5)
	L.circle(k, 0, 0, 1.8, .08, .12, RD, 14, 2)

static func _gun(k: Kit) -> void:        # harbour defence, from another harbour
	k.tube(Vector3(0, .3, 0), 1.6, 1.45, .6, PLATE, "y", 8)
	k.tube(Vector3(0, .62, 0), 1.1, 1.1, .1, TAR, "y", 12)
	for i in 6: k.ball(Vector3(cos(TAU * i / 6 + .5) * 1.28, .66, sin(TAU * i / 6 + .5) * 1.28), Vector3(.16, .12, .16), BRASS, 6, 3)
	L.circle(k, 0, 0, 1.62, .1, .1, RD, 12)

static func _gun_top(k: Kit) -> void:
	k.box(Vector3(0, .3, -.1), Vector3(1.1, .5, 1.3), WOOD2)
	k.mirror = true
	k.tube(Vector3(.62, .25, -.2), .42, .42, .16, WOOD, "x", 9)
	cannon(k, Vector3(.27, .62, -.4), 1.9, .2)
	k.mirror = false
	gb(k, Vector3(0, .64, -.5), Vector3(.2, .1, .5), HOT)

# ---------- the return policy ----------
static func _policy(k: Kit) -> void:     # the flagship. Four flags, none of them theirs
	k.plate([[0, 5.0], [1.5, 3.2], [2.2, 1.0], [2.2, -2.6], [1.8, -4.2], [-1.8, -4.2], [-2.2, -2.6], [-2.2, 1.0], [-1.5, 3.2]], -1.2, .2, WOOD, 1.0)
	k.plate([[0, 4.5], [1.2, 3.0], [1.85, 1.0], [1.85, -2.6], [-1.85, -2.6], [-1.85, 1.0], [-1.2, 3.0]], .18, .28, WOOD2)
	for i in 6: k.box(Vector3(0, .3, 2.8 - i * .95), Vector3(3.4 if i > 1 else 2.4, .04, .07), WOOD)
	k.box(Vector3(.9, .32, .6), Vector3(1.5, .1, 1.9), PLATE, Vector3(0, 8, 0))         # patched with a door, a bonnet and a road sign
	k.box(Vector3(-.95, .32, -1.0), Vector3(1.3, .1, 1.4), Color("4a5a70"), Vector3(0, -11, 0))
	k.box(Vector3(0, .6, -3.4), Vector3(3.7, .9, 1.7), WOOD.lightened(.06))              # the captain's cabin
	k.box(Vector3(0, 1.1, -3.4), Vector3(3.3, .16, 1.4), CLOTH)
	for i in 5: gb(k, Vector3(-1.3 + i * .65, .66, -2.52), Vector3(.4, .34, .06), HOT)
	k.mirror = true
	S.path(k, [[.1, 4.85], [1.5, 3.15], [2.16, 1.0], [2.16, -2.6], [1.8, -4.1]], .26, .12, OR)
	gb(k, Vector3(1.5, 1.35, -4.1), Vector3(.35, .5, .35), RD)
	L.thruster(k, 1.1, -.4, -4.5, .55, OR)
	k.mirror = false
	k.tube(Vector3(0, 1.4, -.9), .2, .16, 2.6, TAR, "y", 7)                             # mast and the big black sail
	k.tube(Vector3(0, 2.3, -1.75), .13, .13, 6.4, TAR, "x", 6)
	k.plate([[-3.0, -1.7], [3.0, -1.7], [2.5, .75], [.9, .5], [-.9, .5], [-2.5, .75]], 1.9, 2.02, BLACK, 1.0)
	skull(k, Vector3(0, 2.06, -.75), 1.05)
	k.box(Vector3(2.05, 2.05, -.4), Vector3(.7, .05, .6), CLOTH, Vector3(0, 12, 0))
	k.tube(Vector3(0, .2, 5.3), .1, .16, 1.4, TAR, "z", 6)

static func _battery(k: Kit, s: float) -> void:     # second-hand cannons, sold as a set
	k.plate([[s * -1.0, 1.7], [s * .7, 1.3], [s * 1.0, .4], [s * 1.0, -1.7], [s * -1.0, -1.9]], -.6, .3, PLATE, .94)
	k.box(Vector3(s * -.1, .36, -.2), Vector3(1.4, .14, 2.9), WOOD2)
	for i in 3: cannon(k, Vector3(s * (.62 - i * .62), .5 - i * .05, -.7 + i * .15), 2.4, .24)
	for i in 3: k.ball(Vector3(s * (.4 - i * .5), .55, -1.35), Vector3(.24, .24, .24), TAR, 7, 4)
	S.path(k, [[s * .97, .35], [s * .97, -1.65]], .34, .1, OR)

static func _counter(k: Kit) -> void:    # please queue here to be returned
	k.box(Vector3(0, .2, 0), Vector3(3.2, .8, .95), WOOD2)
	k.box(Vector3(0, .64, 0), Vector3(3.4, .14, 1.15), BONE.darkened(.1))
	k.ball(Vector3(0, .82, .05), Vector3(.28, .24, .28), BRASS, 9, 4)                  # the bell
	gb(k, Vector3(0, 1.06, .05), Vector3(.12, .08, .12), HOT)
	k.box(Vector3(-1.05, .78, .05), Vector3(.6, .16, .75), Color("e8e0d0"), Vector3(0, 10, 0))
	k.box(Vector3(1.05, .9, -.1), Vector3(.75, .5, .5), PLATE)
	gb(k, Vector3(1.05, .98, .17), Vector3(.55, .26, .05), RD)
	k.mirror = true
	cannon(k, Vector3(.55, .2, .3), .95, .2)
	k.mirror = false
	gb(k, Vector3(0, .74, .5), Vector3(3.0, .05, .1), MG)

static func _nest(k: Kit) -> void:       # crow's nest; the crow was let go
	k.tube(Vector3(0, 0, 0), .8, 1.0, .5, WOOD2, "y", 9)
	k.tube(Vector3(0, .26, 0), .8, .8, .06, TAR, "y", 9)
	L.circle(k, 0, 0, .93, .3, .09, OR, 9)
	k.ball(Vector3(0, .5, 0), Vector3(.32, .3, .32), Color("c98c68"), 8, 4)
	k.box(Vector3(0, .7, 0), Vector3(.62, .14, .62), CLOTH)
	cannon(k, Vector3(.4, .45, .1), 1.2, .14)

# ---------- scenery ----------
static var _p := {}
static func piece(key: String) -> ArrayMesh:
	if _p.has(key): return _p[key]
	var k := Kit.new()
	k.outline = .07
	var W := Color(.95, .95, .95); var G := Color(.68, .68, .7); var D := Color(.36, .35, .4)
	match key:
		# stolen ships, about 13 long; pale, coloured per instance
		"freighter":
			k.plate([[-2.6, 6.2], [2.6, 6.2], [3.0, 4.8], [3.0, -6.0], [-3.0, -6.0], [-3.0, 4.8]], 0, 1.3, G, .96)
			for i in 6: k.box(Vector3(-1.25 + (i % 2) * 2.5, 1.9, -4.4 + (i / 2) * 2.8), Vector3(2.2, 1.3, 2.5), [W, D, G, W, G, D][i])
			k.box(Vector3(0, 2.0, 4.6), Vector3(3.4, 1.6, 1.5), W)
			k.box(Vector3(0, 2.3, 5.4), Vector3(2.8, .5, .16), D)
		"saucer":
			k.tube(Vector3(0, .8, 0), 4.6, 4.0, 1.4, G, "y", 16)
			k.tube(Vector3(0, 1.6, 0), 3.0, 2.6, .5, W, "y", 16)
			k.ball(Vector3(0, 1.8, 0), Vector3(1.5, 1.2, 1.5), D, 10, 5)
			for i in 8: k.box(Vector3(cos(TAU * i / 8) * 3.6, 1.54, sin(TAU * i / 8) * 3.6), Vector3(.7, .1, .3), D, Vector3(0, -i * 45.0, 0))
		"liner":
			k.plate([[0, 7.4], [1.7, 5.0], [2.2, 1.0], [2.0, -6.4], [-2.0, -6.4], [-2.2, 1.0], [-1.7, 5.0]], 0, 1.8, W, .86)
			k.plate([[0, 4.6], [1.0, 3.0], [1.2, -4.6], [-1.2, -4.6], [-1.0, 3.0]], 1.7, 2.7, G, .85)
			for z in [-3.4, -1.4]: k.tube(Vector3(0, 3.1, z), .62, .55, 1.6, D, "y", 9)
			for z in [-5.0, -3.0, -1.0, 1.0, 3.0]: for s in [-1, 1]: k.box(Vector3(s * 1.62, 1.84, z), Vector3(.3, .06, 1.0), D)
		"delta":
			k.plate([[0, 6.0], [4.8, -4.2], [3.4, -5.0], [-3.4, -5.0], [-4.8, -4.2]], .1, .9, G, .9)
			k.plate([[0, 5.2], [1.1, 1.0], [1.3, -5.2], [-1.3, -5.2], [-1.1, 1.0]], .8, 2.0, W, .7)
			k.box(Vector3(0, 1.9, 1.6), Vector3(.8, .3, 1.6), D)
			for s in [-1, 1]:
				k.tube(Vector3(s * 2.4, 1.1, -4.4), .8, .7, 2.0, D, "z", 9)
				k.box(Vector3(s * 2.6, 1.0, -2.0), Vector3(1.8, .08, .5), D, Vector3(0, s * -25, 0))
		"cruiser":                     # a police ship. They tried it once
			k.plate([[-1.3, 5.2], [1.3, 5.2], [2.1, 3.0], [2.1, -5.0], [-2.1, -5.0], [-2.1, 3.0]], 0, 1.5, Color(.55, .58, .66), .92)
			k.box(Vector3(0, 1.8, -.6), Vector3(3.0, .9, 3.6), W)
			k.box(Vector3(0, 1.9, 1.5), Vector3(2.6, .6, .8), D)
			k.box(Vector3(0, 2.36, -.6), Vector3(3.2, .3, .8), D)
			for s in [-1, 1]: k.box(Vector3(s * 3.1, .7, -3.0), Vector3(2.2, .4, 2.4), G)
			k.glow = true
			k.box(Vector3(-.85, 2.55, -.6), Vector3(1.2, .12, .5), Color(.42, .06, .12))
			k.box(Vector3(.85, 2.55, -.6), Vector3(1.2, .12, .5), Color(.10, .14, .42))
		"weld":                        # fresh seams and a plank across the gap
			k.box(Vector3(0, 2.1, 0), Vector3(1.3, .14, 7.0), Color("37282a"))
			for i in 6: k.box(Vector3(0, 2.2, -2.9 + i * 1.15), Vector3(1.36, .06, .1), Color("2c1f1a"))
			k.glow = true
			for i in 7: k.box(Vector3(1.0 + .25 * (i % 2), 1.7, -3.0 + i), Vector3(.14, .08, .6), Color("4a2008"), Vector3(0, 24 if i % 2 else -24, 0))
		"line":                        # washing: shirts, long johns, one uniform (not theirs)
			for x in [-6.0, 6.0]: k.tube(Vector3(x, 3.0, 0), .16, .2, 4.0, Color("35261f"), "y", 6)
			k.box(Vector3(0, 4.85, 0), Vector3(12, .07, .07), Color("8c8494"))
			for i in 7:
				var x := -4.9 + i * 1.62
				var c: Color = [Color("8a8070"), Color("6c2632"), Color("4c4a68"), Color("8a8070"), Color("705a3a"), Color("5c2a4c"), Color("6e6a74")][i]
				k.box(Vector3(x, 4.5, .55), Vector3(.95, .12, 1.15), c, Vector3(-32, 0, 0))
				if i % 2 == 0:
					for s in [-1, 1]: k.box(Vector3(x + s * .62, 4.68, .32), Vector3(.5, .12, .4), c, Vector3(-32, s * -28, 0))
				else:
					for s in [-1, 1]: k.box(Vector3(x + s * .26, 4.05, 1.35), Vector3(.4, .12, .9), c, Vector3(-32, 0, 0))
		"flag":
			k.tube(Vector3(0, 2.4, 0), .16, .22, 4.8, Color("35261f"), "y", 6)
			k.plate([[.1, -.2], [2.2, -.7], [4.4, -.1], [4.2, 2.5], [2.2, 2.0], [.1, 2.6]], 4.4, 4.52, Color("14101a"))
			skull(k, Vector3(2.2, 4.56, .85), .95, Color("847a6c"), Color.BLACK)
		"arm":                         # crane arm; turns around the origin
			k.tube(Vector3(0, 4.2, 0), .9, .8, 1.0, Color("6a4a22"), "y", 9)
			for z in [-.38, .38]: k.box(Vector3(4.2, 4.6, z), Vector3(10.5, .24, .2), Color("7a5626"))
			for i in 9: k.box(Vector3(-.4 + i * 1.12, 4.6, 0), Vector3(.14, .18, 1.0), Color("7a5626"), Vector3(0, 38 if i % 2 else -38, 0))
			k.box(Vector3(-1.8, 4.5, 0), Vector3(1.4, .9, 1.4), Color("2a2430"))
			k.box(Vector3(8.8, 3.3, 0), Vector3(.1, 2.4, .1), Color("8c8494"))
			k.box(Vector3(8.8, 1.9, 0), Vector3(1.9, 1.1, 1.3), Color("55303c"))
			k.box(Vector3(8.8, 2.5, 0), Vector3(1.0, .1, .5), Color("8a8070"))
			k.glow = true
			k.box(Vector3(9.3, 4.76, 0), Vector3(.3, .08, .3), Color("6e1420"))
		"mast":
			k.box(Vector3(0, .3, 0), Vector3(3.0, .6, 3.0), Color("38303e"))
			k.tube(Vector3(0, 2.2, 0), .7, .6, 3.8, Color("5a4020"), "y", 8)
		"stall":                       # striped awning over things without a receipt; pale stripes, coloured per instance
			for i in 7: k.box(Vector3(-2.7 + i * .9, 2.7, -.2), Vector3(.9, .14, 3.1), W if i % 2 else D, Vector3(14, 0, 0))
			for i in 7: k.tube(Vector3(-2.7 + i * .9, 2.32, 1.3), .45, .45, .12, W if i % 2 else D, "y", 8, Vector3(14, 0, 0))
			for x in [-2.9, 2.9]: k.tube(Vector3(x, 1.2, 1.2), .09, .09, 2.4, D, "y", 5)
			k.box(Vector3(0, .8, 1.9), Vector3(5.6, .2, 1.2), Color(.42, .34, .3))
			for i in 6: k.box(Vector3(-2.3 + i * .92, 1.1, 1.9 + .2 * sin(i * 3.0)), Vector3(.5, .4 + .2 * (i % 3), .5), [W, D, G][i % 3], Vector3(0, i * 25, 0))
		"lamps":                       # a string of lamps, 16 wide
			for x in [-8.0, 8.0]: k.tube(Vector3(x, 2.2, 0), .12, .16, 4.4, Color("35261f"), "y", 5)
			for i in 8:
				var u := (i + .5) / 8.0
				k.box(Vector3(-8 + 16 * u, 4.3 - sin(u * PI) * .8, sin(u * PI) * .9), Vector3(2.05, .06, .06), Color("4c4452"), Vector3(0, -cos(u * PI) * 12, 0))
			k.glow = true
			for i in 7:
				var u := (i + 1) / 8.0
				k.ball(Vector3(-8 + 16 * u, 4.05 - sin(u * PI) * .8, sin(u * PI) * .9), Vector3(.24, .26, .24), Color("6a3a12") if i % 2 else Color("641c22"), 6, 4)
		"crook":                       # a customer, or the opposite
			k.tube(Vector3(0, .6, 0), .5, .34, 1.2, W, "y", 7)
			k.ball(Vector3(0, 1.45, .05), Vector3(.3, .3, .3), Color(1.1, .85, .7), 7, 4)
			k.box(Vector3(0, 1.72, 0), Vector3(1.05, .1, .5), D)
			k.box(Vector3(0, 1.8, 0), Vector3(.55, .14, .4), D)
			k.box(Vector3(.45, .8, .4), Vector3(.5, .4, .4), G)
		"loot":                        # a statue, a safe, a lamp post, a bath
			k.box(Vector3(-1.6, .8, 0), Vector3(1.7, 1.6, 1.7), Color("454052"))
			k.tube(Vector3(-1.6, 1.64, 0), .5, .5, .12, Color("6c667c"), "y", 10)
			k.box(Vector3(-1.6, 1.74, 0), Vector3(.8, .08, .14), Color("847c94"), Vector3(0, 35, 0))
			k.plate([[.2, .8], [2.4, .8], [2.7, .3], [2.7, -.3], [2.4, -.8], [.2, -.8], [-.1, 0]], .2, 1.1, Color("74707c"), 1.05)
			k.plate([[.4, .55], [2.2, .55], [2.4, 0], [2.2, -.55], [.4, -.55], [.2, 0]], 1.05, 1.16, Color("262230"))
			k.tube(Vector3(.4, .5, 2.0), .14, .14, 5.0, Color("2e3a3c"), "x", 6, Vector3(0, 14, 0))
			k.box(Vector3(-2.2, .5, 2.6), Vector3(.8, .6, .6), Color("6a5230"), Vector3(0, 14, 0))
			k.tube(Vector3(.2, .4, -2.0), .6, .6, .8, Color("5c4632"), "y", 8)
			k.tube(Vector3(1.6, .4, -2.2), .6, .6, .8, Color("4c3a2e"), "y", 8)
	_p[key] = k.mesh()
	return _p[key]
