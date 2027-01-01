class_name Portraits
extends RefCounted
## Vector portraits, thick ink + neon. Portraits.draw(ci, who, rect, t, talking) inside a _draw().
## Local space of every character: x, y in -100..100, y down. Unknown ids get a "file missing" silhouette.
const K := Color("07060d")

## bare = no background (port/page_bar.gd).
static func draw(ci: CanvasItem, who: String, rect: Rect2, t: float, talking: bool, bare := false) -> void:
	var col := Color(DB.item("characters", who).color) if DB.has("characters", who) else Color("a3abd0")
	# background: burst + halftone in the character's colour
	if not bare: ci.draw_rect(rect, K.lerp(col, 0.22))
	var c := rect.get_center()
	for i in (0 if bare else 12):
		var a := TAU * i / 12.0 + t * 0.05
		_clip_poly(ci, PackedVector2Array([c, c + Vector2.from_angle(a) * rect.size.length(), c + Vector2.from_angle(a + 0.26) * rect.size.length()]), rect, Color(col, 0.13))
	if not bare: Ui.halftone(ci, PackedVector2Array([rect.position, rect.position + Vector2(rect.size.x, 0), rect.end, rect.position + Vector2(0, rect.size.y)]), Color(col, 0.3), 0.7)
	var s := minf(rect.size.x, rect.size.y) / 200.0
	var bob := sin(t * 1.7 + hash(who) % 7) * 1.6
	ci.draw_set_transform(Vector2(c.x, rect.end.y - 100.0 * s) + Vector2(0, bob * s), 0.0, Vector2(s, s))
	var h := hash(who)
	var blink := fmod(t + float(h % 40) * 0.1, 3.4) < 0.11
	var mo := 0.0
	if talking: mo = 0.25 + 0.75 * absf(sin(t * 15.0) * cos(t * 6.3))
	match who:
		"you": _you(ci, t, mo, blink)
		"accounts": _accounts(ci, t, mo, blink)
		"handler": _handler(ci, t, mo, blink)
		"mags": _mags(ci, t, mo, blink)
		"salvage": _salvage(ci, t, mo, blink)
		"unit7": _unit7(ci, t, mo, blink)
		"variance": _variance(ci, t, mo, blink)
		"olm": _olm(ci, t, mo, blink)
		"discount": _discount(ci, t, mo, blink)
		"captcha": _captcha(ci, t, mo, blink)
		"halfcent": _halfcent(ci, t, mo, blink)
		"overhead": _overhead(ci, t, mo, blink)
		"escrow": _escrow(ci, t, mo, blink)
		"quota": _quota(ci, t, mo, blink)
		"depreciator": _depreciator(ci, t, mo, blink)
		"auditor": _auditor(ci, t, mo, blink)
		_: if not Strangers.draw(ci, who, t, mo, blink) and not Rogues.draw(ci, who, t, mo, blink) and not Regulars.draw(ci, who, t, mo, blink): _unknown(ci, t, mo)
	ci.draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)

# ---------- pens ----------
static func _clip_poly(ci: CanvasItem, q: PackedVector2Array, r: Rect2, col: Color) -> void:
	var box := PackedVector2Array([r.position, r.position + Vector2(r.size.x, 0), r.end, r.position + Vector2(0, r.size.y)])
	for p in Geometry2D.intersect_polygons(q, box):
		if p.size() >= 3: ci.draw_colored_polygon(p, col)

## Inked polygon; m = also draw its mirror image.
static func P(ci: CanvasItem, a: Array, col: Color, w := 5.0, m := false) -> void:
	for side in ([1.0, -1.0] if m else [1.0]):
		var q := PackedVector2Array()
		for p in a: q.append(Vector2(p[0] * side, p[1]))
		if w > 0.0: ci.draw_polyline(Ui.closed(q), K, w * 2.0, true)
		ci.draw_colored_polygon(q, col)

static func E(ci: CanvasItem, x: float, y: float, rx: float, ry: float, col: Color, w := 5.0, a0 := 0.0, a1 := TAU) -> void:
	var q := PackedVector2Array()
	var n := 28
	for i in n + (0 if a1 - a0 >= TAU - 0.01 else 1): q.append(Vector2(x + cos(a0 + (a1 - a0) * i / n) * rx, y + sin(a0 + (a1 - a0) * i / n) * ry))
	if w > 0.0: ci.draw_polyline(Ui.closed(q), K, w * 2.0, true)
	ci.draw_colored_polygon(q, col)

static func L(ci: CanvasItem, a: Array, col := K, w := 4.0) -> void:
	var q := PackedVector2Array()
	for p in a: q.append(Vector2(p[0], p[1]))
	ci.draw_polyline(q, col, w, true)
	for p in [q[0], q[-1]]: ci.draw_circle(p, w * 0.5, col, true, -1.0, true)

static func N(ci: CanvasItem, a: Array, col: Color, w := 3.0) -> void:
	var q := PackedVector2Array()
	for p in a: q.append(Vector2(p[0], p[1]))
	Ui.neon(ci, q, col, w)
	ci.draw_polyline(q, col.lerp(Color.WHITE, 0.6), w * 0.4, true)

## Eye with lid. lid 0 = wide open .. 1 = closed; look = pupil offset.
static func eye(ci: CanvasItem, x: float, y: float, r: float, blink: bool, lid := 0.0, iris := K, look := Vector2.ZERO, skin := Color("d9a27c")) -> void:
	if blink:
		L(ci, [[x - r, y + 1], [x, y + r * 0.3], [x + r, y + 1]], K, 5.0)
		return
	E(ci, x, y, r, r * 0.85, Color("fffdf2"), 3.0)
	ci.draw_circle(Vector2(x, y) + look, r * 0.5, iris, true, -1.0, true)
	ci.draw_circle(Vector2(x, y) + look, r * 0.26, K, true, -1.0, true)
	ci.draw_circle(Vector2(x, y) + look + Vector2(-r, -r) * 0.18, r * 0.14, Color.WHITE)
	if lid > 0.0:
		var cut := y - r * 0.95 + r * 1.8 * lid
		var q := []
		for i in 13:
			var a := PI + PI * i / 12.0
			q.append([x + cos(a) * (r + 2), minf(cut, y + sin(a) * (r + 1))])
		P(ci, [[x - r - 2, cut], [x - r * 0.75, y - r * 0.9], [x, y - r * 1.15], [x + r * 0.75, y - r * 0.9], [x + r + 2, cut]], skin, 0.0)
		L(ci, [[x - r - 2, cut], [x + r + 2, cut]], K, 4.5)

static func mouth(ci: CanvasItem, x: float, y: float, w: float, mo: float, frown := 0.0, teeth := true) -> void:
	if mo < 0.08:
		L(ci, [[x - w, y + frown], [x - w * 0.3, y - frown * 0.3], [x + w * 0.4, y - frown * 0.2], [x + w, y + frown * 0.7]], K, 5.0)
		return
	E(ci, x, y + 2, w * (1.0 - 0.25 * mo), 4 + 13 * mo, Color("5a1024"), 3.5)
	if teeth: P(ci, [[x - w * 0.5, y - 9 * mo], [x + w * 0.5, y - 9 * mo], [x + w * 0.45, y - 3 * mo], [x - w * 0.45, y - 3 * mo]], Color("fffdf2"), 0.0)
	E(ci, x, y + 4 + 8 * mo, w * 0.4, 3.5 * mo, Color("e0506a"), 0.0)

static func look_at(t: float, sd := 0.0) -> Vector2:
	var k := int(t * 0.55 + sd) % 5
	return [Vector2.ZERO, Vector2(3, 0), Vector2(-3, 1), Vector2.ZERO, Vector2(1, -2)][k]

# ---------- cast ----------
static func _you(ci: CanvasItem, t: float, mo: float, _b: bool) -> void:
	var c := Color("28e6ff")
	P(ci, [[-95, 104], [-80, 62], [-34, 44], [34, 44], [80, 62], [95, 104]], Color("2a3558"))           # suit
	P(ci, [[-34, 44], [34, 44], [24, 74], [0, 86], [-24, 74]], Color("1a2140"))
	N(ci, [[-72, 104], [-60, 70], [-38, 60]], c); N(ci, [[72, 104], [60, 70], [38, 60]], c)
	P(ci, [[-62, -10], [-54, -58], [-24, -84], [24, -84], [54, -58], [62, -10], [54, 34], [28, 56], [-28, 56], [-54, 34]], Color("e9eef8"))   # helmet
	P(ci, [[20, -82], [54, -58], [62, -10], [54, 34], [36, 48], [46, -8], [40, -50]], Color("aab6d2"), 0.0)
	P(ci, [[-13, -90], [13, -90], [9, -52], [-9, -52]], Color("ff5240"), 4.0)
	P(ci, [[-52, -22], [-40, -42], [40, -42], [52, -22], [46, 10], [24, 24], [-24, 24], [-46, 10]], Color("0c1a2e"))   # visor
	P(ci, [[-46, -22], [-37, -36], [-6, -36], [-26, 18], [-42, 6]], Color("1d4a66"), 0.0)
	var y := -10.0 + sin(t * 1.3) * 1.5
	N(ci, [[-34, y], [-20, y - 4], [20, y - 4], [34, y]], c, 5.0)
	E(ci, -62, 0, 9, 17, Color("ff5240"), 4.0); E(ci, 62, 0, 9, 17, Color("ff5240"), 4.0)
	for i in 5:                                                                                                          # voice bars
		var h := 3.0 + (9.0 * mo * absf(sin(t * 21.0 + i * 1.7)))
		ci.draw_rect(Rect2(-22 + i * 10, 40 - h, 5, h * 2), K)
	L(ci, [[30, -70], [40, -60], [36, -52]], Color("7885a8"), 3.0)

static func _accounts(ci: CanvasItem, t: float, mo: float, b: bool) -> void:
	var c := Color("ffd23d")
	P(ci, [[-90, 104], [-70, 58], [-22, 46], [22, 46], [70, 58], [90, 104]], Color("16142a"))                       # suit
	P(ci, [[-24, 46], [24, 46], [0, 100]], Color("f3ecd8"), 4.0)
	P(ci, [[-7, 52], [7, 52], [11, 90], [0, 102], [-11, 90]], Color("ff2e4d"), 3.0)
	P(ci, [[-70, 58], [-22, 46], [-2, 100], [-30, 104]], Color("221f3e"), 4.0, true)
	P(ci, [[-12, 30], [12, 30], [14, 50], [-14, 50]], Color("55597a"))
	P(ci, [[-64, -78], [64, -78], [70, -70], [66, 30], [58, 38], [-58, 38], [-66, 30], [-70, -70]], Color("3a3b58"))   # terminal head
	P(ci, [[-54, -64], [54, -64], [52, 22], [-52, 22]], Color("120f05"), 4.0)
	for i in 9: ci.draw_line(Vector2(-52, -60 + i * 9.5), Vector2(52, -60 + i * 9.5), Color(c, 0.07), 3.0)
	if b: N(ci, [[-34, -28], [-12, -28]], c, 5.0); N(ci, [[12, -28], [34, -28]], c, 5.0)
	else:
		for x in [-23.0, 23.0]:
			N(ci, [[x - 10, -40], [x + 10, -40], [x + 10, -20], [x - 10, -20], [x - 10, -41]], c, 4.0)
			ci.draw_rect(Rect2(x - 3 + sin(t) * 3, -33, 6, 6), c)
	if mo > 0.05:
		var pts := []
		for i in 15: pts.append([-35 + i * 5, 3 + sin(t * 40.0 + i * 1.9) * 9.0 * mo])
		N(ci, pts, c, 3.0)
	else: N(ci, [[-30, 4], [30, 4]], c, 4.0)
	for i in 4: ci.draw_circle(Vector2(30 + i * 9, 30), 2.6, [Color("4dff9a"), c, Color("ff5240"), K][(i + int(t * 3.0)) % 4])
	L(ci, [[0, -78], [6, -94]], K, 6.0); E(ci, 6, -95, 5, 5, Color("ff2e4d") if fmod(t, 1.0) < 0.5 else Color("5a1024"), 3.0)

static func _handler(ci: CanvasItem, t: float, mo: float, b: bool) -> void:
	var sk := Color("c98d6a")
	P(ci, [[-70, -20], [-66, -70], [-30, -94], [30, -94], [66, -70], [72, -10], [64, 40], [-62, 40]], Color("5a2a4a"))    # hair
	P(ci, [[-88, 104], [-68, 66], [-20, 52], [20, 52], [68, 66], [88, 104]], Color("d9822e"))
	P(ci, [[-20, 52], [20, 52], [6, 104], [-6, 104]], Color("f3ecd8"), 4.0)
	P(ci, [[-14, 30], [14, 30], [18, 58], [0, 70], [-18, 58]], sk.darkened(0.2))
	P(ci, [[-46, -34], [-34, -62], [34, -62], [46, -34], [42, 16], [18, 44], [-18, 44], [-42, 16]], sk)
	P(ci, [[-50, -30], [-46, -70], [0, -80], [48, -70], [52, -28], [36, -50], [6, -46], [-14, -56], [-34, -46]], Color("7a3a62"), 4.0)
	E(ci, 34, -84, 22, 17, Color("7a3a62")); L(ci, [[14, -98], [54, -70]], Color("ffd23d"), 5.0)                       # bun with a pencil
	for x in [-20.0, 20.0]:
		E(ci, x, 3, 13, 6, Color("8a5a5a"), 0.0)                                                                       # bags under the eyes
		eye(ci, x, -10, 12, b, 0.52, Color("4a6a3a"), look_at(t), sk.darkened(0.12))
		L(ci, [[x - 12, 7], [x, 11], [x + 12, 7]], sk.darkened(0.4), 2.5)
	L(ci, [[-34, -30], [-12, -27]], K, 5.0); L(ci, [[34, -34], [12, -30]], K, 5.0)
	L(ci, [[2, -4], [6, 10], [-2, 12]], K, 3.5)
	mouth(ci, 0, 25, 13, mo, 4.0)
	P(ci, [[-54, -20], [-46, -22], [-44, 8], [-54, 8]], Color("2a2f55"), 4.0)                                            # headset
	N(ci, [[-49, 8], [-44, 28], [-20, 33]], Color("28e6ff"), 3.0)
	P(ci, [[44, 70], [80, 70], [76, 104], [48, 104]], Color("f3ecd8"), 4.0); L(ci, [[80, 78], [92, 82], [78, 96]], K, 5.0)   # coffee
	Ui.text(ci, Vector2(44, 74), "10%", 17, Color("ff2e4d"), {"title": true, "w": 34.0, "al": 1})
	for i in 2: L(ci, [[56 + i * 12, 62], [60 + i * 12 + sin(t * 2.0 + i) * 3, 52], [55 + i * 12, 42]], Color(1, 1, 1, 0.45), 3.0)

static func _mags(ci: CanvasItem, t: float, mo: float, b: bool) -> void:
	var sk := Color("a8683f")
	P(ci, [[-98, 104], [-86, 58], [-30, 44], [30, 44], [86, 58], [98, 104]], Color("3a4a6a"))
	P(ci, [[-46, 104], [-40, 62], [40, 62], [46, 104]], Color("ff9a2e"), 4.0)                                            # apron
	N(ci, [[-40, 76], [40, 76]], Color("ffd23d"))
	P(ci, [[-22, 28], [22, 28], [26, 56], [-26, 56]], sk.darkened(0.2))
	P(ci, [[-52, -30], [-40, -60], [40, -60], [52, -30], [50, 14], [30, 44], [-30, 44], [-50, 14]], sk)
	P(ci, [[-54, -40], [-60, -60], [-40, -90], [-8, -84], [14, -98], [38, -82], [62, -62], [54, -40], [30, -52], [-28, -50]], Color("ff5240"))   # bandana
	P(ci, [[50, -56], [84, -72], [78, -50], [90, -36], [56, -42]], Color("d63a2c"), 4.0)
	for i in 6: ci.draw_circle(Vector2(-42 + i * 17, -66 - (i % 2) * 10), 4, Color("f3ecd8"))
	P(ci, [[-50, -72], [50, -72], [54, -52], [-54, -52]], Color("2a2436"), 4.0)                                          # goggles pushed up
	for x in [-24.0, 24.0]:
		E(ci, x, -62, 19, 15, Color("b8c2dc"), 4.0); E(ci, x, -62, 13, 10, Color("ff9a2e"), 3.0)
		L(ci, [[x - 7, -60], [x + 2, -69]], Color.WHITE, 3.0)
	eye(ci, -20, -14, 12, b, 0.25, Color("2e6ad9"), look_at(t, 1.0), sk); eye(ci, 20, -14, 12, b, 0.45, Color("2e6ad9"), look_at(t, 1.0), sk)
	L(ci, [[-36, -34], [-10, -27]], K, 7.0); L(ci, [[36, -36], [10, -30]], K, 7.0)
	P(ci, [[-6, -8], [6, -8], [14, 10], [-14, 10]], sk.lightened(0.08), 3.5)
	mouth(ci, 6, 26, 17, mo, 3.0)
	P(ci, [[18, 22], [52, 14], [54, 22], [20, 31]], Color("7a4a2a"), 3.5)                                                # cigar
	E(ci, 54, 18, 5, 6, Color("ff9a2e").lerp(Color("ffe08a"), 0.5 + 0.5 * sin(t * 4.0)), 3.0)
	for i in 3: ci.draw_arc(Vector2(62 + i * 7 + sin(t + i) * 4, 4 - i * 20 - fmod(t * 8.0, 12.0)), 7 + i * 3, 0.4, 4.6, 14, Color(1, 1, 1, 0.35 - i * 0.09), 4.0, true)
	L(ci, [[-34, 4], [-24, 12]], sk.darkened(0.45), 4.0); L(ci, [[-24, 2], [-34, 12]], sk.darkened(0.45), 4.0)

static func _salvage(ci: CanvasItem, t: float, mo: float, b: bool) -> void:
	var sk := Color("e0a07a")
	P(ci, [[-100, 104], [-92, 46], [-40, 30], [40, 30], [92, 46], [100, 104]], Color("4a5a2a"))
	P(ci, [[60, 40], [100, 34], [112, 104], [58, 104]], Color("8f99b0")); N(ci, [[72, 48], [80, 72], [76, 104]], Color("a8d84a"))   # metal arm
	for y in [52, 74, 94]: ci.draw_circle(Vector2(94, y), 4, K)
	P(ci, [[-50, -36], [-34, -72], [34, -72], [50, -36], [48, 20], [-48, 20]], sk)
	P(ci, [[-52, -30], [-60, -8], [-62, 30], [-44, 66], [-20, 82], [0, 92], [22, 80], [46, 64], [62, 28], [60, -8], [52, -30], [40, 2], [14, 8], [-14, 8], [-40, 2]], Color("c9c4d8"))   # beard
	for a in [[-40, 20, -34, 60], [-18, 34, -14, 76], [18, 34, 16, 76], [40, 20, 34, 58]]: L(ci, [[a[0], a[1]], [a[2], a[3]]], Color("8f8aa8"), 4.0)
	P(ci, [[-56, -42], [-50, -74], [-18, -92], [18, -92], [50, -74], [56, -42], [70, -36], [66, -28], [-62, -40]], Color("ffb02e"))   # hard hat
	P(ci, [[-9, -96], [9, -96], [11, -44], [-11, -44]], Color("e08a1a"), 3.5)
	L(ci, [[28, -80], [36, -66], [30, -56]], K, 3.0)
	eye(ci, -20, -18, 12, b, 0.2, Color("7a4a1a"), look_at(t, 2.0), sk)
	L(ci, [[-36, -34], [-8, -32]], Color("c9c4d8"), 9.0)
	P(ci, [[8, -34], [36, -34], [34, -6], [10, -6]], Color("2a2f45"), 4.0)                                                # camera eye
	E(ci, 22, -20, 9, 9, Color("ff5240"), 3.0); ci.draw_circle(Vector2(22, -20) + look_at(t, 2.0), 4, Color("ffd9c0"))
	E(ci, 0, -2, 11, 9, Color("e8705a"), 4.0)
	P(ci, [[-30, 10], [0, 4], [30, 10], [18, 20], [0, 14], [-18, 20]], Color("dedaea"), 4.0)
	mouth(ci, 0, 28, 14, mo, -2.0)

static func _unit7(ci: CanvasItem, t: float, mo: float, b: bool) -> void:
	var c := Color("8ff5ff")
	P(ci, [[-84, 104], [-76, 56], [76, 56], [84, 104]], Color("c7d2e6"))
	P(ci, [[-40, 68], [40, 68], [40, 104], [-40, 104]], Color("5a6788"), 4.0)
	L(ci, [[14, 84], [28, 84]], K, 6.0); Ui.text(ci, Vector2(-34, 72), "7B", 26, Color("ffd23d"), {"title": true})
	for y in [34, 42, 50]: P(ci, [[-16, y], [16, y], [16, y + 5], [-16, y + 5]], Color("7885a8"), 3.0)
	P(ci, [[-66, -64], [-58, -74], [58, -74], [66, -64], [66, 24], [58, 34], [-58, 34], [-66, 24]], Color("dfe8f6"))
	P(ci, [[40, -72], [58, -74], [66, -64], [66, 24], [58, 34], [44, 32]], Color("a9b7d2"), 0.0)
	P(ci, [[-54, -56], [54, -56], [54, 2], [-54, 2]], Color("0a1424"), 4.0)
	var lk := look_at(t, 3.0) * 2.0
	for x in [-26.0, 26.0]:
		if b: N(ci, [[x - 14, -27], [x + 14, -27]], c, 5.0)
		else:
			ci.draw_circle(Vector2(x, -27), 17, Color(c, 0.2)); ci.draw_circle(Vector2(x, -27), 12, c, true, -1.0, true)
			ci.draw_circle(Vector2(x, -27) + lk, 5, Color("0a1424"), true, -1.0, true)
	N(ci, [[-40, -50], [-14, -46]], c, 3.0); N(ci, [[40, -46], [14, -50]], c, 3.0)
	P(ci, [[-34, 12], [34, 12], [34, 26], [-34, 26]], Color("2a3352"), 3.5)
	for i in 8:
		var on := mo > 0.05 and absf(sin(t * 17.0 + i * 2.1)) < mo
		ci.draw_rect(Rect2(-31 + i * 8, 15, 5, 8), Color("ffd23d") if on else Color("4a5478"))
	L(ci, [[-30, -74], [-36, -94]], K, 6.0); E(ci, -36, -94, 7, 7, Color("ff5240") if fmod(t, 1.4) < 0.7 else Color("6a2020"), 3.5)
	E(ci, -70, -22, 8, 16, Color("7885a8"), 4.0); E(ci, 70, -22, 8, 16, Color("7885a8"), 4.0)
	P(ci, [[18, -78], [48, -70], [44, -58], [14, -66]], Color("ffd23d"), 3.0)                                              # unpaid sticker
	Ui.text(ci, Vector2(18, -78), "DUE", 14, K, {"title": true})
	L(ci, [[-56, 8], [-48, 20], [-52, 30]], Color("7885a8"), 3.0)

static func _variance(ci: CanvasItem, t: float, mo: float, b: bool) -> void:
	var sk := Color("8a5ac0")
	var c := Color("ff5fa8")
	P(ci, [[-60, 20], [-84, -30], [-66, -84], [-20, -100], [36, -98], [80, -66], [84, -8], [66, 40], [74, 80], [-70, 76]], Color("ff5fa8"))   # huge hair
	P(ci, [[-60, -40], [-40, -84], [10, -94], [-20, -64], [-34, -20]], Color("ff9ac8"), 0.0)
	P(ci, [[50, -70], [76, -30], [60, 20], [66, 66], [52, 60], [44, 0]], Color("c4307a"), 0.0)
	P(ci, [[-78, 104], [-56, 68], [-18, 56], [18, 56], [56, 68], [78, 104]], Color("2a1040"))
	P(ci, [[-18, 56], [18, 56], [0, 96]], sk, 4.0)
	P(ci, [[-11, 30], [11, 30], [15, 60], [-15, 60]], sk.darkened(0.2))
	N(ci, [[-26, 58], [0, 72], [26, 58]], Color("ffd23d"), 4.0)
	P(ci, [[-40, -40], [-28, -60], [28, -60], [40, -40], [36, 6], [12, 40], [-12, 40], [-36, 6]], sk)
	P(ci, [[-46, -28], [-34, -66], [6, -72], [40, -60], [44, -30], [10, -48], [-16, -44]], Color("ff5fa8"), 4.0)
	P(ci, [[-58, -40], [56, -52], [62, -38], [-54, -24]], Color(0.3, 1.0, 0.6, 0.75), 4.0)                                  # card dealer's visor
	N(ci, [[-54, -26], [60, -39]], Color("4dff9a"), 3.0)
	for x in [-17.0, 17.0]:
		eye(ci, x, -8, 11, b, 0.4, Color("ffd23d"), look_at(t, 4.0), Color("e0408a"))
		L(ci, [[x + signf(x) * 9, -13], [x + signf(x) * 20, -21]], K, 4.5)
	L(ci, [[2, 0], [5, 10], [0, 12]], sk.darkened(0.5), 3.0)
	if mo > 0.08: E(ci, 0, 24, 11, 3 + 9 * mo, Color("5a1024"), 5.0); ci.draw_arc(Vector2(0, 24), 11, 0, TAU, 20, Color("ff2e4d"), 3.5, true)
	else: P(ci, [[-13, 23], [-4, 18], [0, 20], [4, 18], [15, 21], [2, 30]], Color("ff2e4d"), 3.0)
	ci.draw_circle(Vector2(20, 14), 2.6, K)
	for x in [-42.0, 42.0]:                                                                                                 # dice earrings
		var y := 24.0 + sin(t * 2.0 + x) * 2.0
		L(ci, [[x, 0], [x, y - 8]], Color("ffd23d"), 2.5)
		P(ci, [[x - 8, y - 8], [x + 8, y - 8], [x + 8, y + 8], [x - 8, y + 8]], Color("f3ecd8"), 3.0)
		for d in [[-3, -3], [3, 3], [0, 0]]: ci.draw_circle(Vector2(x + d[0], y + d[1]), 1.8, c)

static func _olm(ci: CanvasItem, t: float, mo: float, b: bool) -> void:
	var sk := Color("e8b8b0")
	P(ci, [[-84, 104], [-70, 60], [70, 60], [84, 104]], Color("6a5a3a"))
	P(ci, [[-26, 56], [26, 56], [0, 96]], Color("f3ecd8"), 4.0); P(ci, [[-8, 62], [8, 62], [11, 96], [0, 106], [-11, 96]], Color("ff7a3c"), 3.0)
	P(ci, [[-60, -14], [-52, -60], [-22, -84], [22, -84], [52, -60], [60, -14], [58, 34], [34, 62], [-34, 62], [-58, 34]], Color("5a4a5e"))   # mole
	P(ci, [[-40, 6], [40, 6], [36, 46], [18, 58], [-18, 58], [-36, 46]], Color("8a7488"), 0.0)
	E(ci, -54, -52, 13, 13, Color("5a4a5e")); E(ci, 54, -52, 13, 13, Color("5a4a5e")); E(ci, -54, -52, 6, 6, sk, 0.0); E(ci, 54, -52, 6, 6, sk, 0.0)
	for x in [-24.0, 24.0]:                                                                                                  # bottle-bottom glasses
		E(ci, x, -20, 24, 23, Color("c9f0ff"), 5.0)
		if b: L(ci, [[x - 8, -18], [x + 8, -18]], K, 5.0)
		else: ci.draw_circle(Vector2(x, -20) + look_at(t, 0.5) * 1.6, 4.5, K, true, -1.0, true)
		ci.draw_arc(Vector2(x, -20), 17, 0, TAU, 24, Color(1, 1, 1, 0.7), 2.5, true)
		L(ci, [[x - 14, -26], [x - 6, -34]], Color.WHITE, 4.0)
	L(ci, [[-3, -22], [3, -22]], K, 5.0)
	var n := sin(t * 5.0) * 1.2
	for i in 8:                                                                                                              # star nose
		var a := TAU * i / 8.0 + n * 0.05
		L(ci, [[0, 14 + n], [cos(a) * 19, 14 + n + sin(a) * 14]], K, 11.0)
	for i in 8:
		var a := TAU * i / 8.0 + n * 0.05
		L(ci, [[0, 14 + n], [cos(a) * 18, 14 + n + sin(a) * 13]], sk, 6.0)
	E(ci, 0, 14 + n, 9, 8, Color("ff9a9a"), 3.0)
	mouth(ci, 0, 43, 13, mo, 2.0, false)
	P(ci, [[-7, 40], [7, 40], [6, 50 + 4 * mo], [-6, 50 + 4 * mo]], Color("fffdf2"), 3.0); L(ci, [[0, 40], [0, 49]], K, 2.0)
	P(ci, [[-34, -78], [34, -78], [40, -64], [-40, -64]], Color("ff7a3c"), 4.0)                                              # clerk's cap
	E(ci, 0, -92, 13, 13, Color("ffe9a0"), 4.0); Ui.neon(ci, PackedVector2Array([Vector2(-6, -92), Vector2(6, -92)]), Color("ffd23d"), 5.0)
	L(ci, [[56, 30], [74, 10]], K, 9.0); L(ci, [[56, 30], [74, 10]], Color("ffd23d"), 4.0)

static func _discount(ci: CanvasItem, t: float, mo: float, b: bool) -> void:
	var c := Color("ffc24d")
	P(ci, [[-98, 104], [-80, 40], [-62, -30], [-44, -76], [0, -100], [44, -76], [62, -30], [80, 40], [98, 104]], Color("7a2a1a"))      # hood
	P(ci, [[0, -100], [44, -76], [62, -30], [80, 40], [98, 104], [60, 104], [50, 20], [40, -40]], Color("521a14"), 0.0)
	P(ci, [[-42, 40], [-46, -30], [-26, -66], [26, -66], [46, -30], [42, 40], [0, 62]], Color("0c0710"))
	N(ci, [[-46, -28], [-26, -65], [26, -65], [46, -28]], c, 3.0)
	P(ci, [[-36, -30], [-20, -48], [20, -48], [36, -30], [32, 20], [14, 44], [-14, 44], [-32, 20]], Color("6a6f58"))                    # gas mask
	for x in [-17.0, 17.0]:
		E(ci, x, -18, 15, 15, Color("2a2416"), 4.0)
		E(ci, x, -18, 11, 11 if not b else 2, c, 0.0)
		ci.draw_circle(Vector2(x, -18), 18, Color(c, 0.12))
		if not b: L(ci, [[x - 5, -20], [x, -26]], Color.WHITE, 3.0)
	E(ci, 0, 24, 18, 16, Color("3c4030"), 4.0)
	for i in 3: L(ci, [[-9, 17 + i * 7], [9, 17 + i * 7]], Color("9aa080").lerp(c, mo), 3.5)
	for s in [-1, 1]:
		L(ci, [[18 * s, 28], [40 * s, 44], [36 * s, 78], [20 * s, 104]], K, 15.0); L(ci, [[18 * s, 28], [40 * s, 44], [36 * s, 78], [20 * s, 104]], Color("8a8f70"), 8.0)
	P(ci, [[-20, -62], [18, -66], [20, -54], [-18, -50]], Color("ff2e4d"), 3.0); Ui.text(ci, Vector2(-17, -67), "-30%", 14, Color.WHITE, {"title": true})
	L(ci, [[58, 20], [70, 44]], Color("ffd23d"), 3.0)                                                                                     # price tag
	P(ci, [[60, 44], [82, 44], [84, 74], [58, 74]], Color("f3ecd8"), 3.5); Ui.text(ci, Vector2(58, 48), "SALE", 13, Color("ff2e4d"), {"title": true, "w": 26.0, "al": 1})
	for i in 3: ci.draw_circle(Vector2(-60 + i * 9, 80 + (i % 2) * 6), 4, c)

static func _captcha(ci: CanvasItem, t: float, mo: float, b: bool) -> void:
	var c := Color("4dff9a")
	P(ci, [[-80, 104], [-62, 66], [62, 66], [80, 104]], Color("0f2a20")); N(ci, [[-60, 104], [-48, 78], [48, 78], [60, 104]], c)
	P(ci, [[-10, 54], [10, 54], [12, 70], [-12, 70]], Color("2a5a48"))
	var cols := [Color("3a6a8a"), Color("d9a27c"), Color("6a8a3a"), Color("d9a27c"), Color("e0b088"), Color("d9a27c"), Color("4a4a6a"), Color("c98d6a"), Color("8a4a3a")]
	for i in 9:                                                                                                                              # the face is a grid of tiles
		var x := -64.0 + (i % 3) * 44.0
		var y := -84.0 + (i / 3) * 46.0
		var jx := 0.0
		if int(t * 1.3) % 9 == i and fmod(t * 1.3, 1.0) < 0.25: jx = 5.0
		P(ci, [[x + jx, y], [x + 40 + jx, y], [x + 40 + jx, y + 42], [x + jx, y + 42]], cols[i], 4.0)
	eye(ci, -44, -16, 13, b, 0.0, Color("28e6ff"), look_at(t, 1.5) * 1.3)
	eye(ci, 44, -16, 13, b, 0.0, Color("ff9a2e"), -look_at(t, 1.5) * 1.3)
	L(ci, [[0, -30], [6, -4], [-6, -2]], K, 4.0)
	mouth(ci, 0, 28, 14, mo, -4.0)
	P(ci, [[-8, -80], [8, -80], [8, -46], [-8, -46]], K, 0.0)                                                                                # traffic light
	for i in 3: ci.draw_circle(Vector2(0, -74 + i * 11), 4.2, [Color("ff5240"), Color("ffd23d"), c][i] if int(t) % 3 == i else Color("2a2f3a"))
	L(ci, [[-60, -58], [-50, -72], [-40, -56], [-30, -70]], Color("9ad0ff"), 4.0)
	P(ci, [[24, 24], [54, 24], [54, 44], [24, 44]], Color("8a4a3a"), 0.0); L(ci, [[26, 34], [52, 34]], Color("5a2a20"), 3.0); L(ci, [[38, 24], [38, 34]], Color("5a2a20"), 3.0)
	E(ci, -44, 30, 13, 13, Color("e0b0ff"), 3.0); L(ci, [[-53, 30], [-35, 30]], K, 3.0)
	N(ci, [[-68, -40], [-22, -40], [-22, 6], [-68, 6], [-68, -41]], c if fmod(t, 2.0) < 1.4 else Color("28e6ff"), 4.0)                    # selected square
	E(ci, -66, -38, 10, 10, c, 3.5); L(ci, [[-71, -38], [-67, -33], [-60, -43]], K, 4.0)

static func _halfcent(ci: CanvasItem, t: float, mo: float, b: bool) -> void:
	var sk := Color("7fc8d8")
	var c := Color("c45cff")
	P(ci, [[-80, 104], [-62, 62], [-10, 50], [0, 50], [0, 104]], Color("241a3a"))
	P(ci, [[-12, 52], [0, 56], [0, 74], [-26, 62]], Color("ff2e88"), 3.0)                                                                    # half a bow tie
	P(ci, [[-14, 28], [0, 30], [0, 54], [-16, 54]], sk.darkened(0.25))
	P(ci, [[-46, -30], [-36, -60], [0, -68], [0, 42], [-18, 40], [-42, 14]], sk)
	P(ci, [[-50, -28], [-52, -66], [-26, -90], [0, -92], [0, -56], [-28, -48]], Color("f3ecd8"), 4.0)
	eye(ci, -20, -12, 12, b, 0.3, c, look_at(t, 2.5), sk.darkened(0.15)); L(ci, [[-34, -30], [-10, -33]], K, 5.0)
	if mo > 0.08: P(ci, [[-14, 22 - 3 * mo], [0, 18 - 3 * mo], [0, 26 + 12 * mo], [-10, 24 + 9 * mo]], Color("5a1024"), 3.5)
	else: L(ci, [[-16, 22], [0, 25]], K, 5.0)
	var rng := RandomNumberGenerator.new()                                                                                                    # the other half: loose pixels
	rng.seed = 5
	for i in 58:
		var y := rng.randf_range(-88, 100)
		var wmax := 52.0 if y < 42 else 80.0
		var u := rng.randf()
		var x := 4.0 + u * u * wmax + sin(t * 1.4 + i) * 3.0 * u + fmod(t * 5.0 + i * 3.0, 16.0) * u
		var s := 11.0 * (1.15 - u)
		var k: Color = [sk, c, Color("28e6ff"), Color("f3ecd8")][rng.randi() % 4] if y > -50 else Color("f3ecd8")
		ci.draw_rect(Rect2(x - 1.5, y - 1.5, s + 3, s + 3), K)
		ci.draw_rect(Rect2(x, y, s, s), k)
	N(ci, [[1, -96], [1, 104]], c, 3.0)
	if fmod(t, 2.7) < 0.09: ci.draw_rect(Rect2(-60, -20, 124, 9), Color(c, 0.6))

static func _overhead(ci: CanvasItem, t: float, mo: float, b: bool) -> void:
	var sk := Color("e07a5a")
	P(ci, [[-100, 104], [-94, 50], [-36, 40], [36, 40], [94, 50], [100, 104]], Color("3a4a2a"))
	P(ci, [[-100, 54], [-92, 42], [-52, 40], [-50, 56]], Color("ffd23d"), 4.0, true)
	for i in 5: L(ci, [[-94 + i * 10, 56], [-94 + i * 10, 70]], Color("ffd23d"), 4.0); L(ci, [[54 + i * 10, 56], [54 + i * 10, 70]], Color("ffd23d"), 4.0)
	for i in 8: P(ci, [[-72 + (i % 4) * 13, 78 + (i / 4) * 13], [-62 + (i % 4) * 13, 78 + (i / 4) * 13], [-62 + (i % 4) * 13, 88 + (i / 4) * 13], [-72 + (i % 4) * 13, 88 + (i / 4) * 13]], [Color("ff5240"), Color("28e6ff"), Color("ffd23d"), Color("c45cff")][(i * 3) % 4], 2.0)
	P(ci, [[-44, -30], [44, -30], [58, 20], [44, 52], [-44, 52], [-58, 20]], sk)                                                              # all jaw
	L(ci, [[-10, 48], [0, 42], [10, 48]], sk.darkened(0.4), 4.0)
	P(ci, [[-60, -34], [-72, -74], [-30, -98], [30, -98], [72, -74], [60, -34]], Color("4a5a34"))                                               # cap
	P(ci, [[-60, -44], [60, -44], [66, -28], [40, -20], [-40, -20], [-66, -28]], Color("17142b"), 4.0)
	Ui.ink_poly(ci, Ui.burst(Vector2(0, -68), 17, 17, 5, 0.45, 2), Color("ffd23d"), 3.0)
	for x in [-20.0, 20.0]:
		E(ci, x, -6, 15, 12, Color("17142b"), 3.0)
		N(ci, [[x - 7, -6], [x + 7, -6]] if not b else [[x - 2, -6], [x + 2, -6]], Color("ff5240"), 4.0)
	P(ci, [[-34, 14], [0, 8], [34, 14], [30, 24], [0, 18], [-30, 24]], Color("5a3a2a"), 4.0)                                                   # moustache
	mouth(ci, 0, 32, 20, mo, 4.0)
	E(ci, 0, 6, 9, 7, sk.lightened(0.1), 3.5)
	L(ci, [[34, -2], [46, 18]], sk.darkened(0.45), 4.0)

static func _escrow(ci: CanvasItem, t: float, mo: float, b: bool) -> void:
	var sk := Color("d6d0ee")
	var c := Color("b06bff")
	P(ci, [[-104, 30], [-70, 40], [-30, 52], [30, 52], [70, 40], [104, 30], [92, 104], [-92, 104]], Color("2a1746"))
	P(ci, [[-84, 0], [-60, 10], [-22, 56], [-44, 78]], Color("5a2a90"), 4.0, true)                                                                 # high collar
	N(ci, [[-80, 4], [-60, 14], [-24, 56]], c); N(ci, [[80, 4], [60, 14], [24, 56]], c)
	P(ci, [[-30, -44], [30, -44], [36, 0], [16, 50], [0, 58], [-16, 50], [-36, 0]], sk)
	P(ci, [[14, -44], [30, -44], [36, 0], [16, 50], [6, 54], [22, 0]], Color("a89ccc"), 0.0)
	P(ci, [[-46, -36], [-40, -98], [40, -98], [46, -36]], Color("17102a")); P(ci, [[-64, -42], [64, -42], [58, -32], [-58, -32]], Color("17102a"), 4.0)   # top hat
	P(ci, [[-45, -56], [45, -56], [46, -44], [-46, -44]], c, 3.0); Ui.icon(ci, "lock", Vector2(0, -72), 13, Color("ffd23d"))
	eye(ci, -15, -12, 9, b, 0.45, c, look_at(t, 0.2), sk.darkened(0.2)); eye(ci, 16, -12, 11, b, 0.1, c, look_at(t, 0.2), sk)
	ci.draw_arc(Vector2(16, -12), 16, 0, TAU, 26, Color("ffd23d"), 4.0, true); L(ci, [[30, -4], [38, 24], [34, 58]], Color("ffd23d"), 2.5)
	L(ci, [[-28, -26], [-6, -20]], K, 5.0); L(ci, [[4, -28], [30, -32]], K, 5.0)
	L(ci, [[0, -12], [8, 14], [-3, 16]], K, 4.0)
	mouth(ci, 0, 32, 13, mo, -3.0)
	L(ci, [[-3, 22], [-20, 19], [-32, 8]], Color("17102a"), 4.5); L(ci, [[3, 22], [20, 19], [32, 8]], Color("17102a"), 4.5)
	P(ci, [[-6, 48], [6, 48], [0, 70]], Color("17102a"), 3.0)
	for i in 3: E(ci, 60, 66 + i * 14, 8, 6, Color("ffd23d"), 3.0)

static func _quota(ci: CanvasItem, t: float, mo: float, b: bool) -> void:
	var c := Color("ff7a1e")
	P(ci, [[-104, 104], [-96, 40], [-40, 28], [40, 28], [96, 40], [104, 104]], Color("5a3020"))
	for i in 3: P(ci, [[-92 + i * 18, 46], [-82 + i * 18, 44], [-88 + i * 18, 72], [-98 + i * 18, 74]], Color("ffd23d") if i % 2 == 0 else K, 0.0)
	P(ci, [[-48, -34], [-34, -66], [34, -66], [48, -34], [46, 6], [-46, 6]], Color("c98d6a"))
	P(ci, [[-54, 0], [54, 0], [62, 30], [40, 60], [-40, 60], [-62, 30]], Color("8f99b0"))                                                            # excavator jaw
	var o := 12.0 * mo
	for i in 6: P(ci, [[-42 + i * 15, 12 - o * 0.3], [-30 + i * 15, 12 - o * 0.3], [-36 + i * 15, 27 - o * 0.3]], Color("f3ecd8"), 3.0)
	for i in 5: P(ci, [[-34 + i * 15, 44 + o * 0.4], [-22 + i * 15, 44 + o * 0.4], [-28 + i * 15, 29 + o * 0.4]], Color("f3ecd8"), 3.0)
	for x in [-52.0, 52.0]: E(ci, x, 14, 9, 9, Color("5a6788"), 4.0); ci.draw_circle(Vector2(x, 14), 3, K)
	P(ci, [[-58, -40], [-50, -72], [-22, -90], [22, -90], [50, -72], [58, -40], [48, -34], [-48, -34]], Color("ff7a1e"))                                  # helmet with lamp
	E(ci, 0, -64, 16, 16, Color("3a3040"), 4.0); E(ci, 0, -64, 11, 11, Color("fff2b0"), 0.0); ci.draw_circle(Vector2(0, -64), 26, Color(1, 0.95, 0.6, 0.15 + 0.05 * sin(t * 9.0)))
	eye(ci, -19, -16, 11, b, 0.42, Color("ff5240"), look_at(t, 3.3), Color("a86a4a"))
	P(ci, [[4, -30], [40, -32], [38, -2], [8, -2]], Color("3a3040"), 4.0)
	Ui.text(ci, Vector2(4, -29), "%02d" % (99 - int(t * 0.7) % 100), 24, c, {"title": true, "w": 34.0, "al": 1})                                           # quota counter in the eye
	L(ci, [[-36, -33], [-6, -24]], K, 7.0)
	P(ci, [[-88, 40], [-74, 40], [-74, -40], [-88, -40]], Color("5a6788"), 4.0)
	for i in 3: ci.draw_circle(Vector2(-81 + sin(t + i) * 5, -52 - i * 16 - fmod(t * 12.0, 16.0)), 8 + i * 4, Color(0.7, 0.6, 0.6, 0.4 - i * 0.1), true, -1.0, true)

static func _depreciator(ci: CanvasItem, t: float, mo: float, b: bool) -> void:
	var c := Color("ff2e88")
	P(ci, [[-70, 104], [-54, 58], [0, 44], [54, 58], [70, 104]], Color("1a0a1e")); N(ci, [[-44, 104], [-32, 66], [0, 56], [32, 66], [44, 104]], c)
	for i in 4:                                                                                                                                             # falling-chart shards of a face
		var d := i * 4.0 + sin(t * 1.3 + i) * 3.0
		var x := -56.0 + i * 28.0
		P(ci, [[x, -70 + i * 9 + d], [x + 25, -62 + i * 9 + d], [x + 25, 30 + i * 5 + d], [x, 44 + i * 2 + d]], Color("2a1030").lerp(c, 0.1 + 0.1 * i), 4.0)
	N(ci, [[-56, -52], [-34, -30], [-20, -44], [6, -12], [18, -22], [52, 30]], c, 5.0)
	N(ci, [[36, 28], [53, 31], [52, 12]], c, 5.0)
	for x in [-32.0, 24.0]:
		var y := -14.0 + (8.0 if x > 0 else 0.0)
		if b: N(ci, [[x - 10, y], [x + 10, y]], Color.WHITE, 3.0)
		else: P(ci, [[x - 13, y - 5], [x + 13, y - 1], [x + 7, y + 8], [x - 9, y + 6]], Color("fff0f6"), 4.0); ci.draw_circle(Vector2(x, y + 1) + look_at(t, 1.1), 4, K)
	if mo > 0.05:
		for i in 5: ci.draw_rect(Rect2(-32 + i * 13, 28 + i * 2, 9, 3 + 16 * mo * absf(sin(t * 19.0 + i))), c)
	else: N(ci, [[-32, 28], [-8, 34], [10, 30], [30, 40]], c, 3.0)
	for i in 4:
		var u := fmod(t * 0.4 + i * 0.25, 1.0)
		Ui.text(ci, Vector2(-86 + (i % 2) * 142, -80 + u * 150), "-%d%%" % (7 + i * 13), 19, Color(c, 1.0 - u), {"title": true})

static func _auditor(ci: CanvasItem, t: float, mo: float, b: bool) -> void:
	var c := Color("ff2e4d")
	for i in 3: ci.draw_arc(Vector2(0, -9), 74 + i * 7, t * (0.3 + i * 0.2), t * (0.3 + i * 0.2) + 4.4, 44, Color(c, 0.7 - i * 0.2), 4.0, true)
	P(ci, [[-96, 104], [-70, 56], [-20, 44], [20, 44], [70, 56], [96, 104]], Color("0c0a14"))
	P(ci, [[-16, 46], [16, 46], [0, 104]], Color("eceaf6"), 4.0); P(ci, [[-5, 52], [5, 52], [8, 92], [0, 104], [-8, 92]], c, 3.0)
	P(ci, [[-52, -18], [-44, -66], [-18, -90], [18, -90], [44, -66], [52, -18], [36, 34], [12, 56], [-12, 56], [-36, 34]], Color("eceaf6"))               # porcelain mask
	P(ci, [[18, -90], [44, -66], [52, -18], [36, 34], [12, 56], [24, 20], [34, -30]], Color("aaa8c4"), 0.0)
	P(ci, [[-38, -22], [-8, -12], [-12, 2], [-34, -4]], K, 0.0, true)
	for s in [-1.0, 1.0]:
		if b: N(ci, [[-34 * s, -12], [-12 * s, -6]], c, 2.0)
		else: ci.draw_circle(Vector2(-22 * s, -9), 11, Color(c, 0.25)); ci.draw_circle(Vector2(-22 * s, -9) + look_at(t, 0.9), 5.5, c, true, -1.0, true); ci.draw_circle(Vector2(-22 * s, -9) + look_at(t, 0.9), 2.2, Color.WHITE)
	N(ci, [[0, -88], [0, -30]], c, 3.0)                                                                                                                      # the ledger line
	for i in 4: N(ci, [[-9 - i * 2, -78 + i * 13], [9 + i * 2, -78 + i * 13]], c, 2.0)
	for i in 9:                                                                                                                                              # barcode mouth
		var h := 7.0 + mo * 11.0 * absf(sin(t * 18.0 + i * 1.3))
		ci.draw_rect(Rect2(-18 + i * 4.2, 28 - h * 0.5, 2.6 if i % 3 else 1.4, h), K)
	L(ci, [[34, -50], [26, -40], [32, -34], [24, -24]], K, 2.5)

static func _unknown(ci: CanvasItem, t: float, mo: float) -> void:
	P(ci, [[-80, 104], [-60, 60], [60, 60], [80, 104]], Color("241e45")); E(ci, 0, -14, 50, 60, Color("2f2858"))
	Ui.text(ci, Vector2(-50, -66), "?", 100 + int(mo * 8.0), Color("a3abd0"), {"title": true, "w": 100.0, "al": 1})
	if fmod(t, 1.0) < 0.1: ci.draw_rect(Rect2(-60, 0, 120, 6), Color("28e6ff"))
