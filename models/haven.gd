## TAX HAVEN: shells, letters, yachts and one sun, all owned by somebody else. Navy and marble hulls, brass, orange light. Noses to +z.
const S := preload("res://models/ships.gd")
const L := preload("res://models/ledger.gd")
const X := preload("res://models/sunset.gd")
const H0 := Color("0e1624")
const H1 := Color("1e2e44")
const H2 := Color("36506a")
const H3 := Color("7890a0")
const BRASS := Color("a07a30")
const GOLD := Color("c89a3a")
const MARBLE := Color("bcb4a8")
const PAPER := Color("d6ccb4")
const SHELL := Color("b08478")
const SHELL2 := Color("7c4c5a")
const RED := Color("9a2a22")
const SKIN := Color("b08060")
const OR := Color("c24a00")
const MG := Color("b3085a")
const AM := Color("b87800")
const HOT := Color("ffd8c0")

static func build(name: String) -> Node3D:
	var k := Kit.new()
	k.outline = .06
	match name:
		"parrot": _parrot(k)
		"shell": _shell(k)
		"letter": _letter(k)
		"chute": _chute(k)
		"holding": _holding(k)
		"yacht": _yacht(k)
		"crab": _crab(k)
		"box": _box(k)
		"box_gun": _box_gun(k)
		"slush": _slush(k)
		"sun": _sun(k)
		"meter": _meter(k)
		"crane_l": _crane(k, 1.0)
		"crane_r": _crane(k, -1.0)
		_: return null
	return preload("res://models/thrift.gd").lean(k.build(), 1.3)

static func gb(k: Kit, p: Vector3, s: Vector3, c: Color, rot := Vector3.ZERO) -> void: L.gb(k, p, s, c, rot)

# ---------- popcorn ----------
static func _parrot(k: Kit) -> void:   # sits on nine hundred boards. Repeats what the lawyer said
	k.ball(Vector3(0, 0, -.1), Vector3(.45, .4, .85), RED, 8, 4)
	k.mirror = true
	k.plate([[.3, .45], [1.1, .25], [1.5, -.5], [1.0, -.75], [.3, -.55]], .02, .14, Color("24406e"), .92)
	k.plate([[.35, .4], [1.0, .22], [1.15, -.1], [.35, -.05]], .13, .22, GOLD, .9)
	S.path(k, [[1.1, .27], [1.5, -.5], [1.0, -.76]], .18, .08, OR)
	k.box(Vector3(.16, .02, -1.25), Vector3(.18, .08, 1.0), Color("24406e"), Vector3(0, 8, 0))
	k.plate([[.02, .25], [.4, .5], [.32, .05], [.02, -.1]], .32, .42, H0)          # lapels
	k.mirror = false
	k.box(Vector3(0, .42, .12), Vector3(.16, .1, .55), AM)                           # the tie
	k.ball(Vector3(0, .3, .8), Vector3(.36, .34, .36), RED.lightened(.08), 8, 4)
	k.cone(Vector3(0, .28, 1.22), .2, -.45, H0, "z", 6)
	k.mirror = true
	k.tube(Vector3(.2, .58, .92), .14, .14, .06, PAPER, "y", 7)
	k.mirror = false
	gb(k, Vector3(.2, .63, .94), Vector3(.12, .05, .12), OR)
	gb(k, Vector3(-.2, .63, .94), Vector3(.12, .05, .12), OR)

static func _shell(k: Kit) -> void:   # a shell company. Shake it and you can hear the auditors
	k.part("shell", Vector3.ZERO, Vector3(0, 1.9, 0))
	for i in 11:
		var a := i * .85
		var u := i / 10.0
		var rr := lerpf(.72, 0.0, u)
		var w := lerpf(.62, .2, u)
		k.ball(Vector3(cos(a) * rr, u * .5, sin(a) * rr), Vector3(w, w * .8, w), SHELL if i % 2 else SHELL2, 7, 4)
	k.cone(Vector3(1.0, -.1, -.55), .45, .8, SHELL2.darkened(.2), "x", 7, Vector3(0, 30, 0))
	L.circle(k, 0, 0, 1.12, -.1, .09, MG, 12, 3)
	gb(k, Vector3(0, .74, 0), Vector3(.2, .08, .2), HOT)

static func _letter(k: Kit) -> void:   # signed for by nobody, at speed
	k.box(Vector3(0, 0, 0), Vector3(1.5, .16, 1.9), PAPER)
	k.plate([[-.72, .92], [.72, .92], [0, -.12]], .08, .17, PAPER.darkened(.15), .96)
	k.tube(Vector3(0, .2, -.02), .27, .24, .1, RED, "y", 9)
	gb(k, Vector3(0, .27, -.02), Vector3(.2, .05, .2), OR, Vector3(0, 45, 0))
	k.box(Vector3(.48, .1, -.68), Vector3(.36, .05, .36), Color("24406e"))
	for i in 3: k.box(Vector3(-.32, .1, -.45 - i * .16), Vector3(.65 - i * .12, .04, .06), H0)
	k.mirror = true
	k.plate([[.72, .3], [1.35, -.6], [1.3, -1.05], [.72, -.7]], -.02, .06, H2, .9)
	S.path(k, [[.8, .3], [1.36, -.58], [1.3, -1.02]], .1, .07, MG)
	k.mirror = false
	L.thruster(k, 0, 0, -1.05, .22, OR)

# ---------- medium ----------
static func _chute(k: Kit) -> void:   # a golden parachute. He resigned at the right moment, and altitude
	for i in 10:
		var a := TAU * i / 10; var b := TAU * (i + 1) / 10
		k.solid([Vector3(0, .95, -.5), Vector3(cos(a) * 1.75, .1, sin(a) * 1.55 - .5), Vector3(cos(b) * 1.75, .1, sin(b) * 1.55 - .5), Vector3(0, .4, -.5)], [[0, 1, 2], [0, 1, 3], [0, 2, 3], [1, 2, 3]], GOLD if i % 2 else Color("5a2a48"))
	L.circle(k, 0, -.5, 1.7, .16, .1, OR, 20)
	k.tube(Vector3(0, .95, -.5), .26, .2, .14, H0, "y", 8)
	for x in [-1.1, -.4, .4, 1.1]: S.ln(k, Vector3(x * 1.1, .1, .75 - absf(x) * .3), Vector3(x * .25, 0, 1.6), .05, HOT)
	k.box(Vector3(0, -.1, 1.75), Vector3(.75, .45, .55), H0)
	k.box(Vector3(0, .14, 1.85), Vector3(.14, .06, .4), RED)
	k.ball(Vector3(0, .35, 1.65), Vector3(.28, .28, .28), SKIN, 8, 4)
	k.box(Vector3(.62, -.05, 2.0), Vector3(.6, .4, .3), BRASS)
	k.box(Vector3(-.55, 0, 2.05), Vector3(.18, .18, .8), H3)
	gb(k, Vector3(-.55, 0, 2.48), Vector3(.2, .2, .06), HOT)

static func _holding(k: Kit) -> void:   # a company holding a company holding a company. Nobody holds the bottom one
	for i in 3:
		var s: float = [1.0, .62, .36][i]
		var y: float = [-.3, .5, 1.05][i]
		k.box(Vector3(0, y, 0), Vector3(3.3 * s, .28, 3.1 * s), MARBLE.darkened(.12 * (2 - i)))
		k.mirror = true
		for j in 3: k.tube(Vector3(1.4 * s, y + .3, (-1.1 + j * 1.1) * s), .22 * s, .18 * s, .5, MARBLE, "y", 7)
		k.box(Vector3(.78 * s, y + .62, 0), Vector3(1.65 * s, .14, 3.0 * s), [H2, Color("5a2a48"), BRASS][i], Vector3(0, 0, -12))
		k.mirror = false
		S.path(k, [[-1.6 * s, 1.52 * s], [1.6 * s, 1.52 * s]], y + .18, .12 * s + .03, [OR, MG, HOT][i])
	k.mirror = true
	L.thruster(k, 1.1, -.4, -1.7, .32, OR)
	k.tube(Vector3(.9, -.25, 1.75), .18, .15, .6, H0, "z", 7)
	gb(k, Vector3(.9, -.25, 2.08), Vector3(.2, .2, .06), HOT)
	k.mirror = false

# ---------- large ----------
static func _yacht(k: Kit) -> void:   # deductible: it has a desk on it
	k.plate([[0, 4.1], [1.2, 2.2], [1.55, 0], [1.4, -3.1], [-1.4, -3.1], [-1.55, 0], [-1.2, 2.2]], -.7, .1, H1, 1.06)
	k.plate([[0, 3.7], [1.05, 2.05], [1.35, 0], [1.2, -2.9], [-1.2, -2.9], [-1.35, 0], [-1.05, 2.05]], .1, .24, Color("7a5638"), .98)
	L.loop(k, [[0, 4.05], [1.24, 2.2], [1.6, 0], [1.45, -3.1], [-1.45, -3.1], [-1.6, 0], [-1.24, 2.2]], .16, .1, MG)
	k.plate([[-.85, 1.3], [.85, 1.3], [1.05, -1.4], [-1.05, -1.4]], .24, .85, MARBLE, .92)
	k.plate([[-.6, .6], [.6, .6], [.75, -1.1], [-.75, -1.1]], .85, 1.3, MARBLE.lightened(.08), .9)
	gb(k, Vector3(0, .62, 1.28), Vector3(1.4, .22, .08), AM)
	k.tube(Vector3(0, .3, -2.15), .8, .8, .1, H0, "y", 14)                              # helipad, for the accountant
	X.text(k, "H", 0, .38, -2.15, .9, GOLD)
	k.box(Vector3(0, 1.35, -.2), Vector3(.1, .9, .1), H3)
	k.box(Vector3(0, 1.75, -.2), Vector3(1.2, .1, .14), H3)
	k.box(Vector3(0, .5, 2.3), Vector3(.9, .4, .5), Color("5a3a28"))
	k.tube(Vector3(0, .5, 3.1), .2, .17, 1.5, H3, "z", 8)
	gb(k, Vector3(0, .5, 3.88), Vector3(.24, .24, .06), HOT)
	k.mirror = true
	k.plate([[1.5, .6], [3.1, -.9], [3.1, -1.8], [1.45, -1.4]], -.5, -.28, H2, .92)
	S.path(k, [[1.6, .55], [3.08, -.9], [3.08, -1.78]], -.24, .1, OR)
	k.tube(Vector3(2.6, -.4, -1.0), .4, .32, 1.8, H1, "z", 8)
	L.thruster(k, 2.6, -.4, -2.1, .36, OR)
	for i in 3:
		k.tube(Vector3(1.55, .3, 1.0 - i * .95), .15, .13, .6, H3, "x", 6)
		gb(k, Vector3(1.88, .3, 1.0 - i * .95), Vector3(.06, .18, .18), HOT)
	k.box(Vector3(.95, .4, 1.6), Vector3(.5, .12, .7), RED)                             # sunbeds
	k.mirror = false

# ---------- ground ----------
static func _crab(k: Kit) -> void:   # a nominee. Signs sideways
	k.ball(Vector3(0, .6, 0), Vector3(1.25, .55, .95), Color("a04426"), 10, 5)
	k.mirror = true
	for i in 3: k.box(Vector3(1.45, .3, -.65 + i * .5), Vector3(.95, .16, .18), Color("7a301c"), Vector3(0, 20 - i * 20, -18))
	k.box(Vector3(1.2, .55, .95), Vector3(.3, .3, .8), Color("7a301c"), Vector3(0, 30, 0))
	k.plate([[1.05, 1.2], [1.75, 1.2], [1.9, 1.9], [1.5, 2.15], [1.45, 1.6], [1.0, 1.8]], .4, .8, Color("a04426"), .9)
	k.tube(Vector3(.35, .9, .85), .09, .09, .5, Color("7a301c"), "y", 5)
	k.ball(Vector3(.35, 1.2, .85), Vector3(.18, .18, .18), PAPER, 7, 4)
	gb(k, Vector3(.35, 1.32, .92), Vector3(.14, .08, .14), OR)
	k.mirror = false
	k.tube(Vector3(0, 1.12, -.15), .85, .8, .1, H0, "y", 12)                            # the hat is the office
	k.tube(Vector3(0, 1.35, -.15), .55, .48, .5, H0, "y", 12)
	L.circle(k, 0, -.15, .57, 1.22, .1, MG, 12)
	k.box(Vector3(-1.5, .9, 1.8), Vector3(.12, .12, 1.3), GOLD, Vector3(0, 40, 0))

static func _box(k: Kit) -> void:   # the pillar: registered office of four thousand companies
	k.box(Vector3(0, .15, 0), Vector3(2.4, .3, 2.4), MARBLE.darkened(.35))
	k.tube(Vector3(0, .8, 0), 1.0, .95, 1.2, RED, "y", 12)
	k.tube(Vector3(0, .35, 0), 1.08, 1.08, .2, H0, "y", 12)
	for i in 4: k.box(Vector3([-1.5, 1.5, 1.3, -1.4][i], .1, [.9, .7, -1.2, -1.0][i]), Vector3(.8, .08, .55), PAPER.darkened(.1), Vector3(0, i * 50, 0))

static func _box_gun(k: Kit) -> void:
	k.tube(Vector3(0, .1, 0), 1.18, 1.05, .3, RED.lightened(.05), "y", 12)
	k.ball(Vector3(0, .2, 0), Vector3(1.0, .4, 1.0), RED, 12, 4)
	L.circle(k, 0, 0, 1.12, .28, .08, OR, 12)
	k.box(Vector3(0, .25, .95), Vector3(1.4, .5, .55), H0)
	gb(k, Vector3(0, .3, 1.24), Vector3(1.05, .16, .06), HOT)
	k.box(Vector3(0, .36, 1.35), Vector3(.8, .06, .7), PAPER)
	k.box(Vector3(0, .62, -.1), Vector3(.7, .08, .4), GOLD)

static func _slush(k: Kit) -> void:   # a slush fund, with umbrella
	k.tube(Vector3(0, .1, 0), .9, .8, .2, MARBLE, "y", 10)
	k.tube(Vector3(0, .9, 0), .55, 1.05, 1.5, Color("8a3a22"), "y", 10)
	k.glow = true
	k.tube(Vector3(0, 1.66, 0), .92, .92, .08, OR, "y", 10)
	k.glow = false
	k.ball(Vector3(-.3, 1.75, .2), Vector3(.3, .25, .3), PAPER, 6, 3)
	k.ball(Vector3(.2, 1.75, .4), Vector3(.25, .22, .25), PAPER, 6, 3)
	k.box(Vector3(.4, 2.0, -.3), Vector3(.08, .9, .08), BRASS)
	for i in 6: k.solid([Vector3(.4, 2.75, -.3), Vector3(.4 + cos(TAU * i / 6) * .85, 2.35, -.3 + sin(TAU * i / 6) * .85), Vector3(.4 + cos(TAU * (i + 1) / 6) * .85, 2.35, -.3 + sin(TAU * (i + 1) / 6) * .85), Vector3(.4, 2.4, -.3)], [[0, 1, 2], [0, 1, 3], [0, 2, 3], [1, 2, 3]], RED if i % 2 else PAPER)
	k.box(Vector3(-.5, 1.9, -.4), Vector3(.12, 1.0, .12), MG, Vector3(20, 0, 15))

# ---------- mini-boss: THE LEASED SUN ----------
static func _sun(k: Kit) -> void:   # returns to the depot at four
	k.tube(Vector3(0, -.2, 0), 2.7, 2.5, .8, Color("c06a14"), "y", 24)
	k.tube(Vector3(0, .24, 0), 2.2, 2.1, .14, Color("dc8c20"), "y", 24)
	k.tube(Vector3(0, .34, 0), 1.7, 1.6, .1, Color("eaa832"), "y", 20)
	L.circle(k, 0, 0, 2.62, .26, .12, OR, 24)
	k.mirror = true
	k.plate([[.12, .1], [1.45, .1], [1.3, -.2], [1.05, .95], [.4, .95]], .5, .74, H0, .96)       # sunglasses
	k.plate([[.1, -.25], [1.6, -.35], [1.6, -.05], [.1, .05]], .5, .8, H0)
	gb(k, Vector3(.8, .78, .3), Vector3(.7, .05, .12), MG, Vector3(0, -18, 0))
	k.box(Vector3(1.85, .55, -.35), Vector3(.7, .14, .16), H0, Vector3(0, 20, 0))
	k.mirror = false
	for i in 7: k.box(Vector3(-.75 + i * .25, .5, 1.35 - absf(i - 3) * absf(i - 3) * .035), Vector3(.28, .16, .16), RED)        # a professional smile
	k.box(Vector3(1.75, .75, 1.65), Vector3(1.8, .1, .95), PAPER, Vector3(0, -24, 0))                                              # the tag
	var w := Kit.new()
	X.text(w, "RENT", 0, 0, 0, .55, RED, .08)
	var d: Dictionary = k.parts[0]; var q: Dictionary = w.parts[0]
	var xf := Transform3D(Basis(Vector3.UP, deg_to_rad(-24)), Vector3(1.75, .84, 1.65))
	for a in [["v", xf], ["n", Transform3D(xf.basis, Vector3.ZERO)], ["s", Transform3D(xf.basis, Vector3.ZERO)]]:
		var arr: PackedVector3Array = d[a[0]]
		arr.append_array((a[1] as Transform3D) * (q[a[0]] as PackedVector3Array))
		d[a[0]] = arr
	var cc: PackedColorArray = d.c
	cc.append_array(q.c)
	d.c = cc
	k.part("rays", Vector3(0, -.35, 0), Vector3(0, .45, 0))
	for i in 12:
		var a := TAU * i / 12
		var o := Vector3(cos(a), 0, sin(a))
		var p := Vector3(-sin(a), 0, cos(a))
		var l := 4.2 if i % 2 else 3.7
		k.solid([o * 2.6 + p * .6, o * 2.6 - p * .6, o * l, o * 2.6 + Vector3(0, .35, 0)], [[0, 1, 2], [0, 1, 3], [0, 2, 3], [1, 2, 3]], Color("c06a14") if i % 2 else BRASS)

static func _meter(k: Kit) -> void:   # insert coin for daylight
	k.plate([[-1.0, .9], [1.0, .9], [1.15, -.8], [-1.15, -.8]], -.5, .3, H1, .9)
	k.tube(Vector3(0, .4, -.05), .72, .66, .24, PAPER, "y", 14)
	for i in 5: k.box(Vector3(cos(PI + i * PI / 4) * .5, .55, sin(PI + i * PI / 4) * .5), Vector3(.12, .05, .12), H0)
	k.box(Vector3(.12, .58, -.2), Vector3(.08, .06, .6), RED, Vector3(0, -30, 0))
	gb(k, Vector3(0, .36, .72), Vector3(.7, .12, .12), OR)
	L.loop(k, [[-.95, .85], [.95, .85], [1.08, -.72], [-1.08, -.72]], .34, .08, MG)
	k.tube(Vector3(0, -.1, 1.1), .2, .17, .5, H3, "z", 7)
	gb(k, Vector3(0, -.1, 1.38), Vector3(.22, .22, .06), HOT)

static func _crane(k: Kit, s: float) -> void:   # holds the sun up. Paid by the hour, like the sun
	k.box(Vector3(0, -.1, 0), Vector3(1.7, .7, 2.0), GOLD.darkened(.25))
	for i in 5: k.box(Vector3(-.7 + i * .35, .28, .75), Vector3(.18, .08, .4), H0, Vector3(0, 30, 0))
	k.box(Vector3(s * -.2, .5, -.3), Vector3(.9, .7, .9), H1)
	gb(k, Vector3(s * -.2, .6, .18), Vector3(.7, .3, .06), AM)
	for z in [-.3, .3]: k.box(Vector3(s * 1.5, .3, z), Vector3(2.4, .14, .14), GOLD)
	for i in 5: k.box(Vector3(s * (.6 + i * .45), .3, 0), Vector3(.12, .12, .62), GOLD, Vector3(0, 35 * (1 if i % 2 else -1), 0))
	k.tube(Vector3(s * -.5, .1, 1.3), .24, .2, 1.0, H3, "z", 8)
	gb(k, Vector3(s * -.5, .1, 1.83), Vector3(.26, .26, .06), HOT)
	L.thruster(k, 0, -.2, -1.2, .4, OR)
