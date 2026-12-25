class_name Rogues
## Portraits for contract work: the Founder, the convoy skipper and the rival pilots. Same local space and pens as ui/portraits.gd.
const Q := preload("res://ui/portraits.gd")
const K := Color("07060d")

static func draw(ci: CanvasItem, who: String, t: float, mo: float, b: bool) -> bool:
	match who:
		"founder": _founder(ci, t, mo, b)
		"skipper": _skipper(ci, t, mo, b)
		"chip": _chip(ci, t, mo, b)
		"vivian": _vivian(ci, t, mo, b)
		"gus": _gus(ci, t, mo, b)
		"copy": _copy(ci, t, mo, b)
		_: return false
	return true

## Old, tanned, gold teeth, captain's cap he did not earn, monocle.
static func _founder(ci: CanvasItem, t: float, mo: float, b: bool) -> void:
	var gold := Color("ffcf4a"); var skin := Color("d98a54"); var dk := Color("b0683a")
	Q.P(ci, [[-98, 104], [-84, 60], [-30, 44], [30, 44], [84, 60], [98, 104]], Color("f3ecd8"))                       # white dinner jacket
	Q.P(ci, [[-84, 60], [-30, 44], [-4, 104], [-40, 104]], Color("d9cdb4"), 4.0, true)
	Q.P(ci, [[-20, 48], [20, 48], [0, 100]], Color("3a1020"), 4.0)
	Q.P(ci, [[0, 56], [22, 46], [22, 66]], gold, 4.0, true)                                                            # bow tie
	for i in 3: Q.E(ci, 58 + i * 11, 82 - i * 2, 6, 6, [Color("ff5240"), gold, Color("4aa0ff")][i], 3.0)
	Q.P(ci, [[-46, -40], [46, -40], [50, 6], [34, 44], [12, 56], [-12, 56], [-34, 44], [-50, 6]], skin)
	Q.P(ci, [[20, -40], [46, -40], [50, 6], [34, 44], [12, 56], [28, 20]], dk, 0.0)
	for s in [-1.0, 1.0]: Q.E(ci, 50 * s, -4, 8, 13, skin, 4.0)
	Q.L(ci, [[-34, 26], [-24, 34], [-22, 44]], dk, 3.0); Q.L(ci, [[34, 26], [26, 34], [24, 44]], K, 3.0)
	Q.eye(ci, -19, -10, 12, b, 0.38, Color("3a6a4a"), Q.look_at(t, 2.0), dk)
	Q.eye(ci, 20, -10, 13, b, 0.15, Color("3a6a4a"), Q.look_at(t, 2.0), dk)
	ci.draw_arc(Vector2(20, -10), 18, 0, TAU, 30, K, 9.0, true); ci.draw_arc(Vector2(20, -10), 18, 0, TAU, 30, gold, 5.0, true)
	Q.L(ci, [[37, -4], [48, 30], [44, 66]], gold, 2.5)
	Q.L(ci, [[-36, -30], [-8, -24]], Color("f3ecd8"), 8.0); Q.L(ci, [[8, -34], [36, -38]], Color("f3ecd8"), 8.0)
	Q.P(ci, [[-7, -12], [7, -12], [12, 12], [0, 18], [-12, 12]], dk, 3.0)
	Q.P(ci, [[-30, 18], [0, 13], [30, 18], [20, 26], [0, 21], [-20, 26]], Color("f3ecd8"), 4.0)                         # moustache
	var o := 5.0 + 12.0 * mo                                                                                          # a grin, all of it gold
	Q.P(ci, [[-22, 28], [22, 28], [16, 28 + o], [-16, 28 + o]], Color("5a1024"), 3.5)
	for i in 5: Q.P(ci, [[-18 + i * 7.4, 28], [-12 + i * 7.4, 28], [-12 + i * 7.4, 28 + o * 0.42], [-18 + i * 7.4, 28 + o * 0.42]], gold, 1.0)
	Q.P(ci, [[-54, -38], [54, -38], [46, -54], [-46, -54]], Color("16142a"))                                           # cap
	Q.P(ci, [[-48, -52], [48, -52], [60, -80], [30, -96], [-30, -96], [-60, -80]], Color("f3ecd8"))
	Q.P(ci, [[-40, -40], [40, -40], [30, -28], [-30, -28]], Color("16142a"), 4.0)
	Q.N(ci, [[-46, -46], [46, -46]], gold, 4.0)
	Q.E(ci, 0, -66, 13, 13, gold, 4.0); Ui.text(ci, Vector2(-15, -81), "$", 28, Color("7a4a08"), {"title": true, "w": 30.0, "al": 1})
	var g := fmod(t * 0.7, 2.0)
	if g < 0.3: Q.N(ci, [[-10, 30 - g * 30], [-10, 34 + g * 30]], Color.WHITE, 2.0); if g < 0.3: Q.N(ci, [[-12 - g * 30, 32], [-8 + g * 30, 32]], Color.WHITE, 2.0)

static func _skipper(ci: CanvasItem, t: float, mo: float, b: bool) -> void:
	var c := Color("7dffb0"); var skin := Color("e0a884"); var dk := Color("b87a5c")
	Q.P(ci, [[-92, 104], [-76, 58], [-26, 46], [26, 46], [76, 58], [92, 104]], Color("2c5a46"))                       # cardigan
	Q.P(ci, [[-22, 46], [22, 46], [0, 88]], Color("f3ecd8"), 4.0)
	Q.N(ci, [[-60, 104], [-46, 62]], c); Q.N(ci, [[60, 104], [46, 62]], c)
	for i in 2: Q.E(ci, 0, 88 + i * 14, 4, 4, Color("d8c090"), 2.5)
	Q.P(ci, [[-48, -36], [48, -36], [52, 10], [30, 50], [-30, 50], [-52, 10]], skin)
	for s in [-1.0, 1.0]:
		Q.E(ci, 54 * s, -2, 10, 15, skin, 4.0)
		Q.P(ci, [[40 * s, -34], [58 * s, -28], [58 * s, -14], [44 * s, -10]], Color("e8e4f0"), 4.0)                     # last hair standing
	Q.eye(ci, -20, -4, 13, b, 0.2, Color("4a6a9a"), Q.look_at(t, 1.0), dk); Q.eye(ci, 20, -4, 13, b, 0.2, Color("4a6a9a"), Q.look_at(t, 1.0), dk)
	for s in [-1.0, 1.0]: ci.draw_arc(Vector2(20 * s, -4), 19, 0, TAU, 28, K, 5.0, true)
	Q.L(ci, [[-3, -6], [3, -6]], K, 4.0)
	Q.L(ci, [[-34, -28], [-10, -34]], Color("e8e4f0"), 7.0); Q.L(ci, [[34, -28], [10, -34]], Color("e8e4f0"), 7.0)        # worried brows
	Q.E(ci, 0, 14, 10, 9, dk, 4.0)
	Q.mouth(ci, 0, 32, 15, mo, 4.0)
	Q.P(ci, [[-56, -34], [56, -34], [50, -54], [-50, -54]], Color("35647e"))                                           # cap: "3 DAYS"
	Q.P(ci, [[-48, -52], [48, -52], [40, -86], [-40, -86]], Color("b8ccd6"))
	Q.P(ci, [[-46, -36], [46, -36], [38, -24], [-38, -24]], Color("22405a"), 4.0)
	Ui.text(ci, Vector2(-45, -84), "3 DAYS", 27, Color("22405a"), {"title": true, "w": 90.0, "al": 1})
	if fmod(t, 5.0) < 1.6: Q.E(ci, 40, -20 + fmod(t, 5.0) * 22, 4, 6, Color("9fd8ff"), 2.5)                               # sweat

## Rival pilots share a helmet idea; everything else is money.
static func _chip(ci: CanvasItem, t: float, mo: float, b: bool) -> void:
	var c := Color("ffa83a"); var skin := Color("f0c09a"); var dk := Color("c88a64")
	Q.P(ci, [[-90, 104], [-74, 58], [-26, 46], [26, 46], [74, 58], [90, 104]], Color("f3ecd8"))                       # polo with a sweater tied on
	Q.P(ci, [[-80, 62], [-28, 44], [0, 74], [28, 44], [80, 62], [70, 78], [0, 96], [-70, 78]], Color("d0506a"), 4.0)
	Q.P(ci, [[-42, -46], [42, -46], [44, 8], [26, 48], [8, 58], [-8, 58], [-26, 48], [-44, 8]], skin)
	for s in [-1.0, 1.0]: Q.E(ci, 45 * s, 0, 8, 12, skin, 4.0)
	Q.eye(ci, -17, -8, 11, b, 0.5, Color("4aa0ff"), Vector2(0, 2), dk); Q.eye(ci, 17, -8, 11, b, 0.5, Color("4aa0ff"), Vector2(0, 2), dk)
	Q.L(ci, [[-30, -24], [-8, -28]], Color("c89030"), 6.0); Q.L(ci, [[30, -30], [8, -26]], Color("c89030"), 6.0)
	Q.P(ci, [[-3, -4], [5, -4], [9, 14], [-3, 16]], dk, 3.0)
	Q.mouth(ci, 6, 32, 15, mo, -4.0)
	Q.P(ci, [[-48, -30], [-50, -62], [-20, -92], [36, -90], [54, -58], [44, -36], [30, -58], [-6, -50], [-34, -56]], Color("f0c040"))                    # hair with its own trust fund
	Q.L(ci, [[-30, -66], [4, -78], [38, -70]], Color("c89030"), 4.0)
	Q.P(ci, [[-50, -56], [50, -60], [48, -46], [-48, -42]], Color("2a2438"), 4.0)                                       # goggles, never used
	for s in [-1.0, 1.0]: Q.E(ci, 22 * s, -53, 17, 11, Color("5a2a10"), 4.0); Q.N(ci, [[22 * s - 9, -56], [22 * s + 4, -58]], c, 2.5)
	Q.L(ci, [[30, 62], [36, 74]], K, 3.0); Ui.text(ci, Vector2(26, 72), "XL", 18, c, {"title": true})

static func _vivian(ci: CanvasItem, t: float, mo: float, b: bool) -> void:
	var c := Color("ff5a7a"); var skin := Color("a8705a"); var dk := Color("7c4a40")
	Q.P(ci, [[-60, 20], [-70, -40], [-40, -92], [40, -92], [70, -40], [60, 20], [70, 70], [-70, 70]], Color("1a1424"))      # straight black hair
	Q.P(ci, [[-84, 104], [-66, 60], [-20, 48], [20, 48], [66, 60], [84, 104]], Color("2c1830"))
	Q.P(ci, [[-66, 60], [-20, 48], [0, 92], [-30, 104]], Color("431f40"), 4.0, true)
	Q.N(ci, [[-66, 62], [-22, 50], [0, 90], [22, 50], [66, 62]], c)
	Q.P(ci, [[-38, -46], [38, -46], [42, 0], [22, 44], [6, 56], [-6, 56], [-22, 44], [-42, 0]], skin)
	Q.eye(ci, -17, -8, 12, b, 0.42, c, Q.look_at(t, 4.0), dk)
	Q.P(ci, [[4, -24], [34, -24], [36, 6], [6, 6]], Color("2b2438"), 4.0)                                              # price scanner
	ci.draw_rect(Rect2(9, -19, 22, 20), Color("3a0818"))
	var y := -18.0 + 17.0 * absf(sin(t * 2.4))
	Q.N(ci, [[9, y], [31, y]], c, 3.0)
	Q.L(ci, [[-32, -28], [-6, -22]], K, 5.0)
	Q.P(ci, [[-4, -4], [4, -4], [6, 12], [-6, 12]], dk, 0.0)
	Q.mouth(ci, 0, 30, 13, mo, 2.0)
	Q.P(ci, [[-40, -44], [-46, -70], [0, -92], [46, -70], [40, -44], [10, -60]], Color("241a34"), 4.0)
	Q.N(ci, [[-30, -64], [4, -78], [32, -66]], c, 2.0)
	Q.P(ci, [[48, 24], [82, 30], [78, 62], [44, 56]], Color("ffe08a"), 4.0)                                            # she still has the tag on
	Ui.text(ci, Vector2(46, 30), "-70%", 21, Color("8a1428"), {"title": true, "w": 36.0, "al": 1})
	Q.L(ci, [[48, 24], [40, 12]], IVORY, 2.5)
const IVORY := Color("f3ecd8")

static func _gus(ci: CanvasItem, t: float, mo: float, b: bool) -> void:
	var c := Color("ff7a3c"); var skin := Color("e8a07c"); var dk := Color("bb7050")
	Q.P(ci, [[-104, 104], [-92, 52], [-34, 38], [34, 38], [92, 52], [104, 104]], Color("d8a040"))                       # holiday shirt
	for q in [[-70, 74], [-44, 92], [56, 70], [74, 94], [34, 92]]:
		for i in 5: Q.E(ci, q[0] + cos(TAU * i / 5) * 6, q[1] + sin(TAU * i / 5) * 6, 5, 5, Color("d0406a"), 0.0)
		Q.E(ci, q[0], q[1], 3, 3, IVORY, 0.0)
	Q.P(ci, [[-24, 42], [24, 42], [0, 78]], skin, 4.0)
	Q.P(ci, [[-52, -40], [52, -40], [60, 14], [40, 50], [-40, 50], [-60, 14]], skin)
	Q.P(ci, [[-56, 6], [-40, 2], [-24, 20], [24, 20], [40, 2], [56, 6], [42, 50], [-42, 50]], Color("8a5a3a"), 4.0)         # beard
	for s in [-1.0, 1.0]: Q.E(ci, 58 * s, -4, 9, 14, skin, 4.0)
	Q.eye(ci, -20, -14, 13, b, 0.0, Color("5a8a3a"), Q.look_at(t, 5.0), dk); Q.eye(ci, 20, -14, 13, b, 0.0, Color("5a8a3a"), Q.look_at(t, 5.0), dk)
	Q.L(ci, [[-34, -36], [-10, -34]], Color("6a4028"), 8.0); Q.L(ci, [[34, -36], [10, -34]], Color("6a4028"), 8.0)
	Q.E(ci, 0, 4, 13, 11, dk, 4.0)
	Q.mouth(ci, 0, 32, 18, maxf(mo, 0.16), 0.0)
	Q.P(ci, [[-56, -38], [56, -38], [52, -74], [28, -90], [-28, -90], [-52, -74]], Color("b8203a"))                      # cap, backwards
	Q.P(ci, [[-24, -40], [24, -40], [18, -54], [-18, -54]], skin, 3.5)
	Q.N(ci, [[-50, -46], [-24, -46]], c, 3.0); Q.N(ci, [[50, -46], [24, -46]], c, 3.0)
	Q.P(ci, [[60, 40], [88, 36], [90, 50], [74, 52], [76, 76], [64, 78]], Color("ffd23d"), 4.0)                         # your drill
	Q.L(ci, [[60, 45], [44, 48]], Color("aab6d2"), 5.0)

## You, but from yesterday: the same helmet in the wrong colours, slightly torn.
static func _copy(ci: CanvasItem, t: float, mo: float, b: bool) -> void:
	var c := Color("ff4fd8")
	Q._you(ci, t, mo, b)
	Q.P(ci, [[-52, -22], [-40, -42], [40, -42], [52, -22], [46, 10], [24, 24], [-24, 24], [-46, 10]], Color("2a0a26"))
	var y := -10.0 + sin(t * 1.3) * 1.5
	Q.N(ci, [[-34, y - 5], [-20, y + 3], [20, y + 3], [34, y - 5]], c, 5.0)
	Q.N(ci, [[-72, 104], [-60, 70], [-38, 60]], c); Q.N(ci, [[72, 104], [60, 70], [38, 60]], c)
	Q.P(ci, [[-62, -52], [62, -62], [62, -48], [-62, -38]], Color("ffe08a"), 4.0)
	Ui.text(ci, Vector2(-60, -64), "COPY OF YOU (1)", 19, Color("3a1020"), {"title": true, "w": 120.0, "al": 1})
	for i in 4:                                                                                                          # torn scan lines
		var k := floorf(t * 7.0) + i * 3.0
		if fmod(k * 0.618, 1.0) < 0.4: ci.draw_rect(Rect2(-90 + fmod(k * 37.0, 60.0), -80 + fmod(k * 53.0, 170.0), 60 + fmod(k * 29.0, 60.0), 5), Color(c, 0.75))
