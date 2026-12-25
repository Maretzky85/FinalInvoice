## Mars: scrap, rust, picket signs and one very holy vending machine. Noses to +z. See models/kit.gd.
## Hulls are rust, cream and hazard yellow, clearly lighter than the ground; neon is orange, red and magenta.
const RUST := Color("a4522c")
const RUST2 := Color("6f3422")
const RUST3 := Color("c4703a")
const CREAM := Color("c4b08a")
const IRON := Color("6a6272")
const IRON2 := Color("464050")
const DARK := Color("241f2c")
const HAZ := Color("d6a02a")
const GOLD := Color("d8a83c")
const MAROON := Color("7a2838")
const BLOOD := Color("9c2f2c")
const BONE := Color("dccfae")
const NEO := Color("cc3a08")       # neon orange (the glow shader brightens)
const NER := Color("c01830")       # neon red
const NEM := Color("b81468")       # neon magenta
const HOT := Color("d88a20")

## Rocks parts with a "wob" meta: [euler amplitude, speed, phase].
class Wob extends Node:
	var t := 0.0
	func _process(dt: float) -> void:
		t += dt
		for c in get_parent().get_children():
			if c.has_meta("wob"):
				var w: Array = c.get_meta("wob")
				c.rotation = (w[0] as Vector3) * sin(t * float(w[1]) + float(w[2]))

static func build(name: String) -> Node3D:
	var k := Kit.new()
	k.outline = 0.05
	var wob := {}
	match name:
		"scrapper": _scrapper(k)
		"saw": _saw(k)
		"zealot": _zealot(k)
		"valve": _valve(k)
		"picket": _picket(k)
		"furnace": _furnace(k)
		"crucible":
			_crucible(k)
			wob = {"ladle": [Vector3(0.25, 0, 0.12), 2.2, 0.0]}
		"vendor": _vendor(k)
		"kite": _kite(k)
		"foundry": _foundry(k)
		"arbitrator": _arbitrator(k)
		"worm": _worm(k)
		"truck": _truck(k)
		"walker":
			_walker(k)
			for i in 4: wob["leg%d" % i] = [Vector3(0.28, 0, 0), 4.0, [0.0, PI, PI, 0.0][i]]
		"walker_gun": _walker_gun(k)
		"tanker": _tanker(k)
		"drums": _drums(k)
		"booth": _booth(k)
		"booth_gun": _booth_gun(k)
		"holy": _holy(k)
		"holy_choir_l": _choir(k, -1.0)
		"holy_choir_r": _choir(k, 1.0)
		"holy_slot": _slot(k)
		"holy_relic": _relic(k)
		"sev": _sev(k)
		"sev_saw": _sev_saw(k)
		"sev_gun": _sev_gun(k)
		"sev_press": _sev_press(k)
		"steward":
			_steward(k)
			for i in 4: wob["leg%d" % i] = [Vector3(0.2, 0, 0.05), 2.2, [0.0, PI, PI, 0.0][i]]
		"st_sign_l":
			_sign(k, "ON", "STRIKE", -8.0)
			wob = {"sign": [Vector3(0.0, 0.1, 0.12), 3.1, 0.0]}
		"st_sign_r":
			_sign(k, "UNFAIR", "WAR", 8.0)
			wob = {"sign": [Vector3(0.0, 0.1, 0.12), 3.1, 1.3]}
		"st_horn": _horn(k)
		"st_fist": _fist(k)
		"st_stack": _stack(k)
		"st_urn": _urn(k)
		_: return null
	var n: Node3D = preload("res://models/thrift.gd").lean(k.build(), 1.3)
	if not wob.is_empty():
		for id in wob:
			if n.has_node(id): n.get_node(id).set_meta("wob", wob[id])
		var w := Wob.new()
		w.name = "wobbler"
		n.add_child(w)
	return n

# ---------- shared pieces ----------
const BARF := [[0, 1, 2, 3], [4, 5, 6, 7], [0, 1, 5, 4], [1, 2, 6, 5], [2, 3, 7, 6], [3, 0, 4, 7]]

## Square bar between two points.
static func bar(k: Kit, a: Vector3, b: Vector3, w: float, col: Color, w2 := -1.0) -> void:
	var d := b - a
	if d.length() < 0.001: return
	if w2 < 0.0: w2 = w
	var dir := d.normalized()
	var s := (Vector3.UP if absf(dir.y) < 0.95 else Vector3.RIGHT).cross(dir).normalized() * 0.5
	var u := dir.cross(s).normalized() * 0.5
	k.solid([a + (-s - u) * w, a + (s - u) * w, a + (s + u) * w, a + (u - s) * w, b + (-s - u) * w2, b + (s - u) * w2, b + (s + u) * w2, b + (u - s) * w2], BARF, col)

static func pane(k: Kit, q: Array, col: Color) -> void:
	var nn: Vector3 = (q[1] - q[0]).cross(q[3] - q[0]).normalized() * 0.03
	var p := []
	for x in q: p.append(x + nn)
	for x in q: p.append(x - nn)
	k.solid(p, BARF, col)

static func neon(k: Kit, a: Vector3, b: Vector3, w := 0.07, col := NEO) -> void:
	var g := k.glow
	k.glow = true
	bar(k, a, b, w, col)
	k.glow = g

static func trace(k: Kit, pts: Array, y: float, w := 0.07, col := NEO) -> void:
	for i in pts.size() - 1: neon(k, Vector3(pts[i][0], y, pts[i][1]), Vector3(pts[i + 1][0], y, pts[i + 1][1]), w, col)

static func lamp(k: Kit, p: Vector3, r := 0.09, col := NEO) -> void:
	k.glow = true
	k.tube(p, r, r * 0.8, r * 0.8, col, "y", 7)
	k.glow = false

## Exhaust towards -z.
static func jet(k: Kit, p: Vector3, r: float, l: float, body: Color, hot := NEO) -> void:
	k.tube(p, r, r * 0.85, l, body, "z", 8)
	k.tube(p - Vector3(0, 0, l * 0.5), r * 1.15, r * 1.15, 0.12, IRON2, "z", 8)
	k.glow = true
	k.tube(p - Vector3(0, 0, l * 0.5 + 0.1), r * 0.5, r * 0.8, 0.12, hot, "z", 8)
	k.cone(p - Vector3(0, 0, l * 0.5 + 0.3), r * 0.45, 0.35, Color("e0a040"), "z", 6)
	k.glow = false

static func gun(k: Kit, p: Vector3, l: float, r := 0.08, col := IRON2, tip := NEO) -> void:
	k.box(p - Vector3(0, 0, l * 0.3), Vector3(r * 3.2, r * 3.0, l * 0.45), col)
	k.tube(p + Vector3(0, 0, l * 0.15), r, r, l * 0.7, IRON, "z", 6)
	k.tube(p + Vector3(0, 0, l * 0.5), r * 1.5, r * 1.5, 0.14, col, "z", 6)
	k.glow = true
	k.tube(p + Vector3(0, 0, l * 0.5 + 0.08), r * 0.9, r * 0.9, 0.04, tip, "z", 6)
	k.glow = false

## Hazard stripes on a horizontal bar from x0 to x1.
static func hazard(k: Kit, x0: float, x1: float, y: float, z: float, w: float, h := 0.08) -> void:
	k.box(Vector3((x0 + x1) / 2, y, z), Vector3(x1 - x0, h, w), HAZ)
	var n := maxi(2, int((x1 - x0) / (w * 1.5)))
	for i in n: k.box(Vector3(lerpf(x0, x1, (i + 0.5) / n), y + h * 0.4, z), Vector3(w * 0.45, h * 0.5, w * 0.98), DARK, Vector3(0, 28, 0))

static func ring(k: Kit, p: Vector3, rad: float, w: float, h: float, col: Color, sides := 12, axis := "y") -> void:
	for i in sides:
		var a := TAU * i / sides; var b := TAU * (i + 1) / sides
		var va := Vector3(cos(a), 0, sin(a)); var vb := Vector3(cos(b), 0, sin(b))
		if axis == "x":
			va = Vector3(0, va.x, va.z); vb = Vector3(0, vb.x, vb.z)
		bar(k, p + va * rad, p + vb * rad, w, col)

const FONT := {"A": "75755", "B": "65656", "C": "74447", "D": "65556", "E": "74647", "F": "74644", "G": "74557", "H": "55755", "I": "72227", "J": "11157", "K": "55655", "L": "44447", "M": "57755", "N": "75555",
	"O": "75557", "P": "75744", "Q": "75571", "R": "75655", "S": "74717", "T": "72222", "U": "55557", "V": "55552", "W": "55775", "X": "55255", "Y": "55722", "Z": "71247",
	"0": "75557", "1": "26227", "2": "71747", "3": "71317", "4": "55711", "5": "74717", "6": "74757", "7": "71122", "8": "75757", "9": "75717", "!": "22202", "$": "36236", "%": "51245", "-": "00700", " ": "00000"}

## 3x5 pixel letters lying on a plane (rot in degrees), centred at p. px = pixel size.
static func text(k: Kit, s: String, p: Vector3, px: float, col: Color, rot := Vector3.ZERO, h := 0.06) -> void:
	var b := Basis.from_euler(rot * PI / 180.0)
	var x0 := -(s.length() * 4 - 1) * 0.5
	for i in s.length():
		var g: String = FONT.get(s[i], "00000")
		for y in 5:
			var bits := int(g[y])
			var x := 0
			while x < 3:
				if bits & (4 >> x):
					var e := x
					while e < 3 and bits & (4 >> e): e += 1
					k.box(p + b * (Vector3(x0 + i * 4 + (x + e) * 0.5, 0, y - 2.0) * px), Vector3((e - x) * px * 1.02, h, px * 1.02), col, rot)
					x = e
				else: x += 1

# ---------- popcorn ----------
## Two halves of two different fighters that agreed to disagree.
static func _scrapper(k: Kit) -> void:
	k.plate([[-.3, -.95], [.3, -.95], [.36, .1], [.12, 1.15], [-.12, 1.15], [-.36, .1]], -.2, .12, RUST2, .9)
	k.plate([[-.22, -.8], [.22, -.8], [.24, .0], [-.24, .0]], .1, .32, CREAM, .8)
	k.plate([[-.18, .1], [.18, .1], [.08, .8], [-.08, .8]], .1, .24, IRON2, .7)
	k.plate([[-.3, -.6], [-.3, .3], [-1.15, .75], [-1.3, .2], [-.9, -.75]], -.1, .08, RUST, .94)
	k.plate([[-.45, -.45], [-.45, .1], [-.9, .4], [-.85, -.5]], .07, .14, RUST3, .9)
	k.plate([[.3, -.5], [.3, .35], [.95, .5], [1.05, -.2]], -.1, .08, IRON, .94)
	k.plate([[.42, -.3], [.42, .15], [.8, .28], [.86, -.12]], .07, .14, HAZ, .9)
	k.box(Vector3(1.0, 0, .25), Vector3(.16, .16, 1.1), RUST2)
	k.box(Vector3(-1.2, 0, .55), Vector3(.12, .14, .9), IRON2, Vector3(0, -8, 0))
	lamp(k, Vector3(1.0, .1, .72), .1, NER)
	lamp(k, Vector3(-1.18, .1, .9), .1, NER)
	trace(k, [[-.35, .22], [-.75, .5], [-1.1, .3]], .12, .06)
	trace(k, [[.35, .28], [.92, .42]], .12, .06)
	k.glow = true
	k.box(Vector3(0, .26, .3), Vector3(.2, .08, .1), NEO)
	k.glow = false
	jet(k, Vector3(-.16, .06, -.95), .17, .4, IRON)
	jet(k, Vector3(.2, .04, -.9), .13, .35, RUST2)

## Circular saw with a small head and a big hobby.
static func _saw(k: Kit) -> void:
	k.box(Vector3(0, -.12, -.5), Vector3(.5, .22, 1.3), IRON2)
	jet(k, Vector3(0, -.08, -1.15), .2, .4, RUST2, NER)
	k.part("blade", Vector3(0, .05, 0), Vector3(0, 16, 0))
	k.tube(Vector3.ZERO, .86, .86, .09, Color("a39aa6"), "y", 14)
	for i in 14:
		var a := TAU * i / 14
		var c := Vector3(cos(a), 0, sin(a)); var s := Vector3(-sin(a), 0, cos(a))
		k.solid([c * .82 - s * .16 - Vector3(0, .04, 0), c * .82 + s * .16 - Vector3(0, .04, 0), c * 1.12 + s * .14, c * .82 - s * .16 + Vector3(0, .04, 0), c * .82 + s * .16 + Vector3(0, .04, 0)], [[0, 1, 2], [3, 4, 2], [0, 3, 2], [1, 4, 2], [0, 1, 4, 3]], Color("cfc4c0"))
	for i in 3: k.box(Vector3(cos(i * TAU / 3), .06, -sin(i * TAU / 3)) * .58, Vector3(.3, .06, .16), RUST, Vector3(0, i * 120.0, 0))
	k.glow = true
	ring(k, Vector3(0, .07, 0), .42, .05, .05, NER, 9)
	k.glow = false
	k.part("hub", Vector3(0, .16, 0))
	k.tube(Vector3.ZERO, .3, .22, .2, HAZ, "y", 8)
	lamp(k, Vector3(0, .13, .02), .12, NER)

## Pilgrim strapped to a soda can. Faith moves mountains; this moves him.
static func _zealot(k: Kit) -> void:
	k.tube(Vector3(0, -.05, 0), .36, .36, 1.5, BLOOD, "z", 10)
	k.tube(Vector3(0, -.05, .1), .37, .37, .45, CREAM, "z", 10)
	k.tube(Vector3(0, -.05, .8), .3, .24, .14, IRON, "z", 10)
	k.tube(Vector3(0, -.05, -.78), .26, .34, .1, IRON, "z", 10)
	k.glow = true
	k.tube(Vector3(0, -.05, 1.0), .2, .02, .32, NER, "z", 7)
	k.cone(Vector3(0, -.05, -1.1), .2, .6, Color("d86018"), "z", 6)
	k.glow = false
	k.tube(Vector3(0, .5, -.15), .34, .13, .6, Color("8a6a3c"), "y", 7)
	k.ball(Vector3(0, .86, -.12), Vector3(.17, .19, .17), Color("6d4c2c"), 7, 4)
	k.mirror = true
	k.box(Vector3(.27, .55, .2), Vector3(.12, .12, .5), Color("8a6a3c"), Vector3(0, -14, 0))
	k.plate([[.3, -.85], [.3, -.35], [.75, -.8], [.72, -1.0]], -.1, -.02, CREAM)
	k.mirror = false
	lamp(k, Vector3(0, .98, -.02), .07, HOT)
	k.glow = true
	ring(k, Vector3(0, 1.05, -.15), .26, .045, .04, HOT, 8)
	k.glow = false

## Runaway pipe valve.
static func _valve(k: Kit) -> void:
	k.mirror = true
	k.tube(Vector3(.72, -.1, 0), .22, .22, .7, IRON, "x", 8)
	k.tube(Vector3(1.05, -.1, 0), .34, .34, .16, RUST2, "x", 8)
	k.glow = true
	k.tube(Vector3(1.15, -.1, 0), .16, .16, .05, NEO, "x", 8)
	k.glow = false
	k.mirror = false
	k.ball(Vector3(0, -.1, 0), Vector3(.45, .4, .45), IRON2, 8, 4)
	k.tube(Vector3(0, -.1, .55), .2, .24, .5, IRON, "z", 8)
	lamp(k, Vector3(0, .0, .72), .1, NEO)
	jet(k, Vector3(0, -.1, -.6), .2, .4, RUST2)
	k.part("wheel", Vector3(0, .42, 0), Vector3(0, -5, 0))
	ring(k, Vector3.ZERO, .72, .16, .12, BLOOD, 10)
	for i in 2: k.box(Vector3.ZERO, Vector3(1.4, .1, .14), BLOOD, Vector3(0, i * 90.0, 0))
	k.tube(Vector3(0, .05, 0), .18, .18, .18, CREAM, "y", 6)

## Picketing drone. Peaceful, in the sense that it has only one gun.
static func _picket(k: Kit) -> void:
	k.box(Vector3(0, -.1, .15), Vector3(.7, .32, 1.0), IRON2, Vector3.ZERO, Vector2(.7, .8))
	k.box(Vector3(0, .02, .5), Vector3(.5, .3, .3), HAZ)
	k.glow = true
	k.box(Vector3(0, .1, .67), Vector3(.36, .1, .04), NER)
	k.glow = false
	k.mirror = true
	k.tube(Vector3(.62, -.08, .15), .26, .26, .16, RUST2, "y", 8)
	k.glow = true
	k.tube(Vector3(.62, .02, .15), .17, .17, .03, NEO, "y", 8)
	k.glow = false
	k.mirror = false
	bar(k, Vector3(0, .1, .3), Vector3(0, .75, -.45), .1, Color("8a6a4a"))
	k.box(Vector3(0, .8, -.5), Vector3(2.0, .08, 1.15), BLOOD, Vector3(30, 0, 0))
	k.box(Vector3(0, .84, -.48), Vector3(1.86, .08, 1.0), BONE, Vector3(30, 0, 0))
	text(k, "PAY", Vector3(0, .9, -.46), .145, DARK, Vector3(30, 0, 0))

# ---------- medium ----------
static func _furnace(k: Kit) -> void:
	k.tube(Vector3(0, 0, -.1), 1.05, 1.15, 2.4, RUST2, "z", 10)
	for z in [-1.1, -.2, .8]: k.tube(Vector3(0, 0, z), 1.24, 1.24, .22, IRON, "z", 10)
	k.tube(Vector3(0, 0, 1.25), 1.1, .85, .3, IRON2, "z", 10)
	k.glow = true
	k.tube(Vector3(0, .02, 1.42), .7, .6, .1, NEO, "z", 10)
	k.box(Vector3(0, 1.06, .3), Vector3(.8, .16, .5), NEO)
	k.glow = false
	for i in 4: k.box(Vector3(-.3 + i * .2, 1.12, .3), Vector3(.07, .16, .6), DARK)
	for i in 3: k.box(Vector3(-.4 + i * .4, 0, 1.5), Vector3(.1, 1.3, .08), DARK)
	k.tube(Vector3(0, .95, -.65), .42, .34, .7, IRON, "y", 8)
	k.tube(Vector3(0, 1.32, -.65), .44, .44, .12, HAZ, "y", 8)
	k.mirror = true
	k.box(Vector3(1.35, 0, .1), Vector3(.8, .22, .5), IRON2)
	k.tube(Vector3(1.95, 0, .1), .5, .44, .8, RUST, "z", 8)
	k.tube(Vector3(1.95, 0, .55), .5, .5, .14, HAZ, "z", 8)
	trace(k, [[1.2, .32], [1.6, .32], [1.95, .0]], .3, .07)
	jet(k, Vector3(1.95, 0, -.45), .4, .4, IRON2)
	gun(k, Vector3(1.95, -.05, .9), .7, .1)
	k.mirror = false

static func _crucible(k: Kit) -> void:
	k.mirror = true
	k.box(Vector3(1.55, .1, 0), Vector3(.5, .5, 2.4), HAZ)
	k.box(Vector3(1.55, .36, .6), Vector3(.52, .06, .3), DARK, Vector3(0, 0, 0))
	k.box(Vector3(1.55, .36, -.1), Vector3(.52, .06, .3), DARK)
	k.box(Vector3(1.55, .36, -.8), Vector3(.52, .06, .3), DARK)
	k.tube(Vector3(1.55, -.05, 1.25), .3, .3, .3, IRON2, "y", 8)
	jet(k, Vector3(1.55, .05, -1.25), .28, .5, IRON2)
	k.tube(Vector3(1.15, .3, 0), .2, .2, .5, IRON, "x", 8)
	k.mirror = false
	k.box(Vector3(0, .05, -1.15), Vector3(3.0, .4, .4), IRON2)
	k.box(Vector3(0, .3, -1.15), Vector3(.8, .3, .6), RUST)
	k.glow = true
	k.box(Vector3(0, .42, -.84), Vector3(.5, .12, .04), NER)
	k.glow = false
	k.part("ladle", Vector3(0, .25, 0))
	k.tube(Vector3(0, -.2, 0), .7, 1.0, 1.0, RUST2, "y", 10)
	k.tube(Vector3(0, .3, 0), 1.08, 1.08, .16, IRON, "y", 10)
	k.box(Vector3(0, .28, 1.05), Vector3(.5, .18, .4), IRON)
	k.glow = true
	k.tube(Vector3(0, .36, 0), .86, .86, .06, Color("b83408"), "y", 10)
	k.ball(Vector3(-.25, .4, .2), Vector3(.26, .05, .2), HOT, 6, 3)
	k.ball(Vector3(.3, .4, -.3), Vector3(.2, .05, .16), HOT, 6, 3)
	k.glow = false

## The signature oddity: an unlicensed vending machine that dispenses at you.
static func _vendor(k: Kit) -> void:
	k.box(Vector3(0, 0, 0), Vector3(2.3, .9, 3.2), BLOOD)
	k.box(Vector3(-.28, .47, -.1), Vector3(1.45, .1, 2.3), DARK)
	for y in 4:
		for x in 4: k.tube(Vector3(-.8 + x * .35, .55, -1.0 + y * .52), .11, .11, .34, [HAZ, CREAM, RUST3, Color("8a78b0")][(x + y * 3) % 4], "z", 6)
		k.box(Vector3(-.28, .53, -.76 + y * .52), Vector3(1.4, .06, .05), IRON)
	k.box(Vector3(.8, .48, -.4), Vector3(.5, .1, 1.5), CREAM)
	k.glow = true
	k.box(Vector3(.8, .55, -.9), Vector3(.36, .04, .22), NEO)
	for i in 3: k.box(Vector3(.8, .55, -.5 + i * .26), Vector3(.3, .04, .12), [NER, HOT, NEM][i])
	k.box(Vector3(0, .5, 1.36), Vector3(1.7, .06, .1), NEM)
	k.glow = false
	k.box(Vector3(-.2, .46, 1.2), Vector3(1.5, .1, .24), IRON2)
	k.mirror = true
	k.plate([[1.1, -.9], [1.1, .5], [2.2, .1], [2.5, -.7], [1.9, -1.0]], -.1, .08, BONE, .92)
	k.plate([[1.2, -.6], [1.2, .2], [1.95, -.1], [2.05, -.65]], .07, .14, CREAM, .9)
	jet(k, Vector3(.7, -.1, -1.65), .26, .5, IRON)
	k.mirror = false
	k.part("halo", Vector3(0, 1.0, -1.0), Vector3(0, 2, 0))
	k.glow = true
	ring(k, Vector3.ZERO, .7, .09, .06, HOT, 10)

## Medium strafing kite made of a factory roof.
static func _kite(k: Kit) -> void:
	k.plate([[-2.0, -.9], [2.0, -.9], [1.5, .5], [0, 1.3], [-1.5, .5]], -.12, .1, IRON, .95)
	for i in 7: k.box(Vector3(-1.5 + i * .5, .14, -.2), Vector3(.1, .08, 1.3 - absf(i - 3) * .1), IRON2)
	k.mirror = true
	k.plate([[.7, -.7], [1.8, -.7], [1.4, .3], [.7, .5]], .1, .2, RUST, .9)
	bar(k, Vector3(2.0, 0, -.9), Vector3(1.5, 0, .5), .16, HAZ)
	gun(k, Vector3(1.0, -.12, .8), .9, .09)
	jet(k, Vector3(.9, .0, -1.0), .26, .5, RUST2)
	trace(k, [[.6, .35], [1.3, .05], [1.7, -.6]], .24, .07, NER)
	k.mirror = false
	k.plate([[-.45, -.5], [.45, -.5], [.3, .7], [-.3, .7]], .1, .5, CREAM, .7)
	k.glow = true
	k.box(Vector3(0, .45, .42), Vector3(.4, .12, .16), NER)
	k.glow = false

# ---------- large ----------
## A corner of the foundry that left without giving notice.
static func _foundry(k: Kit) -> void:
	k.plate([[-3.0, -2.3], [2.6, -2.6], [3.1, .4], [2.0, 2.5], [-1.9, 2.8], [-3.3, 1.0]], -.6, .1, IRON2, .97)
	k.plate([[-2.7, -2.0], [2.4, -2.2], [2.7, .3], [1.8, 2.1], [-1.7, 2.4], [-2.9, .8]], .1, .35, RUST2, .96)
	k.box(Vector3(-1.2, .8, -.8), Vector3(2.4, 1.0, 1.9), RUST)
	k.box(Vector3(-1.2, 1.34, -.8), Vector3(2.1, .12, 1.6), RUST3)
	for i in 3: k.box(Vector3(-1.9 + i * .7, 1.45, -.8), Vector3(.3, .16, 1.4), IRON)
	for q in [Vector3(1.3, 0, -1.3), Vector3(2.0, 0, -.1)]:
		k.tube(q + Vector3(0, 1.1, 0), .62, .46, 1.7, IRON, "y", 9)
		k.tube(q + Vector3(0, 1.9, 0), .56, .56, .2, HAZ, "y", 9)
		k.glow = true
		k.tube(q + Vector3(0, 2.02, 0), .36, .36, .06, NEO, "y", 9)
		k.glow = false
	k.tube(Vector3(-.2, .7, .9), .3, .3, 3.6, IRON, "x", 8, Vector3(0, 12, 0))
	k.box(Vector3(.1, .55, 1.6), Vector3(1.7, .6, .9), CREAM)
	k.glow = true
	k.box(Vector3(.1, .7, 2.07), Vector3(1.3, .24, .05), NER)
	for i in 3: k.box(Vector3(-.4 + i * .5, .88, 1.6), Vector3(.24, .06, .5), NEO)
	k.glow = false
	trace(k, [[-2.6, .7], [-1.5, 1.9], [-.8, 1.9]], .38, .1)
	trace(k, [[2.4, .4], [1.7, 1.6], [1.0, 1.6]], .38, .1)
	for q in [[-2.7, -1.9], [2.4, -2.2], [-2.7, .9], [2.5, .9]]:
		k.tube(Vector3(q[0], -.2, q[1]), .62, .5, .8, IRON, "y", 8)
		lamp(k, Vector3(q[0], .24, q[1]), .3, NEO)
	for i in 5: k.rock(Vector3(-2.4 + i * 1.2, -.7, .4 - (i % 2)), Vector3(.7, .6, .8), Color("5a4450"), i, 6, 3)
	gun(k, Vector3(-1.9, 0, 2.6), 1.1, .14)
	gun(k, Vector3(1.8, 0, 2.4), 1.1, .14)
	k.part("gear", Vector3(-1.9, .55, 1.0), Vector3(0, 1.6, 0))
	k.tube(Vector3.ZERO, .6, .6, .2, HAZ, "y", 10)
	for i in 8: k.box(Vector3(cos(i * TAU / 8), 0, -sin(i * TAU / 8)) * .66, Vector3(.26, .2, .2), HAZ, Vector3(0, i * 45.0, 0))

## Armoured ram with a laser. Has never once found for the employee.
static func _arbitrator(k: Kit) -> void:
	k.plate([[-1.5, -2.6], [1.5, -2.6], [1.7, .8], [.9, 2.4], [-.9, 2.4], [-1.7, .8]], -.5, .3, IRON2, .95)
	k.plate([[-1.2, -2.2], [1.2, -2.2], [1.3, .6], [-1.3, .6]], .3, .7, MAROON, .88)
	k.plate([[-.8, .5], [.8, .5], [.45, 1.9], [-.45, 1.9]], .3, .62, CREAM, .8)
	k.mirror = true
	k.plate([[1.3, -2.4], [2.6, -1.6], [2.9, 1.0], [2.0, 3.0], [1.55, 2.6], [1.6, .6]], -.4, .35, RUST, .9)
	k.plate([[1.7, -1.5], [2.3, -1.1], [2.45, .8], [1.95, 1.9], [1.8, .6]], .35, .48, RUST3, .9)
	k.box(Vector3(2.0, .1, 2.6), Vector3(.34, .5, 1.1), IRON, Vector3(0, -22, 0))
	trace(k, [[1.75, -1.7], [1.75, .4], [2.0, 2.2]], .52, .1, NER)
	jet(k, Vector3(.75, 0, -2.7), .5, .7, IRON)
	jet(k, Vector3(2.0, 0, -2.0), .32, .6, IRON2)
	k.box(Vector3(.75, .74, -1.2), Vector3(.5, .14, 1.2), IRON2)
	k.mirror = false
	k.tube(Vector3(0, .1, 2.4), .5, .42, 1.0, IRON, "z", 10)
	k.glow = true
	k.tube(Vector3(0, .1, 2.95), .32, .3, .08, NER, "z", 10)
	k.box(Vector3(0, .66, .9), Vector3(.8, .12, .22), NER)
	k.glow = false
	hazard(k, -1.1, 1.1, .74, -.1, .3)
	bar(k, Vector3(-.5, .85, -1.6), Vector3(.5, .85, -1.6), .1, GOLD)     # the scales, one pan missing
	bar(k, Vector3(0, .7, -1.9), Vector3(0, .85, -1.2), .1, GOLD)
	k.tube(Vector3(-.5, .85, -1.35), .22, .22, .06, GOLD, "y", 8)

# ---------- ground ----------
## A wheel of worm: the lower half is under the sand, so it dives and surfaces for ever.
static func _worm(k: Kit) -> void:
	var rad := 2.1
	k.part("loop", Vector3(0, -.55, 0), Vector3(1.7, 0, 0))
	var n := 15
	for i in n:
		var a := -TAU * 0.86 * i / n
		var s := 1.0 - 0.6 * float(i) / n
		var p := Vector3(0, cos(a), sin(a)) * rad
		var tilt := Vector3(rad_to_deg(a), 0, 0)
		k.tube(p, .55 * s, .72 * s, .62, RUST if i % 2 else Color("8a5a4c"), "z", 9, tilt)
		if i % 2 == 0 and i > 0:
			k.glow = true
			k.box(p * (1.0 + .32 * s), Vector3(.5 * s, .1, .16), NEM, tilt)
			k.glow = false
		else: k.box(p * (1.0 + .33 * s), Vector3(.24 * s, .24, .4), BONE, tilt, Vector2(.3, .3))
	var h := Vector3(0, cos(.24), sin(.24)) * rad
	k.tube(h, .72, .8, .5, MAROON, "z", 9, Vector3(14, 0, 0))
	for i in 6:
		var a := TAU * i / 6
		k.box(h + Basis(Vector3.RIGHT, .24) * Vector3(cos(a) * .62, sin(a) * .62, .5), Vector3(.2, .2, .7), BONE, Vector3(14 + sin(a) * 25.0, -cos(a) * 25.0, 0))
	k.glow = true
	k.ball(h + Vector3(0, -.05, .22), Vector3(.5, .5, .2), NEO, 8, 4)
	k.part("dirt")
	k.glow = false
	for s in [-1.0, 1.0]:
		for i in 5: k.rock(Vector3((i - 2) * .5, 0, s * 1.95 + (.2 if i % 2 else 0.0)), Vector3(.45, .3, .4), Color("6a4a48"), i + 3, 5, 3)

static func _truck(k: Kit) -> void:
	k.box(Vector3(0, .55, -.2), Vector3(1.5, .4, 3.4), IRON2)
	k.box(Vector3(0, 1.0, 1.15), Vector3(1.5, .8, .9), HAZ)
	k.box(Vector3(0, 1.45, 1.05), Vector3(1.2, .14, .6), CREAM)
	k.box(Vector3(0, 1.1, 1.62), Vector3(1.2, .36, .06), DARK)
	k.mirror = true
	for z in [-1.4, -.4, 1.1]: k.tube(Vector3(.85, .4, z), .42, .42, .34, DARK, "x", 8)
	lamp(k, Vector3(.55, .8, 1.66), .12, HOT)
	k.mirror = false
	k.box(Vector3(0, 1.15, -.75), Vector3(1.6, .7, 1.9), RUST, Vector3(-14, 0, 0))
	for x in 3:
		for y in 2:
			k.tube(Vector3(-.5 + x * .5, 1.42 + y * .02, -.3 - y * .85), .19, .19, .5, IRON, "z", 7, Vector3(-14, 0, 0))
			k.glow = true
			k.tube(Vector3(-.5 + x * .5, 1.52 + y * .16, .0 - y * .85), .13, .05, .16, NER, "z", 6, Vector3(-14, 0, 0))
			k.glow = false

static func _walker(k: Kit) -> void:
	k.plate([[-1.2, -1.4], [1.2, -1.4], [1.4, .4], [.8, 1.6], [-.8, 1.6], [-1.4, .4]], 1.3, 1.9, RUST, .9)
	k.plate([[-.9, -1.1], [.9, -1.1], [1.0, .3], [.6, 1.1], [-.6, 1.1], [-1.0, .3]], 1.9, 2.15, CREAM, .9)
	hazard(k, -1.0, 1.0, 1.95, -1.25, .28)
	trace(k, [[-1.25, .3], [-.75, 1.4], [.75, 1.4], [1.25, .3]], 1.95, .1, NER)
	k.box(Vector3(0, 1.6, -1.6), Vector3(1.2, .5, .5), IRON2)
	for i in 4:
		var x := -1.35 if i % 2 else 1.35
		var z := .75 if i < 2 else -.85
		k.part("leg%d" % i, Vector3(x, 1.6, z))
		var s := signf(x)
		k.ball(Vector3.ZERO, Vector3(.36, .36, .36), IRON2, 7, 4)
		bar(k, Vector3.ZERO, Vector3(s * .95, .1, .1), .4, IRON, .32)
		bar(k, Vector3(s * .95, .1, .1), Vector3(s * 1.25, -1.4, .2), .32, RUST2, .22)
		k.box(Vector3(s * 1.25, -1.5, .3), Vector3(.7, .22, .9), HAZ)

static func _walker_gun(k: Kit) -> void:
	k.tube(Vector3(0, 0, 0), .75, .62, .55, IRON2, "y", 9)
	k.box(Vector3(0, .3, -.1), Vector3(.8, .3, .9), RUST2)
	k.mirror = true
	gun(k, Vector3(.28, .12, 1.0), 1.7, .13)
	k.mirror = false
	lamp(k, Vector3(0, .5, -.1), .18, NER)

## Slag tanker: please keep a safe distance of one postcode.
static func _tanker(k: Kit) -> void:
	k.box(Vector3(0, .45, 0), Vector3(1.3, .3, 3.8), IRON2)
	k.box(Vector3(0, .95, 1.55), Vector3(1.4, .8, .8), CREAM)
	k.box(Vector3(0, 1.05, 1.97), Vector3(1.1, .34, .06), DARK)
	k.tube(Vector3(0, 1.1, -.45), .78, .78, 2.7, IRON, "z", 10)
	k.tube(Vector3(0, 1.1, -1.85), .5, .78, .2, IRON, "z", 10)
	for z in [-1.4, .5]: k.tube(Vector3(0, 1.1, z), .84, .84, .26, HAZ, "z", 10)
	k.glow = true
	k.box(Vector3(0, 1.84, -.45), Vector3(.7, .14, 1.4), Color("b83408"))
	k.glow = false
	for i in 4: k.box(Vector3(0, 1.9, -1.0 + i * .37), Vector3(.8, .12, .1), DARK)
	k.mirror = true
	for z in [-1.3, -.4, 1.4]: k.tube(Vector3(.75, .38, z), .38, .38, .3, DARK, "x", 8)
	k.mirror = false

static func _drums(k: Kit) -> void:
	var c := [BLOOD, HAZ, RUST]
	for i in 3:
		var a := TAU * i / 3 + .4
		var p := Vector3(cos(a) * .62, .65, sin(a) * .62)
		k.tube(p, .55, .55, 1.3, c[i], "y", 9)
		k.tube(p + Vector3(0, .1, 0), .58, .58, .12, DARK, "y", 9)
		k.tube(p + Vector3(0, .66, 0), .42, .42, .08, IRON2, "y", 9)
		lamp(k, p + Vector3(0, .74, 0), .17, [NEO, NER, HOT][i])

## Toll booth. Exact change.
static func _booth(k: Kit) -> void:
	k.box(Vector3(0, .3, 0), Vector3(2.6, .6, 2.6), IRON2)
	k.box(Vector3(0, .8, 0), Vector3(1.8, .6, 1.8), CREAM)
	hazard(k, -1.25, 1.25, .64, 1.15, .26)
	hazard(k, -1.25, 1.25, .64, -1.15, .26)
	for x in [-1.1, 1.1]:
		for z in [-1.1, 1.1]: lamp(k, Vector3(x, .72, z), .13, NER)

static func _booth_gun(k: Kit) -> void:
	k.tube(Vector3(0, .1, 0), .7, .5, .5, BLOOD, "y", 8)
	gun(k, Vector3(0, .12, .95), 1.4, .16)
	k.glow = true
	k.box(Vector3(0, .37, -.05), Vector3(.5, .06, .16), NEO)
	k.glow = false

# ---------- mini-boss 1: the last working vending machine ----------
static func _holy(k: Kit) -> void:
	k.box(Vector3(0, -.3, 0), Vector3(5.4, 1.6, 6.6), MAROON)
	k.box(Vector3(0, .5, 0), Vector3(5.0, .3, 6.2), BLOOD)
	k.mirror = true
	k.box(Vector3(2.5, .55, 0), Vector3(.3, .5, 6.4), GOLD)
	k.plate([[2.7, -2.6], [2.7, 1.2], [5.0, .6], [5.6, -1.6], [4.4, -2.9]], -.6, -.3, GOLD, .95)      # cardboard wings, gilded
	k.plate([[2.8, -2.2], [2.8, .8], [4.4, .3], [4.9, -1.4], [4.0, -2.4]], -.32, -.16, BONE, .92)
	for i in 4: neon(k, Vector3(3.1 + i * .5, -.1, -2.0 + i * .12), Vector3(3.1 + i * .5, -.1, .4 - i * .16), .1, HOT if i % 2 else NEM)
	jet(k, Vector3(1.6, -.3, -3.5), .7, .8, IRON)
	k.mirror = false
	k.box(Vector3(0, .55, -3.0), Vector3(5.2, .6, .4), GOLD)
	k.box(Vector3(0, .55, 3.05), Vector3(5.2, .6, .4), GOLD)
	k.box(Vector3(-.75, .68, -.7), Vector3(3.2, .12, 3.9), DARK)
	var cc := [HAZ, CREAM, RUST3, Color("8a78b0"), Color("a83a58")]
	for y in 5:
		for x in 6: k.tube(Vector3(-2.05 + x * .52, .86, -2.35 + y * .78), .18, .18, .5, cc[(x * 2 + y * 3) % 5], "z", 7)
		k.box(Vector3(-.75, .8, -2.02 + y * .78), Vector3(3.1, .1, .08), IRON)
		k.glow = true
		k.box(Vector3(-.75, .78, -1.94 + y * .78), Vector3(3.0, .05, .05), NEO)
		k.glow = false
	k.box(Vector3(-.75, .7, 2.0), Vector3(2.8, .16, .9), IRON2)
	k.box(Vector3(-.75, .8, 2.1), Vector3(2.4, .1, .4), DARK)
	k.box(Vector3(0, .82, -3.45), Vector3(4.6, .2, 1.1), DARK, Vector3(18, 0, 0))
	k.glow = true
	text(k, "BELIEVE", Vector3(0, .98, -3.45), .155, HOT, Vector3(18, 0, 0))
	k.glow = false

## Candle rack on one side: pilgrims' contribution to air defence.
static func _choir(k: Kit, s: float) -> void:
	k.box(Vector3(0, 0, 0), Vector3(1.7, .5, 2.6), GOLD)
	k.box(Vector3(0, .28, 0), Vector3(1.4, .1, 2.3), MAROON)
	for i in 6:
		var p := Vector3(-.4 + (i % 2) * .8, .3, -.8 + (i / 2) * .8)
		var h := .5 + .25 * ((i * 7) % 3)
		k.tube(p + Vector3(0, h * .5, 0), .17, .15, h, BONE, "y", 7)
		k.glow = true
		k.ball(p + Vector3(0, h + .16, 0), Vector3(.13, .22, .13), HOT, 6, 3)
		k.glow = false
	gun(k, Vector3(s * .5, -.1, 1.5), .9, .13)

static func _slot(k: Kit) -> void:
	k.box(Vector3(0, 0, 0), Vector3(1.3, .5, 2.6), CREAM)
	k.box(Vector3(0, .27, -.8), Vector3(1.0, .08, .7), DARK)
	k.glow = true
	text(k, "OUT", Vector3(0, .34, -.8), .085, NEO)
	k.box(Vector3(0, .3, .1), Vector3(.14, .08, .7), NER)
	for i in 6: k.box(Vector3(-.3 + (i % 3) * .3, .28, .7 + (i / 3) * .3), Vector3(.18, .06, .18), HOT if i != 4 else NEM)
	k.glow = false
	k.box(Vector3(0, .26, .1), Vector3(.5, .06, 1.0), IRON)

## The relic: a can that was dispensed for free, once.
static func _relic(k: Kit) -> void:
	k.tube(Vector3(0, 0, 0), 1.0, .8, .4, GOLD, "y", 10)
	k.tube(Vector3(0, .8, 0), .5, .5, 1.2, BLOOD, "y", 10)
	k.tube(Vector3(0, .8, 0), .52, .52, .4, BONE, "y", 10)
	k.tube(Vector3(0, 1.42, 0), .42, .42, .06, IRON, "y", 10)
	k.part("halo", Vector3(0, 1.3, 0), Vector3(0, 1.4, 0))
	k.glow = true
	ring(k, Vector3.ZERO, 1.05, .12, .1, HOT, 12)
	for i in 8: k.box(Vector3(cos(i * TAU / 8), 0, -sin(i * TAU / 8)) * 1.35, Vector3(.36, .06, .1), HOT, Vector3(0, i * 45.0, 0))

# ---------- mini-boss 2: the Severance Package ----------
static func _sev(k: Kit) -> void:
	k.plate([[-1.7, -3.0], [1.7, -3.0], [2.1, -.4], [1.4, 1.6], [-1.4, 1.6], [-2.1, -.4]], -.8, .3, IRON2, .95)
	k.plate([[-1.4, -2.7], [1.4, -2.7], [1.7, -.5], [1.1, .9], [-1.1, .9], [-1.7, -.5]], .3, .75, HAZ, .9)
	k.box(Vector3(0, .85, -1.6), Vector3(1.8, .5, 1.4), CREAM)
	k.box(Vector3(0, 1.12, -1.6), Vector3(1.4, .12, 1.0), RUST)
	k.glow = true
	k.box(Vector3(0, .95, -.86), Vector3(1.4, .24, .06), NER)
	text(k, "BYE", Vector3(0, 1.2, -1.6), .12, NEO)
	k.glow = false
	for i in 5: k.box(Vector3(0, .78, -.5 + i * .27), Vector3(2.4 - i * .28, .06, .12), DARK)
	k.mirror = true
	bar(k, Vector3(1.6, 0, -1.2), Vector3(3.4, .1, -2.0), .8, RUST, .7)       # shoulders
	bar(k, Vector3(3.4, .1, -2.0), Vector3(4.6, .1, .4), .66, IRON, .5)
	k.tube(Vector3(3.4, .3, -2.0), .65, .55, .6, HAZ, "y", 9)
	lamp(k, Vector3(3.4, .64, -2.0), .26, NEO)
	neon(k, Vector3(1.8, .5, -1.25), Vector3(3.1, .5, -1.85), .12)
	neon(k, Vector3(3.6, .5, -1.6), Vector3(4.5, .42, .1), .12)
	k.tube(Vector3(1.0, -.2, -3.3), .75, .65, 1.0, RUST2, "z", 9)
	jet(k, Vector3(1.0, -.2, -3.7), .62, .7, IRON)
	k.mirror = false

static func _sev_saw(k: Kit) -> void:
	k.part("blade", Vector3.ZERO, Vector3(0, 11, 0))
	k.tube(Vector3.ZERO, 1.85, 1.85, .16, Color("9a909e"), "y", 20)
	for i in 18:
		var a := TAU * i / 18
		var c := Vector3(cos(a), 0, sin(a)); var s := Vector3(-sin(a), 0, cos(a))
		k.solid([c * 1.78 - s * .3 - Vector3(0, .07, 0), c * 1.78 + s * .3 - Vector3(0, .07, 0), c * 2.35 + s * .3, c * 1.78 - s * .3 + Vector3(0, .07, 0), c * 1.78 + s * .3 + Vector3(0, .07, 0)], [[0, 1, 2], [3, 4, 2], [0, 3, 2], [1, 4, 2], [0, 1, 4, 3]], Color("d0c6c4"))
	for i in 5: k.tube(Vector3(cos(i * TAU / 5), .06, sin(i * TAU / 5)) * 1.2, .26, .26, .1, DARK, "y", 8)
	k.glow = true
	ring(k, Vector3(0, .1, 0), 1.62, .1, .08, NER, 18)
	ring(k, Vector3(0, .1, 0), .72, .08, .08, NEO, 10)
	k.glow = false
	k.part("hub", Vector3(0, .2, 0))
	k.tube(Vector3.ZERO, .55, .42, .4, RUST, "y", 9)
	lamp(k, Vector3(0, .24, 0), .22, NER)

static func _sev_gun(k: Kit) -> void:
	k.tube(Vector3(0, 0, 0), .8, .66, .6, RUST2, "y", 9)
	k.mirror = true
	gun(k, Vector3(.34, .1, .9), 1.5, .15)
	k.mirror = false
	k.box(Vector3(0, .36, -.1), Vector3(.6, .2, .7), CREAM)
	lamp(k, Vector3(0, .5, -.1), .16, NER)

## The jaws that fold the package.
static func _sev_press(k: Kit) -> void:
	k.box(Vector3(0, 0, -.5), Vector3(3.0, .9, .8), IRON)
	hazard(k, -1.45, 1.45, .48, -.5, .5)
	k.mirror = true
	k.box(Vector3(1.2, 0, .45), Vector3(.6, .8, 1.6), RUST)
	k.box(Vector3(.8, 0, 1.0), Vector3(.5, .6, .4), IRON2)
	k.mirror = false
	k.glow = true
	k.box(Vector3(0, .05, .1), Vector3(1.7, .5, .5), Color("b83408"))
	k.glow = false

# ---------- boss: the Shop Steward ----------
## Half blast furnace, half committee room, on four legs, wearing a hard hat.
static func _steward(k: Kit) -> void:
	k.plate([[-3.4, -3.6], [3.4, -3.6], [4.4, -1.4], [4.2, 1.4], [2.4, 3.0], [-2.4, 3.0], [-4.2, 1.4], [-4.4, -1.4]], -1.0, .2, IRON2, .97)
	k.plate([[-3.0, -3.2], [3.0, -3.2], [3.9, -1.3], [3.7, 1.2], [2.1, 2.6], [-2.1, 2.6], [-3.7, 1.2], [-3.9, -1.3]], .2, .7, RUST, .94)
	k.plate([[-2.4, -2.6], [2.4, -2.6], [2.9, -.9], [-2.9, -.9]], .7, 1.1, RUST2, .92)
	# furnace belly with bars
	k.tube(Vector3(0, .7, 1.2), 1.75, 1.5, .5, IRON, "y", 12)
	k.glow = true
	k.tube(Vector3(0, .98, 1.2), 1.22, 1.22, .06, Color("b83408"), "y", 12)
	k.ball(Vector3(.2, 1.0, 1.3), Vector3(.6, .08, .5), HOT, 8, 3)
	k.glow = false
	for i in 5: k.box(Vector3(-.88 + i * .44, 1.1, 1.2), Vector3(.13, .14, 2.5 - absf(i - 2) * .4), DARK)
	# hard hat, visor, moustache of pipes
	k.tube(Vector3(0, 1.25, -1.5), 1.9, 1.85, .22, HAZ, "y", 14)
	k.ball(Vector3(0, 1.35, -1.6), Vector3(1.5, 1.2, 1.5), HAZ, 12, 6)
	k.box(Vector3(0, 2.0, -1.6), Vector3(.5, .95, 2.5), Color("e8c060"))
	k.box(Vector3(0, 1.25, .05), Vector3(2.4, .5, .5), DARK)
	k.glow = true
	k.box(Vector3(0, 1.36, .3), Vector3(2.0, .26, .1), NER)
	text(k, "404", Vector3(0, 2.52, -1.5), .1, NER)
	k.glow = false
	k.mirror = true
	k.tube(Vector3(.75, 1.05, .55), .22, .1, 1.4, CREAM, "x", 7, Vector3(0, -24, 0))
	# flanks: neon, rivets, shoulder mounts
	k.box(Vector3(3.5, .75, -.4), Vector3(1.3, .5, 1.6), IRON)
	k.tube(Vector3(4.7, .1, .6), .45, .45, 1.8, IRON, "x", 8)
	k.tube(Vector3(3.3, .75, -2.7), .85, .85, .4, IRON2, "y", 9)
	trace(k, [[2.0, 2.3], [3.3, 1.1], [3.5, .6]], .76, .13)
	trace(k, [[1.5, -2.9], [2.9, -2.9], [3.6, -1.4]], .76, .13, NER)
	for q in [[3.6, .1], [2.8, 1.5], [1.6, 2.4], [3.2, -2.3]]: k.tube(Vector3(q[0], .72, q[1]), .13, .1, .1, CREAM, "y", 6)
	jet(k, Vector3(1.3, -.4, -4.0), .75, 1.0, IRON, NER)
	k.mirror = false
	hazard(k, -2.2, 2.2, .3, 2.85, .5)
	for i in 4:
		var s := -1.0 if i % 2 else 1.0
		var f := i < 2
		k.part("leg%d" % i, Vector3(s * 3.4, -.5, 1.4 if f else -2.4))
		k.ball(Vector3.ZERO, Vector3(.8, .7, .8), IRON2, 8, 4)
		bar(k, Vector3.ZERO, Vector3(s * 1.9, .5, 1.1 if f else -.9), .8, RUST2, .6)
		bar(k, Vector3(s * 1.9, .5, 1.1 if f else -.9), Vector3(s * 2.5, -2.4, 2.3 if f else -1.6), .6, IRON, .4)
		k.box(Vector3(s * 2.5, -2.5, 2.4 if f else -1.6), Vector3(1.4, .4, 1.7), HAZ)
		k.glow = true
		k.ball(Vector3(s * 1.9, .85, 1.1 if f else -.9), Vector3(.24, .14, .24), NEO, 7, 3)
		k.glow = false

static func _sign(k: Kit, a: String, b: String, yaw: float) -> void:
	k.tube(Vector3(0, -.2, .9), .6, .5, .6, IRON2, "y", 8)
	k.part("sign", Vector3(0, 0, .9))
	bar(k, Vector3(0, 0, 0), Vector3(0, 1.3, -1.6), .3, Color("8a6a4a"))
	var rot := Vector3(22, yaw, 0)
	k.box(Vector3(0, 1.3, -1.3), Vector3(5.0, .2, 3.0), BLOOD, rot)
	k.box(Vector3(0, 1.4, -1.3), Vector3(4.7, .16, 2.7), BONE, rot)
	var o := Basis.from_euler(rot * PI / 180.0)
	text(k, a, Vector3(0, 1.52, -1.3) + o * Vector3(0, 0, -.62), .19, BLOOD, rot)
	text(k, b, Vector3(0, 1.52, -1.3) + o * Vector3(0, 0, .56), .19, DARK, rot)
	for x in [-2.2, 2.2]:
		for z in [-1.2, 1.2]: k.tube(Vector3(0, 1.52, -1.3) + o * Vector3(x, 0, z), .09, .09, .08, IRON, "y", 6)

## Megaphone. Volume: contractual.
static func _horn(k: Kit) -> void:
	k.tube(Vector3(0, 0, -.6), .4, .5, 1.0, IRON2, "z", 9)
	k.tube(Vector3(0, .05, .6), .45, 1.15, 1.6, CREAM, "z", 10)
	k.tube(Vector3(0, .05, 1.42), 1.25, 1.25, .16, BLOOD, "z", 10)
	k.glow = true
	k.tube(Vector3(0, .05, 1.52), .85, .85, .05, NEM, "z", 10)
	ring(k, Vector3(0, .05, .5), .92, .08, .08, NEM, 8)
	k.glow = false
	k.box(Vector3(0, .5, -.6), Vector3(.4, .4, .6), RUST)

## Hammer arm: the gavel of organised labour.
static func _fist(k: Kit) -> void:
	k.tube(Vector3(0, 0, 0), .75, .75, .8, IRON2, "y", 9)
	bar(k, Vector3(0, .1, .2), Vector3(0, .1, 2.2), .5, IRON, .42)
	k.box(Vector3(0, .1, 2.5), Vector3(2.5, 1.1, 1.1), RUST2)
	k.mirror = true
	k.box(Vector3(1.4, .1, 2.5), Vector3(.35, 1.3, 1.3), HAZ)
	k.mirror = false
	k.glow = true
	k.box(Vector3(0, .68, 2.5), Vector3(1.6, .06, .2), NEO)
	k.tube(Vector3(0, .1, 3.08), .32, .28, .08, NER, "z", 8)
	k.glow = false
	lamp(k, Vector3(0, .5, 0), .3, NEO)

static func _stack(k: Kit) -> void:
	k.tube(Vector3(0, .8, 0), .95, .7, 2.0, IRON, "y", 10)
	k.tube(Vector3(0, .9, 0), .92, .86, .35, BLOOD, "y", 10)
	k.tube(Vector3(0, 1.85, 0), .85, .85, .3, HAZ, "y", 10)
	k.glow = true
	k.tube(Vector3(0, 2.03, 0), .55, .55, .06, NEO, "y", 10)
	k.glow = false

## The tea urn. Do not touch the tea urn.
static func _urn(k: Kit) -> void:
	k.tube(Vector3(0, .3, 0), .95, .95, 1.4, Color("a89aa4"), "y", 12)
	k.tube(Vector3(0, 1.1, 0), .95, .5, .3, Color("c8bcc0"), "y", 12)
	k.ball(Vector3(0, 1.35, 0), Vector3(.2, .18, .2), DARK, 7, 4)
	k.tube(Vector3(0, .4, 0), 1.0, 1.0, .2, HAZ, "y", 12)
	k.mirror = true
	k.box(Vector3(1.15, .5, 0), Vector3(.3, .2, .7), DARK)
	k.mirror = false
	k.tube(Vector3(0, .1, 1.1), .16, .12, .5, IRON, "z", 7)
	k.glow = true
	ring(k, Vector3(0, .82, 0), .98, .1, .08, NEO, 12)
	k.glow = false
