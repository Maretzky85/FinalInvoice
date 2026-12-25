extends RefCounted
## THE QUEUE: customs furniture and the people who live between it. Slate blue uniforms, cream paper, red stamps. Noses to +z.
## Pieces for the scenery (terrain/queue.gd) are in piece().
const S := preload("res://models/ships.gd")
const L := preload("res://models/ledger.gd")
const LEAN := preload("res://models/thrift.gd")
const INK := Color("141a28")
const SLATE := Color("37455e")
const SLATE2 := Color("566a8c")
const STEEL := Color("9aa8c0")
const PAPER := Color("ece2c8")
const SKIN := Color("d09a78")
const WOOD := Color("9a5c34")
const RUBBER := Color("a8202c")
const TAPE := Color("d08a1e")
const OR := Color("c24a00")
const RD := Color("c00824")
const MG := Color("b3085a")
const HOT := Color("ffd8c0")

static func build(name: String) -> Node3D:
	var k := Kit.new()
	k.outline = .06
	match name:
		"ticket": _ticket(k)
		"jumper": _jumper(k)
		"stamp": _stamp(k)
		"rope": _rope(k)
		"window": _window(k)
		"panel": _panel(k)
		"booth": _booth(k)
		"booth_gun": _booth_gun(k)
		"first": _first(k)
		"first_thermos": _thermos(k)
		"first_parasol": _parasol(k)
		"first_slipper": _slipper(k)
		"first_lunch": _lunch(k)
		_: return null
	return LEAN.lean(k.build(), 1.3)

static func gb(k: Kit, p: Vector3, s: Vector3, c: Color, rot := Vector3.ZERO) -> void: L.gb(k, p, s, c, rot)

# ---------- popcorn ----------
static func _ticket(k: Kit) -> void:     # number 41. The display says 3
	k.plate([[-.85, .9], [.85, .9], [.85, -1.0], [-.85, -1.0]], -.05, .08, PAPER, .97)
	for i in 5: k.plate([[-.85 + i * .34, .88], [-.51 + i * .34, .88], [-.68 + i * .34, 1.2]], -.05, .08, PAPER)
	L.digits(k, "41", 0, .12, -.05, .85, RD)
	k.box(Vector3(0, .1, -.78), Vector3(1.4, .04, .16), INK)
	k.mirror = true
	k.box(Vector3(1.0, 0, -.3), Vector3(.3, .22, 1.0), SLATE)
	gb(k, Vector3(1.0, .13, -.3), Vector3(.08, .04, .8), OR)
	L.thruster(k, 1.0, 0, -.95, .16, OR)
	k.mirror = false

static func _jumper(k: Kit) -> void:     # just a quick question. It is always just a quick question
	k.ball(Vector3(0, .1, -.1), Vector3(.62, .45, .5), RUBBER, 8, 4)
	k.ball(Vector3(0, .42, .18), Vector3(.32, .32, .32), SKIN, 8, 4)
	k.box(Vector3(0, .62, .06), Vector3(.62, .16, .5), INK)
	k.mirror = true
	k.box(Vector3(.85, .1, .12), Vector3(.75, .22, .26), RUBBER.lightened(.06), Vector3(0, 32, 0))      # elbows
	k.box(Vector3(.95, .1, .5), Vector3(.22, .22, .7), RUBBER.lightened(.06), Vector3(0, -28, 0))
	gb(k, Vector3(1.17, .14, -.12), Vector3(.22, .2, .22), OR, Vector3(0, 45, 0))
	k.tube(Vector3(.3, .1, -.72), .2, .24, .7, STEEL, "z", 7)
	L.thruster(k, .3, .1, -1.1, .2, OR)
	k.mirror = false
	k.box(Vector3(.75, 0, 1.0), Vector3(.62, .3, .46), WOOD)
	k.box(Vector3(.75, .16, 1.0), Vector3(.12, .05, .48), PAPER)

static func _stamp(k: Kit) -> void:      # DENIED, in triplicate
	k.box(Vector3(0, -.2, 0), Vector3(2.0, .32, 1.3), SLATE)
	gb(k, Vector3(0, -.32, 0), Vector3(2.12, .14, 1.42), RD)
	k.box(Vector3(0, .02, 0), Vector3(1.6, .14, .95), SLATE2)
	k.tube(Vector3(0, .35, 0), .2, .3, .6, WOOD, "y", 8)
	k.ball(Vector3(0, .82, 0), Vector3(.48, .4, .48), WOOD.lightened(.08), 9, 5)
	k.mirror = true
	k.tube(Vector3(.72, .05, .75), .1, .13, .4, INK, "z", 7)
	S.path(k, [[.78, -.45], [.78, .45]], .12, .08, OR)
	L.thruster(k, .6, -.1, -.75, .18, OR)
	k.mirror = false

# ---------- medium ----------
static func _rope(k: Kit) -> void:       # stay behind the line. The line will come to you
	k.mirror = true
	k.tube(Vector3(4, -.3, 0), 1.1, .9, .3, SLATE, "y", 12)
	k.tube(Vector3(4, .3, 0), .3, .26, 1.0, STEEL, "y", 8)
	k.tube(Vector3(4, .9, 0), .55, .5, .34, SLATE2, "y", 10)
	L.circle(k, 4, 0, .98, -.12, .09, OR, 12)
	gb(k, Vector3(4, 1.1, 0), Vector3(.4, .06, .4), RD)
	k.tube(Vector3(4, .2, .8), .16, .2, .7, INK, "z", 7)
	L.thruster(k, 4, -.2, -1.1, .26, OR)
	k.mirror = false
	for i in 10: k.box(Vector3(-3.15 + i * .7, .72, 0), Vector3(.7, .5, .12), TAPE if i % 2 else INK, Vector3(-55, 0, 0))
	gb(k, Vector3(0, .98, -.2), Vector3(7.0, .06, .07), MG)

static func _window(k: Kit) -> void:     # closed. Please go to window 7. This is window 7
	k.box(Vector3(0, 0, -.2), Vector3(3.3, 1.0, 1.9), SLATE)
	k.box(Vector3(0, .56, -.35), Vector3(3.5, .16, 1.5), SLATE2)
	k.box(Vector3(0, .1, .95), Vector3(3.5, .2, .6), WOOD)
	for i in 4: k.box(Vector3(0, .5 - i * .14, .5 + i * .1), Vector3(2.5, .09, .2), STEEL)      # the shutter
	k.mirror = true
	k.box(Vector3(1.5, .25, .75), Vector3(.3, .9, .4), SLATE2)
	k.tube(Vector3(1.5, .0, 1.2), .13, .17, .7, INK, "z", 7)
	S.path(k, [[1.62, -1.0], [1.62, .35]], .68, .09, OR)
	L.thruster(k, 1.0, 0, -1.3, .28, OR)
	k.mirror = false
	k.box(Vector3(0, .7, -.35), Vector3(1.9, .14, 1.0), INK)
	L.digits(k, "7", -.45, .8, -.35, .7, RD)
	gb(k, Vector3(.4, .79, -.35), Vector3(.7, .04, .12), HOT, Vector3(0, 45, 0))
	gb(k, Vector3(.4, .79, -.35), Vector3(.7, .04, .12), HOT, Vector3(0, -45, 0))

# ---------- large ----------
static func _panel(k: Kit) -> void:      # three officers, one stamp, no hurry
	k.box(Vector3(0, -.1, .7), Vector3(7.0, .8, 1.5), WOOD.darkened(.25))
	k.box(Vector3(0, .36, .7), Vector3(7.3, .16, 1.75), WOOD)
	k.box(Vector3(0, -.2, -1.1), Vector3(6.4, .5, 2.2), SLATE)
	for i in 3:
		var x := -2.3 + i * 2.3
		k.box(Vector3(x, .3, -1.5), Vector3(1.6, 1.0, .3), INK)                 # tall chairs
		k.ball(Vector3(x, .45, -.75), Vector3(.8, .5, .55), Color("6f86b4"), 8, 4)
		k.ball(Vector3(x, .95, -.5), Vector3(.42, .38, .42), SKIN, 8, 4)
		k.tube(Vector3(x, 1.2, -.68), .46, .42, .18, STEEL, "y", 10)
		k.box(Vector3(x, 1.2, -.25), Vector3(.7, .07, .34), INK)
		gb(k, Vector3(x, 1.32, -.68), Vector3(.2, .05, .2), OR)
		k.box(Vector3(x - .5, .47, .75), Vector3(.6, .08, .8), PAPER, Vector3(0, 10 - i * 9, 0))
		k.tube(Vector3(x + .35, .55, 1.0), .15, .2, 1.3, INK, "z", 7)
		gb(k, Vector3(x + .35, .55, 1.68), Vector3(.18, .18, .05), HOT)
	k.box(Vector3(1.15, .6, .7), Vector3(.35, .4, .35), RUBBER)
	k.mirror = true
	L.thruster(k, 2.2, -.2, -2.4, .42, OR)
	S.path(k, [[3.55, -.05], [3.55, 1.5], [.1, 1.5]], .46, .09, MG)
	k.mirror = false

# ---------- ground ----------
static func _booth(k: Kit) -> void:      # anything to declare? Wrong
	k.box(Vector3(0, .7, 0), Vector3(2.4, 1.4, 2.4), SLATE2)
	k.box(Vector3(0, 1.45, 0), Vector3(2.8, .16, 2.8), TAPE.darkened(.15))
	k.box(Vector3(0, 1.56, 0), Vector3(2.0, .08, 2.0), INK)
	gb(k, Vector3(0, .85, 1.24), Vector3(1.6, .5, .05), HOT)
	k.box(Vector3(2.4, .7, .9), Vector3(2.4, .16, .2), PAPER)              # barrier arm
	for i in 3: k.box(Vector3(1.8 + i * .75, .72, .9), Vector3(.34, .18, .22), RUBBER)
	L.circle(k, 0, 0, 1.9, .06, .1, RD, 12, 3)

static func _booth_gun(k: Kit) -> void:
	k.tube(Vector3(0, .15, 0), .62, .55, .4, SLATE, "y", 9)
	k.box(Vector3(0, .4, .15), Vector3(.7, .36, .9), INK)
	k.mirror = true
	k.tube(Vector3(.2, .4, .95), .12, .15, .9, STEEL, "z", 7)
	k.mirror = false
	gb(k, Vector3(0, .6, .1), Vector3(.3, .05, .6), OR)

# ---------- the first in line ----------
static func _first(k: Kit) -> void:      # forty years in a deckchair. It has armour now
	k.mirror = true
	k.box(Vector3(1.95, -.1, -.4), Vector3(.34, .5, 9.0), WOOD)
	k.box(Vector3(2.2, .55, -.6), Vector3(.7, .22, 2.8), WOOD.lightened(.08))
	k.box(Vector3(2.45, -.2, -2.4), Vector3(.9, .7, 2.0), SLATE)
	L.thruster(k, 2.45, -.2, -3.7, .5, OR)
	S.path(k, [[2.14, -4.6], [2.14, 3.9]], .2, .11, OR)
	k.mirror = false
	for z in [-4.7, 3.9]: k.box(Vector3(0, -.1, z), Vector3(4.2, .5, .4), WOOD)
	for i in 7: k.box(Vector3(-1.56 + i * .52, .06, -.4), Vector3(.52, .16, 8.4), PAPER if i % 2 else RUBBER)
	k.ball(Vector3(0, .5, -1.6), Vector3(1.75, .9, 1.5), Color("5a4a6a"), 10, 5)          # cardigan
	for i in 3: k.ball(Vector3(0, 1.38 - i * .1, -1.3 + i * .5), Vector3(.13, .1, .13), PAPER, 6, 3)
	k.box(Vector3(0, .62, 1.3), Vector3(3.0, .7, 3.3), Color("2f5560"), Vector3.ZERO, Vector2(1.05, 1.15))      # blanket, tartan
	for x in [-1.0, 0.0, 1.0]: k.box(Vector3(x, .99, 1.3), Vector3(.2, .06, 3.2), TAPE.darkened(.2))
	for z in [.4, 1.4, 2.4]: k.box(Vector3(0, 1.0, z), Vector3(2.95, .06, .2), RUBBER)
	k.ball(Vector3(0, .95, -3.2), Vector3(.98, .85, .95), SKIN, 10, 6)                    # the head
	k.box(Vector3(0, 1.1, -2.2), Vector3(1.5, .3, .36), PAPER)                             # moustache
	k.box(Vector3(0, 1.45, -3.6), Vector3(2.3, .2, 1.6), Color("6a5230"))                 # flat cap
	k.ball(Vector3(0, 1.6, -3.7), Vector3(1.0, .4, .8), Color("7c6038"), 9, 4)
	k.mirror = true
	gb(k, Vector3(.38, 1.55, -2.6), Vector3(.42, .16, .2), RD)                             # he has seen you
	k.box(Vector3(1.55, .75, -.9), Vector3(.5, .5, 2.0), Color("5a4a6a"), Vector3(0, -8, 0))
	k.ball(Vector3(1.4, .95, .3), Vector3(.34, .3, .36), SKIN, 7, 4)
	k.mirror = false
	k.box(Vector3(1.05, 1.3, .55), Vector3(1.3, .08, 1.0), PAPER, Vector3(0, -14, 0))      # ticket number one
	L.digits(k, "1", 1.05, 1.38, .55, .75, RD)

static func _thermos(k: Kit) -> void:    # still hot. So is the barrel
	k.tube(Vector3(0, .1, -.3), .72, .72, 1.7, RUBBER, "z", 10)
	k.tube(Vector3(0, .1, -.3), .76, .76, .3, STEEL, "z", 10)
	k.tube(Vector3(0, .1, .85), .6, .42, .7, STEEL, "z", 10)
	k.tube(Vector3(0, .1, 1.45), .3, .34, .6, INK, "z", 8)
	gb(k, Vector3(0, .1, 1.78), Vector3(.34, .34, .05), HOT)
	gb(k, Vector3(0, .8, -.3), Vector3(.12, .06, 1.4), OR)

static func _parasol(k: Kit) -> void:
	k.tube(Vector3(0, -.5, 0), .14, .14, 1.6, WOOD, "y", 6)
	k.part("top", Vector3(0, .2, 0), Vector3(0, 1.3, 0))
	for i in 10:
		var a := TAU * i / 10; var b := TAU * (i + 1) / 10
		k.solid([Vector3(cos(a) * 1.9, 0, sin(a) * 1.9), Vector3(cos(b) * 1.9, 0, sin(b) * 1.9), Vector3(0, .8, 0), Vector3(0, .1, 0)], [[0, 1, 2], [0, 1, 3], [1, 2, 3], [0, 2, 3]], TAPE if i % 2 else PAPER)
		gb(k, Vector3(cos(a) * 1.9, .02, sin(a) * 1.9), Vector3(.26, .16, .26), RD, Vector3(0, 45, 0))
	k.ball(Vector3(0, .85, 0), Vector3(.2, .2, .2), WOOD, 6, 3)

static func _slipper(k: Kit) -> void:    # tartan, size 44 magnum
	k.box(Vector3(0, 0, 0), Vector3(1.25, .5, 1.9), Color("7a2a3a"))
	k.ball(Vector3(0, .15, .75), Vector3(.72, .5, .75), Color("8c3244"), 9, 5)
	for x in [-.3, .3]: k.box(Vector3(x, .28, .0), Vector3(.12, .06, 1.8), TAPE)
	k.ball(Vector3(0, .66, .7), Vector3(.28, .24, .28), PAPER, 7, 4)
	k.tube(Vector3(0, .1, 1.6), .2, .26, .6, INK, "z", 8)
	gb(k, Vector3(0, .1, 1.92), Vector3(.26, .26, .05), HOT)
	k.ball(Vector3(0, .2, -.7), Vector3(.5, .4, .4), SKIN, 7, 4)

static func _lunch(k: Kit) -> void:      # egg sandwiches from the first year. Do not open
	k.box(Vector3(0, 0, 0), Vector3(2.0, .5, 1.5), SLATE2)
	k.box(Vector3(0, .28, 0), Vector3(1.8, .1, 1.3), INK)
	for x in [-.45, .45]:
		k.plate([[x - .4, .5], [x + .4, .5], [x + .4, -.45]], .3, .5, PAPER)
		k.plate([[x - .34, .46], [x + .38, .46], [x + .38, -.38]], .5, .6, TAPE)
		k.plate([[x - .4, .5], [x + .4, .5], [x + .4, -.45]], .6, .75, PAPER)
	L.circle(k, 0, 0, 1.25, .1, .09, MG, 10, 2)

# ---------- scenery ----------
static var _p := {}
static func piece(key: String) -> ArrayMesh:
	if _p.has(key): return _p[key]
	var k := Kit.new()
	k.outline = .06
	var W := Color(.95, .95, .95); var G := Color(.66, .66, .7); var D := Color(.34, .34, .4)
	match key:
		"waiter", "waiter2":           # somebody in the queue, facing +x; pale, coloured per instance
			k.tube(Vector3(0, .65, 0), .5, .36, 1.3, W, "y", 5)
			k.ball(Vector3(.05, 1.6, 0), Vector3(.33, .34, .33), Color(1.5, 1.2, 1.0), 5, 2)
			if key == "waiter":
				k.box(Vector3(-.05, 1.86, 0), Vector3(.66, .2, .66), D)
				k.box(Vector3(.1, .4, .72), Vector3(.8, .6, .3), G)
			else:
				k.box(Vector3(-.12, 1.72, 0), Vector3(.5, .3, .6), D)
				k.box(Vector3(-.55, .8, 0), Vector3(.4, .8, .7), G)
		"tape":                        # 8 wide: two posts' worth of patience
			for x in [-4.0, 0.0]:
				k.tube(Vector3(x, .08, 0), .5, .45, .16, Color("3b465c"), "y", 8)
				k.tube(Vector3(x, .8, 0), .1, .1, 1.4, Color("77839c"), "y", 5)
				k.ball(Vector3(x, 1.55, 0), Vector3(.17, .14, .17), Color("8c98b0"), 6, 3)
			for x in [-2.0, 2.0]: k.box(Vector3(x, 1.32, 0), Vector3(3.9, .3, .07), Color("5a431c"), Vector3(-40, 0, 0))
		"tent":                        # third generation; pale, coloured per instance
			k.solid([Vector3(-2.2, 0, -1.8), Vector3(2.2, 0, -1.8), Vector3(2.2, 0, 1.8), Vector3(-2.2, 0, 1.8), Vector3(-.9, 3.0, 0), Vector3(.9, 3.0, 0)], [[0, 1, 5, 4], [2, 3, 4, 5], [0, 3, 4], [1, 2, 5], [0, 1, 2, 3]], W)
			k.box(Vector3(0, 3.0, 0), Vector3(2.0, .14, .2), G)
			k.solid([Vector3(-.7, .05, 1.86), Vector3(.7, .05, 1.86), Vector3(0, 2.0, .72), Vector3(0, .05, 1.2)], [[0, 1, 2], [0, 1, 3], [1, 2, 3], [0, 2, 3]], D)      # the door
			for x in [-1, 1]: k.box(Vector3(x * 1.55, 1.5, 0), Vector3(.1, 3.2, .18), G, Vector3(0, 0, x * 23.5))
			for q in [[-2.8, 2.2], [2.8, 2.2], [-2.8, -2.2], [2.8, -2.2]]: k.box(Vector3(q[0], .12, q[1]), Vector3(.2, .24, .2), D)
		"windows":                     # 12 wide: three counters, none of them this one
			k.box(Vector3(0, 1.4, 0), Vector3(12, 2.8, 2.6), Color("222c42"))
			k.box(Vector3(0, 2.86, 0), Vector3(12, .16, 2.9), Color("283248"))
			k.box(Vector3(0, 1.0, 1.7), Vector3(12, .16, .9), Color("4c3a34"))
			for i in 3:
				var x := -4.0 + i * 4.0
				k.box(Vector3(x, 1.8, 1.34), Vector3(2.8, 1.5, .1), Color("465474"))
				k.box(Vector3(x, 3.0, .1), Vector3(2.4, .14, 1.9), Color("131826"))
				k.box(Vector3(x + 2.0, 1.6, 1.4), Vector3(.24, 3.0, .3), Color("2c3850"))
				L.digits(k, ["3", "8", "5"][i], x - .5, 3.12, .1, 1.1, Color("4a2a0c") if i != 1 else Color("400a16"))
				k.glow = true
				k.box(Vector3(x + .6, 3.1, .1), Vector3(.5, .04, .5), Color("400a16"))
				k.glow = false
		"now":                         # now serving
			for x in [-3.0, 3.0]: k.tube(Vector3(x, 1.8, 0), .2, .24, 3.6, Color("3b465c"), "y", 6)
			k.box(Vector3(0, 3.7, 0), Vector3(8.4, .7, 3.0), Color("10141f"), Vector3(12, 0, 0))
			k.box(Vector3(0, 3.7, -1.5), Vector3(8.8, .9, .3), Color("3b465c"))
			L.digits(k, "0000003", 0, 4.2, .1, 1.5, Color("56300c"))
		"stand":                       # a grandstand, 10.6 long, rising away from the pitch (+x)
			for i in 6: k.box(Vector3(1.2 + i * 2.3, .5 + i * .42, 0), Vector3(2.3, 1.0 + i * .84, 10.5), Color("1a2134") if i % 2 else Color("20293f"))
			k.box(Vector3(-.1, .7, 0), Vector3(.3, 1.4, 10.6), Color("4a3a28"))
			for i in 4: k.box(Vector3(-.28, .75, -3.9 + i * 2.6), Vector3(.1, 1.0, 2.0), [Color("6a2a34"), Color("5c5844"), Color("2c4a5c"), Color("6a4c1e")][i])
			for i in 6: k.box(Vector3(1.2 + i * 2.3, 1.06 + i * .84, 5.0), Vector3(2.1, .14, .7), Color("38425a"))
		"fan":                         # has never seen the front either
			k.tube(Vector3(0, .5, 0), .46, .34, 1.0, W, "y", 5)
			k.ball(Vector3(0, 1.25, 0), Vector3(.32, .32, .32), Color(1.5, 1.2, 1.0), 5, 2)
			k.box(Vector3(-.5, 1.25, 0), Vector3(.2, .2, 1.3), G)
		"player":                      # plays in goal, on the wing, and in line
			k.box(Vector3(0, .9, 0), Vector3(.9, .9, .55), W)
			k.ball(Vector3(0, 1.65, 0), Vector3(.32, .32, .32), Color(1.5, 1.2, 1.0), 5, 2)
			k.box(Vector3(.26, .3, .3), Vector3(.28, .6, .4), D)
			k.box(Vector3(-.26, .3, -.3), Vector3(.28, .6, .4), D)
			k.box(Vector3(.7, 1.0, -.25), Vector3(.6, .2, .22), W, Vector3(0, 25, 0))
			k.box(Vector3(-.7, 1.0, .25), Vector3(.6, .2, .22), W, Vector3(0, 25, 0))
		"flood":                       # floodlight
			k.tube(Vector3(0, 2.4, 0), .3, .4, 4.8, Color("3b465c"), "y", 6)
			k.box(Vector3(0, 4.7, .3), Vector3(3.4, .3, 1.6), Color("28324a"), Vector3(-20, 0, 0))
			k.glow = true
			for i in 6: k.box(Vector3(-1.1 + (i % 3) * 1.1, 4.95, -.05 + (i / 3) * .7), Vector3(.8, .08, .5), Color("6a6040"), Vector3(-20, 0, 0))
		"bunting":                     # 26 wide
			for i in 20:
				var u := (i + .5) / 20.0
				var p := Vector3(-13 + 26 * u, 4.4 - sin(u * PI) * .9, 0)
				k.box(p, Vector3(1.32, .06, .06), Color("59637a"))
				k.plate([[p.x - .4, .02], [p.x + .4, .02], [p.x, .95]], p.y - .06, p.y + .02, [Color("6a2a34"), Color("66603f"), Color("2c4a62"), Color("6a481c")][i % 4])
	_p[key] = k.mesh()
	return _p[key]
