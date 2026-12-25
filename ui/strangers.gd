class_name Strangers
extends RefCounted
## More faces for Portraits (same pens, same local space): people met between stations. draw() returns false for an unknown id.
const K := Portraits.K

static func P(ci: CanvasItem, a: Array, col: Color, w := 5.0, m := false) -> void: Portraits.P(ci, a, col, w, m)
static func E(ci: CanvasItem, x: float, y: float, rx: float, ry: float, col: Color, w := 5.0, a0 := 0.0, a1 := TAU) -> void: Portraits.E(ci, x, y, rx, ry, col, w, a0, a1)
static func L(ci: CanvasItem, a: Array, col := K, w := 4.0) -> void: Portraits.L(ci, a, col, w)
static func N(ci: CanvasItem, a: Array, col: Color, w := 3.0) -> void: Portraits.N(ci, a, col, w)

static func draw(ci: CanvasItem, who: String, t: float, mo: float, b: bool) -> bool:
	match who:
		"inspector": _inspector(ci, t, mo, b)
		"pirate": _pirate(ci, t, mo, b)
		"widow": _widow(ci, t, mo, b)
		"courier": _courier(ci, t, mo, b)
		"joy": _joy(ci, t, mo, b)
		"lawyer": _lawyer(ci, t, mo, b)
		"sister": _sister(ci, t, mo, b)
		"snax": _snax(ci, t, mo, b)
		"gran": _gran(ci, t, mo, b)
		"doc": _doc(ci, t, mo, b)
		"goose": _goose(ci, t, mo, b)
		_: return false
	return true

static func _inspector(ci: CanvasItem, t: float, mo: float, b: bool) -> void:
	var c := Color("6fd0ff")
	var sk := Color("e6b08c")
	P(ci, [[-94, 104], [-78, 60], [-26, 46], [26, 46], [78, 60], [94, 104]], Color("20385c"))
	P(ci, [[-24, 46], [24, 46], [0, 92]], Color("dfe8f6"), 4.0)
	P(ci, [[-6, 54], [6, 54], [9, 88], [0, 98], [-9, 88]], Color("16203a"), 3.0)
	for s in [-1.0, 1.0]:                                                                    # shoulder boards
		P(ci, [[44 * s, 50], [84 * s, 62], [80 * s, 74], [42 * s, 62]], Color("ffd23d"), 3.5)
	N(ci, [[-60, 82], [-36, 82]], c, 3.0); N(ci, [[-60, 91], [-44, 91]], c, 3.0)
	P(ci, [[-26, 30], [26, 30], [24, 58], [-24, 58]], sk.darkened(0.25))
	P(ci, [[-38, -46], [38, -46], [40, 6], [30, 44], [10, 58], [-10, 58], [-30, 44], [-40, 6]], sk)
	P(ci, [[24, -46], [38, -46], [40, 6], [30, 44], [12, 56], [26, 10]], sk.darkened(0.18), 0.0)
	Portraits.eye(ci, -17, -10, 10, b, 0.5, Color("3a6a9a"), Portraits.look_at(t, 1.2), sk)
	Portraits.eye(ci, 17, -10, 10, b, 0.5, Color("3a6a9a"), Portraits.look_at(t, 1.2), sk)
	L(ci, [[-30, -24], [-8, -20]], Color("5a3a24"), 6.0); L(ci, [[30, -24], [8, -20]], Color("5a3a24"), 6.0)
	P(ci, [[-5, -8], [5, -8], [10, 16], [0, 20], [-9, 16]], sk.lightened(0.08), 3.5)
	P(ci, [[0, 20], [22, 22], [34, 32], [20, 31], [0, 28], [-20, 31], [-34, 32], [-22, 22]], Color("5a3a24"), 4.0)      # ruler-straight moustache
	Portraits.mouth(ci, 0, 40, 11, mo, 1.0)
	P(ci, [[-60, -64], [-40, -92], [40, -92], [60, -64], [46, -46], [-46, -46]], Color("20385c"))                       # cap
	P(ci, [[-46, -48], [46, -48], [54, -34], [0, -28], [-54, -34]], Color("0d1626"))
	P(ci, [[-13, -82], [13, -82], [13, -60], [0, -52], [-13, -60]], Color("ffd23d"), 3.5)
	Ui.text(ci, Vector2(-12, -83), "1", 24, K, {"title": true, "w": 24.0, "al": 1})
	N(ci, [[-46, -53], [46, -53]], c, 3.0)

static func _pirate(ci: CanvasItem, t: float, mo: float, b: bool) -> void:
	var c := Color("ff5240")
	var sk := Color("b9744e")
	P(ci, [[-98, 104], [-84, 56], [-30, 42], [30, 42], [84, 56], [98, 104]], Color("3a1420"))
	P(ci, [[-30, 42], [30, 42], [14, 104], [-14, 104]], Color("f3ecd8"), 4.0)
	for i in 4: L(ci, [[-22 + i * 2, 54 + i * 13], [22 - i * 2, 54 + i * 13]], c, 5.0)
	P(ci, [[-84, 56], [-30, 42], [-12, 104], [-50, 104]], Color("5c1c2c"), 4.0, true)
	N(ci, [[-52, 60], [-34, 104]], Color("ffd23d"), 2.5); N(ci, [[52, 60], [34, 104]], Color("ffd23d"), 2.5)
	P(ci, [[-46, -40], [46, -40], [50, 0], [38, 40], [14, 60], [-14, 60], [-38, 40], [-50, 0]], sk)
	P(ci, [[-46, 6], [-34, 16], [0, 22], [34, 16], [46, 6], [42, 40], [16, 66], [0, 78], [-16, 66], [-42, 40]], Color("2c1a24"))     # beard
	L(ci, [[-20, 50], [-26, 84]], Color("2c1a24"), 9.0); L(ci, [[20, 50], [26, 84]], Color("2c1a24"), 9.0)
	E(ci, -27, 88, 6, 6, Color("ffd23d"), 3.0); E(ci, 27, 88, 6, 6, Color("ffd23d"), 3.0)
	Portraits.mouth(ci, 0, 32, 17, maxf(mo, 0.18), -3.0)
	P(ci, [[4, 26], [10, 26], [10, 32], [4, 32]], Color("ffd23d"), 0.0)                       # gold tooth
	Portraits.eye(ci, -20, -12, 13, b, 0.1, Color("ff9a2e"), Portraits.look_at(t, 0.4), sk)
	L(ci, [[-36, -30], [-8, -24]], K, 8.0)
	L(ci, [[-46, -34], [46, -2]], K, 5.0)
	P(ci, [[6, -28], [38, -26], [36, -2], [22, 6], [8, -4]], K, 4.0)                          # patch with a percent sign
	Ui.text(ci, Vector2(6, -32), "%", 28, Color("ffd23d"), {"title": true, "w": 32.0, "al": 1})
	P(ci, [[-6, -14], [6, -14], [13, 10], [-11, 10]], sk.lightened(0.1), 4.0)
	P(ci, [[-54, -36], [-48, -72], [-20, -92], [20, -92], [48, -72], [54, -36], [0, -46]], c)  # bandana
	P(ci, [[50, -44], [84, -56], [78, -36], [92, -18], [56, -28]], c.darkened(0.2))
	for q in [[-30, -66], [-4, -76], [24, -66], [-14, -56], [10, -58]]: ci.draw_circle(Vector2(q[0], q[1]), 4.5, Color("fff3e0"), true, -1.0, true)
	ci.draw_arc(Vector2(-52, 12), 9, 0.4, TAU, 18, Color("ffd23d"), 4.0, true)

static func _widow(ci: CanvasItem, t: float, mo: float, b: bool) -> void:
	var c := Color("a8d84a")
	var sk := Color("d5cde0")
	P(ci, [[-88, 104], [-66, 58], [-20, 42], [20, 42], [66, 58], [88, 104]], Color("14121e"))
	P(ci, [[-20, 42], [20, 42], [30, 62], [0, 72], [-30, 62]], Color("2b2540"), 4.0)
	E(ci, 0, 68, 9, 11, c, 4.0); E(ci, 0, 68, 4, 6, Color("e8ffc0"), 0.0)                    # brooch
	P(ci, [[-14, 28], [14, 28], [15, 52], [-15, 52]], sk.darkened(0.25))
	P(ci, [[-46, -40], [-20, -70], [20, -70], [46, -40], [56, 34], [38, 46], [34, 0], [-34, 0], [-38, 46], [-56, 34]], Color("8d86a4"))     # silver hair
	P(ci, [[-32, -42], [32, -42], [35, -2], [24, 30], [6, 44], [-6, 44], [-24, 30], [-35, -2]], sk)
	Portraits.eye(ci, -15, -8, 10, b, 0.42, c, Portraits.look_at(t, 2.2), sk.darkened(0.15))
	Portraits.eye(ci, 15, -8, 10, b, 0.42, c, Portraits.look_at(t, 2.2), sk.darkened(0.15))
	L(ci, [[-28, -24], [-16, -29], [-6, -23]], K, 3.5); L(ci, [[28, -24], [16, -29], [6, -23]], K, 3.5)
	L(ci, [[1, -2], [5, 12], [-2, 14]], K, 3.5)
	P(ci, [[-12, 26], [-4, 22], [0, 24], [4, 22], [12, 26], [0, 33 + mo * 8.0]], Color("7a1f3c"), 3.0)
	L(ci, [[-24, 14], [-19, 22]], sk.darkened(0.3), 3.0); L(ci, [[24, 14], [19, 22]], sk.darkened(0.3), 3.0)
	P(ci, [[-70, -46], [-22, -62], [30, -66], [76, -44], [40, -36], [-34, -36]], Color("14121e"))        # hat
	P(ci, [[-34, -52], [-26, -92], [26, -94], [36, -56]], Color("1f1b2e"))
	N(ci, [[-32, -58], [34, -60]], c, 4.0)
	P(ci, [[22, -62], [34, -92], [48, -98], [44, -74], [34, -58]], c.darkened(0.35), 4.0)
	for i in 6: ci.draw_line(Vector2(-42 + i * 17, -38), Vector2(-46 + i * 18, 6), Color(K, 0.5), 1.6, true)                # veil
	for i in 6: ci.draw_line(Vector2(-42 + i * 17, 6), Vector2(-46 + i * 18, -38), Color(K, 0.5), 1.6, true)
	ci.draw_line(Vector2(-46, 6), Vector2(46, 6), Color(K, 0.7), 2.5, true)

static func _courier(ci: CanvasItem, t: float, mo: float, b: bool) -> void:
	var c := Color("ff9a2e")
	var sk := Color("f0c09c")
	var jit := sin(t * 23.0) * 0.8
	P(ci, [[-80, 104], [-66, 62], [-22, 50], [22, 50], [66, 62], [80, 104]], Color("8a4a16"))
	P(ci, [[-8, 56], [8, 56], [8, 104], [-8, 104]], c, 4.0)
	Ui.text(ci, Vector2(24, 72), "No.9", 22, Color("fff3e0"), {"title": true})
	P(ci, [[-13, 34], [13, 34], [15, 58], [-15, 58]], sk.darkened(0.2))
	E(ci, -45, 0, 11, 14, sk.darkened(0.1)); E(ci, 45, 0, 11, 14, sk.darkened(0.1))
	P(ci, [[-40, -44], [40, -44], [43, 4], [28, 38], [10, 48], [-10, 48], [-28, 38], [-43, 4]], sk)
	Portraits.eye(ci, -17 + jit, -8, 14, b, 0.0, Color("4a7a3a"), Portraits.look_at(t * 2.0, 0.9), sk)
	Portraits.eye(ci, 17 + jit, -8, 14, b, 0.0, Color("4a7a3a"), Portraits.look_at(t * 2.0, 0.9), sk)
	L(ci, [[-32, -26], [-10, -32]], Color("a0562a"), 5.0); L(ci, [[32, -26], [10, -32]], Color("a0562a"), 5.0)
	P(ci, [[-5, 4], [5, 4], [8, 14], [-7, 14]], sk.darkened(0.08), 3.0)
	for q in [[-30, 14], [-25, 21], [29, 12], [25, 22], [32, 19]]: ci.draw_circle(Vector2(q[0], q[1]), 2.6, Color("e0604a"), true, -1.0, true)
	Portraits.mouth(ci, 0, 28, 13, maxf(mo, 0.12), 4.0)
	P(ci, [[-48, -42], [-44, -76], [-18, -92], [18, -92], [44, -76], [48, -42]], c)          # cap, slightly too big
	P(ci, [[-10, -92], [18, -92], [44, -76], [48, -42], [20, -42]], c.darkened(0.18), 0.0)
	P(ci, [[-54, -44], [30, -46], [70, -34], [66, -26], [-50, -32]], Color("8a4a16"))
	P(ci, [[-24, -78], [4, -78], [4, -56], [-24, -56]], Color("c98a4a"), 3.5); L(ci, [[-10, -78], [-10, -56]], K, 3.0); L(ci, [[-24, -68], [4, -68]], K, 3.0)
	var y := fposmod(t * 26.0, 40.0)                                                             # sweat
	P(ci, [[56, -26 + y], [61, -14 + y], [56, -9 + y], [51, -14 + y]], Color("8ff5ff"), 2.5)

static func _joy(ci: CanvasItem, t: float, mo: float, b: bool) -> void:
	var c := Color("ff5fa8")
	var sk := Color("ffd8c4")
	P(ci, [[-84, 104], [-66, 60], [-20, 48], [20, 48], [66, 60], [84, 104]], Color("f6f2fb"))
	P(ci, [[-22, 48], [22, 48], [0, 80]], c, 4.0)
	P(ci, [[36, 74], [60, 74], [60, 98], [36, 98]], c, 3.5); L(ci, [[48, 79], [48, 93]], Color.WHITE, 5.0); L(ci, [[41, 86], [55, 86]], Color.WHITE, 5.0)
	P(ci, [[-60, -20], [-52, -70], [-20, -94], [20, -94], [52, -70], [60, -20], [72, 24], [50, 40], [-50, 40], [-72, 24]], Color("ffcf4a"))       # hair helmet
	P(ci, [[-12, 34], [12, 34], [14, 56], [-14, 56]], sk.darkened(0.15))
	P(ci, [[-40, -46], [40, -46], [44, 0], [32, 34], [10, 50], [-10, 50], [-32, 34], [-44, 0]], sk)
	P(ci, [[-44, -30], [-40, -62], [0, -76], [44, -60], [46, -28], [18, -50], [-14, -40]], Color("ffe07a"), 4.0)
	for s in [-1.0, 1.0]:                                                                    # eyes that never close
		E(ci, 18 * s, -10, 13, 14, Color.WHITE, 3.5)
		ci.draw_circle(Vector2(18 * s, -10), 7.0, c, true, -1.0, true)
		ci.draw_circle(Vector2(18 * s, -10), 2.0 + 0.6 * sin(t * 2.0), K, true, -1.0, true)
		for i in 3: L(ci, [[(26 + i * 3) * s, -21 + i * 5], [(32 + i * 3) * s, -27 + i * 6]], K, 3.0)
		ci.draw_circle(Vector2(31 * s, 12), 8, Color(c, 0.45), true, -1.0, true)
	var o := 6.0 + mo * 9.0
	P(ci, [[-33, 10], [0, 17], [33, 10], [24, 24 + o], [0, 30 + o], [-24, 24 + o]], Color("5a1024"), 4.5)       # far too much smile
	P(ci, [[-29, 13], [0, 19], [29, 13], [25, 21], [0, 25], [-25, 21]], Color.WHITE, 0.0)
	for i in range(-3, 4): ci.draw_line(Vector2(i * 7.5, 16), Vector2(i * 7.0, 24), Color(K, 0.55), 1.6, true)
	for i in 6: E(ci, 50 + cos(TAU * i / 6.0 + t * 0.4) * 11, -62 + sin(TAU * i / 6.0 + t * 0.4) * 11, 7, 7, Color.WHITE, 2.5)
	E(ci, 50, -62, 7, 7, Color("ffd23d"), 2.5)
	N(ci, [[-58, -8], [-56, 26], [-34, 38]], Color("8ff5ff"), 3.0); E(ci, -32, 38, 5, 4, K, 2.0)

static func _lawyer(ci: CanvasItem, t: float, mo: float, b: bool) -> void:
	var c := Color("6fb0ff")
	var sk := Color("c99a86")
	P(ci, [[-92, 104], [-74, 58], [-24, 44], [24, 44], [74, 58], [92, 104]], Color("12141f"))
	P(ci, [[-20, 46], [0, 54], [20, 46], [26, 92], [6, 84], [0, 98], [-6, 84], [-26, 92]], Color("f3f6ff"), 4.0)
	N(ci, [[-74, 104], [-60, 68]], c); N(ci, [[74, 104], [60, 68]], c)
	for s in [-1.0, 1.0]:                                                                    # wig curls
		for i in 5: E(ci, (50 + (i % 2) * 4) * s, -38 + i * 20, 15, 12, Color("e8ebf5"), 4.0)
		for i in 5: L(ci, [[(42 + (i % 2) * 4) * s, -38 + i * 20], [(58 + (i % 2) * 4) * s, -36 + i * 20]], Color("a4abc6"), 3.0)
	P(ci, [[-34, -50], [34, -50], [36, 6], [22, 40], [6, 54], [-6, 54], [-22, 40], [-36, 6]], sk)
	P(ci, [[20, -50], [34, -50], [36, 6], [22, 40], [8, 52], [24, 6]], sk.darkened(0.2), 0.0)
	P(ci, [[-52, -36], [-46, -72], [-22, -92], [22, -92], [46, -72], [52, -36], [30, -48], [0, -54], [-30, -48]], Color("e8ebf5"))
	for i in 3: L(ci, [[-34 + i * 6, -58 - i * 11], [0, -64 - i * 10], [34 - i * 6, -58 - i * 11]], Color("a4abc6"), 3.0)
	Portraits.eye(ci, -15, -12, 9, b, 0.55, c, Portraits.look_at(t, 3.1), sk)
	E(ci, 16, -12, 15, 15, Color(c, 0.35), 4.0)                                              # monocle
	Portraits.eye(ci, 16, -12, 11, b, 0.3, c, Portraits.look_at(t, 3.1), sk)
	N(ci, [[30, -6], [40, 30], [34, 70]], Color("ffd23d"), 2.0)
	L(ci, [[-28, -30], [-8, -24]], Color("8f8478"), 5.0); L(ci, [[30, -36], [8, -31]], Color("8f8478"), 5.0)
	P(ci, [[-3, -10], [6, -8], [16, 18], [2, 22], [-7, 17]], sk.lightened(0.08), 4.0)
	Portraits.mouth(ci, 0, 35, 11, mo, -2.5)

static func _sister(ci: CanvasItem, t: float, mo: float, b: bool) -> void:
	var c := Color("c45cff")
	P(ci, [[-96, 104], [-86, 50], [-62, -30], [-34, -80], [0, -98], [34, -80], [62, -30], [86, 50], [96, 104]], Color("2a1440"))
	P(ci, [[34, -80], [62, -30], [86, 50], [96, 104], [58, 104], [50, 20]], Color("1c0c2e"), 0.0)
	N(ci, [[-90, 104], [-78, 48], [-55, -28], [-30, -72], [0, -88], [30, -72], [55, -28], [78, 48], [90, 104]], c, 3.0)
	P(ci, [[-40, -26], [-22, -58], [22, -58], [40, -26], [36, 26], [14, 50], [-14, 50], [-36, 26]], Color("08050f"))
	P(ci, [[-34, 4], [34, 4], [28, 34], [10, 48], [-10, 48], [-28, 34]], Color("8a5a48"), 0.0)
	P(ci, [[-38, -24], [38, -24], [36, 6], [-36, 6]], Color("ffd23d"), 4.5)                   # till display instead of eyes
	P(ci, [[-32, -18], [32, -18], [31, 0], [-31, 0]], Color("10240e"), 0.0)
	Ui.text(ci, Vector2(-31, -23), "GIVE" if b else "%05d" % (int(t * 37.0) % 100000), 23, Color("4dff9a"), {"title": true, "w": 62.0, "al": 1})
	Portraits.mouth(ci, 0, 27, 14, mo, -3.0)
	P(ci, [[-30, 74], [30, 74], [34, 104], [-34, 104]], Color("8f99b0"), 4.5)                 # collection tin
	P(ci, [[-14, 80], [14, 80], [14, 85], [-14, 85]], K, 0.0)
	var y := 58.0 + 18.0 * fposmod(t * 0.9, 1.0)
	E(ci, 0, y, 7, 7, Color("ffd23d"), 3.0)
	for i in 3: ci.draw_arc(Vector2(0, -20), 84 + i * 6, -2.3 + sin(t + i) * 0.1, -0.85 + sin(t + i) * 0.1, 24, Color(c, 0.6 - 0.15 * i), 3.0, true)

static func _snax(ci: CanvasItem, t: float, mo: float, b: bool) -> void:
	var c := Color("4dff9a")
	P(ci, [[-72, 104], [-72, -84], [-62, -94], [62, -94], [72, -84], [72, 104]], Color("d8324a"))
	P(ci, [[48, -94], [62, -94], [72, -84], [72, 104], [52, 104]], Color("96203a"), 0.0)
	P(ci, [[-60, -84], [44, -84], [44, -62], [-60, -62]], Color("fff3e0"), 4.0)
	Ui.text(ci, Vector2(-60, -88), "SNAX-9", 26, Color("d8324a"), {"title": true, "w": 104.0, "al": 1})
	P(ci, [[-60, -54], [44, -54], [44, 6], [-60, 6]], Color("06180f"), 4.5)
	var lk := Portraits.look_at(t, 1.0) * 1.6
	for x in [-34.0, 18.0]:
		if b: N(ci, [[x - 12, -26], [x + 12, -26]], c, 5.0)
		else:
			N(ci, [[x - 12, -18], [x - 10, -32], [x + 10, -32], [x + 12, -18]], c, 4.0)
			ci.draw_circle(Vector2(x, -22) + lk, 5.5, c.lightened(0.5), true, -1.0, true)
	var w := 14.0 + 10.0 * mo
	N(ci, [[-8 - w, -8], [-8 - w * 0.5, -3 + mo * 3.0], [-8 + w * 0.5, -3 + mo * 3.0], [-8 + w, -8]], c, 3.5)
	for r in 2:                                                                                  # snacks
		for i in 4:
			var q: Color = [Color("ffc24d"), Color("6fb0ff"), Color("ff5fa8"), Color("a8d84a")][(i + r * 3) % 4]
			P(ci, [[-58 + i * 26, 18 + r * 26], [-40 + i * 26, 18 + r * 26], [-38 + i * 26, 38 + r * 26], [-60 + i * 26, 38 + r * 26]], q, 3.0)
	P(ci, [[-56, 78], [40, 78], [36, 96], [-52, 96]], Color("0d0b18"), 4.0)
	for i in 3: E(ci, 60, -40 + i * 18, 5, 5, Color("ffd23d") if int(t * 3.0) % 3 == i else Color("5a1a28"), 2.5)
	P(ci, [[55, 22], [65, 22], [65, 40], [55, 40]], K, 2.0)
	L(ci, [[-20, -94], [-30, -108]], K, 4.0)

static func _gran(ci: CanvasItem, t: float, mo: float, b: bool) -> void:
	var c := Color("ffc24d")
	var sk := Color("eebc9e")
	P(ci, [[-86, 104], [-74, 62], [-26, 48], [26, 48], [74, 62], [86, 104]], Color("7a3a78"))
	for i in 7: L(ci, [[-72 + i * 24, 70 + (i % 2) * 8], [-60 + i * 24, 78 - (i % 2) * 8]], c, 4.0)     # knitting
	for i in 7: L(ci, [[-72 + i * 24, 92 + (i % 2) * 8], [-60 + i * 24, 100 - (i % 2) * 8]], Color("ff5fa8"), 4.0)
	E(ci, 6, -86, 24, 19, Color("dfe3f2"))                                                      # bun
	L(ci, [[-24, -100], [38, -72]], Color("ff5240"), 5.0); E(ci, -25, -101, 5, 5, c, 2.5)
	P(ci, [[-54, -10], [-50, -52], [-22, -74], [22, -74], [50, -52], [54, -10], [46, 14], [-46, 14]], Color("dfe3f2"))
	P(ci, [[-38, -42], [38, -42], [43, 4], [34, 36], [12, 52], [-12, 52], [-34, 36], [-43, 4]], sk)
	L(ci, [[-36, -44], [-14, -52], [0, -46], [14, -52], [36, -44]], Color("aab0cc"), 5.0)
	for s in [-1.0, 1.0]:
		E(ci, 20 * s, -8, 19, 18, Color("e9fbff"), 5.0)
		Portraits.eye(ci, 20 * s, -8, 13, b, 0.15, Color("5a7ac0"), Portraits.look_at(t, 0.6), sk)
		N(ci, [[(20 - 11) * s, -17], [(20 - 3) * s, -21]], Color.WHITE, 1.5)
		L(ci, [[30 * s, 20], [36 * s, 27]], sk.darkened(0.3), 3.0)
		E(ci, 45 * s, 20, 5, 6, c, 3.0)
	L(ci, [[-2, -10], [2, -10]], K, 5.0)
	E(ci, 0, 12, 8, 7, sk.darkened(0.08), 3.5)
	Portraits.mouth(ci, 0, 31, 14, mo, -4.0)
	P(ci, [[58, 104], [54, 66], [64, 62], [72, 100]], Color("8f99b0"), 4.0); P(ci, [[52, 68], [66, 63], [64, 52], [50, 56]], Color("5a6788"), 4.0)     # what is in the bag

static func _doc(ci: CanvasItem, t: float, mo: float, b: bool) -> void:
	var c := Color("8ff5ff")
	var sk := Color("9a6a4c")
	P(ci, [[-88, 104], [-72, 60], [-24, 46], [24, 46], [72, 60], [88, 104]], Color("eef4fb"))
	P(ci, [[-24, 46], [24, 46], [8, 104], [-8, 104]], Color("2a3558"), 4.0)
	L(ci, [[46, 78], [66, 78]], K, 3.5); L(ci, [[50, 72], [50, 84]], Color("ff5240"), 4.0); L(ci, [[58, 72], [58, 84]], c, 4.0)
	var hair := [[-44, 10], [-74, 14], [-60, -8], [-90, -20], [-64, -32], [-84, -62], [-54, -58], [-56, -92], [-30, -74], [-14, -102], [4, -78], [28, -100], [34, -72], [64, -84], [56, -54], [88, -48], [64, -26], [88, -4], [60, 0], [70, 22], [44, 10]]
	for q in hair: q[0] += sin(t * 9.0 + q[1]) * 0.9
	P(ci, hair, Color("e8ebf5"))
	P(ci, [[-14, 30], [14, 30], [15, 54], [-15, 54]], sk.darkened(0.25))
	P(ci, [[-36, -46], [36, -46], [40, 0], [28, 34], [8, 50], [-8, 50], [-28, 34], [-40, 0]], sk)
	L(ci, [[-46, -48], [46, -48]], Color("3a2a50"), 9.0)
	for s in [-1.0, 1.0]:                                                                    # goggles pushed on the forehead, wide eyes below
		E(ci, 19 * s, -50, 16, 13, Color("3a4a78"), 4.5); E(ci, 19 * s, -50, 10, 8, c, 2.0)
		N(ci, [[13 * s, -54], [19 * s, -56]], Color.WHITE, 1.5)
	Portraits.eye(ci, -17, -10, 14, b, 0.0, Color("5ab0c0"), Vector2(sin(t * 3.1) * 3.0, 0), sk)
	Portraits.eye(ci, 17, -10, 10, b, 0.25, Color("5ab0c0"), Vector2(sin(t * 3.1 + 1.0) * 3.0, 1), sk)
	P(ci, [[-5, -2], [5, -2], [9, 13], [-8, 13]], sk.lightened(0.08), 3.5)
	Portraits.mouth(ci, 2, 30, 16, maxf(mo, 0.15), -4.0)
	L(ci, [[-30, 12], [-22, 20]], Color(K, 0.55), 4.0); L(ci, [[-24, 8], [-18, 14]], Color(K, 0.55), 4.0)     # soot
	if fmod(t, 2.3) < 0.18: N(ci, [[60, -60], [70, -74], [66, -80], [80, -96]], c, 3.0)

static func _goose(ci: CanvasItem, t: float, mo: float, b: bool) -> void:
	var c := Color("ffd9a0")
	var w := sin(t * 1.3) * 3.0
	E(ci, -4, 112, 92, 50, Color("f4f1ea"))
	P(ci, [[-70, 96], [-30, 80], [20, 92], [10, 110], [-60, 112]], Color("cfc9bd"), 4.0)
	P(ci, [[-24, 92], [-20, 40], [-16 + w, 0], [-22 + w, -30], [22 + w, -34], [24 + w, 6], [30, 48], [36, 92]], Color("f4f1ea"))
	P(ci, [[12 + w, -30], [22 + w, -34], [24 + w, 6], [30, 48], [36, 92], [22, 92], [16, 44]], Color("cfc9bd"), 0.0)
	P(ci, [[-21, 50], [31, 50], [33, 62], [-22, 62]], Color("ff5240"), 4.0)                    # tie, or collar
	P(ci, [[0, 60], [12, 60], [16, 90], [6, 98], [-2, 90]], Color("ff5240"), 3.5)
	E(ci, w, -40, 38, 32, Color("f4f1ea"))
	var o := mo * 9.0
	P(ci, [[24 + w, -44], [60 + w, -38 - o * 0.4], [84 + w, -28 - o], [56 + w, -26 - o * 0.4], [24 + w, -26]], Color("ff9a2e"), 4.5)
	P(ci, [[24 + w, -26], [56 + w, -24 + o], [74 + w, -20 + o * 1.4], [50 + w, -14 + o], [24 + w, -18]], Color("d8741a"), 4.5)
	if b: L(ci, [[2 + w, -44], [18 + w, -42]], K, 5.0)
	else:
		E(ci, 10 + w, -44, 9, 9, K, 0.0)
		ci.draw_circle(Vector2(13 + w, -47), 3.0, Color.WHITE, true, -1.0, true)
	L(ci, [[-4 + w, -60], [22 + w, -54]], K, 6.0)                                            # permanently disappointed
	E(ci, w - 2, -48, 48, 44, Color(Color("28e6ff"), 0.13), 0.0)
	ci.draw_arc(Vector2(w - 2, -48), 48, 0, TAU, 40, K, 6.0, true)
	ci.draw_arc(Vector2(w - 2, -48), 48, 0, TAU, 40, Color("28e6ff"), 2.5, true)
	N(ci, [[-34 + w, -62], [-24 + w, -80], [-8 + w, -87]], Color.WHITE, 3.0)
	P(ci, [[-30 + w, -6], [26 + w, -6], [32 + w, 8], [-36 + w, 8]], Color("8f99b0"), 4.5)
