## OPEN BETA: enemies that shipped before their artwork. Grey blocks, missing textures, selection boxes, file names. Noses to +z.
const S := preload("res://models/ships.gd")
const L := preload("res://models/ledger.gd")
const X := preload("res://models/sunset.gd")
const G0 := Color("23222a")
const G1 := Color("4a4854")
const G2 := Color("75727e")
const G3 := Color("a19daa")
const INK := Color("16141c")
const MISS := Color("9a1690")          # the colour of nothing found
const NONE := Color("140812")
const WARN := Color("c8641a")
const OR := Color("c24a00")
const MG := Color("b3085a")
const AM := Color("b87800")
const HOT := Color("ffd8c0")
const AXR := Color("c02828")
const AXG := Color("3a8a3a")
const AXB := Color("2a52c0")

static func build(name: String) -> Node3D:
	var k := Kit.new()
	k.outline = .06
	match name:
		"cube": _cube(k)
		"missing": _missing(k)
		"bug": _bug(k)
		"tpose": _tpose(k)
		"gizmo": _gizmo(k)
		"level": _level(k)
		"barrel": _barrel(k)
		"turret": _turret(k)
		"turret_gun": _turret_gun(k)
		"default": _default(k)
		"camera": _camera(k)
		"light": _light(k)
		"hpbar": _hpbar(k)
		_: return null
	return preload("res://models/thrift.gd").lean(k.build(), 1.3)

static func gb(k: Kit, p: Vector3, s: Vector3, c: Color, rot := Vector3.ZERO) -> void: L.gb(k, p, s, c, rot)

## Flat checkerboard of nothing.
static func checker(k: Kit, x: float, y: float, z: float, nx: int, nz: int, s: float, h := .1) -> void:
	for i in nx:
		for j in nz: k.box(Vector3(x + (i - (nx - 1) * .5) * s, y, z + (j - (nz - 1) * .5) * s), Vector3(s, h, s), MISS if (i + j) % 2 else NONE)

## Selection box seen from above: four glowing corners.
static func select(k: Kit, w: float, l: float, y: float, c := OR, t := .09) -> void:
	for sx in [-1, 1]:
		for sz in [-1, 1]:
			gb(k, Vector3(sx * (w - w * .18), y, sz * l), Vector3(w * .36, .06, t), c)
			gb(k, Vector3(sx * w, y, sz * (l - l * .18)), Vector3(t, .06, l * .36), c)

# ---------- popcorn ----------
static func _cube(k: Kit) -> void:   # artist: pending
	k.box(Vector3.ZERO, Vector3(1.5, 1.3, 1.5), G2)
	k.box(Vector3(0, .66, 0), Vector3(1.4, .06, 1.4), G3)
	X.text(k, "FOE", 0, .72, 0, .55, INK, .08)
	select(k, 1.0, 1.0, .1, OR)
	k.box(Vector3(0, 0, .95), Vector3(.3, .3, .5), G1)
	gb(k, Vector3(0, 0, 1.22), Vector3(.2, .2, .06), HOT)
	L.thruster(k, 0, 0, -.95, .3, OR)

static func _missing(k: Kit) -> void:   # texture not found. Ammunition found
	k.plate([[0, 1.6], [.5, .3], [.45, -1.1], [-.45, -1.1], [-.5, .3]], -.15, .2, NONE, .9)
	checker(k, 0, .24, -.35, 2, 4, .36)
	k.box(Vector3(0, .24, .75), Vector3(.3, .1, .7), MISS)
	k.mirror = true
	k.plate([[.45, .35], [1.3, -.55], [1.3, -1.05], [.45, -.85]], -.08, .06, NONE, .95)
	k.box(Vector3(.68, .1, -.35), Vector3(.36, .08, .4), MISS)
	k.box(Vector3(1.06, .1, -.78), Vector3(.36, .08, .4), MISS)
	S.path(k, [[.48, .42], [1.36, -.52], [1.36, -1.08]], .12, .08, OR)
	L.thruster(k, .3, 0, -1.15, .18, OR)
	k.mirror = false
	gb(k, Vector3(0, .3, 1.35), Vector3(.14, .1, .3), HOT)

static func _bug(k: Kit) -> void:   # known issue. Will not fix
	k.ball(Vector3(0, .05, -.25), Vector3(.72, .5, .9), Color("3a1c14"), 9, 4)
	k.mirror = true
	k.plate([[.05, .4], [.6, .15], [.7, -.5], [.35, -1.05], [.05, -1.1]], .3, .52, Color("8a2a1c"), .82)
	for i in 3: k.box(Vector3(.9, 0, .25 - i * .45), Vector3(.7, .09, .1), G0, Vector3(0, 25 - i * 25, -12))
	k.box(Vector3(.22, .2, 1.05), Vector3(.07, .07, .55), G0, Vector3(0, 25, 0))
	k.mirror = false
	k.ball(Vector3(0, .12, .7), Vector3(.4, .34, .34), G0, 8, 4)
	gb(k, Vector3(.17, .4, .82), Vector3(.14, .08, .14), HOT)
	gb(k, Vector3(-.17, .4, .82), Vector3(.14, .08, .14), HOT)
	k.box(Vector3(0, .55, -.4), Vector3(.08, .06, 1.1), INK)
	L.loop(k, [[-1.25, 1.2], [1.25, 1.2], [1.25, -1.3], [-1.25, -1.3]], .1, .07, MG)

# ---------- medium ----------
static func _tpose(k: Kit) -> void:   # NPC_04. The animation is in the next update. The guns are in this one
	k.box(Vector3(0, 0, -.35), Vector3(1.05, .7, 1.5), G2)
	X.text(k, "04", 0, .39, -.4, .7, INK, .08)
	k.ball(Vector3(0, .25, .85), Vector3(.5, .5, .55), G3, 9, 5)
	k.box(Vector3(0, .62, .95), Vector3(.5, .08, .12), INK)
	gb(k, Vector3(0, .5, 1.28), Vector3(.5, .14, .08), OR)
	k.mirror = true
	k.box(Vector3(1.35, 0, .15), Vector3(1.75, .42, .46), G2)
	k.box(Vector3(2.35, 0, .15), Vector3(.4, .5, .5), G3)
	k.tube(Vector3(2.35, 0, .8), .17, .14, .9, INK, "z", 7)
	gb(k, Vector3(2.35, 0, 1.28), Vector3(.2, .2, .06), HOT)
	k.box(Vector3(.3, 0, -1.7), Vector3(.42, .44, 1.4), G1)
	k.box(Vector3(.3, .05, -2.45), Vector3(.46, .5, .3), G0)
	L.thruster(k, .3, 0, -2.7, .2, OR)
	k.ball(Vector3(.58, .1, .15), Vector3(.32, .32, .32), WARN, 7, 4)
	k.ball(Vector3(1.5, .1, .15), Vector3(.28, .28, .28), WARN, 7, 4)
	k.mirror = false

static func _gizmo(k: Kit) -> void:   # move, rotate, scale, invoice
	k.box(Vector3.ZERO, Vector3(1.3, 1.1, 1.3), G2)
	k.box(Vector3(0, .58, 0), Vector3(.9, .1, .9), G0)
	gb(k, Vector3(0, .66, 0), Vector3(.45, .06, .45), HOT)
	for q in [[38.0, AXR], [-38.0, AXB], [180.0, AXG]]:
		var v := Vector3(sin(deg_to_rad(q[0])), 0, cos(deg_to_rad(q[0])))
		k.tube(v * 1.45, .17, .17, 1.9, q[1], "z", 7, Vector3(0, q[0], 0))
		k.cone(v * 2.6, .46, -.8, q[1], "z", 8, Vector3(0, q[0], 0))
	k.part("ring", Vector3(0, .1, 0), Vector3(0, 1.4, 0))
	L.circle(k, 0, 0, 1.75, 0, .1, AM, 20, 5)
	k.part("ring2", Vector3(0, -.1, 0), Vector3(0, -1.9, 0))
	L.circle(k, 0, 0, 2.05, 0, .07, MG, 20, 4)

# ---------- large ----------
static func _level(k: Kit) -> void:   # test_level_07: stairs, a door, no way out, no budget
	k.box(Vector3(0, -.4, 0), Vector3(5.2, .5, 5.0), G1)
	for i in 5:
		for j in 5: 
			if (i + j) % 2: k.box(Vector3(-2.0 + i, -.12, -2.0 + j), Vector3(.94, .08, .94), G2)
	checker(k, -1.75, .5, -1.75, 3, 3, .5, 1.2)
	for i in 5: k.box(Vector3(1.8, -.05 + i * .2, 1.3 - i * .5), Vector3(1.3, .3 + i * .4, .5), WARN if i % 2 else Color("e08a3a"))      # they go up
	k.box(Vector3(-1.7, .5, 1.3), Vector3(.2, 1.4, .2), G3)
	k.box(Vector3(-.6, .5, 1.3), Vector3(.2, 1.4, .2), G3)
	k.box(Vector3(-1.15, 1.2, 1.3), Vector3(1.4, .2, .3), G3)                                                        # a door
	k.box(Vector3(-1.15, .4, 1.3), Vector3(.8, 1.2, .1), Color("7a4a2a"))
	k.box(Vector3(.1, .5, -.2), Vector3(1.2, 1.2, 1.2), G3)
	X.text(k, "?", .1, 1.14, -.2, .9, INK, .08)
	X.text(k, "TEST", -.3, .0, 2.05, .62, HOT, .1)
	k.mirror = true
	k.tube(Vector3(2.9, -.4, -.6), .5, .42, 2.2, G0, "z", 8)
	L.thruster(k, 2.9, -.4, -1.9, .42, OR)
	k.tube(Vector3(2.9, -.4, .9), .24, .2, 1.0, INK, "z", 7)
	gb(k, Vector3(2.9, -.4, 1.43), Vector3(.26, .26, .06), HOT)
	k.mirror = false
	k.tube(Vector3(0, -.4, 2.8), .3, .24, .8, INK, "z", 8)
	gb(k, Vector3(0, -.4, 3.23), Vector3(.32, .32, .06), HOT)
	select(k, 2.75, 2.65, -.1, OR, .12)

# ---------- ground ----------
static func _barrel(k: Kit) -> void:   # barrel_explosive_01. There is no barrel_safe
	k.tube(Vector3(0, .85, 0), .85, .85, 1.7, Color("a82a1c"), "y", 10)
	for y in [.2, .85, 1.5]: k.tube(Vector3(0, y, 0), .93, .93, .14, G0, "y", 10)
	k.tube(Vector3(0, 1.72, 0), .74, .7, .08, WARN, "y", 10)
	X.text(k, "01", 0, 1.8, 0, .6, INK, .08)
	L.circle(k, 0, 0, 1.3, .1, .1, OR, 12, 3)

static func _turret(k: Kit) -> void:
	k.box(Vector3(0, .35, 0), Vector3(2.6, .7, 2.6), G1)
	k.box(Vector3(0, .72, 0), Vector3(2.3, .08, 2.3), WARN)
	X.text(k, "TEMP", 0, .8, .95, .42, INK, .06)
	k.box(Vector3(1.0, .5, -1.5), Vector3(.7, .9, .4), G2)

static func _turret_gun(k: Kit) -> void:   # a ball, a pipe, a deadline
	k.ball(Vector3(0, .3, 0), Vector3(.85, .75, .85), G3, 10, 5)
	k.mirror = true
	k.tube(Vector3(.36, .4, 1.1), .2, .2, 1.7, G1, "z", 8)
	gb(k, Vector3(.36, .4, 1.98), Vector3(.24, .24, .06), HOT)
	k.mirror = false
	k.box(Vector3(0, 1.0, -.1), Vector3(.7, .14, .7), MISS)
	k.box(Vector3(.17, 1.05, .07), Vector3(.35, .1, .35), NONE)
	k.box(Vector3(-.17, 1.05, -.27), Vector3(.35, .1, .35), NONE)

# ---------- mini-boss: THE DEFAULT CUBE ----------
static func _default(k: Kit) -> void:   # everybody deletes it first. It remembers
	k.box(Vector3(0, -.3, 0), Vector3(5.2, 2.4, 5.2), G2)
	k.box(Vector3(0, .92, 0), Vector3(4.9, .1, 4.9), Color("827f8c"))
	for i in 4:
		k.box(Vector3(-1.95 + i * 1.3, .98, 0), Vector3(.05, .04, 4.9), G1)
		k.box(Vector3(0, .98, -1.95 + i * 1.3), Vector3(4.9, .04, .05), G1)
	checker(k, 1.62, 1.02, -1.62, 3, 3, .55, .14)                  # one corner did load. Wrongly
	k.mirror = true
	k.box(Vector3(.95, 1.05, .3), Vector3(.8, .1, .8), INK)
	gb(k, Vector3(.95, 1.13, .42), Vector3(.34, .06, .34), OR)
	k.box(Vector3(1.0, 1.12, -.3), Vector3(1.1, .12, .2), INK, Vector3(0, 16, 0))
	for z in [-1.4, 0, 1.4]: k.box(Vector3(2.7, -.3, z), Vector3(.3, 1.2, .8), G1)
	L.thruster(k, 1.5, -.5, -2.9, .5, OR)
	k.mirror = false
	X.text(k, "TODO", 0, 1.06, 1.75, .8, INK, .1)                 # the mouth
	for q in [[0, 1.3, Vector3(0, 0, 90)], ]: k.tube(Vector3(-1.6, 1.6, -1.6), .1, .1, 1.3, AXG, "y", 6)
	k.tube(Vector3(-1.0, 1.1, -1.6), .1, .1, 1.3, AXR, "x", 6)
	k.tube(Vector3(-1.6, 1.1, -2.2), .1, .1, 1.3, AXB, "z", 6)
	k.ball(Vector3(-1.6, 1.1, -1.6), Vector3(.22, .22, .22), HOT, 7, 4)
	select(k, 3.0, 3.0, .2, OR, .16)
	k.part("orbit", Vector3(0, -.6, 0), Vector3(0, .5, 0))
	L.circle(k, 0, 0, 4.0, 0, .13, MG, 28, 4)

static func _camera(k: Kit) -> void:   # it has been recording since the first build
	k.box(Vector3(0, 0, -.3), Vector3(1.7, .9, 1.9), G1)
	k.box(Vector3(0, .5, -.3), Vector3(1.4, .1, 1.6), G2)
	k.tube(Vector3(-.42, .75, -.7), .5, .5, .3, G0, "x", 10)
	k.tube(Vector3(.42, .75, -.1), .5, .5, .3, G0, "x", 10)
	k.tube(Vector3(0, 0, 1.0), .45, .75, .8, INK, "z", 10)
	k.glow = true
	k.tube(Vector3(0, 0, 1.43), .5, .5, .06, OR, "z", 10)
	k.box(Vector3(.6, .6, .5), Vector3(.2, .08, .2), AXR)
	k.glow = false
	for s in [-1, 1]: S.path(k, [[s * .5, 1.5], [s * 1.35, 2.5]], 0, .07, MG)
	S.path(k, [[-1.35, 2.5], [1.35, 2.5]], 0, .07, MG)

static func _light(k: Kit) -> void:   # the light. Intensity: 1000. Nobody asked
	k.tube(Vector3(0, -.2, -.7), .5, .75, .9, G1, "z", 9)
	k.ball(Vector3(0, 0, .35), Vector3(.95, .8, .95), Color("d8a83a"), 10, 5)
	gb(k, Vector3(0, .75, .35), Vector3(.5, .1, .5), HOT)
	k.part("rays", Vector3(0, 0, .35), Vector3(0, .9, 0))
	for i in 8:
		var a := TAU * i / 8
		S.ln(k, Vector3(cos(a), 0, sin(a)) * 1.2, Vector3(cos(a), 0, sin(a)) * (1.85 if i % 2 else 1.6), .13, AM)

static func _hpbar(k: Kit) -> void:   # the health bar has a health bar
	k.box(Vector3(0, 0, 0), Vector3(4.6, .4, 1.3), INK)
	k.box(Vector3(0, .22, -.32), Vector3(4.3, .1, .4), Color("5a1420"))
	gb(k, Vector3(-.25, .28, -.32), Vector3(3.7, .08, .3), Color("c01838"))
	X.text(k, "HP 9999", 0, .25, .28, .5, G3, .08)
	for s in [-1, 1]:
		k.tube(Vector3(s * 1.7, -.1, .85), .2, .16, .5, G1, "z", 7)
		gb(k, Vector3(s * 1.7, -.1, 1.13), Vector3(.22, .22, .06), HOT)
