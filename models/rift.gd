## The staff of the black holes: office equipment that fell in and kept working. Blue-grey hulls, bone paper, brown wood, orange and magenta light. Noses to +z.
const S := preload("res://models/ships.gd")
const L := preload("res://models/ledger.gd")
const H0 := Color("151826")
const H1 := Color("2c3148")
const H2 := Color("474e6c")
const H3 := Color("7d86a6")
const BONE := Color("cfc6b0")
const WOOD := Color("4e3426")
const WOOD2 := Color("6e4a32")
const BRASS := Color("9a7430")
const MG := Color("b3085a")
const OR := Color("c24a00")
const AM := Color("b87800")
const RD := Color("c00824")
const VI := Color("5a2ab0")
const HOT := Color("ffd8c0")

static func build(name: String) -> Node3D:
	var k := Kit.new()
	k.outline = 0.06
	var rig := ""
	match name:
		"temp": _temp(k)
		"memo": _memo(k)
		"hand": _hand(k)
		"penny": _penny(k)
		"clip": _clip(k)
		"clerk": _clerk(k)
		"lens": _lens(k)
		"drum": _drum(k)
		"cabinet": _cabinet(k)
		"manager": _manager(k)
		"clock": _clock(k)
		"bell": _bell(k, 1.0)
		"slot": _slot(k)
		"desk": _desk(k)
		"deskbell": _bell(k, 1.25)
		"ticket": _ticket(k)
		"phone": _phone(k)
		"sign": _sign(k)
		"plant": _plant(k)
		"pod_moon": _pod(k)
		_: return null
	return preload("res://models/thrift.gd").lean(k.build(), 1.3)

static func gb(k: Kit, p: Vector3, s: Vector3, c: Color, rot := Vector3.ZERO) -> void: L.gb(k, p, s, c, rot)
static func ring(k: Kit, x: float, z: float, r: float, y: float, w: float, c: Color, n := 16, gap := 0) -> void: L.circle(k, x, z, r, y, w, c, n, gap)

# ---------- popcorn ----------
static func _temp(k: Kit) -> void:   # an office chair, still occupied by a helmet
	k.plate([[-.62, .55], [.62, .55], [.7, -.45], [-.7, -.45]], -.1, .16, H2, .88)
	k.box(Vector3(0, .42, -.78), Vector3(1.25, .9, .26), H1, Vector3(-14, 0, 0))
	gb(k, Vector3(0, .9, -.84), Vector3(1.0, .07, .1), MG)
	k.ball(Vector3(0, .55, 0), Vector3(.42, .4, .42), BONE, 8, 4)
	gb(k, Vector3(0, .62, .32), Vector3(.5, .2, .2), OR)
	k.mirror = true
	k.box(Vector3(.72, .3, 0), Vector3(.16, .14, .8), H3)
	k.box(Vector3(.72, .1, .1), Vector3(.12, .4, .14), H0)
	gb(k, Vector3(.72, .39, .05), Vector3(.07, .04, .55), OR)
	k.mirror = false
	L.thruster(k, 0, -.1, -1.05, .24, OR)
	k.part("feet", Vector3(0, -.42, 0), Vector3(0, 4.0, 0))
	for i in 5:
		var a := TAU * i / 5
		k.box(Vector3(cos(a), 0, sin(a)) * .5, Vector3(1.0, .12, .15), H3, Vector3(0, -rad_to_deg(a), 0))
		k.ball(Vector3(cos(a), -.04, sin(a)) * 1.0, Vector3(.14, .14, .14), H0, 6, 3)

static func _memo(k: Kit) -> void:   # a letter that has been pulled at both ends for a very long time
	k.plate([[0, 1.5], [.85, -.9], [0, -.55], [-.85, -.9]], -.06, .08, BONE, .96)
	k.box(Vector3(0, .14, .05), Vector3(.1, .2, 1.7), BONE.darkened(.25))
	for i in 3: k.box(Vector3(.3 + i * .06, .1, -.05 - i * .24), Vector3(.34, .03, .07), H1, Vector3(0, -18, 0))
	for i in 3: k.box(Vector3(-.3 - i * .06, .1, -.05 - i * .24), Vector3(.34, .03, .07), H1, Vector3(0, 18, 0))
	k.glow = true
	k.tube(Vector3(0, .26, .3), .15, .13, .06, RD, "y", 8)
	k.glow = false
	k.mirror = true
	S.path(k, [[.08, 1.25], [.78, -.78]], .1, .06, OR)
	k.mirror = false
	for i in 5: k.box(Vector3(sin(i * 1.4) * .22, 0, -1.05 - i * .33), Vector3(.5 - i * .085, .05, .36), BONE.darkened(.06 * i), Vector3(0, sin(i * 1.4 + 1.0) * 22, 0))
	gb(k, Vector3(0, .06, -1.7), Vector3(.07, .05, 1.2), MG)

static func _hand(k: Kit) -> void:   # it goes round. Then it goes straight.
	k.plate([[0, 1.75], [.36, .7], [.14, -.4], [-.14, -.4], [-.36, .7]], -.12, .14, H2, .8)
	k.plate([[0, 1.4], [.2, .72], [0, .4], [-.2, .72]], .12, .24, BRASS, .8)
	k.tube(Vector3(0, 0, -.62), .44, .38, .3, H1, "y", 10)
	ring(k, 0, -.62, .34, .18, .07, OR, 10)
	k.glow = true
	k.tube(Vector3(0, .18, -.62), .14, .12, .08, HOT, "y", 8)
	k.glow = false
	k.mirror = true
	k.plate([[.3, -.5], [1.0, -1.15], [.85, -1.4], [.3, -.95]], -.06, .06, H1, .9)
	S.path(k, [[.38, -.62], [.92, -1.16]], .09, .06, MG)
	k.mirror = false
	gb(k, Vector3(0, .26, .95), Vector3(.05, .04, .9), HOT)
	L.thruster(k, 0, 0, -1.15, .2, OR)

static func _penny(k: Kit) -> void:   # worth minus one
	k.part("coin", Vector3.ZERO, Vector3(0, 2.2, 0))
	k.tube(Vector3.ZERO, .92, .84, .24, Color("43203a"), "y", 14)
	k.tube(Vector3(0, .12, 0), .68, .66, .06, H0, "y", 12)
	ring(k, 0, 0, .8, .15, .09, MG, 14)
	gb(k, Vector3(0, .18, 0), Vector3(.8, .08, .22), HOT)
	for i in 7:
		var a := TAU * i / 7
		k.box(Vector3(cos(a), 0, sin(a)) * .94, Vector3(.18, .2, .2), H2, Vector3(0, -rad_to_deg(a), 0))

# ---------- medium ----------
static func _clip(k: Kit) -> void:   # a paperclip that has been straightened by tides and bent back out of spite
	var W := [[.9, 1.9], [1.05, -1.7], [.55, -2.35], [-.55, -2.35], [-1.05, -1.7], [-1.0, 1.7], [-.5, 2.35], [.3, 2.35], [.42, 1.7], [.42, -1.1], [0, -1.55], [-.42, -1.1], [-.42, 1.0]]
	for i in W.size() - 1:
		var a := Vector3(W[i][0], 0, W[i][1]); var b := Vector3(W[i + 1][0], 0, W[i + 1][1])
		var d := b - a
		k.box((a + b) / 2, Vector3(.3, .3, d.length() + .22), H3, Vector3(0, rad_to_deg(atan2(d.x, d.z)), 0))
		S.ln(k, a + Vector3.UP * .18, b + Vector3.UP * .18, .09, OR if i % 2 else MG)
	k.mirror = true
	k.ball(Vector3(.36, .3, 1.75), Vector3(.3, .26, .3), BONE, 8, 4)      # the eyes: it looks like it wants to help you write a letter
	k.ball(Vector3(.38, .5, 1.92), Vector3(.13, .1, .13), H0, 6, 3)
	k.box(Vector3(.4, .58, 1.52), Vector3(.5, .07, .12), H0, Vector3(0, 24, 0))
	k.mirror = false

static func _clerk(k: Kit) -> void:   # one cubicle, one clerk, no floor
	k.box(Vector3(0, -.2, 0), Vector3(2.9, .24, 2.7), Color("5a3348"))
	k.box(Vector3(0, .32, -1.3), Vector3(3.0, .95, .18), H3)
	k.mirror = true
	k.box(Vector3(1.42, .32, -.25), Vector3(.18, .95, 2.1), H3)
	gb(k, Vector3(1.42, .82, -.25), Vector3(.2, .08, 2.0), OR)
	k.tube(Vector3(1.0, -.5, -.8), .34, .24, .4, H0, "y", 8)
	k.glow = true
	k.tube(Vector3(1.0, -.72, -.8), .24, .12, .12, OR, "y", 8)
	k.glow = false
	k.mirror = false
	gb(k, Vector3(0, .82, -1.3), Vector3(2.9, .08, .2), OR)
	k.box(Vector3(0, .2, .75), Vector3(2.5, .14, .85), Color("a06a3c"))
	k.box(Vector3(-.75, .55, .8), Vector3(.8, .6, .4), H0)
	gb(k, Vector3(-.75, .6, .58), Vector3(.62, .4, .05), OR)
	k.box(Vector3(.7, .32, .75), Vector3(.55, .1, .6), BONE, Vector3(0, 14, 0))
	k.box(Vector3(.7, .42, .72), Vector3(.5, .1, .56), BONE.darkened(.1), Vector3(0, -8, 0))
	k.ball(Vector3(0, .62, -.1), Vector3(.36, .36, .36), Color("9a7a60"), 8, 4)
	k.box(Vector3(0, .3, -.15), Vector3(.8, .4, .45), Color("5a3a50"))
	k.box(Vector3(0, .84, -.16), Vector3(.5, .14, .46), H0)
	for x in [-.45, 0.0, .45]:
		k.tube(Vector3(x, .06, 1.45), .1, .1, .6, H3, "z", 6)
		gb(k, Vector3(x, .06, 1.78), Vector3(.12, .12, .05), HOT)

static func _lens(k: Kit) -> void:   # a focus group: three opinions around one eye
	k.tube(Vector3.ZERO, .85, .7, .6, H1, "y", 10)
	k.tube(Vector3(0, .32, 0), .6, .5, .12, H0, "y", 10)
	k.glow = true
	k.ball(Vector3(0, .4, 0), Vector3(.36, .2, .36), OR, 10, 4)
	k.box(Vector3(0, .58, 0), Vector3(.1, .06, .4), HOT)
	k.glow = false
	k.part("ring", Vector3.ZERO, Vector3(0, 1.3, 0))
	ring(k, 0, 0, 1.45, .02, .07, VI, 18, 3)
	for i in 3:
		var a := TAU * i / 3
		var c := Vector3(cos(a), 0, sin(a)) * 1.45
		k.box(c * .72, Vector3(.7, .16, .22), H3, Vector3(0, -rad_to_deg(a), 0))
		k.tube(c, .55, .5, .3, H2, "y", 10)
		k.tube(c + Vector3(0, .16, 0), .4, .36, .08, H0, "y", 10)
		ring(k, c.x, c.z, .44, .2, .06, MG, 10)
		gb(k, c + Vector3(0, .22, 0), Vector3(.16, .05, .16), HOT, Vector3(0, 45, 0))

static func _drum(k: Kit) -> void:   # half a teaspoon of neutron star, badly labelled
	k.tube(Vector3.ZERO, .95, .95, 1.5, H1, "y", 10)
	for y in [-.45, .45]: k.tube(Vector3(0, y, 0), 1.06, 1.06, .16, H3, "y", 10)
	k.tube(Vector3(0, .8, 0), .8, .74, .12, H0, "y", 10)
	k.glow = true
	k.tube(Vector3(0, .88, 0), .42, .4, .06, VI, "y", 10)
	for i in 3:
		var a := TAU * i / 3 + .5
		k.box(Vector3(cos(a) * .58, .9, sin(a) * .58), Vector3(.22, .06, .34), AM, Vector3(0, -rad_to_deg(a), 0))
	k.glow = false
	k.part("ring", Vector3(0, .1, 0), Vector3(.5, 1.8, 0))
	ring(k, 0, 0, 1.35, 0, .08, OR, 16, 4)

# ---------- large ----------
static func _cabinet(k: Kit) -> void:   # has no back and no bottom, and somebody filed you in it
	k.plate([[-1.5, 3.1], [1.5, 3.1], [1.75, 0], [1.5, -3.1], [-1.5, -3.1], [-1.75, 0]], -.7, .5, H1, .92)
	for i in 4:
		var z := -2.25 + i * 1.5
		var out := [.0, .35, .1, .55][i] as float
		k.box(Vector3(0, .62 + out * .4, z), Vector3(2.5, .34, 1.2), H2)
		k.box(Vector3(0, .82 + out * .4, z - .1), Vector3(2.1, .06, .7), H0)
		for j in 5: k.box(Vector3(-.8 + j * .4, .9 + out * .4, z - .12), Vector3(.28, .12 + .05 * (j % 3), .6), BONE if (i + j) % 3 else Color("8a4a38"))
		gb(k, Vector3(0, .84 + out * .4, z + .46), Vector3(.8, .06, .12), OR)
	k.mirror = true
	S.path(k, [[1.38, 2.9], [1.62, 0], [1.38, -2.9]], .5, .1, MG)
	k.box(Vector3(2.0, 0, -.6), Vector3(.55, .7, 2.2), H2, Vector3.ZERO, Vector2(.8, .8))
	k.tube(Vector3(2.0, 0, .8), .2, .2, .8, H3, "z", 8)
	gb(k, Vector3(2.0, 0, 1.24), Vector3(.24, .24, .06), HOT)
	L.thruster(k, 2.0, 0, -1.9, .32)
	k.mirror = false

static func _manager(k: Kit) -> void:   # tried to attend two meetings at once
	for s in [-1.0, 1.0]:
		var col: Color = H1 if s < 0 else Color("3a2c4c")
		k.plate([[s * 1.3, 1.9], [s * 3.3, 1.2], [s * 3.9, -.6], [s * 3.0, -2.0], [s * 1.5, -1.6]], -.45, .4, col, .88)
		k.plate([[s * 1.6, 1.2], [s * 2.9, .7], [s * 3.3, -.5], [s * 2.7, -1.3], [s * 1.7, -1.0]], .36, .7, H2, .8)
		S.path(k, [[s * 1.45, 1.7], [s * 3.2, 1.08], [s * 3.75, -.55], [s * 2.95, -1.85]], .44, .1, MG if s < 0 else OR)
		k.ball(Vector3(s * 2.4, .85, -.1), Vector3(.62, .55, .62), Color("9a7a60"), 9, 5)         # one face each
		k.box(Vector3(s * 2.4, 1.25, -.35), Vector3(1.0, .22, .8), H0)
		k.box(Vector3(s * 2.4, .98, .48), Vector3(.7, .16, .14), H0)
		gb(k, Vector3(s * 2.4, 1.05, .52), Vector3(.5, .07, .1), HOT)
		k.box(Vector3(s * 2.4, .7, 1.0), Vector3(.24, .1, .7), RD)                                 # and half a tie
		L.thruster(k, s * 2.4, 0, -2.0, .36, OR)
		k.tube(Vector3(s * 2.5, 0, 1.7), .22, .22, .7, H3, "z", 8)
	for i in 5:                                                                                   # what still holds them together
		var z := 1.1 - i * .6
		S.path(k, [[-1.6, z], [-.7, z + .22 * sin(i * 2.0)], [0, z - .2 * cos(i * 1.7)], [.7, z + .2 * sin(i)], [1.6, z]], .1 + .05 * i, .12, VI if i % 2 else HOT)
	k.box(Vector3(0, .05, -.1), Vector3(.8, .5, 1.1), WOOD2, Vector3(0, 12, 0))                       # the briefcase is undivided
	gb(k, Vector3(0, .32, .3), Vector3(.3, .05, .1), AM, Vector3(0, 12, 0))

# ---------- mini-boss: the Time Clock ----------
static func _clock(k: Kit) -> void:
	k.plate([[-3.6, 3.2], [3.6, 3.2], [4.2, 1.6], [4.2, -1.8], [2.6, -3.5], [-2.6, -3.5], [-4.2, -1.8], [-4.2, 1.6]], -.9, .4, WOOD, .93)
	k.plate([[-3.1, 2.8], [3.1, 2.8], [3.6, 1.4], [3.6, -1.6], [2.2, -3.0], [-2.2, -3.0], [-3.6, -1.6], [-3.6, 1.4]], .36, .7, WOOD2, .95)
	k.tube(Vector3(0, .85, -.3), 2.65, 2.5, .4, BRASS, "y", 20)
	k.tube(Vector3(0, 1.02, -.3), 2.28, 2.24, .2, BONE, "y", 20)
	for i in 12:
		var a := TAU * i / 12
		k.box(Vector3(cos(a) * 1.92, 1.15, sin(a) * 1.92 - .3), Vector3(.46 if i % 3 == 0 else .24, .06, .16), H0, Vector3(0, -rad_to_deg(a), 0))
	ring(k, 0, -.3, 2.42, 1.08, .1, OR, 24)
	k.mirror = true
	S.path(k, [[3.35, 2.75], [3.85, 1.5], [3.85, -1.7], [2.45, -3.2]], .62, .12, MG)
	k.plate([[4.0, 1.4], [5.6, 2.4], [5.9, .2], [4.1, -1.2]], -.4, .2, H1, .85)
	S.path(k, [[4.2, 1.3], [5.4, 2.05], [5.65, .25]], .26, .1, OR)
	L.thruster(k, 1.6, -.1, -3.8, .5, OR)
	k.box(Vector3(2.8, .9, 2.0), Vector3(.8, .3, .5), BRASS)
	k.mirror = false
	k.part("minute", Vector3(0, 1.28, -.3), Vector3(0, -2.4, 0))
	k.plate([[-.12, .4], [.12, .4], [.16, -1.5], [0, -2.0], [-.16, -1.5]], 0, .1, H0, .9)
	gb(k, Vector3(0, .13, -.9), Vector3(.07, .04, 1.5), RD)
	k.part("hour", Vector3(0, 1.22, -.3), Vector3(0, -.45, 0))
	k.plate([[-.16, .3], [.16, .3], [.24, -.9], [0, -1.35], [-.24, -.9]], 0, .1, H0, .9)
	k.part("eye", Vector3(0, 1.42, -.3))
	k.glow = true
	k.ball(Vector3.ZERO, Vector3(.42, .2, .42), OR, 10, 4)
	k.box(Vector3(0, .2, 0), Vector3(.12, .06, .56), HOT)

static func _bell(k: Kit, s: float) -> void:
	k.tube(Vector3(0, -.2, 0), 1.35 * s, 1.35 * s, .3, H1, "y", 14)
	ring(k, 0, 0, 1.22 * s, -.02, .1, MG, 16)
	k.ball(Vector3(0, .1, 0), Vector3(1.05, .85, 1.05) * s, BRASS, 14, 6)
	k.tube(Vector3(0, .98 * s, 0), .2 * s, .16 * s, .26, BONE, "y", 8)
	k.glow = true
	k.tube(Vector3(0, .98 * s + .16, 0), .13 * s, .1 * s, .08, OR, "y", 8)
	k.glow = false
	k.box(Vector3(.36, .62, .5) * s, Vector3(.5, .1, .12) * s, Color("d8c088"), Vector3(30, 35, 0))

static func _slot(k: Kit) -> void:
	k.box(Vector3.ZERO, Vector3(4.2, .9, 1.6), H1)
	k.box(Vector3(0, .5, 0), Vector3(3.8, .2, 1.2), BRASS)
	k.box(Vector3(0, .62, .1), Vector3(2.9, .08, .3), H0)
	k.box(Vector3(.2, .8, .3), Vector3(1.5, .06, 1.5), BONE, Vector3(18, 6, 0))
	for i in 3: k.box(Vector3(-.2 + i * .1, .84 - i * .1, .3 + i * .3), Vector3(.9, .05, .08), RD if i == 1 else H2, Vector3(18, 6, 0))
	gb(k, Vector3(0, .1, .84), Vector3(3.6, .16, .06), OR)
	k.mirror = true
	k.tube(Vector3(1.6, 0, 1.0), .26, .26, .6, H3, "z", 8)
	gb(k, Vector3(1.6, 0, 1.32), Vector3(.3, .3, .06), HOT)
	k.mirror = false

# ---------- boss: the Singularity ----------
static func _desk(k: Kit) -> void:   # a reception counter bent around the end of everything
	for i in 13:
		var a := lerpf(-1.32, 1.32, i / 12.0)
		var p := Vector3(sin(a) * 6.6, 0, cos(a) * 4.3 - 2.3)
		var ro := Vector3(0, rad_to_deg(atan2(sin(a) * 4.3, cos(a) * 6.6)), 0)
		k.box(p, Vector3(1.75, 1.5, 1.7), WOOD if i % 2 else WOOD.lightened(.05), ro)
		k.box(p + Vector3(0, .84, 0), Vector3(1.82, .2, 2.0), WOOD2, ro)
		var o := Basis.from_euler(ro * PI / 180.0) * Vector3(0, 0, .92)
		gb(k, p + o + Vector3(0, .98, 0), Vector3(1.7, .06, .12), OR if i % 2 else MG, ro)
		gb(k, p + o * .98 + Vector3(0, .1, 0), Vector3(1.3, .12, .1), VI, ro)
	k.plate([[-6.2, -1.6], [6.2, -1.6], [5.0, -4.0], [-5.0, -4.0]], -.8, -.2, H1, .92)
	S.path(k, [[-5.8, -1.8], [-4.8, -3.75], [4.8, -3.75], [5.8, -1.8]], -.14, .12, MG)
	k.mirror = true
	L.thruster(k, 2.6, -.4, -4.3, .6, OR)
	L.thruster(k, 4.4, -.4, -3.9, .4, MG)
	k.box(Vector3(3.6, 1.2, 1.0), Vector3(.9, .5, .7), BONE, Vector3(0, 20, 0))                  # forms, both kinds
	k.box(Vector3(3.6, 1.5, 1.0), Vector3(.8, .12, .6), Color("8a4a38"), Vector3(0, 8, 0))
	k.mirror = false
	k.tube(Vector3(0, .3, -.9), 2.75, 2.75, .7, H0, "y", 24)                                       # the clerk
	k.tube(Vector3(0, .75, -.9), 2.9, 2.6, .3, H2, "y", 24)
	k.tube(Vector3(0, .95, -.9), 2.1, 2.1, .14, Color("000004"), "y", 24)
	ring(k, 0, -.9, 2.16, 1.08, .14, HOT, 28)
	k.box(Vector3(0, 1.5, .62), Vector3(1.9, .1, .5), BONE, Vector3(28, 0, 0))                     # a name plate and a headset
	L.digits(k, "404", 0, 1.62, .62, .34, RD)
	for i in 9:
		var a := PI + PI * i / 8.0
		k.box(Vector3(cos(a) * 2.75, 1.2, sin(a) * 2.6 - .9), Vector3(.34, .3, 1.05), H3, Vector3(0, -rad_to_deg(a), 0))
	k.mirror = true
	k.tube(Vector3(2.8, 1.2, -.7), .62, .62, .5, H1, "x", 10)
	k.mirror = false
	k.box(Vector3(-2.0, 1.3, .55), Vector3(1.5, .14, .14), H3, Vector3(0, -38, 0))
	k.glow = true
	k.ball(Vector3(-1.35, 1.35, 1.05), Vector3(.24, .2, .24), OR, 8, 4)
	k.glow = false
	k.part("disc", Vector3(0, 1.06, -.9), Vector3(0, 1.7, 0))
	for i in 3:
		for j in 9:
			var a := TAU * i / 3 + j * .2
			var r := 1.95 - j * .17
			gb(k, Vector3(cos(a) * r, 0, sin(a) * r), Vector3(.42 - j * .03, .05, .2), [VI, MG, OR][i].lerp(HOT, j / 12.0), Vector3(0, -rad_to_deg(a) + 90, 0))

static func _ticket(k: Kit) -> void:   # takes a number. Yours.
	k.tube(Vector3(0, -.2, 0), 1.3, 1.2, .4, H1, "y", 12)
	k.box(Vector3(0, .5, -.2), Vector3(1.7, 1.2, 1.6), RD.darkened(.45))
	k.box(Vector3(0, 1.14, -.2), Vector3(1.5, .12, 1.4), H2)
	L.digits(k, "2", 0, 1.23, -.25, .8, AM)
	k.box(Vector3(0, .4, .75), Vector3(1.1, .3, .3), H0)
	for i in 4: k.box(Vector3(sin(i * 1.2) * .14, .32 - i * .05, 1.05 + i * .42), Vector3(.78, .05, .46), BONE if i % 2 else BONE.darkened(.12), Vector3(6, sin(i * 1.2) * 14, 0))
	ring(k, 0, 0, 1.24, .03, .1, OR, 16)

static func _phone(k: Kit) -> void:   # it has been playing the same eight bars since the Big Bang
	k.box(Vector3(0, 0, .1), Vector3(2.5, .7, 2.2), H1, Vector3.ZERO, Vector2(.85, 1))
	k.box(Vector3(.45, .4, .25), Vector3(1.2, .14, 1.4), H0)
	for i in 9: gb(k, Vector3(.08 + (i % 3) * .37, .5, -.2 + (i / 3) * .42), Vector3(.22, .06, .24), AM if i != 4 else RD)
	k.box(Vector3(-.75, .62, .1), Vector3(.55, .32, 1.7), H3)
	for z in [-.8, 1.0]: k.tube(Vector3(-.75, .55, z), .48, .42, .42, H2, "y", 10)
	for i in 6: k.box(Vector3(-.75 + sin(i * 1.7) * .22, .1, -1.15 - i * .2), Vector3(.4, .16, .14), H0, Vector3(0, i * 20, 0))
	S.path(k, [[-1.2, 1.15], [1.2, 1.15]], .2, .1, MG)

static func _sign(k: Kit) -> void:
	k.box(Vector3.ZERO, Vector3(6.4, .7, 2.0), H1)
	k.box(Vector3(0, .36, 0), Vector3(6.0, .12, 1.6), H0)
	L.digits(k, "00000002", 0, .46, 0, 1.0, RD)
	L.loop(k, [[-3.05, -.85], [3.05, -.85], [3.05, .85], [-3.05, .85]], .4, .1, OR)
	k.mirror = true
	k.box(Vector3(2.6, -.2, 1.3), Vector3(.24, .24, 1.6), H3)
	k.mirror = false

static func _plant(k: Kit) -> void:   # watered once
	k.tube(Vector3(0, 0, 0), .75, 1.05, .9, Color("7a4030"), "y", 10)
	k.tube(Vector3(0, .48, 0), 1.12, 1.12, .18, Color("8f5038"), "y", 10)
	k.tube(Vector3(0, .56, 0), .9, .9, .06, H0, "y", 10)
	for i in 7:
		var a := TAU * i / 7 + .3
		var l := 1.1 + .35 * (i % 3)
		k.plate([[.1, -.1], [l * .6, -.26], [l * 1.15, 0], [l * .6, .26], [.1, .1]].map(func(q): return [q[0] * cos(a) - q[1] * sin(a), q[0] * sin(a) + q[1] * cos(a)]), .62 + .07 * i, .7 + .07 * i, Color("5c5434") if i % 2 else Color("6e5a30"), .8)
	k.glow = true
	k.ball(Vector3(0, 1.1, 0), Vector3(.2, .18, .2), MG, 8, 4)
	k.glow = false
	ring(k, 0, 0, 1.0, .6, .07, OR, 14, 3)

static func _pod(k: Kit) -> void:   # the sidekick that steers the moon: a dish with ideas
	k.outline = .035
	k.ball(Vector3(0, 0, .1), Vector3(.28, .2, .36), S.HULL2, 8, 4)
	k.tube(Vector3(0, .1, -.2), .34, .1, .2, S.STEEL, "z", 9)
	S.dot(k, Vector3(0, .12, -.36), .06)
	S.engine(k, Vector3(0, 0, .42), .12, .14, S.GUN, S.STEEL)
	k.part("moon", Vector3(0, .1, 0), Vector3(0, 3.0, 0))
	k.ball(Vector3(.55, 0, 0), Vector3(.14, .14, .14), Color("b8ac94"), 7, 4)
