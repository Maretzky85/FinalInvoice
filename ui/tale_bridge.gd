class_name BridgeArt
extends RefCounted
## The night of the bridge: drawings of the first half of the intro (scenario: docs/INTRO.md). Called by TaleArt; the pens live there.
const K := TaleArt.K
const W := TaleArt.W
const H := TaleArt.H
const RED := Color("ff2e48")
const YOU := Color("e08a3c")
const MAJOR := Color("5a6274")
const GOLD := Color("ffc93c")

static func draw(c: Control, a: String, t: float) -> void:
	var r := RandomNumberGenerator.new()
	r.seed = hash("bridge")
	match a:
		"b_city": _city(c, r, t)
		"b_raid": _raid(c, r, t)
		"b_roar": _roar(c, r, t)
		"b_count": _count(c, r, t)
		"b_contract": _contract(c, t)
		"b_go": _go(c, r, t)
		"b_chase": _chase(c, r, t)
		"b_miss": _miss(c, r, t)
		"b_fall": _fall(c, r, t)
		"b_shrug": _shrug_you(c, r, t)
		"b_shrug_major": _shrug_major(c, r, t)
		"b_paid": _window(c, r, t, true)
		"b_reject": _window(c, r, t, false)
		"b_bill": _bill(c, r, t)

# ---------- things ----------
static func rain(c: Control, r: RandomNumberGenerator, t: float, n := 160, a := 0.28) -> void:
	for i in n:
		var x := r.randf() * (W + 200)
		var y := fmod(r.randf() * H + t * r.randf_range(1300, 1900), H)
		c.draw_line(Vector2(x, y), Vector2(x - 12, y + 48), Color(0.65, 0.8, 1.0, a), 2.0)

static func night(c: Control, r: RandomNumberGenerator, fire := 0.0) -> void:
	TaleArt.sky(c, Color("050716"), Color("2a2560").lerp(Color("a8283c"), fire), 0, 760)
	TaleArt.towers(c, r, 700, 90, 380, Color("0e1030"), Color("ffd27a"), 0.36)
	c.draw_rect(Rect2(0, 700, W, 380), Color("0b0f2c"))
	for i in 60:                                                                        # lights on the water
		var x := r.randf() * W
		c.draw_rect(Rect2(x, 715 + r.randf() * 60, 5, r.randf_range(30, 190)), Color(Color("ffd27a"), r.randf_range(0.05, 0.25)))

## The superbridge. broken: seconds since it was hit, negative = whole.
static func bridge(c: Control, r: RandomNumberGenerator, t: float, broken := -1.0) -> void:
	var steel := Color("3a4488")
	for x in [520.0, 1400.0]:
		var side := 1.0 if x < 900 else -1.0
		for k in 8:
			for s in [side, -side]:
				if broken >= 0.0 and s == side and k > 2: continue                      # the inner ropes are gone
				var e := Vector2(x + s * (k + 1) * 54.0, 640)
				c.draw_line(Vector2(x, 190 + k * 16), e, Color("8a9cff", 0.75), 4.0, true)
		TaleArt.box(c, x - 24, 170, 48, 640, steel, 6.0)
		c.draw_rect(Rect2(x - 12, 170, 7, 640), Color("9fb0ff"))
		c.draw_circle(Vector2(x, 160), 13, Color(RED, 0.5 + 0.5 * sin(t * 4.0)))
	if broken < 0.0: _deck(c, -20, W + 20, t)
	else:
		_deck(c, -20, 660, t)
		_deck(c, 1260, W + 20, t)
		for i in 10:
			var p := Vector2(690 + i * 60, 655) + Vector2((i - 4.5) * 34.0, -190.0 - r.randf() * 160.0) * broken + Vector2(0, 170.0 * broken * broken)
			if p.y > 960: continue
			c.draw_set_transform(p, broken * r.randf_range(-2.4, 2.4), Vector2.ONE)
			TaleArt.box(c, -34, -16, 68, 32, steel, 4.0)
			c.draw_circle(Vector2(0, -20), 6, GOLD)
			c.draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)

static func _deck(c: Control, x0: float, x1: float, t: float) -> void:
	TaleArt.box(c, x0, 640, x1 - x0, 32, Color("4a56a8"), 6.0)
	for i in int((x1 - x0) / 48.0):
		c.draw_circle(Vector2(x0 + 24 + i * 48, 634), 16, Color(GOLD, 0.18))
		c.draw_circle(Vector2(x0 + 24 + i * 48, 634), 6, Color("fff0b8"))
	if x1 - x0 > W:
		for i in 14: c.draw_rect(Rect2(fmod(i * 151.0 + t * (90.0 if i % 2 else -70.0) + 4000.0, W), 646, 22, 8), Color.WHITE if i % 2 else RED)

## His jet from the side. Your own is TaleArt.craft.
static func shark_side(c: Control, p: Vector2, s: float, dir: float) -> void:
	TaleArt.craft(c, p, s * 1.35, dir, MAJOR)
	c.draw_colored_polygon(TaleArt.pv([[80 * dir, 2], [30 * dir, 2], [36 * dir, 14], [62 * dir, 11]], p, s), RED)
	for i in 4: c.draw_colored_polygon(TaleArt.pv([[(36 + i * 11) * dir, 2], [(46 + i * 11) * dir, 2], [(41 + i * 11) * dir, 10]], p, s), GOLD)
	c.draw_circle(p + Vector2(50 * dir, -6) * s, 4.0 * s, Color.WHITE)

## His jet from the front. jaw 0..1.
static func shark(c: Control, p: Vector2, s: float, jaw: float, t: float) -> void:
	for d in [-1.0, 1.0]:
		var wing := TaleArt.pv([[90 * d, -30], [560 * d, 60], [580 * d, 90], [90 * d, 70]], p, s)
		c.draw_polyline(Ui.closed(wing), K, 18.0 * s, true)
		c.draw_colored_polygon(wing, MAJOR.darkened(0.25))
		for k in 2:
			var g := p + Vector2((270 + k * 130) * d, 84 + k * 16) * s
			c.draw_circle(g, 26 * s, K)
			c.draw_circle(g, (13 + 7 * sin(t * 60.0 + k)) * s, Color("ffe27a"))
		c.draw_circle(p + Vector2(165 * d, 10) * s, 70 * s, K)
		c.draw_circle(p + Vector2(165 * d, 10) * s, 54 * s, Color("ff8a2e"))
	var fin := TaleArt.pv([[-14, -150], [0, -330], [14, -150]], p, s)
	c.draw_polyline(Ui.closed(fin), K, 18.0 * s, true)
	c.draw_colored_polygon(fin, MAJOR)
	c.draw_circle(p, 192 * s, K, true, -1.0, true)
	c.draw_circle(p, 178 * s, MAJOR, true, -1.0, true)
	c.draw_arc(p, 158 * s, 0.1, PI - 0.1, 40, MAJOR.darkened(0.35), 40 * s, true)
	c.draw_arc(p, 164 * s, PI * 1.05, PI * 1.32, 16, MAJOR.lightened(0.45), 9 * s, true)
	for i in 14: c.draw_circle(p + Vector2.from_angle(PI + PI * (i + 0.5) / 14.0) * 168 * s, 3.5 * s, K)
	c.draw_colored_polygon(TaleArt.pv([[-90, -120], [-50, -168], [50, -168], [90, -120], [60, -92], [-60, -92]], p, s), Color("9be8ff"))
	for d in [-1.0, 1.0]:                                                               # angry eyes
		var e := TaleArt.pv([[34 * d, -36], [132 * d, -82], [126 * d, -30], [70 * d, -18]], p, s)
		c.draw_polyline(Ui.closed(e), K, 12.0 * s, true)
		c.draw_colored_polygon(e, Color("fff6d0"))
		c.draw_circle(p + Vector2(88 * d, -42) * s, 13 * s, RED)
	var open := 26.0 + 120.0 * jaw
	var top := PackedVector2Array()
	var low := PackedVector2Array()
	for i in 13:
		var u := i / 12.0 * 2.0 - 1.0
		top.append(p + Vector2(u * 156, 22 + 18 * (1.0 - u * u)) * s)
		low.append(p + Vector2(u * 156, 22 + (18 + open) * (1.0 - u * u) + 6) * s)
	var m := top.duplicate()
	for i in 11: m.append(low[11 - i])
	c.draw_polyline(Ui.closed(m), K, 20.0 * s, true)
	c.draw_colored_polygon(m, Color("5a0618"))
	c.draw_circle(p + Vector2(0, 34 + open * 0.62) * s, (12 + 34 * jaw) * s, Color("ffb03c", 0.35 + 0.6 * jaw))      # the engine is the roar
	c.draw_circle(p + Vector2(0, 34 + open * 0.62) * s, (5 + 18 * jaw) * s, Color(1, 1, 0.85, jaw))
	for i in range(1, 11):
		var len := (18.0 + 20.0 * jaw) * s
		c.draw_colored_polygon(PackedVector2Array([top[i], top[i + 1], (top[i] + top[i + 1]) * 0.5 + Vector2(0, len)]), GOLD)
		c.draw_colored_polygon(PackedVector2Array([low[i], low[i + 1], (low[i] + low[i + 1]) * 0.5 - Vector2(0, len * 0.8)]), GOLD.darkened(0.12))

## Head and shoulders in a cockpit. up 0..1 = the shrug, visor 0..1 = closed.
static func pilot(c: Control, p: Vector2, s: float, up: float, visor: float, col: Color, look := 0.0) -> void:
	var y := -70.0 * up
	var body := TaleArt.pv([[-330, 900], [-280, 190 + y], [-190, 130 + y], [-70, 120], [70, 120], [190, 130 + y], [280, 190 + y], [330, 900]], p, s)
	c.draw_polyline(Ui.closed(body), K, 22.0 * s, true)
	c.draw_colored_polygon(body, col.darkened(0.35))
	c.draw_colored_polygon(TaleArt.pv([[150, 128 + y], [190, 130 + y], [280, 190 + y], [330, 900], [230, 900]], p, s), col.darkened(0.5))
	c.draw_colored_polygon(TaleArt.pv([[-96, 122], [96, 122], [70, 210], [-70, 210]], p, s), Color("e8dcc0"))                # fur collar
	TaleArt.box(c, p.x - 232 * s, p.y + (250 + y * 0.6) * s, 92 * s, 56 * s, Color("e8dcc0"), 5.0 * s)
	Ui.text(c, p + Vector2(-232, 252 + y * 0.6) * s, "001", int(40 * s), K, {"title": true, "w": 92.0 * s, "al": 1})
	for d in [-1.0, 1.0]:
		c.draw_line(p + Vector2(120 * d, 135 + y * 0.6) * s, p + Vector2(60 * d, 900) * s, K, 26.0 * s)
		if up > 0.02: hand(c, p + Vector2(400 * d, 330 - 150 * up) * s, s, d, col)
	c.draw_circle(p, 150 * s, K, true, -1.0, true)
	c.draw_circle(p, 138 * s, col, true, -1.0, true)
	c.draw_arc(p, 118 * s, -0.5, 1.5, 24, col.darkened(0.28), 38 * s, true)                 # shade on one side, light on the other
	c.draw_arc(p, 116 * s, PI * 1.08, PI * 1.38, 14, col.lightened(0.55), 13 * s, true)
	c.draw_rect(Rect2(p + Vector2(-14, -137) * s, Vector2(28, 80) * s), Color.WHITE)
	var f := p + Vector2(look * 26, 20) * s
	c.draw_colored_polygon(oval(f, 100 * s, 72 * s), Color("e8b48c"))
	for d in [-1.0, 1.0]:
		var e := f + Vector2(38 * d + look * 14, -6) * s
		c.draw_circle(e, 17 * s, Color.WHITE)
		c.draw_circle(e + Vector2(look * 9, 0) * s, 8 * s, K)
		c.draw_line(e + Vector2(-20, -24 - 14 * up) * s, e + Vector2(20, -24 - 14 * up) * s, K, 8 * s, true)
	c.draw_line(f + Vector2(-26, 42) * s, f + Vector2(26, 42 - 5 * up) * s, K, 7 * s, true)
	if visor > 0.0:
		var h := 150.0 * visor
		var q := TaleArt.pv([[-122, -62], [122, -62], [122 - 10 * visor, -62 + h], [-122 + 10 * visor, -62 + h]], p, s)
		c.draw_colored_polygon(q, Color("1a3a6a"))
		c.draw_polyline(Ui.closed(q), K, 10.0 * s, true)
		c.draw_line(p + Vector2(-90, -40) * s, p + Vector2(-20, -40) * s, Color("9be8ff"), 9 * s * visor, true)

static func oval(p: Vector2, rx: float, ry: float) -> PackedVector2Array:
	var q := PackedVector2Array()
	for i in 40: q.append(p + Vector2(cos(TAU * i / 40.0) * rx, sin(TAU * i / 40.0) * ry))
	return q

static func hand(c: Control, p: Vector2, s: float, d: float, col: Color) -> void:
	c.draw_line(p + Vector2(-110 * d, 330) * s, p, K, 84 * s, true)
	c.draw_line(p + Vector2(-110 * d, 330) * s, p, col.darkened(0.3), 64 * s, true)
	for i in 4:
		var a := p + Vector2((16 + 0 * i) * d, 12 - i * 14) * s
		var b := p + Vector2((104 - i * 14) * d, 2 - i * 26) * s
		c.draw_line(a, b, K, 34 * s, true)
		c.draw_circle(b, 17 * s, K)
		c.draw_line(a, b, Color("cfd4e8"), 21 * s, true)
		c.draw_circle(b, 10.5 * s, Color("cfd4e8"))
	c.draw_circle(p, 44 * s, K, true, -1.0, true)
	c.draw_circle(p, 34 * s, Color("cfd4e8"), true, -1.0, true)

## The big man: helmet too small, medals made of coins, one gold tooth.
static func major(c: Control, p: Vector2, s: float, up: float, grin: float) -> void:
	var y := -60.0 * up
	var body := TaleArt.pv([[-590, 900], [-540, 170 + y], [-380, 70 + y], [-150, 90], [150, 90], [380, 70 + y], [540, 170 + y], [590, 900]], p, s)
	c.draw_polyline(Ui.closed(body), K, 24.0 * s, true)
	c.draw_colored_polygon(body, Color("3c4a3a"))
	c.draw_colored_polygon(TaleArt.pv([[330, 78 + y], [380, 70 + y], [540, 170 + y], [590, 900], [430, 900]], p, s), Color("2b362b"))
	c.draw_colored_polygon(TaleArt.pv([[-130, 90], [130, 90], [40, 420], [-40, 420]], p, s), Color("e8e4d0"))
	c.draw_colored_polygon(TaleArt.pv([[-30, 150], [30, 150], [46, 380], [0, 430], [-46, 380]], p, s), RED.darkened(0.25))
	c.draw_line(p + Vector2(0, 430) * s, p + Vector2(0, 900) * s, K, 8.0 * s)
	for d in [-1.0, 1.0]:
		c.draw_colored_polygon(TaleArt.pv([[370 * d, 66 + y], [540 * d, 160 + y], [500 * d, 190 + y], [350 * d, 100 + y]], p, s), GOLD)
		if up > 0.02: hand(c, p + Vector2(640 * d, 300 - 150 * up) * s, s * 1.25, d, Color("3c4a3a"))
	for i in 8:
		var m := p + Vector2(-420 + (i % 4) * 80, 270 + (i / 4) * 92 + y * 0.5) * s
		c.draw_circle(m, 34 * s, K)
		c.draw_circle(m, 28 * s, GOLD)
		Ui.text(c, m - Vector2(28, 26) * s, "%", int(38 * s), K, {"title": true, "w": 56.0 * s, "al": 1})
	c.draw_colored_polygon(oval(p, 226 * s, 196 * s), K)
	c.draw_colored_polygon(oval(p, 212 * s, 182 * s), Color("d8946a"))
	c.draw_colored_polygon(TaleArt.pv([[-170, -90], [-140, -210], [0, -246], [140, -210], [170, -90], [0, -120]], p, s), K)
	c.draw_colored_polygon(TaleArt.pv([[-154, -100], [-128, -200], [0, -232], [128, -200], [154, -100], [0, -132]], p, s), MAJOR)
	for d in [-1.0, 1.0]:
		c.draw_circle(p + Vector2(72 * d, -40) * s, 22 * s, Color.WHITE)
		c.draw_circle(p + Vector2(62 * d, -38) * s, 10 * s, K)
		c.draw_line(p + Vector2(34 * d, -66 - 16 * up) * s, p + Vector2(118 * d, -84 - 16 * up) * s, K, 17 * s, true)
	for d in [-1.0, 1.0]: c.draw_circle(p + Vector2(130 * d, 18) * s, 34 * s, Color("e0705a", 0.5))      # rich food
	c.draw_circle(p + Vector2(0, 6) * s, 38 * s, Color("c07a56"))
	c.draw_circle(p + Vector2(-12, -6) * s, 11 * s, Color("f0b890"))
	var w := 60.0 + 60.0 * grin
	c.draw_colored_polygon(TaleArt.pv([[-w, 74], [w, 74], [w * 0.6, 74 + 52 * grin + 8], [-w * 0.6, 74 + 52 * grin + 8]], p, s), K)
	if grin > 0.1:
		for i in 6: c.draw_rect(Rect2(p + Vector2(-w * 0.8 + i * w * 0.27, 78) * s, Vector2(w * 0.24, 26 * grin) * s), GOLD if i == 3 else Color.WHITE)
	c.draw_colored_polygon(TaleArt.pv([[0, 38], [150, 54], [186, 24], [130, 88], [0, 74], [-130, 88], [-186, 24], [-150, 54]], p, s), Color("2a1a14"))

static func canopy(c: Control, col: Color) -> void:
	for q in [[[0, 0], [170, 0], [60, 1080], [0, 1080]], [[1920, 0], [1750, 0], [1860, 1080], [1920, 1080]], [[0, 0], [1920, 0], [1920, 46], [0, 46]]]: c.draw_colored_polygon(TaleArt.pv(q), col)

# ---------- pictures ----------
static func _city(c: Control, r: RandomNumberGenerator, t: float) -> void:
	night(c, r)
	bridge(c, r, t)
	rain(c, r, t)
	if t > 4.6:                                                                         # the shadow
		var x := lerpf(2500, -900, (t - 4.6) / 2.4)
		c.draw_colored_polygon(TaleArt.pv([[-420, 40], [-60, -50], [0, -190], [60, -50], [420, 40], [60, 70], [0, 260], [-60, 70]], Vector2(x, 420), 1.9), Color(0, 0, 0.02, 0.72))

static func _raid(c: Control, r: RandomNumberGenerator, t: float) -> void:
	night(c, r, minf(1.0, t * 0.3))
	bridge(c, r, t)
	for i in 9:
		var x := fmod(300.0 + i * 260.0 + t * 330.0, W + 500.0) - 250.0
		var at := Vector2(x, 130 + (i % 3) * 92)
		if i % 4 == 1: shark_side(c, at, 1.5, 1.0)
		else: TaleArt.craft(c, at, 0.9 + 0.15 * (i % 3), 1.0, MAJOR.darkened(0.3))
		for k in 3:
			var u := fmod(t * 0.9 + k / 3.0 + i * 0.13, 1.0)
			var b := Vector2(x - 40 - 90 * u, 190 + (i % 3) * 92 + u * u * 430.0)
			c.draw_circle(b, 9, K)
			c.draw_circle(b, 5, Color("ffe27a"))
	for i in 11: TaleArt.boom(c, Vector2(r.randf() * W, r.randf_range(480, 690)), r.randf_range(80, 210), fmod(t * 0.85 + i * 0.27, 1.0), i)
	for i in 4: TaleArt.smoke(c, Vector2(200 + i * 500, 640), t + i, 1.2)
	rain(c, r, t, 100)

static func _roar(c: Control, r: RandomNumberGenerator, t: float) -> void:
	TaleArt.sky(c, Color("12061c"), Color("a8283c"))
	var u := clampf(t / 1.35, 0.0, 1.0)
	var jaw := clampf((t - 0.9) * 2.6, 0.0, 1.0)
	for i in 50:
		var a := r.randf() * TAU
		var q := fmod(r.randf() + t * 1.9, 1.0)
		c.draw_line(Vector2(960, 500) + Vector2.from_angle(a) * (150 + q * 900), Vector2(960, 500) + Vector2.from_angle(a) * (210 + q * 1250), Color(1, 0.85, 0.7, 0.5 * q), 3.0 + 7.0 * q, true)
	var j := Vector2(sin(t * 83.0), cos(t * 71.0)) * 13.0 * jaw
	shark(c, Vector2(960, lerpf(300, 440, u)) + j, lerpf(0.12, 2.5, pow(u, 3.0)) + jaw * 0.25 + maxf(0.0, t - 1.35) * 0.12, jaw, t)
	rain(c, r, t, 60, 0.4)
	if t > 1.9:                                                                         # his card
		var k := minf(1.0, (t - 1.9) * 8.0)
		c.draw_set_transform(Vector2(960, 905), -0.03, Vector2(1.0, 1.0) * lerpf(2.2, 1.0, k))
		c.draw_colored_polygon(TaleArt.pv([[-640, -72], [660, -84], [630, 78], [-660, 70]]), K)
		c.draw_colored_polygon(TaleArt.pv([[-622, -60], [640, -70], [612, 64], [-640, 58]]), GOLD)
		Ui.text(c, Vector2(-600, -62), "MAJOR DEDUCTION", 118, K, {"title": true, "w": 1200.0, "al": 1})
		c.draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)

static func _count(c: Control, r: RandomNumberGenerator, t: float) -> void:
	c.draw_rect(Rect2(0, 0, W, H), Color("04080a"))
	var bad := t > 1.7
	var col := RED if bad else Color("4dff9a")
	for i in 26:
		for k in 9: Ui.text(c, Vector2(30 + i * 74, fmod(k * 124.0 + t * r.randf_range(20, 60), H + 60) - 40), str(r.randi() % 90 + 10), 26, Color(col, r.randf_range(0.08, 0.3)))
	TaleArt.box(c, 330, 210, 1260, 420, Color("0a1014"), 16.0)
	c.draw_rect(Rect2(330, 210, 1260, 420), Color(col, 0.7), false, 7.0)
	Ui.text(c, Vector2(330, 232), "BALANCE", 52, Color(col, 0.85), {"title": true, "w": 1260.0, "al": 1})
	var s := "0"
	if bad:
		var n := int(pow(t - 1.7, 2.3) * 61403.0) + 1
		s = "-" + Ui.cr(n).replace(" CR", "").replace(" cr", "")
	if not bad or fmod(t, 0.34) < 0.27: Ui.text(c, Vector2(380, 310), s, 250, col, {"title": true, "w": 1160.0, "al": 1})

static func _contract(c: Control, t: float) -> void:
	c.draw_rect(Rect2(0, 0, W, H), Color("10141c"))
	c.draw_circle(Vector2(960, 420), 700, Color(1.0, 0.35, 0.35, 0.06 + 0.05 * sin(t * 9.0)), true, -1.0, true)
	var out := minf(1.0, floorf(t * 9.0) / 18.0)                                        # line by line, out of the printer
	var o := Vector2(620, lerpf(-640, 130, out))
	TaleArt.paper(c, o, 680, 660)
	var k := Ui.PAPER_INK
	Ui.text(c, o + Vector2(40, 26), "CONTRACT", 96, k, {"title": true, "w": 600.0})
	c.draw_line(o + Vector2(40, 146), o + Vector2(640, 146), k, 6.0)
	Ui.text(c, o + Vector2(40, 166), "Remove: 1 x MAJOR DEDUCTION", 38, k, {"w": 600.0})
	Ui.text(c, o + Vector2(40, 226), "Reason: arithmetic", 38, k)
	Ui.text(c, o + Vector2(40, 330), "PAY", 60, k, {"title": true})
	Ui.text(c, o + Vector2(190, 296), "FAT", 150, Color("0d8a4f"), {"title": true, "w": 440.0, "al": 2})
	c.draw_line(o + Vector2(40, 560), o + Vector2(420, 560), k, 4.0)
	TaleArt.box(c, 520, 0, 880, 84, Color("3a4260"), 10.0)
	if t > 2.7:                                                                         # signed, and gone
		var u := clampf((t - 2.7) / 0.8, 0.0, 1.0)
		var q := PackedVector2Array()
		for i in int(40 * u) + 2: q.append(o + Vector2(60 + i * 8, 530 + sin(i * 0.9) * 34.0 * (1.0 - i / 60.0)))
		c.draw_polyline(q, Color("1c4ac8"), 8.0, true)
		var g := q[-1] + Vector2(70, 60)
		c.draw_line(q[-1], g + Vector2(30, -90), K, 20.0, true)
		hand(c, g + Vector2(70, 20), 1.1, -1.0, YOU)

static func _go(c: Control, r: RandomNumberGenerator, t: float) -> void:
	if t < 2.55:
		TaleArt.sky(c, Color("0a0a26"), Color("6a1c3c"))
		TaleArt.towers(c, r, 760, 80, 330, Color("150f34"), Color("ffc24d"), 0.3)
		pilot(c, Vector2(960, 470), 1.5, 0.0, clampf((t - 1.1) * 4.0, 0.0, 1.0), YOU)
		canopy(c, Color("1a1d38"))
		return
	var u := t - 2.55                                                                   # one ship leaves, all other places are empty
	TaleArt.sky(c, Color("050716"), Color("8a283c"), 0, 700)
	TaleArt.towers(c, r, 640, 60, 240, Color("0e1030"), Color("ffd27a"), 0.3)
	c.draw_rect(Rect2(0, 640, W, 440), Color("12152c"))
	for i in 7:
		c.draw_rect(Rect2(90 + i * 260, 690, 190, 110), Color(GOLD, 0.55), false, 6.0)
		Ui.text(c, Vector2(90 + i * 260, 706), str(i + 1), 62, Color(GOLD, 0.45), {"title": true, "w": 190.0, "al": 1})
	var p := Vector2(445 + pow(u, 2.0) * 190.0, 720 - pow(u, 2.4) * 62.0)
	for i in 10: c.draw_circle(p - Vector2(80 + i * 34, r.randf_range(-12, 12)), 26.0 - i * 2.0, Color(Color("ffd27a").lerp(Color("6a2a5a"), i / 10.0), 0.85 - i * 0.08))
	TaleArt.craft(c, p, 1.9, 1.0, YOU)
	rain(c, r, t)

static func _chase(c: Control, r: RandomNumberGenerator, t: float) -> void:
	TaleArt.sky(c, Color("0a0618"), Color("b8303c"), 0, 900)
	for l in 3:                                                                         # the city rushes by
		var rr := RandomNumberGenerator.new()
		for i in 16:
			rr.seed = l * 100 + i
			var x := fposmod(i * 150.0 - t * (260.0 + l * 420.0), 2400.0) - 240.0
			var h := rr.randf_range(140, 330) + l * 90.0
			c.draw_rect(Rect2(x, 940 - h + l * 70, 128, h + 300), [Color("2a1238"), Color("1a0c2c"), Color("0c0718")][l])
			for w in 9:
				if rr.randf() < 0.5: c.draw_rect(Rect2(x + 16 + (w % 3) * 36, 965 - h + l * 70 + (w / 3) * 42, 18, 22), Color(GOLD, 0.35 + 0.2 * l))
	var a := Vector2(1330 + sin(t * 1.7) * 150, 330 + sin(t * 2.6) * 130)
	var b := Vector2(560 + sin(t * 1.3) * 120, 420 + sin(t * 2.6 - 0.9) * 150)
	for i in 6:
		var u := fmod(t * 2.3 + i / 6.0, 1.0)
		var p := b.lerp(a + Vector2(300, sin(i * 9.0) * 170), u)
		c.draw_line(p, p + (a - b).normalized() * 80, Color("ffe27a"), 8.0, true)
	for i in 6: TaleArt.boom(c, Vector2(fposmod(i * 410.0 - t * 500.0, W + 300), r.randf_range(560, 800)), r.randf_range(70, 170), fmod(t * 1.1 + i * 0.31, 1.0), i)
	for q in [[a, 2.0, false], [b, 1.7, true]]:
		c.draw_circle(q[0] - Vector2(100, -4) * q[1], (26 + 7 * sin(t * 50.0)) * q[1], Color("ff8a2e", 0.9))
		c.draw_circle(q[0] - Vector2(92, -4) * q[1], 13 * q[1], Color("fff0a0"))
		if q[2]: TaleArt.craft(c, q[0], q[1], 1.0, YOU)
		else: shark_side(c, q[0], q[1], 1.0)
	for i in 40:
		var x := fposmod(r.randf() * 2300 - t * r.randf_range(1800, 3000), 2300.0) - 200
		var y := r.randf() * H
		c.draw_line(Vector2(x, y), Vector2(x + 150, y - 10), Color(1, 1, 1, 0.16), 3.0)

static func _miss(c: Control, r: RandomNumberGenerator, t: float) -> void:
	night(c, r, 0.8)
	bridge(c, r, t)
	var u := clampf(t / 1.6, 0.0, 1.0)
	var p := Vector2(lerpf(-60, 950, u), lerpf(150, 610, u * u))
	for i in 22: c.draw_circle(p - Vector2(i * 30, i * 13 * (1.0 - i * 0.02)), 8 + i * 1.6, Color(1, 0.9, 0.85, 0.6 - i * 0.026))
	c.draw_set_transform(p, 0.35 + u * 0.3, Vector2.ONE)
	TaleArt.box(c, -46, -13, 84, 26, Color.WHITE, 6.0)
	c.draw_colored_polygon(TaleArt.pv([[38, -13], [72, 0], [38, 13]]), YOU)
	c.draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
	rain(c, r, t, 90)

static func _fall(c: Control, r: RandomNumberGenerator, t: float) -> void:
	night(c, r, maxf(0.35, 1.0 - t * 0.14))
	bridge(c, r, t, t)
	TaleArt.smoke(c, Vector2(860, 660), t, 1.4, Color("4a2338"))
	TaleArt.smoke(c, Vector2(1080, 660), t + 3.0, 1.2)
	for i in 7: TaleArt.boom(c, Vector2(690 + i * 90, 600 + (i % 2) * 60), 400.0 - 45.0 * absf(i - 3), (t - i * 0.14) / 1.9, i)
	for i in 12:                                                                        # splashes
		var u := (t - 1.9 - r.randf() * 1.5) / 0.9
		if u > 0.0 and u < 1.0: c.draw_line(Vector2(690 + i * 52, 850), Vector2(690 + i * 52, 850 - 170 * sin(u * PI)), Color(0.75, 0.85, 1.0, 0.7), 14.0, true)
	rain(c, r, t, 110)

static func _up(t: float) -> float: return smoothstep(1.1, 1.45, t) * (1.0 - smoothstep(2.35, 2.75, t))

static func _shrug_you(c: Control, r: RandomNumberGenerator, t: float) -> void:
	TaleArt.sky(c, Color("0a0a20"), Color("3a2440"))
	TaleArt.smoke(c, Vector2(330, 800), t, 2.0, Color("4a2c48"))
	pilot(c, Vector2(960, 440), 1.35, _up(t), clampf((t - 2.95) * 5.0, 0.0, 1.0), YOU, -1.0 + smoothstep(0.7, 1.0, t))
	canopy(c, Color("1a1d38"))
	rain(c, r, t, 70, 0.2)

static func _shrug_major(c: Control, r: RandomNumberGenerator, t: float) -> void:
	TaleArt.sky(c, Color("0a0a20"), Color("4a2030"))
	TaleArt.smoke(c, Vector2(1560, 800), t, 2.0, Color("4a2c48"))
	major(c, Vector2(960, 400), 1.12, _up(t - 0.1), smoothstep(2.3, 2.7, t))
	canopy(c, Color("2c323e"))
	rain(c, r, t, 70, 0.2)

## Billing. first: he is paid. Otherwise it is your turn.
static func _window(c: Control, r: RandomNumberGenerator, t: float, first: bool) -> void:
	c.draw_rect(Rect2(0, 0, W, H), Color("2c3a34"))
	for i in 14: c.draw_line(Vector2(i * 150, 0), Vector2(i * 150, 760), Color("26322d"), 8.0)
	c.draw_rect(Rect2(0, 760, W, 320), Color("1a211e"))
	TaleArt.box(c, 1000, 90, 640, 110, Color("101614"), 8.0)
	Ui.text(c, Vector2(1000, 108), "BILLING", 76, Color("4dff9a"), {"title": true, "w": 640.0, "al": 1})
	TaleArt.box(c, 1040, 230, 560, 400, Color("0a0f0d"), 12.0)
	if first:
		major(c, Vector2(620, 380), 0.86, 0.0, smoothstep(1.2, 1.7, t))
		TaleArt.box(c, 960, 640, 720, 44, Color("8a6a3c"), 8.0)
		var u := ease(clampf((t - 0.5) * 1.6, 0.0, 1.0), 0.4)
		var o := Vector2(lerpf(1190, 860, u), 470)
		TaleArt.box(c, o.x, o.y, 330, 190, Color("d8b070"), 9.0)
		for i in 5: c.draw_rect(Rect2(o.x + 24 + i * 58, o.y - 34 - (i % 2) * 12, 50, 40), Color("7ad08a"))
		c.draw_line(o, o + Vector2(165, 96), K, 5.0)
		c.draw_line(o + Vector2(330, 0), o + Vector2(165, 96), K, 5.0)
		if t > 1.9: _stamp(c, o + Vector2(165, 100), "PAID", Color("0d8a4f"), t - 1.9, 0.62)
		return
	TaleArt.box(c, 960, 640, 720, 44, Color("8a6a3c"), 8.0)
	pilot(c, Vector2(330, 470), 0.8, 0.0, 0.0, YOU, 0.8)
	var p := Vector2(720, 170)
	TaleArt.paper(c, p, 480, 580)
	var k := Ui.PAPER_INK
	Ui.text(c, p + Vector2(34, 24), "INVOICE", 74, k, {"title": true})
	Ui.text(c, p + Vector2(34, 116), "No. 000001", 28, k)
	c.draw_line(p + Vector2(34, 160), p + Vector2(446, 160), k, 5.0)
	Ui.text(c, p + Vector2(34, 184), "1 x bridge, demolished", 32, k, {"w": 412.0})
	Ui.text(c, p + Vector2(34, 232), "(it was nice)", 26, Color(k, 0.7))
	Ui.text(c, p + Vector2(34, 460), "TOTAL", 46, k, {"title": true})
	Ui.text(c, p + Vector2(200, 460), Ui.cr(400), 46, k, {"title": true, "w": 246.0, "al": 2})
	if t > 1.71: _stamp(c, p + Vector2(240, 350), "REJECTED", Color("d01838"), t - 1.71, 1.0)
	if t > 2.6 and t < 4.25: Ui.text(c, Vector2(1225, 390), "ALREADY PAID", 66, RED, {"title": true, "w": 350.0, "al": 1})
	var shut := ease(clampf((t - 3.9) * 2.6, 0.0, 1.0), 2.0)
	if shut > 0.0:
		TaleArt.box(c, 1240, 230, 360, 400.0 * shut, Color("6a7a74"), 8.0)
		if shut >= 1.0: Ui.text(c, Vector2(1240, 390), "CLOSED", 72, K, {"title": true, "w": 360.0, "al": 1})

## The other bill: somebody has to pay for a new bridge.
static func _bill(c: Control, r: RandomNumberGenerator, t: float) -> void:
	c.draw_rect(Rect2(0, 0, W, H), Color("2c3a34"))
	for i in 14: c.draw_line(Vector2(i * 150, 0), Vector2(i * 150, H), Color("26322d"), 8.0)
	pilot(c, Vector2(430, 420), 1.15, 0.0, 0.0, YOU, 0.9)
	var out := minf(1.0, floorf(t * 10.0) / 15.0)                                       # out of the slot, line by line
	var o := Vector2(900, lerpf(-780, 116, out))
	TaleArt.paper(c, o, 700, 1100)
	var k := Ui.PAPER_INK
	Ui.text(c, o + Vector2(44, 40), "BILL", 110, RED.darkened(0.2), {"title": true})
	Ui.text(c, o + Vector2(330, 76), "To: YOU", 46, k, {"title": true, "w": 320.0, "al": 2})
	c.draw_line(o + Vector2(44, 180), o + Vector2(656, 180), k, 6.0)
	Ui.text(c, o + Vector2(44, 206), "1 x superbridge, new", 46, k, {"w": 612.0})
	Ui.text(c, o + Vector2(44, 268), "(the last one was nice)", 30, Color(k, 0.7))
	if t > 2.4:
		c.draw_set_transform(o + Vector2(350, 440), -0.05, Vector2.ONE * lerpf(2.4, 1.0, minf(1.0, (t - 2.4) * 7.0)))
		c.draw_rect(Rect2(-306, -88, 612, 176), RED.darkened(0.2))
		Ui.text(c, Vector2(-290, -88), "132 EASY PAYMENTS", 82, Color.WHITE, {"title": true, "w": 580.0, "al": 1})
		Ui.text(c, Vector2(-290, 18), "one a month", 44, Color.WHITE, {"w": 580.0, "al": 1})
		c.draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
	TaleArt.box(c, 820, 0, 860, 100, Color("4a5a54"), 10.0)
	c.draw_rect(Rect2(870, 74, 760, 18), K)

static func _stamp(c: Control, p: Vector2, s: String, col: Color, t: float, k: float) -> void:
	c.draw_set_transform(p, -0.2, Vector2.ONE * k * lerpf(3.0, 1.0, minf(1.0, t * 7.0)))
	c.draw_rect(Rect2(-260, -76, 520, 152), col, false, 14.0)
	Ui.text(c, Vector2(-240, -66), s, 112, col, {"title": true, "w": 480.0, "al": 1})
	c.draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
