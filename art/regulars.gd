class_name Regulars
extends RefCounted
## Faces built from data: "face" in data/characters/regulars.json. Same pens and local space as art/portraits.gd (-100..100, y down).
## {sp: human|twins|robot|ghost|plant|bird|bomb|shutter|cube, head, skin, hair[style, colour], hat[], beard[], brow[], glasses[], suit[], nose, eyes{lid, iris, r, glow, shifty}, extra[]}
const Q := preload("res://art/portraits.gd")
const K := Color("07060d")
const HEADS := {
	"round": [[-34, -52], [34, -52], [52, -20], [50, 18], [30, 48], [10, 56], [-10, 56], [-30, 48], [-50, 18], [-52, -20]],
	"long": [[-30, -62], [30, -62], [40, -30], [38, 16], [26, 48], [10, 62], [-10, 62], [-26, 48], [-38, 16], [-40, -30]],
	"square": [[-44, -56], [44, -56], [50, -16], [50, 26], [36, 52], [-36, 52], [-50, 26], [-50, -16]],
	"egg": [[-28, -60], [28, -60], [46, -28], [44, 10], [28, 42], [10, 54], [-10, 54], [-28, 42], [-44, 10], [-46, -28]],
	"pear": [[-28, -56], [28, -56], [40, -24], [54, 16], [44, 48], [14, 60], [-14, 60], [-44, 48], [-54, 16], [-40, -24]]}

static func draw(ci: CanvasItem, who: String, t: float, mo: float, b: bool) -> bool:
	var f: Dictionary = DB.tables.get("characters", {}).get(who, {}).get("face", {})
	if f.is_empty(): return false
	var c := Color(DB.item("characters", who).color)
	match str(f.get("sp", "human")):
		"human": _human(ci, f, c, t, mo, b)
		"twins": _twins(ci, f, c, t, mo, b)
		"robot": _jukebox(ci, c, t, mo)
		"ghost": _ghost(ci, c, t, mo, b)
		"plant": _ficus(ci, c, t, mo)
		"bird": _parrot(ci, c, t, mo, b)
		"bomb": _bomb(ci, c, t, mo, b)
		"shutter": _shutter(ci, c, t, mo, b)
		"cube": _cube(ci, c, t, mo)
	return true

static func _twins(ci: CanvasItem, f: Dictionary, c: Color, t: float, mo: float, b: bool) -> void:
	for s in [-1.0, 1.0]:
		var on := int(t * 0.7) % 2 == (0 if s < 0.0 else 1)
		var pts := []
		for q in [[-96, 104], [-88, 66], [-60, 52], [-16, 52], [4, 66], [8, 104]]: pts.append([q[0] * -s if s > 0 else q[0], q[1]])
		Q.P(ci, pts, Color(f.suit[1]).darkened(0.12 if s > 0 else 0.0))
		_head(ci, f, c, t + s, mo if on else 0.0, b if s < 0 else false, Vector2(-46 * -s if s > 0 else -46, 8), 0.74)

static func _human(ci: CanvasItem, f: Dictionary, c: Color, t: float, mo: float, b: bool) -> void:
	_back(ci, f)
	_body(ci, f, c, t)
	_head(ci, f, c, t, mo, b, Vector2.ZERO, 1.0)
	_front(ci, f, c, t)

# ---------- hair and hats behind the head ----------
static func _back(ci: CanvasItem, f: Dictionary) -> void:
	var h: Array = f.get("hair", ["none", "#000000"])
	var c := Color(h[1])
	match str(h[0]):
		"bob": Q.P(ci, [[-54, -40], [-34, -74], [34, -74], [54, -40], [64, 34], [36, 44], [-36, 44], [-64, 34]], c)
		"karen": Q.P(ci, [[-58, -40], [-30, -80], [34, -78], [58, -44], [70, 22], [44, 30], [-40, 40], [-74, 30]], c)
		"mullet": Q.P(ci, [[-50, -40], [50, -40], [58, 30], [70, 62], [44, 54], [-44, 54], [-70, 62], [-58, 30]], c)
		"curls":
			for q in [[-52, -30], [52, -30], [-58, 0], [58, 0], [-54, 26], [54, 26], [-34, -58], [34, -58], [0, -70]]: Q.E(ci, q[0], q[1], 21, 21, c)
		"wild":
			for q in [[-1, -40], [1, -40], [-1, -8], [1, -8], [-1, 20], [1, 20]]: Q.P(ci, [[30 * q[0], q[1] - 16], [84 * q[0], q[1] - 26], [34 * q[0], q[1] + 16]], c)
		"bun":
			Q.E(ci, 0, -82, 23, 19, c)
			Q.P(ci, [[-52, -36], [-30, -72], [30, -72], [52, -36], [54, 6], [-54, 6]], c)
	if f.has("hat") and f.hat[0] == "hood": Q.P(ci, [[-66, 70], [-72, -20], [-44, -80], [0, -98], [44, -80], [72, -20], [66, 70]], Color(f.hat[1]))
	if f.has("hat") and f.hat[0] == "scarf": Q.P(ci, [[-60, 40], [-62, -20], [-40, -70], [0, -84], [40, -70], [62, -20], [60, 40], [20, 74], [-20, 74]], Color(f.hat[1]))

# ---------- clothes ----------
static func _body(ci: CanvasItem, f: Dictionary, c: Color, t: float) -> void:
	var s: Array = f.get("suit", ["shirt", "#445566"])
	var k := Color(s[1])
	var x: Array = f.get("extra", [])
	var sk := Color(f.skin)
	Q.P(ci, [[-94, 104], [-80, 62], [-28, 46], [28, 46], [80, 62], [94, 104]], k)
	Q.P(ci, [[-14, 30], [14, 30], [17, 58], [-17, 58]], sk.darkened(0.28))
	var white := Color("f3ecd8")
	match str(s[0]):
		"waistcoat":
			Q.P(ci, [[-94, 104], [-80, 62], [-40, 50], [-46, 104]], white, 5.0, true)
			Q.P(ci, [[-20, 48], [20, 48], [0, 84]], white, 4.0)
			for i in 2: Q.E(ci, 0, 88 + i * 13, 4, 4, Color("ffd23d"), 2.5)
			Q.N(ci, [[14, 92], [36, 96], [44, 84]], Color("ffd23d"), 2.0)
		"jacket":
			Q.P(ci, [[-24, 48], [24, 48], [0, 104]], white, 4.0)
			Q.P(ci, [[-80, 62], [-26, 46], [-2, 104], [-38, 104]], k.darkened(0.25), 4.0, true)
		"tux":
			Q.P(ci, [[-24, 48], [24, 48], [10, 104], [-10, 104]], white, 4.0)
			Q.P(ci, [[-66, 58], [-26, 46], [-8, 104], [-34, 104]], k.lightened(0.18), 4.0, true)
		"uniform":
			Q.P(ci, [[-26, 46], [0, 66], [26, 46], [34, 60], [0, 86], [-34, 60]], k.lightened(0.2), 4.0)
			for q in [-1.0, 1.0]: Q.P(ci, [[46 * q, 52], [82 * q, 64], [78 * q, 74], [44 * q, 62]], Color("ffd23d"), 3.0)
			for i in 2: Q.E(ci, 0, 90 + i * 12, 3.5, 3.5, Color("ffd23d"), 2.0)
		"knit":
			for i in 5: Q.N(ci, range(9).map(func(j): return [-72 + j * 18, 68 + i * 9 + (4 if j % 2 else -4)]), k.lightened(0.3), 1.6)
			Q.P(ci, [[-24, 46], [24, 46], [20, 62], [-20, 62]], k.lightened(0.22), 4.0)
		"shirt":
			Q.P(ci, [[-26, 46], [0, 58], [-16, 74]], k.lightened(0.35), 3.5, true)
			Q.P(ci, [[36, 76], [62, 80], [60, 104], [36, 104]], k.darkened(0.12), 3.0)
		"medals":
			Q.P(ci, [[-26, 46], [26, 46], [0, 72]], Color("c9b48a"), 4.0)
			for i in 6: Q.E(ci, 36 + (i % 3) * 15, 78 + (i / 3) * 14, 6, 6, [Color("ffd23d"), Color("ff5240"), Color("28e6ff")][i % 3], 2.5)
		"apron":
			Q.P(ci, [[-94, 104], [-80, 62], [-44, 50], [-40, 104]], Color("3a8a6a"), 5.0, true)
			Q.E(ci, 22, 88, 8, 6, Color("ff7a3c"), 0.0); Q.E(ci, -16, 80, 5, 4, Color("ff7a3c"), 0.0)
		"coat":
			Q.P(ci, [[-80, 62], [-30, 38], [-6, 104], [-46, 104]], k.lightened(0.14), 4.0, true)
			Q.L(ci, [[0, 62], [0, 104]], K, 4.0)
		"watchcoat":
			Q.P(ci, [[-52, 56], [52, 56], [60, 104], [-60, 104]], k.darkened(0.45), 4.0)
			for i in 6:
				var p := Vector2(-40 + (i % 3) * 40, 72 + (i / 3) * 22)
				Q.E(ci, p.x, p.y, 8, 8, Color("ffd23d") if i != 4 else c, 3.0)
				Q.L(ci, [[p.x, p.y], [p.x + 5 * cos(t + i), p.y + 5 * sin(t + i)]], K, 2.0)
			Q.P(ci, [[-94, 104], [-80, 62], [-40, 44], [-54, 104]], k, 5.0, true)
		"overall":
			Q.P(ci, [[-80, 62], [-28, 46], [28, 46], [80, 62], [84, 76], [-84, 76]], Color("d8c0a0"), 4.0)
			for q in [-1.0, 1.0]: Q.P(ci, [[26 * q, 46], [42 * q, 50], [40 * q, 80], [26 * q, 80]], k, 3.0)
			Q.P(ci, [[-42, 78], [42, 78], [46, 104], [-46, 104]], k, 4.0)
		"plaid":
			for i in 4: Q.L(ci, [[-60 + i * 40, 60], [-64 + i * 42, 104]], k.darkened(0.45), 7.0)
			for i in 2: Q.L(ci, [[-84 + i * 2, 74 + i * 18], [84 - i * 2, 74 + i * 18]], k.darkened(0.45), 7.0)
			Q.P(ci, [[-20, 46], [20, 46], [12, 104], [-12, 104]], Color("e8e4f0"), 4.0)
		"stripes":
			for i in 7: Q.L(ci, [[-72 + i * 24, 60 + absf(i - 3) * 2.5], [-76 + i * 25, 104]], K if f.skin != "#f6f6fa" else Color("16121e"), 8.0)
			Q.P(ci, [[-22, 46], [22, 46], [0, 66]], Color("f3ecd8"), 3.0)
		"turtleneck": Q.P(ci, [[-22, 38], [22, 38], [26, 60], [-26, 60]], k.lightened(0.15), 4.0)
		"labcoat":
			Q.P(ci, [[-24, 48], [24, 48], [0, 100]], c.darkened(0.2), 4.0)
			Q.L(ci, [[44, 82], [70, 86]], Color("2a5ad0"), 4.0); Q.L(ci, [[50, 82], [50, 70]], Color("ff5240"), 4.0)
	if "tie" in x: Q.P(ci, [[-7, 54], [7, 54], [11, 92], [0, 104], [-11, 92]], c.darkened(0.15), 3.5)
	if "bowtie" in x: Q.P(ci, [[0, 58], [22, 48], [22, 69]], c, 4.0, true)
	if "badge" in x:
		Q.P(ci, [[-58, 74], [-30, 74], [-30, 98], [-58, 98]], Color("f3ecd8"), 3.0)
		Ui.text(ci, Vector2(-57, 76), "UP", 18, K, {"title": true, "w": 26.0, "al": 1})
	if "nametag" in x:
		Q.P(ci, [[20, 74], [74, 78], [73, 100], [19, 97]], Color("f3ecd8"), 3.0)
		Ui.text(ci, Vector2(22, 77), "HELLO", 17, Color("ff2e4d"), {"title": true, "w": 48.0, "al": 1})
	if "scarf" in x: Q.P(ci, [[-34, 42], [0, 56], [34, 42], [36, 62], [10, 76], [18, 104], [-6, 104], [-8, 74], [-36, 60]], Color("c8385a"), 4.0)
	if "whistle" in x:
		Q.L(ci, [[-20, 52], [-4, 82], [18, 52]], c, 3.0)
		Q.E(ci, -4, 88, 9, 8, Color("c9c9d8"), 3.0)
	if "pearls" in x:
		for i in 7: Q.E(ci, -24 + i * 8, 54 + 9 * sin(PI * i / 6.0), 5, 5, Color("fffdf2"), 2.0)
	if "flower" in x:
		for i in 5: Q.E(ci, 44 + 7 * cos(TAU * i / 5), 74 + 7 * sin(TAU * i / 5), 5, 5, Color("ff5fa8"), 2.0)
		Q.E(ci, 44, 74, 4, 4, Color("ffd23d"), 0.0)

# ---------- head ----------
static func _head(ci: CanvasItem, f: Dictionary, c: Color, t: float, mo: float, b: bool, at: Vector2, s: float) -> void:
	var T := func(a: Array) -> Array: return a.map(func(p): return [p[0] * s + at.x, p[1] * s + at.y])
	var sk := Color(f.skin)
	var dk := sk.darkened(0.2)
	var x: Array = f.get("extra", [])
	var X := func(v: float) -> float: return v * s + at.x
	var Y := func(v: float) -> float: return v * s + at.y
	var shape: Array = HEADS[f.get("head", "round")]
	var hood: bool = f.has("hat") and f.hat[0] in ["hood", "scarf"]
	if not hood:
		for q in [-1.0, 1.0]: Q.E(ci, X.call(48.0 * q), Y.call(-4.0), 10 * s, 15 * s, sk.darkened(0.06), 4.5)
	Q.P(ci, T.call(shape), sk)
	var right := shape.filter(func(p): return p[0] > 0)                                       # shadow on one side
	var inner := right.map(func(p): return [p[0] * 0.52, p[1] * 0.98])
	inner.reverse()
	Q.P(ci, T.call(right + inner), dk, 0.0)
	if "blush" in x: for q in [-1.0, 1.0]: Q.E(ci, X.call(30.0 * q), Y.call(14.0), 10 * s, 7 * s, Color("ff6a7a", 0.45), 0.0)
	if "freckles" in x: for q in [[-30, 8], [-22, 13], [-34, 15], [22, 9], [30, 13], [34, 6]]: ci.draw_circle(Vector2(X.call(float(q[0])), Y.call(float(q[1]))), 2.4 * s, dk.darkened(0.25), true, -1.0, true)
	# eyes
	var e: Dictionary = f.get("eyes", {})
	var r: float = float(e.get("r", 12)) * s
	var look := Q.look_at(t, float(hash(f.skin) % 5)) * s
	if e.get("shifty", false): look = Vector2(5.0 * s * signf(sin(t * 1.4)), 0)
	for q in [-1.0, 1.0]:
		if e.get("glow", false):
			Q.N(ci, T.call([[19 * q - 9, -10], [19 * q + 9, -10 - 2 * q]]), Color(e.iris), 5.0 if not b else 1.5)
		else: Q.eye(ci, X.call(19.0 * q), Y.call(-8.0), r, b, e.get("lid", 0.2), Color(e.get("iris", "#3a5a7a")), look, dk)
	_brow(ci, f, T)
	match str(f.get("nose", "small")):
		"big": Q.P(ci, T.call([[-7, -10], [7, -10], [15, 14], [8, 22], [-8, 22], [-15, 14]]), sk.lightened(0.07), 4.0)
		"long": Q.P(ci, T.call([[-5, -14], [5, -14], [10, 20], [2, 28], [-9, 20]]), sk.lightened(0.07), 4.0)
		"sharp": Q.P(ci, T.call([[-3, -12], [6, -10], [15, 15], [-6, 17]]), sk.lightened(0.07), 3.5)
		"red": Q.E(ci, X.call(0.0), Y.call(12.0), 14 * s, 12 * s, Color("e8544a"), 4.0)
		_: Q.L(ci, T.call([[0, 0], [6, 13], [-4, 15]]), K, 3.5 * s)
	if "scar" in x: Q.L(ci, T.call([[28, -26], [36, 0], [32, 18]]), Color("a8483a"), 4.0 * s)
	_beard(ci, f, T, mo, s)
	var my: float = Y.call(36.0)
	if "grin" in x:
		var o := 7.0 + 8.0 * mo
		Q.P(ci, T.call([[-24, 26], [24, 26], [15, 28 + o], [-15, 28 + o]]), Color("fffdf2"), 3.5)
		for i in 5: Q.L(ci, T.call([[-16 + i * 8, 27], [-14 + i * 7, 26 + o]]), Color(K, 0.6), 1.6)
	elif "lips" in x:
		Q.P(ci, T.call([[-15, 34], [-5, 29], [0, 31], [5, 29], [15, 34], [0, 41 + mo * 11]]), Color("d0304a") if f.skin != "#f6f6fa" else Color("16121e"), 3.0)
		if mo > 0.1: Q.E(ci, at.x, Y.call(35.0 + 2 * mo), 8 * s, 4 * mo * s, Color("3a0818"), 0.0)
	else: Q.mouth(ci, at.x, my, 16 * s, mo, 2.0 if f.get("brow", ["", ""])[0] in ["sad", "angry"] else -2.0)
	if "mimepaint" in x: for q in [-1.0, 1.0]: Q.L(ci, T.call([[19 * q, -28], [19 * q, -20]]), K, 3.0); Q.L(ci, T.call([[19 * q, 8], [19 * q, 16]]), K, 3.0)
	_hair(ci, f, T, s, X, Y)
	_glasses(ci, f, c, T, X, Y, s)
	_hat(ci, f, c, T, X, Y, s, t)
	if "sweat" in x:
		var u := fmod(t * 0.6, 1.0)
		Q.E(ci, X.call(40.0), Y.call(-34.0 + 50.0 * u), 4, 6, Color(0.55, 0.85, 1.0, 1.0 - u), 2.0)
	if "mask" in x: Q.P(ci, T.call([[-22, 58], [22, 58], [16, 76], [-16, 76]]), Color("bfeee0"), 3.0)
	if "cigar" in x:
		Q.L(ci, T.call([[12, 38], [36, 44]]), K, 12.0); Q.L(ci, T.call([[12, 38], [36, 44]]), Color("7a4a28"), 7.0)
		ci.draw_circle(Vector2(X.call(38.0), Y.call(44.5)), 4.0, Color("ff9a2e").lerp(Color("ffe27a"), 0.5 + 0.5 * sin(t * 4.0)))
	if "toothpick" in x: Q.L(ci, T.call([[8, 37], [34, 30 + 4 * sin(t * 3.0)]]), Color("e8d0a0"), 3.0)
	if "pipe" in x:
		Q.L(ci, T.call([[8, 40], [40, 50]]), K, 9.0); Q.L(ci, T.call([[8, 40], [40, 50]]), Color("6a3a20"), 5.0)
		Q.P(ci, T.call([[34, 36], [56, 36], [53, 60], [38, 60]]), Color("6a3a20"), 4.0)
		for i in 3:
			var u := fmod(t * 0.4 + i / 3.0, 1.0)
			ci.draw_arc(Vector2(X.call(46.0) + 8 * sin(u * 6.0), Y.call(30.0 - 60.0 * u)), 5 + 7 * u, 0, TAU, 14, Color(1, 1, 1, 0.4 * (1.0 - u)), 3.0, true)

static func _brow(ci: CanvasItem, f: Dictionary, T: Callable) -> void:
	if not f.has("brow"): return
	var c := Color(f.brow[1])
	for q in [-1.0, 1.0]:
		match str(f.brow[0]):
			"flat": Q.L(ci, T.call([[33 * q, -27], [8 * q, -26]]), c, 7.0)
			"arch": Q.L(ci, T.call([[33 * q, -25], [22 * q, -34], [8 * q, -28]]), c, 5.0)
			"soft": Q.L(ci, T.call([[31 * q, -26], [20 * q, -30], [9 * q, -27]]), c, 5.0)
			"sad": Q.L(ci, T.call([[33 * q, -23], [9 * q, -33]]), c, 6.0)
			"angry": Q.L(ci, T.call([[34 * q, -33], [7 * q, -22]]), c, 8.0)
			"bushy": Q.P(ci, T.call([[37 * q, -24], [30 * q, -36], [8 * q, -30], [7 * q, -21]]), c, 3.0)

static func _beard(ci: CanvasItem, f: Dictionary, T: Callable, mo: float, s: float) -> void:
	if not f.has("beard"): return
	var c := Color(f.beard[1])
	match str(f.beard[0]):
		"handlebar", "fake":
			Q.P(ci, T.call([[0, 22], [18, 20], [36, 27], [44, 14], [42, 32], [22, 34], [0, 29], [-22, 34], [-42, 32], [-44, 14], [-36, 27], [-18, 20]]), c, 4.0)
			if f.beard[0] == "fake": Q.L(ci, T.call([[40, 16], [50, 2]]), Color("fffdf2"), 3.0); Q.L(ci, T.call([[-40, 16], [-50, 2]]), Color("fffdf2"), 3.0)
		"walrus": Q.P(ci, T.call([[0, 16], [26, 20], [40, 40], [26, 46], [0, 34 + mo * 3], [-26, 46], [-40, 40], [-26, 20]]), c, 4.0)
		"pencil": Q.L(ci, T.call([[-18, 28], [-3, 24]]), c, 4.0); Q.L(ci, T.call([[18, 28], [3, 24]]), c, 4.0)
		"stubble":
			for i in 22: ci.draw_circle(Vector2(T.call([[-32 + (i * 13) % 64, 24 + (i * 7) % 28]])[0][0], T.call([[0, 24 + (i * 7) % 28]])[0][1]), 1.5 * s, Color(c, 0.7))
		"full": Q.P(ci, T.call([[-49, 6], [-32, 20], [0, 22], [32, 20], [49, 6], [46, 46], [24, 72], [-24, 72], [-46, 46]]), c, 4.5)
		"long": Q.P(ci, T.call([[-38, 14], [-22, 24], [0, 24], [22, 24], [38, 14], [32, 60], [14, 104], [0, 92], [-12, 106], [-30, 62]]), c, 4.5)

static func _hair(ci: CanvasItem, f: Dictionary, T: Callable, s: float, X: Callable, Y: Callable) -> void:
	var h: Array = f.get("hair", ["none", "#000000"])
	var c := Color(h[1])
	match str(h[0]):
		"side": Q.P(ci, T.call([[-46, -28], [-50, -58], [-24, -80], [28, -78], [48, -54], [46, -30], [30, -46], [-14, -50], [-30, -40]]), c)
		"slick": Q.P(ci, T.call([[-44, -28], [-46, -60], [-18, -80], [22, -80], [46, -58], [44, -28], [34, -48], [0, -58], [-34, -48]]), c); Q.L(ci, T.call([[-22, -70], [18, -72]]), c.lightened(0.45), 4.0)
		"short", "flat": Q.P(ci, T.call([[-50, -22], [-52, -56], [-30, -74], [30, -74], [52, -56], [50, -22], [40, -42], [-40, -42]]), c)
		"quiff": Q.P(ci, T.call([[-50, -28], [-52, -60], [-34, -88], [30, -98], [66, -78], [40, -66], [50, -30], [36, -48], [-36, -46]]), c); Q.L(ci, T.call([[-20, -76], [34, -84]]), c.lightened(0.5), 5.0)
		"mop": Q.P(ci, T.call([[-52, -10], [-60, -50], [-30, -86], [28, -88], [58, -52], [54, -12], [40, -34], [28, -24], [12, -38], [-6, -26], [-22, -38], [-38, -22]]), c)
		"bob", "karen": Q.P(ci, T.call([[-54, 0], [-56, -48], [-28, -78], [30, -78], [56, -48], [54, 0], [42, -34], [10, -50], [-28, -44], [-42, -20]]), c)
		"bun": Q.P(ci, T.call([[-52, -20], [-48, -54], [0, -72], [48, -54], [52, -20], [34, -46], [0, -52], [-34, -46]]), c)
		"curls": for q in [[-38, -48], [-16, -60], [10, -61], [34, -50]]: Q.E(ci, X.call(float(q[0])), Y.call(float(q[1])), 17 * s, 15 * s, c, 4.0)
		"wild": Q.P(ci, T.call([[-46, -36], [-60, -80], [-30, -68], [-14, -98], [6, -70], [34, -94], [34, -66], [62, -74], [46, -36], [20, -50], [-20, -50]]), c)
		"wisp": Q.L(ci, T.call([[-12, -58], [-4, -78], [10, -74]]), c, 5.0); Q.L(ci, T.call([[4, -58], [14, -72], [24, -66]]), c, 5.0); for q in [-1.0, 1.0]: Q.P(ci, T.call([[42 * q, -34], [54 * q, -24], [54 * q, 2], [44 * q, -4]]), c, 3.5)
		"horseshoe": for q in [-1.0, 1.0]: Q.P(ci, T.call([[34 * q, -44], [54 * q, -34], [60 * q, 6], [46 * q, 4]]), c, 4.0)
		"mullet": Q.P(ci, T.call([[-52, -20], [-50, -58], [0, -76], [50, -58], [52, -20], [30, -46], [-30, -46]]), c)

static func _glasses(ci: CanvasItem, f: Dictionary, c: Color, T: Callable, X: Callable, Y: Callable, s: float) -> void:
	if not f.has("glasses"): return
	var g := Color(f.glasses[1])
	match str(f.glasses[0]):
		"round": for q in [-1.0, 1.0]: ci.draw_arc(Vector2(X.call(19.0 * q), Y.call(-8.0)), 17 * s, 0, TAU, 26, K, 8.0, true); ci.draw_arc(Vector2(X.call(19.0 * q), Y.call(-8.0)), 17 * s, 0, TAU, 26, g, 3.5, true)
		"cat": for q in [-1.0, 1.0]: Q.N(ci, T.call([[5 * q, -14], [36 * q, -24], [40 * q, -28], [34 * q, 4], [12 * q, 6], [5 * q, -14]]), g, 3.5)
		"half": for q in [-1.0, 1.0]: Q.L(ci, T.call([[4 * q, 0], [34 * q, 0], [30 * q, 11], [9 * q, 11], [4 * q, 0]]), g, 4.0)
		"shades":
			for q in [-1.0, 1.0]: Q.P(ci, T.call([[3 * q, -20], [37 * q, -22], [33 * q, 4], [9 * q, 5]]), Color("120e1c"), 4.0)
			Q.L(ci, T.call([[-26, -14], [-14, -2]]), g, 3.0); Q.L(ci, T.call([[14, -15], [26, -3]]), g, 3.0)
		"shadesup": for q in [-1.0, 1.0]: Q.P(ci, T.call([[3 * q, -66], [34 * q, -64], [30 * q, -48], [8 * q, -48]]), Color("120e1c"), 4.0)
		"loupe":
			ci.draw_circle(Vector2(X.call(19.0), Y.call(-8.0)), 20 * s, Color(c, 0.25), true, -1.0, true)
			ci.draw_arc(Vector2(X.call(19.0), Y.call(-8.0)), 20 * s, 0, TAU, 26, K, 9.0, true); ci.draw_arc(Vector2(X.call(19.0), Y.call(-8.0)), 20 * s, 0, TAU, 26, g, 4.5, true)
			Q.L(ci, T.call([[38, -14], [52, -30]]), K, 6.0)
	if "monocle" in f.get("extra", []): ci.draw_arc(Vector2(X.call(19.0), Y.call(-8.0)), 17, 0, TAU, 26, K, 8.0, true); ci.draw_arc(Vector2(X.call(19.0), Y.call(-8.0)), 17, 0, TAU, 26, Color("ffd23d"), 4.0, true)

static func _hat(ci: CanvasItem, f: Dictionary, c: Color, T: Callable, X: Callable, Y: Callable, s: float, _t: float) -> void:
	var x: Array = f.get("extra", [])
	if "monocle" in x and not f.has("glasses"):
		ci.draw_arc(Vector2(X.call(19.0), Y.call(-8.0)), 17, 0, TAU, 26, K, 8.0, true)
		ci.draw_arc(Vector2(X.call(19.0), Y.call(-8.0)), 17, 0, TAU, 26, Color("ffd23d"), 4.0, true)
	if "earring" in x: ci.draw_arc(Vector2(X.call(-52.0), Y.call(16.0)), 8, 0, TAU, 18, Color("ffd23d"), 4.0, true)
	if f.has("hat"):
		var h := Color(f.hat[1])
		match str(f.hat[0]):
			"beret":
				Q.P(ci, T.call([[-54, -44], [-62, -68], [-20, -92], [40, -86], [62, -60], [48, -44], [0, -52]]), h)
				Q.E(ci, X.call(-34.0), Y.call(-60.0), 7, 7, Color("ffd23d"), 3.0)
			"postcap", "cap":
				Q.P(ci, T.call([[-50, -44], [-48, -76], [-20, -92], [24, -92], [50, -74], [52, -44]]), h)
				Q.P(ci, T.call([[-54, -46], [54, -46], [74, -32], [30, -34], [-54, -36]]), h.darkened(0.4), 4.0)
				if f.hat[0] == "postcap": Q.P(ci, T.call([[-14, -80], [14, -80], [14, -60], [-14, -60]]), Color("f3ecd8"), 3.0); Q.L(ci, T.call([[-13, -79], [0, -68], [13, -79]]), K, 2.5)
				else: Q.E(ci, X.call(0.0), Y.call(-68.0), 12, 10, Color("f3ecd8"), 3.0)
			"chef":
				for q in [[-30, -84], [30, -84], [0, -94]]: Q.E(ci, X.call(float(q[0])), Y.call(float(q[1])), 27, 20, h)
				Q.P(ci, T.call([[-44, -44], [-42, -82], [42, -82], [44, -44]]), h)
				ci.draw_rect(Rect2(X.call(-40.0), Y.call(-84.0), 80, 14), h)
			"fedora", "bowler":
				var top := -90.0
				if f.hat[0] == "fedora": Q.P(ci, T.call([[-38, -50], [-34, top], [-8, top + 8], [10, top], [34, top + 4], [38, -50]]), h)
				else: Q.P(ci, T.call([[-40, -48], [-36, -78], [-14, -94], [14, -94], [36, -78], [40, -48]]), h)
				Q.P(ci, T.call([[-40, -58], [40, -58], [40, -47], [-40, -47]]), c.darkened(0.1), 3.0)
				Q.P(ci, T.call([[-70, -48], [70, -50], [62, -38], [-62, -36]]), h.lightened(0.08), 4.5)
			"hood": Q.P(ci, T.call([[-52, 30], [-54, -20], [-36, -58], [0, -74], [36, -58], [54, -20], [52, 30], [64, 40], [66, -20], [44, -78], [0, -96], [-44, -78], [-66, -20], [-64, 40]]), h, 4.0)
			"scarf": Q.P(ci, T.call([[-50, -30], [-34, -62], [0, -74], [34, -62], [50, -30], [58, -34], [42, -76], [0, -90], [-42, -76], [-58, -34]]), h.lightened(0.1), 4.0)
	if "pressing" in x:
		Q.P(ci, T.call([[24, -84], [54, -92], [58, -72], [28, -64]]), Color("f3ecd8"), 3.0)
		Ui.text(ci, Vector2(X.call(27.0), Y.call(-90.0)), "OOPS", 17, Color("ff2e4d"), {"title": true, "w": 30.0})
	if "headset" in x:
		ci.draw_arc(Vector2(X.call(0.0), Y.call(-14.0)), 58, PI * 1.05, PI * 1.95, 24, K, 10.0, true); ci.draw_arc(Vector2(X.call(0.0), Y.call(-14.0)), 58, PI * 1.05, PI * 1.95, 24, c, 5.0, true)
		Q.E(ci, X.call(-52.0), Y.call(-4.0), 11, 16, c, 4.0)
		Q.L(ci, T.call([[-52, 8], [-40, 34], [-20, 40]]), K, 4.0); Q.E(ci, X.call(-18.0), Y.call(41.0), 5, 4, c, 2.5)

## Things held in front.
static func _front(ci: CanvasItem, f: Dictionary, c: Color, t: float) -> void:
	var x: Array = f.get("extra", [])
	if "needles" in x:
		var u := sin(t * 5.0) * 3.0
		Q.L(ci, [[-30, 98 + u], [16, 74 - u]], Color("ffd23d"), 5.0); Q.L(ci, [[34, 98 - u], [-12, 74 + u]], Color("ffd23d"), 5.0)
	if "ladle" in x:
		Q.L(ci, [[74, 104], [80, 30 + 3 * sin(t * 2.0)]], K, 13.0); Q.L(ci, [[74, 104], [80, 30 + 3 * sin(t * 2.0)]], Color("c9c9d8"), 7.0)
		Q.E(ci, 80, 26 + 3 * sin(t * 2.0), 17, 13, Color("c9c9d8")); Q.E(ci, 80, 22 + 3 * sin(t * 2.0), 11, 5, Color("7dffb0"), 0.0)
	if "mop" in x:
		Q.L(ci, [[-72, 104], [-66, -40]], K, 13.0); Q.L(ci, [[-72, 104], [-66, -40]], Color("c89a5a"), 7.0)
		for i in 6: Q.L(ci, [[-66, -40], [-92 + i * 10, -76 + absf(i - 2.5) * 6]], Color("e8e4f0"), 8.0)
	if "stamp" in x:
		var u := maxf(0.0, sin(t * 2.5)) * 12.0
		Q.P(ci, [[56, 84 - u], [84, 84 - u], [84, 96 - u], [56, 96 - u]], Color("7a4a28"), 4.0); Q.P(ci, [[64, 62 - u], [76, 62 - u], [74, 84 - u], [66, 84 - u]], c, 4.0)
	if "towel" in x:
		Q.P(ci, [[56, 60], [84, 64], [90, 104], [50, 104]], Color("f3ecd8"), 4.0)
		Q.L(ci, [[62, 78], [80, 80]], Color("ff5240"), 3.0); Q.L(ci, [[60, 90], [84, 92]], Color("ff5240"), 3.0)
	if "peek" in x:                                                                      # the lower half has eyes too
		Q.P(ci, [[-20, 78], [20, 78], [18, 104], [-18, 104]], K, 0.0)
		var bl := fmod(t + 1.3, 2.6) < 0.12
		Q.eye(ci, -8, 91, 7, bl, 0.0, Color("5a8a2a"), Q.look_at(t, 3.0)); Q.eye(ci, 8, 91, 7, bl, 0.0, Color("5a8a2a"), Q.look_at(t, 3.0))

# ---------- not people ----------
static func _bomb(ci: CanvasItem, c: Color, t: float, mo: float, b: bool) -> void:
	Q.P(ci, [[-22, -78], [22, -78], [30, -98], [-30, -98]], Color("5a5f7a"))
	for q in [-1.0, 1.0]: Q.P(ci, [[20 * q, -70], [62 * q, -98], [58 * q, -52], [34 * q, -44]], c)
	Q.P(ci, [[-46, 104], [-62, 40], [-60, -20], [-36, -66], [36, -66], [60, -20], [62, 40], [46, 104]], Color("3c4262"))
	Q.P(ci, [[24, -66], [36, -66], [60, -20], [62, 40], [46, 104], [22, 104], [36, 30]], Color("282c46"), 0.0)
	Q.P(ci, [[-62, 30], [62, 30], [61, 48], [-61, 48]], Color("ffd23d"), 4.0)
	for i in 6: Q.P(ci, [[-56 + i * 20, 32], [-46 + i * 20, 32], [-54 + i * 20, 46], [-60 + i * 20 + 0.0, 46]], K, 0.0)
	Q.eye(ci, -20, -16, 15, b, 0.15, c, Q.look_at(t, 1.0), Color("3c4262")); Q.eye(ci, 20, -16, 15, b, 0.15, c, Q.look_at(t, 1.0), Color("3c4262"))
	Q.L(ci, [[-36, -40], [-10, -46]], K, 6.0); Q.L(ci, [[36, -40], [10, -46]], K, 6.0)
	Q.mouth(ci, 0, 12, 12, mo, 4.0, false)
	Q.P(ci, [[-36, 60], [36, 60], [34, 90], [-34, 90]], K, 4.0)                            # the timer
	Ui.text(ci, Vector2(-36, 57), "%03d:%02d" % [899 - int(t / 60.0), 59 - int(t) % 60], 27, c, {"title": true, "w": 72.0, "al": 1})
	for i in 3: Q.N(ci, [[-60 + i * 4, 52 + i * 2], [-76 - i * 5, 70 + 6 * sin(t + i)], [-58, 100]], [c, Color("28e6ff"), Color("ffd23d")][i], 2.5)

static func _ghost(ci: CanvasItem, c: Color, t: float, mo: float, b: bool) -> void:
	var pts := []
	for i in 13: pts.append([cos(PI + PI * i / 12.0) * 62, -26 + sin(PI + PI * i / 12.0) * 62])
	for i in 7: pts.append([66 - i * 22, 92 + (10 if i % 2 else -8) + 5 * sin(t * 3.0 + i)])
	Q.P(ci, pts, Color(0.75, 0.93, 1.0, 0.78))
	Q.P(ci, [[-52, -30], [-36, -72], [36, -72], [52, -30], [44, 0], [-44, 0]], Color(c, 0.35), 4.0)                # a cracked helmet
	Q.L(ci, [[10, -72], [18, -52], [6, -40], [16, -22]], K, 3.0)
	Q.N(ci, [[-52, -30], [-36, -72], [36, -72], [52, -30]], c, 3.0)
	for q in [-1.0, 1.0]:
		if b: Q.L(ci, [[18 * q - 8, -14], [18 * q + 8, -14]], K, 5.0)
		else:
			Q.E(ci, 18 * q, -14, 9, 13, K, 0.0)
			ci.draw_circle(Vector2(18 * q, -14) + Q.look_at(t, 2.0) * 1.2, 3.5, Color.WHITE)
	Q.E(ci, 0, 22, 9, 5 + 12 * mo, K, 0.0)
	Q.P(ci, [[-46, 44], [-14, 44], [-14, 66], [-46, 66]], Color("f3ecd8"), 3.0)
	Ui.text(ci, Vector2(-45, 44), "VOID", 17, Color("ff2e4d"), {"title": true, "w": 30.0, "al": 1})
	Q.P(ci, [[-3, 40], [9, 40], [12, 80], [3, 92], [-6, 80]], Color(c.darkened(0.35), 0.8), 3.0)

static func _ficus(ci: CanvasItem, c: Color, t: float, mo: float) -> void:
	Q.P(ci, [[-44, 50], [44, 50], [34, 104], [-34, 104]], Color("c8603a")); Q.P(ci, [[-50, 40], [50, 40], [48, 56], [-48, 56]], Color("e07a4a"))
	Q.L(ci, [[0, 44], [-4, 0], [6, -40]], Color("6a4a28"), 9.0)
	var rng := RandomNumberGenerator.new()
	rng.seed = 5
	for i in 15:
		var a := -PI * 0.5 + (i - 7) * 0.33 + 0.05 * sin(t * 1.3 + i)
		var r := 48.0 + rng.randf() * 40.0
		var p := Vector2(0, -12) + Vector2.from_angle(a) * r * Vector2(0.95, 0.85)
		var d := Vector2.from_angle(a) * 24.0
		var n := d.orthogonal() * 0.5
		var g := c.darkened(0.12 + 0.35 * rng.randf())
		Q.P(ci, [[p.x - d.x, p.y - d.y], [p.x + n.x, p.y + n.y], [p.x + d.x, p.y + d.y], [p.x - n.x, p.y - n.y]], g, 3.5)
		Q.L(ci, [[p.x - d.x * 0.8, p.y - d.y * 0.8], [p.x + d.x * 0.6, p.y + d.y * 0.6]], g.darkened(0.35), 2.0)
	for q in [-1.0, 1.0]:                                                                   # somebody is in there
		Q.E(ci, 15 * q, -20, 10, 8, K, 0.0)
		if fmod(t, 4.0) > 0.12: ci.draw_circle(Vector2(15 * q, -20) + Q.look_at(t * 1.4, 1.0), 4.0, Color("fffdf2"), true, -1.0, true)
	Q.L(ci, [[34, 20], [22, 4]], K, 6.0)                                                        # microphone
	Q.E(ci, 21, 2, 7, 7, Color("5a5f7a"), 3.0)
	ci.draw_circle(Vector2(36, 26), 3.5 + mo, Color("ff2e4d") if fmod(t, 1.0) < 0.5 or mo > 0.0 else Color("5a1024"))

static func _parrot(ci: CanvasItem, c: Color, t: float, mo: float, b: bool) -> void:
	Q.P(ci, [[-60, 104], [-66, 40], [-44, -6], [44, -6], [66, 40], [60, 104]], c)
	Q.P(ci, [[-60, 104], [-66, 40], [-50, 8], [-34, 50], [-36, 104]], Color("ff5240"), 4.0, true)
	for i in 3: Q.L(ci, [[-24 + i * 24 - 8, 50 + i % 2 * 12], [-24 + i * 24, 58 + i % 2 * 12], [-24 + i * 24 + 8, 50 + i % 2 * 12]], c.darkened(0.35), 3.0)
	for i in 3: Q.P(ci, [[-8 + i * 10, -62], [-26 + i * 18, -98 + absf(i - 1) * 10 + 4 * sin(t * 2.0 + i)], [4 + i * 10, -66]], [Color("ff5240"), Color("ffd23d"), Color("4dff9a")][i], 4.0)
	Q.E(ci, 0, -28, 46, 42, c)
	Q.E(ci, -17, -32, 18, 17, Color("fffdf2"), 3.0); Q.E(ci, 17, -32, 18, 17, Color("fffdf2"), 3.0)
	for q in [-1.0, 1.0]:
		if b: Q.L(ci, [[17 * q - 9, -32], [17 * q + 9, -32]], K, 4.0)
		else: ci.draw_circle(Vector2(17 * q, -32) + Q.look_at(t * 2.0, q) * 1.3, 7.0 + 1.5 * sin(t * 6.0), K, true, -1.0, true)
	Q.P(ci, [[-14, -6 + 10 * mo], [14, -6 + 10 * mo], [6, 14 + 14 * mo], [-6, 14 + 14 * mo]], Color("3a2a28"), 4.0)
	Q.P(ci, [[-18, -16], [0, -24], [18, -16], [14, 2], [2, 16], [-12, 2]], Color("ffb02e"), 4.5)
	Q.P(ci, [[-40, 22], [40, 22], [36, 34], [-36, 34]], Color("16121e"), 3.0); Q.P(ci, [[-8, 28], [8, 28], [9, 46], [-9, 46]], Color("ffd23d"), 3.0)

static func _shutter(ci: CanvasItem, c: Color, t: float, mo: float, b: bool) -> void:
	Q.P(ci, [[-88, -92], [88, -92], [88, 104], [-88, 104]], Color("2a3050"))
	var up := 5.0 + 5.0 * mo
	for i in 11:
		var y := -84.0 + i * 17.0
		if i in [4, 5]: continue
		Q.P(ci, [[-76, y], [76, y], [76, y + 13], [-76, y + 13]], c.darkened(0.35 + 0.03 * (i % 2)), 3.0)
	Q.P(ci, [[-76, -18 - up], [76, -18 - up], [76, 14 + up], [-76, 14 + up]], K, 3.0)
	Q.eye(ci, -22, -2, 15, b, 0.25, Color("ffd23d"), Q.look_at(t, 1.0) * 1.6, K); Q.eye(ci, 22, -2, 15, b, 0.25, Color("ffd23d"), Q.look_at(t, 1.0) * 1.6, K)
	Q.P(ci, [[-54, 34], [54, 40], [53, 76], [-55, 70]], Color("f3ecd8"), 4.0)
	Ui.text(ci, Vector2(-52, 37), "CLOSED", 31, Color("ff2e4d"), {"title": true, "w": 104.0, "al": 1})
	Q.L(ci, [[-40, 35], [0, 18], [40, 39]], K, 2.5)

static func _cube(ci: CanvasItem, c: Color, t: float, mo: float) -> void:
	var g := func(q: Array, n: int) -> void:                                               # checkerboard of a missing texture
		var a := Vector2(q[0][0], q[0][1]); var u := (Vector2(q[1][0], q[1][1]) - a) / n; var v := (Vector2(q[3][0], q[3][1]) - a) / n
		Q.P(ci, q, Color("120d24"))
		for i in n:
			for j in n:
				if (i + j) % 2 == 0: ci.draw_colored_polygon(PackedVector2Array([a + u * i + v * j, a + u * (i + 1) + v * j, a + u * (i + 1) + v * (j + 1), a + u * i + v * (j + 1)]), c.darkened(0.12))
	var j := 5.0 * signf(sin(t * 31.0)) if fmod(t, 2.7) < 0.12 else 0.0                       # glitch
	g.call([[-74 + j, 64], [74 + j, 64], [74, 104], [-74, 104]], 4)
	g.call([[-50 + j, -56], [34 + j, -56], [34 + j, 48], [-50 + j, 48]], 4)
	Q.P(ci, [[-50 + j, -56], [-24 + j, -82], [58 + j, -82], [34 + j, -56]], c.lightened(0.3), 4.0)
	Q.P(ci, [[34 + j, -56], [58 + j, -82], [58 + j, 22], [34 + j, 48]], c.darkened(0.55), 4.0)
	Q.P(ci, [[-36 + j, -34], [20 + j, -34], [20 + j, 30], [-36 + j, 30]], K, 3.0)
	Ui.text(ci, Vector2(-34 + j, -33), ":)" if mo < 0.4 else ":O", 44, Color("fffdf2"), {"title": true, "w": 52.0, "al": 1})
	Ui.text(ci, Vector2(-34, 8), "face.png", 14, c, {"w": 52.0, "al": 1})
	Ui.text(ci, Vector2(-70, 78), "body_todo", 22, Color("fffdf2"), {"w": 140.0, "al": 1})

static func _jukebox(ci: CanvasItem, c: Color, t: float, mo: float) -> void:
	var pts := [[-66, 104], [-66, -20]]
	for i in 13: pts.append([cos(PI + PI * i / 12.0) * 66, -20 + sin(PI + PI * i / 12.0) * 70])
	pts.append([66, 104])
	Q.P(ci, pts, Color("7a2a5a"))
	for r in 3:
		var arc := []
		for i in 13: arc.append([cos(PI + PI * i / 12.0) * (56 - r * 9), -20 + sin(PI + PI * i / 12.0) * (60 - r * 9)])
		Q.N(ci, arc, Color.from_hsv(fmod(t * 0.25 + r * 0.18, 1.0), 0.7, 1.0), 4.0)
	Q.E(ci, 0, -20, 30, 28, K, 4.0)
	for i in 4: ci.draw_arc(Vector2(0, -20), 8 + i * 6, t * 3.0, t * 3.0 + 4.6, 20, Color(c, 0.8), 2.0, true)
	for q in [-1.0, 1.0]: Q.E(ci, 15 * q, -24, 8, 9, Color("fffdf2"), 3.0); ci.draw_circle(Vector2(15 * q, -24) + Q.look_at(t, 0.5), 4.0, K)
	Q.P(ci, [[-52, 26], [52, 26], [52, 60], [-52, 60]], K, 4.0)
	for i in 13:
		var h := 3.0 + (4.0 + 12.0 * mo) * absf(sin(t * (5.0 + i % 4) + i * 1.3))
		ci.draw_rect(Rect2(-48 + i * 7.5, 43 - h, 5, h * 2), Color.from_hsv(fmod(i * 0.05 + t * 0.2, 1.0), 0.6, 1.0))
	for i in 5: Q.E(ci, -36 + i * 18, 78, 6, 6, [Color("ffd23d"), Color("28e6ff"), Color("ff5240"), Color("4dff9a"), c][i], 3.0)
	Q.P(ci, [[-20, 90], [20, 90], [20, 98], [-20, 98]], Color("ffd23d"), 3.0)
