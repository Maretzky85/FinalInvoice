## The Ledger's staff: dark plum hulls, magenta/amber/white-hot light, noses to +z.
## Some models carry a small script (Rig) so that they can change shape during a fight.
const S := preload("res://models/ships.gd")
const H0 := Color("1c1530")      # hull, dark
const H1 := Color("35264f")      # hull
const H2 := Color("4c3a6e")      # armour
const H3 := Color("8672a8")      # edges, trims
const PAPER := Color("cfc8dc")
const GUN := Color("2b2438")
const MG := Color("b3085a")      # neon (the shader brightens by 1.7)
const OR := Color("c24a00")
const AM := Color("b87800")
const RD := Color("c00824")
const HOT := Color("ffd8c0")

static func build(name: String) -> Node3D:
	var k := Kit.new()
	k.outline = 0.06
	var rig := ""
	match name:
		"cursor": _cursor(k)
		"lancer": _lancer(k)
		"bit": _bit(k)
		"popup": _popup(k)
		"cube":
			_cube(k)
			rig = "split"
		"copy": rig = "copy"
		"balance": _balance(k)
		"spinner": _spinner(k)
		"gate": _gate(k)
		"shredder": _shredder(k)
		"firewall": _firewall(k)
		"firewall_gun": _firewall_gun(k)
		"tank": _tank(k)
		"printer": _printer(k)
		"equals":
			_equals(k)
			rig = "twins"
		"debit": _twin(k, false)
		"credit": _twin(k, true)
		"compound":
			_compound(k)
			rig = "compound"
		"percent": _percent(k)
		"auditor":
			_auditor(k)
			rig = "auditor"
		"stamp_ok": _stamp(k, true)
		"stamp_no": _stamp(k, false)
		"cabinet": _cabinet(k)
		"pen": _pen(k)
		"calculator": _calculator(k)
		_: return null
	var n: Node3D = preload("res://models/thrift.gd").lean(k.build(), 1.3)
	if rig != "":
		n.set_meta("rig", rig)
		n.set_script(Rig)
	return n

# ---------- shared ----------
static func gb(k: Kit, p: Vector3, s: Vector3, c: Color, rot := Vector3.ZERO) -> void:
	var g := k.glow
	k.glow = true
	k.box(p, s, c, rot)
	k.glow = g

static func loop(k: Kit, pts: Array, y: float, w: float, c: Color) -> void:
	S.path(k, pts + [pts[0]], y, w, c)

static func circle(k: Kit, x: float, z: float, r: float, y: float, w: float, c: Color, n := 16, gap := 0) -> void:
	for i in n:
		if gap > 0 and i % gap == gap - 1: continue
		var a := TAU * i / n
		var b := TAU * (i + 1) / n
		S.ln(k, Vector3(x + cos(a) * r, y, z + sin(a) * r), Vector3(x + cos(b) * r, y, z + sin(b) * r), w, c)

## Seven-segment digits lying on a surface, read from below the screen. h = height of a digit.
const SEG := {"0": "abcdef", "1": "bc", "2": "abged", "3": "abgcd", "4": "fgbc", "5": "afgcd", "6": "afgedc", "7": "abc", "8": "abcdefg", "9": "abcdfg", "-": "g"}
static func digits(k: Kit, text: String, x: float, y: float, z: float, h: float, c: Color) -> void:
	var w := h * .52
	for i in text.length():
		var ox := x + (i - (text.length() - 1) / 2.0) * h * .78
		var P := {"a": [-1, -1, 1, -1], "g": [-1, 0, 1, 0], "d": [-1, 1, 1, 1], "f": [-1, -1, -1, 0], "e": [-1, 0, -1, 1], "b": [1, -1, 1, 0], "c": [1, 0, 1, 1]}
		for s in SEG.get(text[i], ""):
			var q: Array = P[s]
			S.ln(k, Vector3(ox + q[0] * w * .5, y, z + q[1] * h * .5), Vector3(ox + q[2] * w * .5, y, z + q[3] * h * .5), h * .13, c)

static func thruster(k: Kit, x: float, y: float, z: float, r: float, c := OR) -> void:
	k.tube(Vector3(x, y, z + .2), r * .9, r, .45, GUN, "z", 8)
	k.tube(Vector3(x, y, z - .02), r * 1.15, r * 1.15, .1, H3, "z", 8)
	k.glow = true
	k.tube(Vector3(x, y, z - .1), r * .45, r * .75, .14, c, "z", 8)
	k.cone(Vector3(x, y, z - .3), r * .4, .5, HOT, "z", 6)
	k.glow = false

# ---------- popcorn ----------
static func _cursor(k: Kit) -> void:   # a mouse pointer that has had enough of being pushed around
	k.mirror = true
	k.plate([[0, 1.15], [0, -.25], [.85, -.45]], -.16, .12, PAPER, .94)
	k.plate([[.02, .84], [.02, -.1], [.58, -.26]], .1, .2, H0, .95)
	k.mirror = false
	k.box(Vector3(0, -.02, -.72), Vector3(.42, .24, 1.0), PAPER)
	k.box(Vector3(0, .06, -.7), Vector3(.24, .24, .9), H0)
	loop(k, [[0, .84], [.58, -.26], [0, -.08], [-.58, -.26]], .22, .07, MG)
	gb(k, Vector3(0, .2, .2), Vector3(.1, .06, .34), HOT)
	thruster(k, 0, 0, -1.2, .2, MG)

static func _lancer(k: Kit) -> void:   # light-lancer: a needle, a wheel of light and no plan B
	k.plate([[-.2, .3], [.2, .3], [.34, -.5], [.2, -1.05], [-.2, -1.05], [-.34, -.5]], -.16, .16, H1, .8)
	k.plate([[-.12, .15], [.12, .15], [.16, -.6], [-.16, -.6]], .14, .34, H2, .7)
	k.mirror = true
	k.plate([[.2, -.2], [.92, -.95], [.9, -1.25], [.25, -.8]], -.06, .06, H2, .85)
	S.path(k, [[.26, -.22], [.92, -1.0], [.9, -1.24]], .08, .06, OR)
	k.mirror = false
	k.tube(Vector3(0, .05, 1.0), .11, .02, 1.7, PAPER, "z", 6)
	k.tube(Vector3(0, .05, .28), .2, .26, .14, H3, "z", 8)
	gb(k, Vector3(0, .16, .9), Vector3(.05, .05, 1.5), HOT)
	k.glow = true
	k.box(Vector3(0, .02, -2.1), Vector3(.17, .1, 2.0), Color("a03000"), Vector3.ZERO, Vector2(.15, .5))
	k.tube(Vector3(0, .3, -.35), .13, .1, .08, HOT, "y", 6)
	k.glow = false

static func _bit(k: Kit) -> void:   # a rounding error with ambitions
	k.part("cage", Vector3.ZERO, Vector3(1.4, 2.6, .7))
	k.ball(Vector3.ZERO, Vector3(.52, .62, .52), H1, 4, 2)
	k.glow = true
	k.ball(Vector3.ZERO, Vector3(.6, .2, .6), MG, 4, 2)
	k.ball(Vector3(0, .5, 0), Vector3(.14, .2, .14), HOT, 4, 2)
	k.ball(Vector3(0, -.5, 0), Vector3(.14, .2, .14), HOT, 4, 2)
	k.glow = false
	k.part("dust", Vector3.ZERO, Vector3(0, -3.4, 0))
	for i in 4:
		var a := TAU * i / 4
		k.box(Vector3(cos(a), 0, sin(a)) * .92, Vector3(.26, .26, .26), H3 if i % 2 else PAPER, Vector3(20, 40 * i, 10))
		gb(k, Vector3(cos(a), .16, sin(a)) * .92, Vector3(.12, .06, .12), OR)

static func _popup(k: Kit) -> void:   # it has a close button. It is lying.
	k.box(Vector3(0, 0, 0), Vector3(2.7, .26, 2.0), H1)
	k.box(Vector3(0, .12, .12), Vector3(2.44, .12, 1.5), H0)
	k.box(Vector3(0, .16, -.82), Vector3(2.7, .16, .36), H3)
	gb(k, Vector3(-.3, .25, -.82), Vector3(1.7, .05, .1), HOT)
	k.box(Vector3(1.1, .26, -.82), Vector3(.32, .1, .3), RD)
	gb(k, Vector3(1.1, .33, -.82), Vector3(.28, .04, .07), Color.WHITE, Vector3(0, 45, 0))
	gb(k, Vector3(1.1, .33, -.82), Vector3(.28, .04, .07), Color.WHITE, Vector3(0, -45, 0))
	loop(k, [[-1.3, -.6], [1.3, -.6], [1.3, .95], [-1.3, .95]], .18, .06, MG)
	k.glow = true   # warning triangle
	k.plate([[-.42, .4], [.42, .4], [0, -.42]], .18, .24, AM)
	k.glow = false
	k.box(Vector3(0, .26, .08), Vector3(.1, .06, .3), H0)
	k.box(Vector3(0, .26, .31), Vector3(.1, .06, .09), H0)
	for s in [-1, 1]:
		k.box(Vector3(s * .62, .2, .68), Vector3(.8, .12, .26), H2)
		gb(k, Vector3(s * .62, .28, .68), Vector3(.5, .03, .07), [OR, 0, HOT][s + 1])
		k.box(Vector3(s * 1.5, -.02, -.2), Vector3(.24, .3, .9), H2)
		thruster(k, s * 1.5, 0, -.8, .16, MG)

# ---------- medium ----------
static func _cube(k: Kit) -> void:   # audit cube: eight smaller audits holding hands
	k.part("cube", Vector3(0, 0, 0), Vector3(.5, .8, .3))
	for x in [-1, 1]: for y in [-1, 1]: for z in [-1, 1]:
		var p := Vector3(x, y, z)
		k.box(p * .74, Vector3.ONE * 1.24, H1 if x * y * z > 0 else H2)
		for q in [Vector3(1, 0, 0), Vector3(0, 1, 0), Vector3(0, 0, 1)]:
			var c: Vector3 = p * .74 + q * p * .63
			var sz: Vector3 = Vector3.ONE * .62 - q * .56
			gb(k, c, sz, OR if x * y * z > 0 else MG)
			k.box(c + q * p * .02, sz * .68 + q * .03, H0)
	k.glow = true
	k.box(Vector3.ZERO, Vector3(2.5, .22, .22), HOT)
	k.box(Vector3.ZERO, Vector3(.22, 2.5, .22), HOT)
	k.box(Vector3.ZERO, Vector3(.22, .22, 2.5), HOT)
	k.glow = false

static func _balance(k: Kit) -> void:   # scales of justice, one side full of justice, the other of ammunition
	k.tube(Vector3(0, .1, 0), .95, .75, .7, H1, "y", 8)
	k.tube(Vector3(0, .5, 0), .6, .45, .3, H2, "y", 8)
	circle(k, 0, 0, .82, .47, .07, OR, 12)
	k.plate([[-.35, .7], [.35, .7], [0, 1.6]], -.1, .25, H2, .7)
	gb(k, Vector3(0, .25, 1.05), Vector3(.1, .06, .6), HOT)
	thruster(k, 0, 0, -1.1, .3)
	k.part("beam", Vector3(0, .75, 0), Vector3(0, 1.5, 0))
	k.box(Vector3.ZERO, Vector3(4.2, .18, .3), H3)
	gb(k, Vector3(0, .11, 0), Vector3(3.9, .05, .09), AM)
	k.ball(Vector3(0, .1, 0), Vector3(.32, .3, .32), AM, 8, 4)
	for s in [-1, 1]:
		var x: float = s * 2.0
		k.tube(Vector3(x, -.2, 0), .5, .78, .26, H2, "y", 9)
		k.tube(Vector3(x, -.05, 0), .64, .64, .06, H0, "y", 9)
		circle(k, x, 0, .72, -.04, .06, MG if s < 0 else AM, 9)
		if s < 0: for i in 5: k.box(Vector3(x + cos(i * 1.3) * .3, .05 + i * .02, sin(i * 1.3) * .3), Vector3(.3, .1, .42), PAPER, Vector3(0, i * 37, 0))
		else: for i in 4: k.cone(Vector3(x + cos(i * 1.57) * .28, .15, sin(i * 1.57) * .28), .14, .45, OR, "y", 6)

static func _spinner(k: Kit) -> void:   # "Please wait": fills up to 99% and then takes it personally
	k.tube(Vector3.ZERO, .85, .7, .4, H1, "y", 10)
	k.tube(Vector3(0, .22, 0), .62, .55, .12, H0, "y", 10)
	digits(k, "99", 0, .32, 0, .56, AM)
	k.part("wheel", Vector3.ZERO, Vector3(0, -2.6, 0))
	for i in 12:
		var a := TAU * i / 12
		var u := i / 11.0
		var p := Vector3(cos(a), 0, sin(a)) * 1.55
		k.box(p, Vector3(.78, .3, .32), H1.lerp(H3, u), Vector3(0, -rad_to_deg(a), 0))
		gb(k, p + Vector3(0, .15, 0), Vector3(.6, .06, .17), Color("30101e").lerp(OR, u) if i < 11 else HOT, Vector3(0, -rad_to_deg(a), 0))

# ---------- large ----------
## Compliance Gate: two reaping hooks around an eye. You may pass if your papers are in order. They are not.
static func _gate(k: Kit) -> void:
	k.plate([[-1.1, .9], [1.1, .9], [1.5, -.2], [.9, -1.5], [-.9, -1.5], [-1.5, -.2]], -.4, .35, H1, .85)
	k.plate([[-.8, .6], [.8, .6], [1.1, -.2], [.6, -1.1], [-.6, -1.1], [-1.1, -.2]], .3, .7, H2, .75)
	k.mirror = true
	k.plate([[.9, -.1], [.9, -1.5], [2.8, -2.0], [3.0, -.9]], -.25, .3, H1, .9)
	k.plate([[2.6, -2.05], [3.7, -1.3], [3.6, .1], [2.7, -.6]], -.35, .45, H2, .85)
	k.plate([[2.75, -.5], [3.75, 0], [3.5, 1.7], [2.9, 1.2]], -.3, .35, H1, .85)
	k.plate([[2.9, 1.1], [3.5, 1.6], [2.55, 3.1]], -.2, .2, H3, .8)
	S.path(k, [[1.1, -1.2], [2.75, -1.65], [3.4, -1.05], [3.35, .1], [3.2, 1.4], [2.66, 2.8]], .48, .1, MG)
	S.path(k, [[1.2, -.6], [2.5, -1.1], [3.0, -.5], [3.0, .9]], .42, .06, OR)
	k.box(Vector3(2.05, .35, -1.35), Vector3(.7, .2, .5), H3, Vector3(0, 14, 0))
	thruster(k, 2.0, 0, -2.1, .3, MG)
	k.box(Vector3(.62, .1, 1.05), Vector3(.26, .3, .7), GUN)
	gb(k, Vector3(.62, .1, 1.42), Vector3(.14, .14, .06), HOT)
	k.mirror = false
	k.tube(Vector3(0, .75, -.2), .72, .6, .22, H0, "y", 10)
	k.glow = true
	k.tube(Vector3(0, .85, -.2), .5, .42, .16, RD, "y", 10)
	k.box(Vector3(0, .96, -.2), Vector3(.14, .06, .8), HOT)
	k.glow = false
	circle(k, 0, -.2, .66, .88, .06, OR, 10)
	k.part("halo", Vector3(0, .55, -.2), Vector3(0, 1.2, 0))
	for i in 6:
		var a := TAU * i / 6
		k.box(Vector3(cos(a), 0, sin(a)) * 1.75, Vector3(.24, .14, .9), H3, Vector3(0, -rad_to_deg(a), 0))
		gb(k, Vector3(cos(a), .06, sin(a)) * 1.75, Vector3(.1, .08, .6), AM, Vector3(0, -rad_to_deg(a), 0))

static func _shredder(k: Kit) -> void:   # document destruction unit
	k.plate([[-3.1, -.9], [-2.5, -1.9], [2.5, -1.9], [3.1, -.9], [3.1, .2], [-3.1, .2]], -.5, .5, H1, .9)
	k.box(Vector3(0, .55, -1.0), Vector3(4.6, .3, 1.1), H2)
	k.box(Vector3(0, .72, -1.0), Vector3(4.0, .06, .3), H0)
	k.box(Vector3(.3, .85, -1.25), Vector3(2.6, .04, .9), PAPER, Vector3(-18, 0, 0))   # today's evidence
	for i in 4: k.box(Vector3(.1 + (i % 2) * .2, .95 + i * .01, -1.55 + i * .17), Vector3(1.9 - (i % 3) * .4, .03, .06), H1, Vector3(-18, 0, 0))
	k.mirror = true
	k.box(Vector3(2.95, 0, .5), Vector3(.7, 1.1, 2.0), H2, Vector3.ZERO, Vector2(1, .8))
	gb(k, Vector3(2.95, .58, .5), Vector3(.12, .06, 1.6), MG)
	k.tube(Vector3(3.4, 0, .8), .5, .4, .3, GUN, "x", 8)
	thruster(k, 1.7, 0, -2.1, .34, OR)
	k.plate([[3.2, -1.2], [4.0, -1.6], [4.0, -.3], [3.2, 0]], -.12, .12, H1, .9)
	S.path(k, [[3.3, -1.15], [3.92, -1.46], [3.92, -.36]], .15, .07, OR)
	k.mirror = false
	S.path(k, [[-2.6, -.2], [2.6, -.2]], .5, .1, MG)
	for i in 9:   # paper strips
		var x := -2.0 + i * .5
		k.box(Vector3(x, -.35, 2.0 + .3 * sin(i * 2.1)), Vector3(.24, .04, 1.3), PAPER if i % 3 else HOT, Vector3(8, sin(i * 1.7) * 9, 0))
	for d in 2:
		k.part("drum%d" % d, Vector3(0, .05, .5 + d * .85), Vector3(5.0 * (1 if d else -1), 0, 0))
		k.tube(Vector3.ZERO, .36, .36, 5.2, GUN, "x", 8)
		for i in 9:
			var x := -2.3 + i * .575 + d * .2
			k.tube(Vector3(x, 0, 0), .5, .5, .16, H3 if i % 2 else PAPER, "x", 6)
			gb(k, Vector3(x, .5, 0), Vector3(.12, .14, .2), OR)
			gb(k, Vector3(x, -.5, 0), Vector3(.12, .14, .2), OR)

# ---------- ground ----------
static func _firewall(k: Kit) -> void:
	k.tube(Vector3(0, .15, 0), 2.0, 1.8, .3, H0, "y", 8)
	circle(k, 0, 0, 1.75, .33, .08, OR, 8)
	for row in 3:   # bricks on fire: brick courses with light in the joints
		k.glow = true
		k.tube(Vector3(0, .42 + row * .42, 0), 1.18, 1.18, .1, OR, "y", 8)
		k.glow = false
		for i in 8:
			var a := TAU * (i + .5 * (row % 2)) / 8
			k.box(Vector3(cos(a) * 1.1, .62 + row * .42, sin(a) * 1.1), Vector3(.42, .32, .82), [H1, H2, Color("5c2440")][(i + row) % 3], Vector3(0, -rad_to_deg(a), 0))

static func _firewall_gun(k: Kit) -> void:
	k.tube(Vector3(0, 1.3, 0), .85, .6, .5, H2, "y", 8)
	k.box(Vector3(0, 1.45, .1), Vector3(.9, .5, 1.1), H1, Vector3.ZERO, Vector2(.8, .8))
	k.mirror = true
	k.tube(Vector3(.28, 1.45, 1.0), .13, .13, 1.3, H3, "z", 6)
	k.tube(Vector3(.28, 1.45, 1.65), .2, .2, .22, GUN, "z", 6)
	gb(k, Vector3(.28, 1.45, 1.78), Vector3(.16, .16, .06), HOT)
	k.mirror = false
	gb(k, Vector3(0, 1.74, .1), Vector3(.14, .06, .8), OR)
	gb(k, Vector3(0, 1.74, -.35), Vector3(.6, .06, .12), OR)

static func _tank(k: Kit) -> void:   # data tank: 40 years of backups, pressurised
	k.tube(Vector3(0, .12, 0), 1.45, 1.35, .24, H0, "y", 8)
	circle(k, 0, 0, 1.3, .26, .07, MG, 8)
	k.tube(Vector3(0, .5, 0), 1.0, 1.0, .5, H2, "y", 10)
	k.glow = true
	k.tube(Vector3(0, 1.15, 0), .84, .84, .9, Color("7a2a00"), "y", 10)
	k.tube(Vector3(0, 1.1, 0), .88, .88, .14, OR, "y", 10)
	k.glow = false
	for i in 5:
		var a := TAU * i / 5
		k.box(Vector3(cos(a) * .9, 1.15, sin(a) * .9), Vector3(.18, 1.1, .18), H3, Vector3(0, -rad_to_deg(a), 0))
	k.tube(Vector3(0, 1.78, 0), 1.0, .72, .32, H2, "y", 10)
	k.glow = true
	k.tube(Vector3(0, 1.95, 0), .5, .5, .06, OR, "y", 10)
	k.glow = false
	k.box(Vector3(0, 1.99, 0), Vector3(.12, .06, .62), H0, Vector3(0, 45, 0))
	k.box(Vector3(0, 1.99, 0), Vector3(.12, .06, .62), H0, Vector3(0, -45, 0))

static func _printer(k: Kit) -> void:   # it is out of cyan. It has always been out of cyan.
	k.box(Vector3(0, .15, 0), Vector3(3.2, .3, 3.0), H0)
	loop(k, [[-1.5, -1.4], [1.5, -1.4], [1.5, 1.4], [-1.5, 1.4]], .32, .07, OR)
	k.box(Vector3(0, .9, -.35), Vector3(2.8, 1.3, 1.9), H1)
	k.box(Vector3(0, 1.62, -.55), Vector3(2.6, .2, 1.4), H2)
	k.box(Vector3(0, 1.76, -.9), Vector3(1.7, .1, .9), PAPER, Vector3(-20, 0, 0))
	k.box(Vector3(0, 1.0, .62), Vector3(2.2, .3, .3), GUN)
	k.box(Vector3(0, .8, 1.25), Vector3(1.7, .06, 1.4), PAPER, Vector3(16, 0, 0))
	for i in 4: k.box(Vector3(-.1 * (i % 2), .92 - i * .085, .95 + i * .3), Vector3(1.2 - (i % 2) * .3, .04, .09), RD if i == 3 else H2, Vector3(16, 0, 0))
	for i in 3: gb(k, Vector3(.75 + i * .22, 1.76, -.15), Vector3(.13, .05, .13), [RD, AM, MG][i])
	k.mirror = true
	k.tube(Vector3(1.35, 1.5, .1), .22, .22, 1.2, H3, "z", 6, Vector3(-25, 0, 0))
	gb(k, Vector3(1.35, 1.78, .66), Vector3(.2, .2, .06), HOT)
	k.mirror = false

# ---------- mini-boss 1: Debit & Credit ----------
static func _equals(k: Kit) -> void:
	k.tube(Vector3(0, 0, 0), 1.7, 1.45, .8, H1, "y", 10)
	k.tube(Vector3(0, .45, 0), 1.3, 1.15, .25, H0, "y", 10)
	circle(k, 0, 0, 1.52, .43, .09, AM, 20)
	gb(k, Vector3(0, .62, -.32), Vector3(1.3, .12, .3), HOT)
	gb(k, Vector3(0, .62, .32), Vector3(1.3, .12, .3), HOT)
	k.part("ring", Vector3(0, -.1, 0), Vector3(0, .9, 0))
	for i in 8:
		var a := TAU * i / 8
		k.box(Vector3(cos(a), 0, sin(a)) * 2.15, Vector3(.4, .4, 1.2), H2 if i % 2 else H3, Vector3(0, -rad_to_deg(a), 0))
		gb(k, Vector3(cos(a) * 2.15, .22, sin(a) * 2.15), Vector3(.1, .06, .9), [MG, AM][i % 2], Vector3(0, -rad_to_deg(a), 0))

static func _twin(k: Kit, plus: bool) -> void:
	var c := AM if plus else MG
	var c2 := OR if plus else RD
	var a1 := Color("5e4632") if plus else H2
	k.plate([[-1.2, 2.0], [1.2, 2.0], [2.2, .6], [1.9, -1.4], [.9, -2.2], [-.9, -2.2], [-1.9, -1.4], [-2.2, .6]], -.5, .3, H1, .9)
	k.plate([[-.9, 1.5], [.9, 1.5], [1.6, .4], [1.4, -1.0], [.6, -1.6], [-.6, -1.6], [-1.4, -1.0], [-1.6, .4]], .25, .7, a1, .85)
	loop(k, [[-1.0, 1.7], [1.0, 1.7], [1.85, .5], [1.6, -1.2], [.75, -1.9], [-.75, -1.9], [-1.6, -1.2], [-1.85, .5]], .36, .1, c)
	k.tube(Vector3(0, .75, 0), 1.0, .9, .16, H0, "y", 10)
	circle(k, 0, 0, .98, .84, .07, c2, 14)
	gb(k, Vector3(0, .9, 0), Vector3(1.2, .12, .3), HOT)
	if plus: gb(k, Vector3(0, .9, 0), Vector3(.3, .12, 1.2), HOT)
	k.mirror = true
	k.plate([[1.9, .8], [3.0, 1.6], [2.7, -.4], [2.0, -.9]] if plus else [[1.9, .3], [2.9, -.9], [2.5, -2.0], [1.7, -1.2]], -.2, .15, a1, .9)
	S.path(k, [[2.1, .8], [2.85, 1.35], [2.6, -.3]] if plus else [[2.05, .15], [2.75, -.9], [2.42, -1.75]], .2, .08, c2)
	k.box(Vector3(.75, 0, 2.1), Vector3(.36, .4, 1.0), GUN)
	k.tube(Vector3(.75, 0, 2.7), .14, .14, .5, H3, "z", 6)
	gb(k, Vector3(.75, 0, 2.97), Vector3(.18, .18, .06), HOT)
	thruster(k, .9, -.1, -2.4, .32, c2)
	k.mirror = false

# ---------- mini-boss 2: Compound Interest ----------
static func _compound(k: Kit) -> void:   # a nautilus of debt: every chamber 18% bigger than the last
	var a := 0.0
	var r := 1.35
	var sz := .62
	k.part("shell", Vector3.ZERO, Vector3(0, -.45, 0))
	for i in 19:
		var p := Vector3(cos(a) * r, -.02 * i, sin(a) * r)
		var ro := Vector3(0, -rad_to_deg(a), 0)
		var c: Color = [H1, H2, Color("4a2250")][i % 3]
		k.box(p, Vector3(sz * 1.35, sz * .9, sz * 1.0), c, ro)
		k.box(p + Vector3(0, sz * .45, 0), Vector3(sz * .85, sz * .22, sz * .55), H0, ro)
		gb(k, p + Vector3(0, sz * .57, 0), Vector3(sz * .6, .05, sz * .16), OR.lerp(MG, i / 18.0), ro)
		var o := Vector3(cos(a), 0, sin(a)) * sz * .72
		gb(k, p + o + Vector3(0, sz * .3, 0), Vector3(.09, sz * .3, sz * .8), AM.lerp(RD, i / 18.0), ro)
		if i > 9: k.cone(p + Vector3(cos(a), 0, sin(a)) * sz * 1.05, sz * .3, sz * .8, H3, "y", 5, Vector3(0, -rad_to_deg(a), 90))
		a += sz * 1.12 / r
		r += sz * .19
		sz *= 1.055
	k.part("eye", Vector3(0, .1, 0))
	k.tube(Vector3.ZERO, 1.1, .95, .7, H1, "y", 12)
	k.tube(Vector3(0, .4, 0), .85, .75, .16, H0, "y", 12)
	circle(k, 0, 0, .9, .46, .08, AM, 14)
	gb(k, Vector3(0, .52, 0), Vector3(.14, .08, 1.15), HOT, Vector3(0, -35, 0))
	k.glow = true
	k.tube(Vector3(-.36, .52, -.3), .2, .2, .08, HOT, "y", 8)
	k.tube(Vector3(.36, .52, .3), .2, .2, .08, HOT, "y", 8)
	k.glow = false

static func _percent(k: Kit) -> void:
	k.tube(Vector3.ZERO, .95, .8, .6, H2, "y", 8)
	k.tube(Vector3(0, .33, 0), .66, .6, .12, H0, "y", 8)
	circle(k, 0, 0, .82, .32, .07, MG, 10)
	gb(k, Vector3(0, .43, 0), Vector3(.1, .06, .8), AM, Vector3(0, -35, 0))
	gb(k, Vector3(-.26, .43, -.2), Vector3(.2, .06, .2), AM)
	gb(k, Vector3(.26, .43, .2), Vector3(.2, .06, .2), AM)
	k.part("teeth", Vector3.ZERO, Vector3(0, 3.0, 0))
	for i in 6:
		var a := TAU * i / 6
		k.box(Vector3(cos(a), 0, sin(a)) * 1.05, Vector3(.4, .3, .34), H3, Vector3(0, -rad_to_deg(a) + 20, 0))

# ---------- THE AUDITOR ----------
## Phase 1: a closed ledger. 2: the book opens, a face looks up. 3: the covers tear off, rings of figures. 4: the face splits, only the engine is left.
static func _auditor(k: Kit) -> void:
	# spine and shoulders: always there, small
	k.box(Vector3(0, -1.2, -.3), Vector3(5.4, .9, 6.4), H0, Vector3.ZERO, Vector2(.7, 1))
	k.mirror = true
	k.plate([[2.0, -3.0], [3.9, -1.6], [3.7, 1.0], [2.4, 2.4]], -1.3, -.4, H1, .85)
	S.path(k, [[2.2, -2.7], [3.55, -1.5], [3.4, .8], [2.45, 1.9]], -.36, .1, MG)
	thruster(k, 1.4, -1.1, -3.6, .5, RD)
	k.mirror = false
	for i in 5: gb(k, Vector3(0, -.72, -2.6 + i * 1.3), Vector3(4.2 - i * .3, .06, .1), OR)
	# --- the face, in halves ---
	for s in [-1.0, 1.0]:
		k.part("faceL" if s < 0 else "faceR", Vector3.ZERO)
		var pl := func(pts: Array, y0: float, y1: float, c: Color, top: float) -> void: k.plate(pts.map(func(q): return [q[0] * s, q[1]]), y0, y1, c, top)
		pl.call([[0, -2.5], [1.7, -2.2], [2.3, -.6], [1.9, 1.2], [1.0, 2.5], [0, 2.8]], -.8, .1, Color("7d739a"), .94)     # skull
		pl.call([[.05, -.9], [1.75, -.9], [1.55, .1], [.5, .3], [.05, .1]], .05, .3, H0, .95)                               # eye socket
		pl.call([[.6, .45], [1.75, .2], [1.45, 1.35], [.75, 1.6]], .05, .5, Color("a095ba"), .7)                              # cheek
		pl.call([[0, -.7], [.24, -.6], [.42, .7], [0, .95]], .05, .85, Color("aca2c4"), .5)                                   # nose
		pl.call([[.04, 1.05], [.95, 1.3], [1.35, 1.75], [.6, 1.62], [.04, 1.4]], .1, .62, H1, .8)                             # moustache
		pl.call([[0, 1.75], [.7, 1.85], [.55, 2.1], [0, 2.15]], .1, .2, H0, .9)                                               # mouth
		S.ln(k, Vector3(s * .05, .22, 1.95), Vector3(s * .55, .22, 1.98), .07, RD)
		pl.call([[.2, -1.25], [1.8, -1.5], [1.95, -1.05], [.25, -.85]], .2, .75, H1, .8)                                      # brow
		pl.call([[0, 2.6], [1.0, 2.4], [.7, 3.2], [0, 3.4]], -.7, -.1, H1, .85)                                              # collar
		# visor
		k.glow = true
		pl.call([[0, -1.75], [1.9, -1.6], [2.5, -1.95], [1.5, -3.15], [0, -3.45]], .45, .62, Color("5e2a00"), .97)
		k.glow = false
		pl.call([[0, -3.0], [1.45, -2.75], [2.55, -1.75], [2.75, -2.1], [1.6, -3.4], [0, -3.75]], .3, .72, H2, .95)
		S.path(k, [[0, -1.72], [s * 1.9, -1.57], [s * 2.5, -1.95]], .66, .1, AM)
		for i in 3: S.ln(k, Vector3(s * (2.0 - i * .1), .13, .6 + i * .32), Vector3(s * (1.55 - i * .12), .13, .75 + i * .3), .06, MG)
		if s > 0:   # the monocle sees everything, including lunch
			k.tube(Vector3(.95, .45, -.4), .86, .78, .3, AM.darkened(.2), "y", 14)
			k.glow = true
			k.tube(Vector3(.95, .55, -.4), .62, .6, .16, RD, "y", 14)
			k.tube(Vector3(.95, .66, -.4), .26, .22, .1, HOT, "y", 10)
			k.glow = false
			S.path(k, [[1.75, -.1], [2.15, .8], [1.9, 1.9], [1.2, 2.7]], .4, .06, AM)
		else:
			gb(k, Vector3(-.9, .36, -.42), Vector3(1.0, .1, .2), RD, Vector3(0, -8, 0))
			gb(k, Vector3(-.85, .4, -.42), Vector3(.24, .1, .24), HOT)
	# --- the engine behind the face ---
	k.part("engine", Vector3(0, -.2, 0), Vector3(.7, 1.6, .4))
	k.ball(Vector3.ZERO, Vector3(1.25, 1.25, 1.25), H1, 6, 4)
	k.glow = true
	for i in 3:
		k.ball(Vector3.ZERO, [Vector3(1.5, .3, 1.5), Vector3(.3, 1.5, 1.5), Vector3(1.5, 1.5, .3)][i], [RD, MG, OR][i], 6, 2)
	k.ball(Vector3.ZERO, Vector3(.85, 1.42, .85), HOT, 4, 2)
	k.glow = false
	# --- covers: hinge at x = +-4.1, closed = lying over the face ---
	for s in [-1.0, 1.0]:
		k.part("coverL" if s < 0 else "coverR", Vector3(s * 4.1, 1.5, 0))
		k.box(Vector3(-s * 2.05, .05, 0), Vector3(4.06, .4, 8.0), H1)
		k.box(Vector3(-s * 2.05, .28, 0), Vector3(3.6, .14, 7.4), H2)
		k.box(Vector3(-s * 1.95, -.4, 0), Vector3(3.6, .55, 7.3), PAPER)
		for i in 9: k.box(Vector3(-s * 1.95, -.69, -3.0 + i * .75), Vector3(3.0 - (i * 5 % 3) * .45, .05, .12), H2 if i % 4 else RD)
		gb(k, Vector3(-s * 3.2, -.69, 0), Vector3(.07, .06, 7.0), MG)
		k.tube(Vector3.ZERO, .34, .34, 7.6, H3, "z", 8)
		loop(k, [[-s * .5, -3.4], [-s * 3.9, -3.4], [-s * 3.9, 3.4], [-s * .5, 3.4]], .38, .11, OR)
		for z in [-3.5, 3.5]:
			k.box(Vector3(-s * .75, .3, z), Vector3(1.3, .3, 1.0), Color("9a6a1c"))
		# half an emblem: the seal of Accounts
		for i in 9:
			var a0 := PI * i / 9 - PI / 2
			var a1 := PI * (i + 1) / 9 - PI / 2
			S.ln(k, Vector3(-s * (4.06 - cos(a0) * 1.9), .4, sin(a0) * 1.9), Vector3(-s * (4.06 - cos(a1) * 1.9), .4, sin(a1) * 1.9), .13, AM)
		S.ln(k, Vector3(-s * 4.0, .42, -1.1), Vector3(-s * 3.1, .42, -1.1), .22, HOT)
		S.ln(k, Vector3(-s * 4.0, .42, 1.1), Vector3(-s * 3.1, .42, 1.1), .22, HOT)
		if s < 0:
			S.ln(k, Vector3(3.15, .42, -1.1), Vector3(4.1, .42, 0), .22, HOT)
			S.ln(k, Vector3(3.15, .42, 1.1), Vector3(4.1, .42, 0), .22, HOT)
		digits(k, "0000" if s < 0 else "1040", -s * 2.1, .4, 2.75, .6, AM)
	# --- rings of figures ---
	k.part("ringA", Vector3(0, -.6, 0), Vector3(0, .55, 0))
	for i in 18:
		var a := TAU * i / 18
		var ro := Vector3(0, -rad_to_deg(a) + 90, 0)
		k.box(Vector3(cos(a), 0, sin(a)) * 5.0, Vector3(1.45, .4, 1.0), [H1, H2][i % 2], ro)
		gb(k, Vector3(cos(a) * 5.0, .2, sin(a) * 5.0), Vector3(.9, .06, .12 + .3 * (i % 3)), [MG, OR, AM][i % 3], ro)
	k.part("ringB", Vector3(0, -1.0, 0), Vector3(0, -.8, 0))
	for i in 12:
		var a := TAU * i / 12
		var ro := Vector3(0, -rad_to_deg(a), 0)
		k.cone(Vector3(cos(a), 0, sin(a)) * 7.6, .6, 2.0, H3 if i % 2 else H2, "x", 4, Vector3(0, -rad_to_deg(a) + 180, 0))
		k.box(Vector3(cos(a), 0, sin(a)) * 6.5, Vector3(.5, .5, 1.9), H1, ro)
		gb(k, Vector3(cos(a) * 6.5, .27, sin(a) * 6.5), Vector3(.12, .06, 1.6), RD, ro)
	# --- the last phase: blades of light ---
	k.part("star", Vector3(0, -.3, 0), Vector3(0, 2.2, 0))
	for i in 8:
		var a := TAU * i / 8
		var ro := Vector3(0, -rad_to_deg(a) + 90, 0)
		var l := 5.0 if i % 2 else 3.6
		var d := Vector3(cos(a), 0, sin(a))
		k.box(d * (1.6 + l * .5), Vector3(.5, .3, l), H2 if i % 2 else H1, ro, Vector2(1, 1))
		k.box(d * (2.6 + l), Vector3(.5, .3, 2.0), H3, ro + Vector3(0, 180, 0), Vector2(.05, .4))
		gb(k, d * (1.8 + l * .55) + Vector3(0, .18, 0), Vector3(.16, .06, l * 1.1), RD if i % 2 else AM, ro)

static func _stamp(k: Kit, ok: bool) -> void:   # the rubber stamps of doom
	var c := AM if ok else RD
	k.box(Vector3(0, 0, 1.1), Vector3(3.4, 1.0, 1.9), H2, Vector3.ZERO, Vector2(.85, 1))
	k.box(Vector3(0, -.1, 2.15), Vector3(3.7, .9, .4), Color("5a1430") if not ok else Color("5c4210"))
	k.tube(Vector3(0, .1, -.5), .62, .5, 1.6, Color("9a6a1c"), "z", 10)
	k.ball(Vector3(0, .1, -1.6), Vector3(1.0, .95, .9), Color("b8862c"), 10, 6)
	gb(k, Vector3(0, -.1, 2.4), Vector3(3.3, .5, .1), c)
	loop(k, [[-1.4, .45], [1.4, .45], [1.55, 1.8], [-1.55, 1.8]], .53, .09, c)
	if ok:   # a tick
		S.ln(k, Vector3(-.55, .56, 1.1), Vector3(-.12, .56, 1.5), .2, HOT)
		S.ln(k, Vector3(-.12, .56, 1.5), Vector3(.65, .56, .75), .2, HOT)
	else:
		S.ln(k, Vector3(-.5, .56, .7), Vector3(.5, .56, 1.6), .2, HOT)
		S.ln(k, Vector3(.5, .56, .7), Vector3(-.5, .56, 1.6), .2, HOT)
	k.box(Vector3(0, .1, -.05), Vector3(1.9, .5, .3), H3)

static func _cabinet(k: Kit) -> void:
	k.box(Vector3.ZERO, Vector3(2.5, 1.3, 2.9), H1)
	k.box(Vector3(0, .68, -.2), Vector3(2.2, .12, 2.3), H2)
	for i in 3:
		k.box(Vector3(0, .78, -1.0 + i * .8), Vector3(1.9, .12, .62), H0)
		gb(k, Vector3(0, .86, -1.0 + i * .8), Vector3(.7, .05, .12), [OR, MG, OR][i])
	k.box(Vector3(0, .1, 1.75), Vector3(2.1, .7, .9), H3)   # the open drawer: where the shooting comes from
	k.box(Vector3(0, .4, 1.75), Vector3(1.8, .2, .7), H0)
	for i in 5: k.box(Vector3(-.7 + i * .35, .5, 1.75), Vector3(.1, .3, .6), PAPER if i % 2 else AM)
	gb(k, Vector3(0, .1, 2.22), Vector3(1.6, .12, .06), HOT)

static func _pen(k: Kit) -> void:   # red pen, laser grade
	k.tube(Vector3(0, .2, -.6), .5, .55, 1.8, Color("8a1030"), "z", 8)
	k.tube(Vector3(0, .2, .42), .62, .62, .26, Color("b8862c"), "z", 8)
	k.tube(Vector3(0, .2, 1.0), .5, .2, 1.0, H3, "z", 8)
	k.tube(Vector3(0, .2, 1.65), .16, .04, .5, PAPER, "z", 6)
	gb(k, Vector3(0, .2, 1.92), Vector3(.12, .12, .1), HOT)
	gb(k, Vector3(0, .76, -.6), Vector3(.12, .05, 1.5), RD)
	k.tube(Vector3(0, .2, -1.6), .3, .5, .3, H3, "z", 8)
	k.box(Vector3(.0, .85, -.8), Vector3(.2, .16, 1.2), Color("b8862c"))

static func _calculator(k: Kit) -> void:
	k.box(Vector3.ZERO, Vector3(3.0, .8, 3.2), H1)
	k.box(Vector3(0, .42, .1), Vector3(2.7, .12, 2.8), H2)
	k.box(Vector3(0, .5, -.95), Vector3(2.3, .1, .8), H0)
	digits(k, "-666", 0, .58, -.95, .56, RD)
	for x in 4: for z in 3:
		k.box(Vector3(-.9 + x * .6, .54, -.05 + z * .56), Vector3(.44, .16, .4), PAPER if (x + z) % 4 else H3)
		if x == 3: gb(k, Vector3(.9, .64, -.05 + z * .56), Vector3(.24, .04, .2), [OR, AM, RD][z])

# ---------- behaviour of shape-shifting models ----------
class Rig extends Node3D:
	static var ships := {}
	var kind := ""
	var last := 0.0
	var done := false
	var spin := 0.0
	var amt := {}       # eased values

	func _ready() -> void:
		kind = str(get_meta("rig", ""))
		if kind == "copy": _copy()
		elif kind == "auditor": _pose(0.0)

	## The player's own ship in enemy colours, turned around.
	func _copy() -> void:
		var id := "sparrow"
		if not Game.p.is_empty(): id = str(Game.p.get("ship", id))
		if not ships.has(id):
			var list := []
			for c in Kit.model(str(DB.item("ships", id).get("model", "ships/" + id))).get_children():
				if not c is MeshInstance3D: continue
				var m := ArrayMesh.new()
				for i in c.mesh.get_surface_count():
					var a: Array = c.mesh.surface_get_arrays(i)
					var mat: Material = c.mesh.surface_get_material(i)
					var col: PackedColorArray = a[Mesh.ARRAY_COLOR]
					var neon := mat == Kit.glow_material()
					for j in col.size():
						var q := col[j]
						if neon: col[j] = Color(maxf(q.b, q.r) * .85, q.r * .5, q.r * .35 + q.b * .22)
						else:
							var l := q.get_luminance()
							col[j] = Color(.07 + l * .62, .04 + l * .30, .12 + l * .52)
					a[Mesh.ARRAY_COLOR] = col
					m.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, a)
					m.surface_set_material(i, mat)
				list.append([m, c.position, c.get_meta("spin", Vector3.ZERO)])
			ships[id] = list
		for q in ships[id]:
			var mi := MeshInstance3D.new()
			mi.mesh = q[0]
			mi.transform = Transform3D(Basis(Vector3.UP, PI).scaled(Vector3.ONE * 1.25), Basis(Vector3.UP, PI) * (q[1] as Vector3) * 1.25)
			if q[2] != Vector3.ZERO: mi.set_meta("spin", q[2])
			add_child(mi)

	func _process(_dt: float) -> void:
		var e := get_parent() as Enemy
		if e == null: return
		var dt := clampf(e.t - last, 0.0, 1.5)
		last = e.t
		match kind:
			"split":
				_split(e)
				return
			"twins": _twins(e as Boss, dt)
			"compound": _compound(e as Boss, dt)
			"auditor": _auditor(e as Boss, dt)
		if e is Boss:   # under constant fire: a blink, not a white blob
			var lit := Enemy.white if e.flash > 0.0 and fmod(e.t, .16) < .045 else null
			for c in get_children():
				if c is GeometryInstance3D: c.material_overlay = lit

	func ease_to(key: String, goal: float, k: float, dt: float) -> float:
		amt[key] = lerpf(float(amt.get(key, goal)), goal, 1.0 - exp(-k * dt))
		return amt[key]

	## Audit cubes leave four rounding errors behind.
	func _split(e: Enemy) -> void:
		if done or not e.dead or e.hp > 0.0 or e.m == null or e.m.state != "play": return
		done = true
		var d := DB.item("enemies", "ledger_bit").duplicate()
		d.guns = []
		for i in 4:
			var v := Vector2.from_angle(PI * .25 + PI * .5 * i)
			var p := e.pos + v
			d = d.duplicate()
			d.move = {"type": "path", "dur": 4.6, "points": [[p.x, p.y], [p.x + v.x * 4.5, p.y + v.y * 3.0], [p.x + v.x * 5.5, p.y + 5.0], [clampf(p.x + v.x * 2.0, -14, 14), 16]]}
			var b := Enemy.new()
			e.m.add_child(b)
			b.setup(e.m, d, p)
			e.m.enemies.append(b)
			e.m.tally.total += 1

	func _twins(b: Boss, dt: float) -> void:
		if b == null or b.parts.size() < 2: return
		var alive := 0
		for id in ["debit", "credit"]: if not b.parts[id].dead: alive += 1
		spin += dt * (.75 if alive == 2 else 1.7) * (0.0 if b.entering else 1.0)
		var i := 0
		for id in ["debit", "credit"]:
			var a := spin + PI * i
			var rx := 6.6 if alive == 2 else 5.2
			b.parts[id].at = Vector2(-cos(a) * rx, sin(a) * (3.0 if alive == 2 else 4.2))
			i += 1
		scale = Vector3.ONE * ease_to("s", 1.0 if alive > 0 else 1.55, 2.0, dt)
		b.r = 1.7 * scale.x

	## Interest accrues: it really does get bigger while you are looking at it.
	func _compound(b: Boss, dt: float) -> void:
		if b == null: return
		var s := ease_to("s", .8 + .16 * maxi(0, b.phase) + minf(.18, b.pt * .006), 1.5, dt)
		scale = Vector3.ONE * s
		b.r = 3.2 * s
		b.reach = 3.3 * s
		spin += dt * (.7 + .25 * maxi(0, b.phase))
		var i := 0
		for q in b.parts.values():
			q.at = Vector2.from_angle(spin + TAU * i / b.parts.size()) * Vector2(6.4, 5.0) * (.85 + .15 * s)
			i += 1

	func _auditor(b: Boss, dt: float) -> void:
		if b == null: return
		var ph := maxi(0, b.phase)
		if b.dying > 0.0: ph = 3
		_pose(dt, ph)
		spin += dt * [0.0, 0.0, .5, .95][ph]
		b.r = [3.9, 2.9, 2.9, 2.4][ph]
		b.extra = [[[0, 2.2, 2.6], [0, -2.2, 2.6]], [[0, 1.6, 1.8]], [], []][ph]
		b.reach = 5.0
		if b.phase < 0: return
		var i := 0
		for id in b.parts:
			var q: Enemy = b.parts[id]
			var home_at := Vector2(q.def.at[0], q.def.at[1])
			var goal := home_at
			match ph:
				1: goal = home_at + Vector2(signf(home_at.x) * 2.6, 0.6 if home_at.x != 0.0 else -1.0)
				2, 3: goal = Vector2.from_angle(spin + TAU * i / b.parts.size()) * Vector2(8.6, 5.2 if ph == 2 else 6.0)
			q.at = q.at.lerp(goal, 1.0 - exp(-2.2 * dt))
			i += 1

	func _pose(dt: float, ph := 0) -> void:
		var open := ease_to("open", [0.0, 1.0, 1.0, 1.0][ph], 2.6, dt)
		var tear := ease_to("tear", 1.0 if ph >= 2 else 0.0, 1.6, dt)
		var crack := ease_to("crack", 1.0 if ph >= 3 else 0.0, 1.5, dt)
		for s in [-1.0, 1.0]:
			var c := get_node("coverL" if s < 0 else "coverR") as Node3D
			c.rotation.z = -s * open * PI * .96
			c.position = Vector3(s * (4.1 + tear * 16.0), 1.5 - open * 1.1 - tear * 10.0, tear * 9.0)
			c.rotation.y = s * tear * 2.4
			c.visible = tear < .97
			var f := get_node("faceL" if s < 0 else "faceR") as Node3D
			f.position = Vector3(s * crack * 3.6, crack * .9, -crack * .5)
			f.rotation = Vector3(0, -s * crack * .35, -s * crack * .4)
		for q in [["ringA", tear * (1.0 - crack)], ["ringB", tear * (1.0 + crack * .12)], ["star", crack * .92]]:
			var n := get_node(str(q[0])) as Node3D
			n.scale = Vector3.ONE * maxf(.02, q[1])
			n.visible = q[1] > .03
		var en := get_node("engine") as Node3D
		en.scale = Vector3.ONE * (.7 + crack * 1.15 + crack * .12 * sin(last * 7.0))
