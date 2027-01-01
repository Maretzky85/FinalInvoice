class_name TaleArt
extends RefCounted
## The drawings of the story scenes (journey/tale.gd). Every picture fills 1920 x 1080; the lowest 250 px are behind the text.
const K := Color("07060d")
const W := 1920.0
const H := 1080.0

## A 3D model that stands in the picture.
static func model(a: String) -> Dictionary:
	match a:
		"parked": return {"id": "ships/sparrow", "rect": Rect2(610, 420, 700, 520), "tilt": 24.0}
		"launch": return {"id": "ships/sparrow", "rect": Rect2(560, 420, 800, 620), "tilt": 38.0}
		"sunset": return {"id": "ships/sparrow", "rect": Rect2(760, 330, 400, 320), "tilt": 14.0}
	return {}

static func move(s: UiModel, a: String, t: float) -> void:
	match a:
		"parked":
			s.t = 0.0                            # it stands
			s.pivot.rotation = Vector3(0, 0.75, 0)
		"launch":
			var u := clampf((t - 1.7) / 2.4, 0.0, 1.0)
			s.position = Vector2(560, lerpf(470, 40, ease(u, 2.4))) + Vector2(sin(t * 47.0), cos(t * 39.0)) * 5.0
			s.pivot.rotation = Vector3(0.1, sin(t * 0.9) * 0.05, sin(t * 1.3) * 0.12)
			s.pivot_offset = s.size * 0.5
			s.scale = Vector2.ONE * lerpf(1.15, 0.55, ease(u, 2.0))
		"sunset":
			s.position = Vector2(760, 330 - t * 9.0)
			s.pivot.rotation = Vector3(0.05, sin(t * 0.4) * 0.08, sin(t * 0.7) * 0.1)
			s.pivot_offset = s.size * 0.5
			s.scale = Vector2.ONE * (1.1 - t * 0.035)

static func draw(c: Control, a: String, t: float) -> void:
	var r := RandomNumberGenerator.new()
	r.seed = hash(a)
	match a:
		"earth": _earth(c, r, t)
		"tender": _tender(c, r, t)
		"battle": _battle(c, r, t)
		"parked": _parked(c, r, t)
		"bridge": _bridge(c, r, t)
		"invoice": _invoice(c, r, t, false)
		"paid": _invoice(c, r, t, true)
		"years": _years(c, r, t)
		"phone": _phone(c, r, t)
		"cabin": _cabin(c, r, t, false)
		"cabin_paid": _cabin(c, r, t, true)
		"cockpit": _cockpit(c, r, t)
		"launch": _launch(c, r, t)
		"eye": _eye(c, r, t, 1.0)
		"eye_off": _eye(c, r, t, clampf(1.0 - (t - 4.5) / 3.0, 0.0, 1.0))
		"logo": _logo(c, r, t)
		"wreck": _wreck(c, r, t)
		"bills": _bills(c, r, t)
		"way_moon": _way(c, r, t, "earth", "moon", "28e6ff", "b9a4ff")
		"way_mars": _way(c, r, t, "moon", "mars", "b9a4ff", "ff7a3c")
		"rig": _rig(c, r, t)
		"foundry": _foundry(c, r, t)
		"books": _books(c, r, t)
		"dunes": _dunes(c, r, t)
		"worlds": _worlds(c, r, t)
		"sunset": _sunset(c, r, t)

# ---------- pens ----------
static func pv(a: Array, o := Vector2.ZERO, s := 1.0) -> PackedVector2Array:
	var q := PackedVector2Array()
	for p in a: q.append(o + Vector2(p[0], p[1]) * s)
	return q

static func box(c: Control, x: float, y: float, w: float, h: float, col: Color, ink := 5.0) -> void:
	if ink > 0.0: c.draw_rect(Rect2(x - ink, y - ink, w + ink * 2.0, h + ink * 2.0), K)
	c.draw_rect(Rect2(x, y, w, h), col)

static func sky(c: Control, top: Color, low: Color, y0 := 0.0, y1 := H) -> void:
	c.draw_polygon(pv([[-20, y0], [W + 20, y0], [W + 20, y1], [-20, y1]]), PackedColorArray([top, top, low, low]))

static func stars(c: Control, r: RandomNumberGenerator, n: int, t: float, y1 := H) -> void:
	for i in n:
		var p := Vector2(r.randf() * W, r.randf() * y1)
		var s := r.randf_range(1.0, 3.4)
		c.draw_circle(p, s, Color(1, 1, 1, r.randf_range(0.25, 0.9) * (0.75 + 0.25 * sin(t * 3.0 + i))))

static func towers(c: Control, r: RandomNumberGenerator, base: float, hmin: float, hmax: float, col: Color, lit: Color, share := 0.35, x0 := -20.0, x1 := W + 20.0) -> void:
	var x := x0
	while x < x1:
		var w := r.randf_range(70, 170)
		var h := r.randf_range(hmin, hmax)
		c.draw_rect(Rect2(x, base - h, w - 6.0, h + 400.0), col)
		c.draw_line(Vector2(x, base - h), Vector2(x + w - 6.0, base - h), Color(lit, 0.6), 3.0)
		for i in int((w - 24.0) / 20.0):
			for j in int((h - 16.0) / 26.0):
				if r.randf() < share: c.draw_rect(Rect2(x + 12 + i * 20, base - h + 14 + j * 26, 10, 13), Color(lit, r.randf_range(0.35, 0.95)))
		x += w

static func boom(c: Control, p: Vector2, rad: float, u: float, sd := 1) -> void:
	if u <= 0.0 or u >= 1.0: return
	var g := ease(u, 0.3)
	var f := 1.0 - u
	for k in [[1.0, Color("ff2e88")], [0.8, Color("ff8a2e")], [0.55, Color("ffe27a")], [0.3, Color.WHITE]]:
		var rr: float = rad * g * k[0]
		if rr > 3.0: c.draw_colored_polygon(Ui.burst(p, rr, rr * 0.9, 14, 0.62, sd), Color(k[1], minf(1.0, f * 1.8)))
	c.draw_arc(p, rad * ease(u, 0.25) * 1.5, 0, TAU, 48, Color(1, 1, 1, f * 0.6), 5.0 * f + 1.0, true)

static func smoke(c: Control, p: Vector2, t: float, s := 1.0, col := Color("2a2338")) -> void:
	for i in 9:
		var u := fmod(t * 0.16 + i / 9.0, 1.0)
		c.draw_circle(p + Vector2(sin(u * 5.0 + i) * 26.0 + u * 90.0, -u * 330.0) * s, (22.0 + u * 74.0) * s, Color(col, (1.0 - u) * 0.75))

static func flame(c: Control, p: Vector2, s: float, t: float) -> void:
	for k in [[1.0, "ff4a2e"], [0.66, "ffa62e"], [0.35, "fff0a0"]]:
		var q := PackedVector2Array()
		for i in 9:
			var a := PI + PI * i / 8.0
			var tip := 1.0 + (0.75 + 0.25 * sin(t * 11.0 + i * 2.1)) * (1.6 if i % 2 == 0 and i > 0 and i < 8 else 0.4)
			q.append(p + Vector2(cos(a), sin(a) * tip) * s * k[0])
		c.draw_colored_polygon(q, Color(k[1]))

static func craft(c: Control, p: Vector2, s: float, dir: float, col: Color) -> void:
	var b := pv([[62 * dir, 0], [10 * dir, -13], [-30 * dir, -12], [-52 * dir, -34], [-46 * dir, 4], [-20 * dir, 14], [16 * dir, 11]], p, s)
	c.draw_polyline(Ui.closed(b), K, 9.0 * s, true)
	c.draw_colored_polygon(b, col)
	c.draw_colored_polygon(pv([[34 * dir, -6], [10 * dir, -12], [0, -6], [12 * dir, -1]], p, s), Color("eafcff"))
	c.draw_colored_polygon(pv([[-4 * dir, 4], [-44 * dir, 26], [-22 * dir, 5]], p, s), col.darkened(0.35))

static func person(c: Control, p: Vector2, s: float, col: Color, tie := Color.TRANSPARENT) -> void:
	c.draw_colored_polygon(pv([[-34, 90], [-30, 14], [-14, 2], [14, 2], [30, 14], [34, 90]], p, s), col)
	c.draw_circle(p + Vector2(0, -20) * s, 19.0 * s, col)
	if tie.a > 0.0: c.draw_colored_polygon(pv([[-4, 4], [4, 4], [7, 40], [0, 50], [-7, 40]], p, s), tie)

static func floor_grid(c: Control, hy: float, col: Color, t: float, sp := 0.4) -> void:
	for i in range(-16, 17): c.draw_line(Vector2(W * 0.5 + i * 55.0, hy), Vector2(W * 0.5 + i * 430.0, H + 60.0), Color(col, 0.45), 2.5, true)
	for i in 12:
		var u := pow((i + fmod(t * sp, 1.0)) / 12.0, 2.4)
		c.draw_line(Vector2(0, hy + u * (H - hy)), Vector2(W, hy + u * (H - hy)), Color(col, 0.15 + u * 0.5), 1.5 + u * 3.0, true)

# ---------- the intro ----------
static func _earth(c: Control, r: RandomNumberGenerator, t: float) -> void:
	sky(c, Color("03020a"), Color("150a2e"))
	stars(c, r, 170, t)
	var p := Vector2(960, 470)
	Celestial.body(c, "earth", p, 330.0, Color("28e6ff"), t * 0.6)
	for i in 9:                                     # wars, seen from far away
		var u := fmod(t * 0.33 + i * 0.37, 1.0)
		var a := r.randf() * TAU
		var from := p + Vector2.from_angle(a) * r.randf_range(90, 260)
		var to := p + Vector2.from_angle(a + r.randf_range(1.2, 2.6)) * r.randf_range(90, 270)
		var mid := (from + to) * 0.5 + ((from + to) * 0.5 - p).normalized() * 190.0
		var q := PackedVector2Array()
		for k in 15:
			var v := k / 14.0 * minf(1.0, u * 1.7)
			q.append(from.lerp(mid, v).lerp(mid.lerp(to, v), v))
		c.draw_polyline(q, Color(Color("ff5f8a"), 1.0 - u), 4.0, true)
		boom(c, to, 46.0, (u - 0.58) / 0.42, i)

static func _tender(c: Control, r: RandomNumberGenerator, t: float) -> void:
	sky(c, Color("0b0a22"), Color("1c1140"))
	box(c, 220, 80, 1480, 420, Color("0a1430"), 10.0)
	towers(c, r, 500, 60, 260, Color("101a40"), Color("5a7cff"), 0.3, 224, 1590)
	box(c, 700, 110, 520, 340, Color("f4ead0"), 8.0)
	Ui.text(c, Vector2(700, 124), "WAR, 3RD QUARTER", 42, Color("2a2140"), {"title": true, "w": 520.0, "al": 1})
	for i in 5:
		var h := (60.0 + i * 42.0) * clampf(t * 1.4 - i * 0.35, 0.0, 1.0)
		c.draw_rect(Rect2(750 + i * 88, 420 - h, 62, h), Color(["28b6d8", "28b6d8", "f0a020", "f0a020", "e0264a"][i]))
	if t > 2.7:
		c.draw_set_transform(Vector2(960, 290), -0.16, Vector2.ONE * lerpf(2.0, 1.0, minf(1.0, (t - 2.7) * 7.0)))
		Ui.text(c, Vector2(-330, -46), "LOWEST BID WINS", 84, Color("e0264a"), {"title": true, "w": 660.0, "al": 1, "ink": 16})
		c.draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
	for i in 8: person(c, Vector2(330 + i * 180, 560 + sin(t * 2.0 + i * 1.7) * 3.0), 1.15, Color("241a48").lerp(Color("4a3a80"), 0.25 * (i % 3)), Color(["e0264a", "f0a020", "28b6d8"][i % 3]))
	c.draw_colored_polygon(pv([[120, 650], [1800, 650], [2000, 1080], [-80, 1080]]), Color("3a1c30"))
	c.draw_line(Vector2(120, 650), Vector2(1800, 650), Color("ff8a5a"), 6.0)
	for i in 8:
		var up := maxf(0.0, sin(t * 1.9 - i * 0.8))         # hands with bids
		var x := 385.0 + i * 180.0
		c.draw_line(Vector2(x, 640), Vector2(x + 10, 600 - up * 110), Color("4a3a80"), 16.0, true)
		c.draw_set_transform(Vector2(x + 10, 580 - up * 110), 0.1 * sin(t * 3.0 + i), Vector2.ONE)
		box(c, -30, -24, 60, 42, Color("f4ead0"), 4.0)
		Ui.text(c, Vector2(-30, -22), str(9 - i), 32, Color("2a2140"), {"title": true, "w": 60.0, "al": 1})
		c.draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)

static func _battle(c: Control, r: RandomNumberGenerator, t: float) -> void:
	sky(c, Color("1a0830"), Color("ff5a3c"), 0, 900)
	c.draw_circle(Vector2(960, 700), 210, Color("ffc24d"), true, -1.0, true)
	towers(c, r, 900, 80, 300, Color("1c0c2c"), Color("ff8a5a"), 0.12)
	for i in 7:
		for side in [1.0, -1.0]:
			var col := Color("28e6ff") if side > 0 else Color("ff2e88")
			var p := Vector2(960 - side * (820 - r.randf() * 260 - t * 34.0), 130 + i * 88 + r.randf_range(-24, 24) + sin(t * 2.0 + i) * 9.0)
			craft(c, p, r.randf_range(0.9, 1.7), side, col.lerp(Color("4a4468"), 0.35))
			var u := fmod(t * 1.5 + r.randf(), 1.0)
			var x: float = p.x + side * (80.0 + u * 900.0)
			c.draw_line(Vector2(x, p.y), Vector2(x + side * 90.0, p.y), Color(col, 0.35), 14.0, true)
			c.draw_line(Vector2(x, p.y), Vector2(x + side * 90.0, p.y), col.lerp(Color.WHITE, 0.7), 5.0, true)
	for i in 8: boom(c, Vector2(r.randf_range(420, 1500), r.randf_range(140, 660)), r.randf_range(70, 160), fmod(t * 0.75 + i * 0.29, 1.0), i)

static func _parked(c: Control, r: RandomNumberGenerator, t: float) -> void:
	sky(c, Color("060814"), Color("1b2440"))
	towers(c, r, 640, 120, 420, Color("0c1022"), Color("ffd27a"), 0.13)
	c.draw_rect(Rect2(0, 640, W, 440), Color("10142a"))
	c.draw_colored_polygon(pv([[560, 700], [1370, 700], [1560, 900], [370, 900]]), Color("1a2140"))
	for x in [560, 1370]: c.draw_line(Vector2(x, 700), Vector2(370 if x < 900 else 1560, 900), Color("ffc24d"), 6.0, true)
	c.draw_line(Vector2(1500, 780), Vector2(1500, 330), Color("2a3358"), 18.0)       # the lamp
	c.draw_line(Vector2(1500, 336), Vector2(1380, 336), Color("2a3358"), 14.0)
	var on := 0.10 if fmod(t, 2.3) > 2.1 or fmod(t, 3.1) < 0.08 else 0.22
	c.draw_colored_polygon(pv([[1350, 350], [1410, 350], [1640, 900], [760, 900]]), Color(1.0, 0.85, 0.5, on * 0.6))
	c.draw_circle(Vector2(1380, 350), 16, Color("ffe9a8"))
	c.draw_colored_polygon(Ui.shift(Ui.burst(Vector2.ZERO, 230, 46, 20, 0.96), Vector2(960, 790)), Color(0, 0, 0, 0.55))
	box(c, 200, 420, 300, 170, Color("1c3a6a"), 8.0)
	Ui.text(c, Vector2(200, 436), "PARKING", 58, Color.WHITE, {"title": true, "w": 300.0, "al": 1})
	Ui.text(c, Vector2(200, 508), "4 CR PER HOUR. OVERDUE.", 26, Color("ffc24d"), {"w": 300.0, "al": 1})
	c.draw_line(Vector2(350, 595), Vector2(350, 800), Color("2a3358"), 14.0)
	c.draw_colored_polygon(pv([[1150, 800], [1230, 800], [1218, 866], [1162, 866]]), Color("6a7290"))   # a bucket under the leak
	var d := fmod(t * 1.4, 1.0)
	c.draw_circle(Vector2(1190, lerpf(730, 800, d * d)), 7, Color("9be8ff"))
	for i in 3: c.draw_arc(Vector2(700 + i * 260, 880), 20.0 + 60.0 * fmod(t * 0.8 + i * 0.33, 1.0), PI, TAU, 20, Color(0.6, 0.8, 1.0, 0.4 * (1.0 - fmod(t * 0.8 + i * 0.33, 1.0))), 3.0)
	for i in 150:
		var x := r.randf() * (W + 200)
		var y := fmod(r.randf() * H + t * r.randf_range(1300, 1900), H)
		c.draw_line(Vector2(x, y), Vector2(x - 9, y + 44), Color(0.65, 0.8, 1.0, 0.28), 2.0)

static func _bridge(c: Control, r: RandomNumberGenerator, t: float) -> void:
	sky(c, Color("2a0d3a"), Color("ff9a4a"), 0, 760)
	towers(c, r, 700, 40, 170, Color("4a1c48"), Color("ffc24d"), 0.1)
	c.draw_rect(Rect2(0, 740, W, 340), Color("3a1440"))
	for i in 12: c.draw_line(Vector2(r.randf() * W, 760 + i * 24), Vector2(r.randf() * W, 760 + i * 24), Color("ff9a4a", 0.25), 4.0)
	var fall := maxf(0.0, t - 0.15)
	for x in [420.0, 1500.0]:
		box(c, x - 26, 270, 52, 560, Color("170a22"), 0.0)
		for k in 6: c.draw_line(Vector2(x, 280), Vector2(x + (k + 1) * 78.0 * (-1.0 if x > 900 else 1.0) * (0.55 if fall > 0 else 1.0), 620), Color("170a22"), 5.0, true)
		for k in 5: c.draw_line(Vector2(x, 280), Vector2(x - (k + 1) * 84.0 * (-1.0 if x > 900 else 1.0), 620), Color("170a22"), 5.0, true)
	c.draw_rect(Rect2(-10, 616, 700, 30), Color("170a22"))
	c.draw_rect(Rect2(1230, 616, 720, 30), Color("170a22"))
	for i in 9:                                       # the middle, leaving
		var v := Vector2((i - 4) * 62.0, -330.0 - r.randf() * 240.0)
		var p := Vector2(720 + i * 60, 630) + v * fall * 0.55 + Vector2(0, 150.0 * fall * fall)
		if p.y > 900: continue
		c.draw_set_transform(p, fall * r.randf_range(-3.0, 3.0), Vector2.ONE)
		c.draw_rect(Rect2(-32, -15, 64, 30), Color("170a22"))
		c.draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
	smoke(c, Vector2(900, 640), t, 1.3, Color("5a2338"))
	smoke(c, Vector2(1050, 640), t + 3.0, 1.1, Color("38182e"))
	for i in 5: boom(c, Vector2(740 + i * 110, 600 + (i % 2) * 50), 330.0 - 40.0 * absf(i - 2), (t - i * 0.13) / 1.7, i)
	craft(c, Vector2(1100 + t * 150, 300 - t * 26), 1.6, 1.0, Color("e08a3c"))

static func paper(c: Control, o: Vector2, w: float, h: float) -> void:
	c.draw_rect(Rect2(o + Vector2(14, 18), Vector2(w, h)), Color(0, 0, 0, 0.5))
	c.draw_rect(Rect2(o, Vector2(w, h)), Ui.PAPER)
	c.draw_rect(Rect2(o, Vector2(w, h)), K, false, 6.0)

static func _invoice(c: Control, r: RandomNumberGenerator, t: float, paid: bool) -> void:
	c.draw_rect(Rect2(0, 0, W, H), Color("2a1626"))
	for i in 9: c.draw_line(Vector2(0, i * 130 + 30), Vector2(W, i * 130 + 10), Color("1d0f1c"), 7.0)
	c.draw_circle(Vector2(960, 420), 760, Color(1.0, 0.8, 0.45, 0.07), true, -1.0, true)
	c.draw_circle(Vector2(960, 420), 540, Color(1.0, 0.8, 0.45, 0.08), true, -1.0, true)
	c.draw_circle(Vector2(430, 330), 92, K)                                            # coffee, cold
	c.draw_circle(Vector2(430, 330), 84, Color("e8e4f0"))
	c.draw_circle(Vector2(430, 330), 68, Color("2c1408"))
	c.draw_arc(Vector2(340, 330), 34, PI * 0.5, PI * 1.5, 16, Color("e8e4f0"), 16.0, true)
	c.draw_arc(Vector2(560, 610), 78, 0.3, TAU - 0.4, 40, Color("6a3a1c", 0.7), 9.0, true)
	var o := Vector2(640, 90)
	paper(c, o, 640, 800)
	var k := Ui.PAPER_INK
	Ui.text(c, o + Vector2(46, 34), "INVOICE", 90, k, {"title": true})
	Ui.text(c, o + Vector2(350, 60), "No. 000001", 30, k, {"w": 240.0, "al": 2})
	Ui.text(c, o + Vector2(46, 146), "To: ACCOUNTS", 32, k)
	c.draw_line(o + Vector2(46, 196), o + Vector2(594, 196), k, 5.0)
	Ui.text(c, o + Vector2(46, 222), "1 x bridge, demolished", 34, k)
	Ui.text(c, o + Vector2(46, 270), "(in small pieces, as ordered)", 26, Color(k, 0.7))
	c.draw_line(o + Vector2(46, 340), o + Vector2(594, 340), k, 3.0)
	Ui.text(c, o + Vector2(46, 356), "TOTAL", 56, k, {"title": true})
	Ui.text(c, o + Vector2(294, 356), Ui.cr(400), 56, k, {"title": true, "w": 300.0, "al": 2})
	Ui.text(c, o + Vector2(46, 440), "Payment within thirty days.", 30, k)
	if paid:
		var z := lerpf(3.4, 1.0, minf(1.0, t * 6.0))
		c.draw_set_transform(o + Vector2(320, 440), -0.2, Vector2.ONE * z)
		c.draw_rect(Rect2(-240, -92, 480, 184), Color("d01838"), false, 16.0)
		c.draw_rect(Rect2(-218, -70, 436, 140), Color("d01838"), false, 5.0)
		Ui.text(c, Vector2(-240, -88), "PAID", 160, Color("d01838"), {"title": true, "w": 480.0, "al": 1})
		c.draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
	var m := Vector2(1530, 300)                                                          # a clock
	c.draw_circle(m, 128, K)
	c.draw_circle(m, 118, Color("d8d4f0"))
	for i in 12: c.draw_line(m + Vector2.from_angle(TAU * i / 12.0) * 98, m + Vector2.from_angle(TAU * i / 12.0) * 112, K, 6.0)
	c.draw_line(m, m + Vector2.from_angle(-1.2 + t * 0.02) * 60, K, 11.0, true)
	c.draw_line(m, m + Vector2.from_angle(0.6 + t * 0.2) * 88, K, 7.0, true)
	c.draw_line(m, m + Vector2.from_angle(TAU * floorf(t * 2.33) / 60.0) * 98, Color("d01838"), 4.0, true)
	c.draw_line(Vector2(1420, 640), Vector2(1660, 560), K, 22.0, true)
	c.draw_line(Vector2(1420, 640), Vector2(1660, 560), Color("28b6d8"), 13.0, true)

static func _years(c: Control, r: RandomNumberGenerator, t: float) -> void:
	c.draw_rect(Rect2(0, 0, W, H), Color("141830"))
	for i in 14: c.draw_line(Vector2(i * 150, 0), Vector2(i * 150, H), Color("1a2040"), 60.0)
	var n := clampi(int(t * 2.33) + 1, 1, 11)
	var o := Vector2(700, 130)
	c.draw_rect(Rect2(o + Vector2(16, 20), Vector2(520, 600)), Color(0, 0, 0, 0.5))
	box(c, o.x, o.y, 520, 600, Color("f4ead0"), 7.0)
	c.draw_rect(Rect2(o, Vector2(520, 130)), Color("d01838"))
	Ui.text(c, o + Vector2(0, 24), "YEAR", 80, Color.WHITE, {"title": true, "w": 520.0, "al": 1})
	Ui.text(c, o + Vector2(0, 150), str(n), 340, Color("2a2140"), {"title": true, "w": 520.0, "al": 1})
	Ui.text(c, o + Vector2(0, 540), "Paid so far: 0", 34, Color("d01838"), {"w": 520.0, "al": 1})
	for i in 10:                                     # pages that came off
		var u := t * 2.33 - i - 1.0
		if u < 0.0 or u > 5.0: continue
		var p := o + Vector2(260 + (r.randf_range(-1, 1)) * u * 230.0 + sin(u * 3.0 + i) * 50.0, 300 + u * u * 60.0)
		c.draw_set_transform(p, u * (0.5 if i % 2 else -0.6), Vector2(1.0, 0.5 + 0.5 * absf(cos(u * 2.6))))
		box(c, -160, -180, 320, 360, Color("e8dcb8"), 5.0)
		Ui.text(c, Vector2(-160, -130), str(i + 1), 200, Color("2a2140"), {"title": true, "w": 320.0, "al": 1})
		c.draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
	box(c, 1400, 380, 300, 210, Color("3a4a78"), 8.0)                                  # the letterbox
	c.draw_rect(Rect2(1440, 430, 220, 26), K)
	Ui.text(c, Vector2(1400, 480), "PAYMENTS", 46, Color("cfd8ff"), {"title": true, "w": 300.0, "al": 1})
	for i in 6: c.draw_line(Vector2(1400, 380), Vector2(1400 - 26 * i, 250 + i * 26), Color(1, 1, 1, 0.35), 2.0, true)
	for k in 3: c.draw_polyline(pv([[1400 - 0, 300 + k * 26], [1380 - k * 8, 316 + k * 22], [1344 + k * 14, 330 + k * 18], [1290 + k * 30, 380]]), Color(1, 1, 1, 0.3), 2.0, true)
	var sp := Vector2(1330, 420 + sin(t * 1.4) * 60.0)
	c.draw_line(Vector2(1330, 330), sp, Color(1, 1, 1, 0.5), 2.0)
	c.draw_circle(sp, 13, K)
	for k in 4:
		for s in [-1.0, 1.0]: c.draw_polyline(pv([[0, 0], [20 * s, -14 + k * 8], [27 * s, 2 + k * 10]], sp), K, 3.0, true)
	box(c, 200, 330, 320, 380, Color("241c40"), 7.0)
	Ui.text(c, Vector2(200, 350), "REMINDERS", 44, Color("ffc24d"), {"title": true, "w": 320.0, "al": 1})
	for i in n: box(c, 226 + (i % 3) * 92, 430 + (i / 3) * 62, 78, 46, Color("f4ead0") if i < 8 else Color("ff9aa8"), 3.0)

static func _phone(c: Control, r: RandomNumberGenerator, t: float) -> void:
	sky(c, Color("240a34"), Color("6a1c4c"))
	box(c, 1060, 80, 720, 560, Color("0b0a22"), 14.0)
	towers(c, r, 640, 60, 380, Color("1a1040"), Color("ff5fa8"), 0.3, 1064, 1650)
	for i in 9: c.draw_line(Vector2(1060, 100 + i * 34), Vector2(1780, 100 + i * 34), Color("3a1c4a"), 9.0)
	Ui.text(c, Vector2(180, 90), "DOLORES", 120, Ui.GOLD, {"title": true, "ink": 24})
	Ui.text(c, Vector2(186, 226), "AGENCY FOR DIFFICULT PEOPLE", 38, Ui.TEXT, {"title": true, "ink": 12})
	c.draw_colored_polygon(pv([[-20, 700], [1940, 640], [1940, 1080], [-20, 1080]]), Color("3a1420"))
	c.draw_line(Vector2(-20, 700), Vector2(1940, 640), Color("ff8a5a"), 7.0, true)
	var j := Vector2(sin(t * 60.0), cos(t * 53.0)) * (5.0 if t < 1.2 else 0.0)
	var o := Vector2(760, 560) + j                                                        # red phone
	c.draw_polyline(Ui.closed(pv([[-170, 120], [-120, -10], [120, -10], [170, 120]], o)), K, 14.0, true)
	c.draw_colored_polygon(pv([[-170, 120], [-120, -10], [120, -10], [170, 120]], o), Color("e0264a"))
	c.draw_circle(o + Vector2(0, 56), 52, Color("f4ead0"), true, -1.0, true)
	for i in 10: c.draw_circle(o + Vector2(0, 56) + Vector2.from_angle(TAU * i / 12.0 + 0.6) * 37, 8, K, true, -1.0, true)
	var up := clampf((t - 1.2) * 3.0, 0.0, 1.0)
	c.draw_set_transform(o + Vector2(up * 130, -46 - up * 170), up * -0.5, Vector2.ONE)
	for w in [[K, 74.0, 42.0], [Color("ff4a68"), 58.0, 32.0]]:
		c.draw_line(Vector2(-150, 0), Vector2(150, 0), w[0], w[2], true)
		for x in [-150, 150]: c.draw_circle(Vector2(x, 14), w[1] * 0.5 + 8, w[0], true, -1.0, true)
	c.draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
	if t < 1.2:
		for i in 6: c.draw_line(o + Vector2.from_angle(-PI * (i + 0.5) / 6.0) * 220, o + Vector2.from_angle(-PI * (i + 0.5) / 6.0) * (270 + 24 * sin(t * 40.0)), Color.WHITE, 8.0, true)
	for i in 5: paper(c, Vector2(1180 + i * 14, 640 - i * 20), 330, 24)                    # her desk
	box(c, 300, 560, 120, 130, Color("f4ead0"), 6.0)
	Ui.text(c, Vector2(300, 590), "10%", 52, Color("d01838"), {"title": true, "w": 120.0, "al": 1})
	smoke(c, Vector2(360, 560), t, 0.35, Color("ffffff", 0.3))

static func _cabin(c: Control, r: RandomNumberGenerator, t: float, paid: bool) -> void:
	c.draw_rect(Rect2(0, 0, W, H), Color("10142c"))
	for i in 7: c.draw_line(Vector2(0, 90 + i * 160), Vector2(W, 90 + i * 160), Color("181e40"), 8.0)
	for i in 40: c.draw_circle(Vector2((i % 14) * 146 + 20, 110 + (i / 14) * 320), 6, Color("222a54"))
	var m := Vector2(1330, 330)                                                            # porthole
	c.draw_circle(m, 262, K)
	c.draw_circle(m, 250, Color("3a4678"))
	c.draw_circle(m, 212, Color("05040f"))
	for i in 50:
		var p := m + Vector2.from_angle(r.randf() * TAU) * r.randf() * 200.0
		c.draw_circle(p, r.randf_range(1.0, 3.0), Color(1, 1, 1, 0.8))
	Celestial.body(c, "earth", m + Vector2(60, 70), 92, Color("28e6ff"), t)
	c.draw_arc(m, 212, 0, TAU, 60, K, 9.0, true)
	for i in 8: c.draw_circle(m + Vector2.from_angle(TAU * i / 8.0) * 231, 10, K)
	c.draw_set_transform(Vector2(480, 300), -0.05, Vector2.ONE)                              # the framed invoice
	box(c, -150, -190, 300, 380, Color("8a5a2c"), 7.0)
	c.draw_rect(Rect2(-126, -166, 252, 332), Ui.PAPER)
	Ui.text(c, Vector2(-126, -156), "INVOICE", 52, Ui.PAPER_INK, {"title": true, "w": 252.0, "al": 1})
	for i in 4: c.draw_line(Vector2(-100, -80 + i * 30), Vector2(100 - i * 26, -80 + i * 30), Color(Ui.PAPER_INK, 0.5), 5.0)
	Ui.text(c, Vector2(-126, 70), "PAID" if paid else "UNPAID", 60, Color("0d8a4f") if paid else Color("d01838"), {"title": true, "w": 252.0, "al": 1})
	c.draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
	var sw := sin(t * 1.6) * 0.16
	var a := Vector2(850, 0)
	var b := a + Vector2(sin(sw), cos(sw)) * 210.0
	c.draw_line(a, b, K, 6.0)
	c.draw_circle(b, 34, Color("ffe9a8"))
	c.draw_circle(b, 190, Color(1.0, 0.85, 0.5, 0.07))
	c.draw_line(Vector2(700, 640), Vector2(1080, 620), Color("8a93c8"), 4.0, true)              # socks drying
	for i in 4: c.draw_colored_polygon(pv([[0, 0], [30, 0], [30, 60], [56, 78], [50, 94], [4, 84]], Vector2(724 + i * 88, 640 - i * 5)), Color(["ff5fa8", "28e6ff", "ffc24d", "8a93c8"][i]))

static func _cockpit(c: Control, r: RandomNumberGenerator, t: float) -> void:
	sky(c, Color("0a0a26"), Color("5a1c5a"), 0, 640)
	towers(c, r, 600, 80, 360, Color("150f34"), Color("ffc24d"), 0.28)
	for q in [[[0, 0], [250, 0], [90, 620], [0, 620]], [[1920, 0], [1670, 0], [1830, 620], [1920, 620]], [[0, 0], [1920, 0], [1920, 60], [0, 60]], [[930, 0], [990, 0], [976, 620], [944, 620]]]: c.draw_colored_polygon(pv(q), Color("1a1d38"))
	c.draw_colored_polygon(pv([[0, 600], [560, 540], [1360, 540], [1920, 600], [1920, 1080], [0, 1080]]), Color("20244a"))
	c.draw_polyline(pv([[0, 600], [560, 540], [1360, 540], [1920, 600]]), Color("28e6ff"), 5.0, true)
	for i in 24:                                       # switches, one after the other
		var on := t > 0.5 + i * 0.13
		var p := Vector2(230 + (i % 12) * 132, 600 + (i / 12) * 62)
		c.draw_rect(Rect2(p - Vector2(38, 20), Vector2(76, 40)), K)
		c.draw_rect(Rect2(p - Vector2(32, 14), Vector2(64, 28)), Color(["4dff9a", "ffc24d", "28e6ff", "ff4a68"][i % 4]) if on else Color("2c3158"))
	for i in 3:
		var p := Vector2(480 + i * 480, 780)
		var v := clampf((t - 2.4) * 0.6, 0.0, 1.0) * (0.85 + 0.05 * sin(t * 23.0 + i))
		c.draw_circle(p, 92, K)
		c.draw_circle(p, 82, Color("0c1430"))
		c.draw_arc(p, 66, PI * 0.8, PI * 0.8 + PI * 1.4 * v, 30, Color(["4dff9a", "ffc24d", "ff4a68"][i]), 12.0, true)
		c.draw_line(p, p + Vector2.from_angle(PI * 0.8 + PI * 1.4 * v) * 60, Color.WHITE, 6.0, true)
	var g := Vector2(1380, 540 + sin(t * 20.0) * clampf(t - 2.4, 0.0, 1.0) * 4.0)              # dashboard mascot
	c.draw_line(g, g - Vector2(0, 50), Color("8a93c8"), 5.0)
	c.draw_circle(g - Vector2(0, 74), 34, K)
	c.draw_circle(g - Vector2(0, 74), 28, Ui.GOLD)
	Ui.text(c, g - Vector2(28, 100), "%", 40, K, {"title": true, "w": 56.0, "al": 1})

static func _launch(c: Control, r: RandomNumberGenerator, t: float) -> void:
	var u := clampf((t - 1.7) / 2.4, 0.0, 1.0)
	sky(c, Color("0a0622").lerp(Color("03020a"), u), Color("ff4a7a"))
	stars(c, r, 90, t, 500)
	c.draw_circle(Vector2(960, 640 + u * 160), 260, Color("ffc24d"), true, -1.0, true)
	for i in 7: c.draw_rect(Rect2(660, 640 + u * 160 + i * 36, 600, 5.0 + i * 3.0), Color("e8486e"))
	towers(c, r, 860 + u * 330, 120, 480, Color("140a2a"), Color("28e6ff"), 0.3, -20, 640)
	towers(c, r, 860 + u * 330, 120, 480, Color("140a2a"), Color("ff5fa8"), 0.3, 1280, W + 20)
	floor_grid(c, 860 + u * 190, Color("28e6ff"), t, 1.6)
	for i in 46:
		var x := r.randf() * W
		var y := fmod(r.randf() * H + t * r.randf_range(1200, 2600), H + 200) - 100
		c.draw_line(Vector2(x, y), Vector2(x, y + 60 + 160 * u), Color(1, 1, 1, 0.12 + 0.3 * u), 3.0)
	var p := Vector2(960, lerpf(870, 420, ease(u, 2.4)))
	for i in 12:
		var v := fmod(t * 1.4 + i / 12.0, 1.0)
		c.draw_circle(p + Vector2(sin(i * 2.4) * 60.0 * v, v * 420.0), 30 + v * 70, Color(Color("ffd27a").lerp(Color("5a2a5a"), v), (1.0 - v) * 0.7))

static func _eye(c: Control, r: RandomNumberGenerator, t: float, life: float) -> void:
	c.draw_rect(Rect2(0, 0, W, H), Color("010604"))
	var g := Color("4dff9a").lerp(Color("16241e"), 1.0 - life)
	var m := Vector2(960, 420)
	for i in range(-14, 15):
		c.draw_line(m + Vector2(i * 30, 60), Vector2(960 + i * 260, H + 40), Color(g, 0.22), 2.0, true)
		c.draw_line(m + Vector2(i * 30, -60), Vector2(960 + i * 260, -40), Color(g, 0.12), 2.0, true)
	for i in 34:                                       # columns of figures
		var x := 30.0 + i * 56.0
		if absf(x - 960) < 400: continue
		for k in 9: Ui.text(c, Vector2(x, fmod(k * 124.0 + t * r.randf_range(30, 90) * life, H + 60) - 40), str(r.randi() % 90 + 10), 26, Color(g, r.randf_range(0.15, 0.6)))
	for i in 6:
		var rad := 360.0 - i * 40.0
		c.draw_arc(m, rad, t * life * (0.2 + i * 0.13) * (1 if i % 2 else -1), t * life * (0.2 + i * 0.13) * (1 if i % 2 else -1) + TAU * 0.86, 64, Color(g, 0.35 + i * 0.1), 14.0 - i, true)
	var open := maxf(0.04, life * (0.08 if fmod(t, 3.7) < 0.12 else 1.0))
	var q := PackedVector2Array()
	for i in 40: q.append(m + Vector2(cos(TAU * i / 40.0) * 270.0, sin(TAU * i / 40.0) * 130.0 * open))
	c.draw_colored_polygon(q, Color("d8ffe8").lerp(Color("0a1410"), 1.0 - life))
	c.draw_polyline(Ui.closed(q), g, 9.0, true)
	if open > 0.3:
		var l := m + Vector2(sin(t * 0.9) * 70.0, 0)
		c.draw_circle(l, 104.0 * open, Color("0a5a38"), true, -1.0, true)
		c.draw_circle(l, 60.0 * open, K, true, -1.0, true)
		if open > 0.7: Ui.text(c, l - Vector2(60, 46), "%", 74, Color("ff4a5a"), {"title": true, "w": 120.0, "al": 1})
	if life > 0.5 and fmod(t, 0.9) < 0.6:
		box(c, 600, 590, 720, 66, Color("2a0510"), 5.0)
		Ui.text(c, Vector2(600, 598), "1 ITEM OUTSTANDING", 48, Color("ff4a5a"), {"title": true, "w": 720.0, "al": 1})

static func _logo(c: Control, r: RandomNumberGenerator, t: float) -> void:
	sky(c, Color("05030d"), Color("43104f"), 0, 660)
	stars(c, r, 100, t, 600)
	c.draw_circle(Vector2(960, 560), 330, Color("ff2e88"), true, -1.0, true)
	c.draw_rect(Rect2(0, 660, W, 420), Color("07050f"))
	floor_grid(c, 660, Color("28e6ff"), t, 0.7)
	Ui.rays(c, Vector2(960, 470), 1300, 24, Color(1, 1, 1, 0.05), t * 0.06)
	var f := Ui.title_font()
	for q in [["FINAL", 260, 330.0, Ui.TEXT, Ui.CYAN, 0.0], ["INVOICE", 330, 600.0, Ui.GOLD, Ui.PINK, 0.25]]:
		var k := clampf((t - q[5]) * 7.0, 0.0, 1.0)
		if k <= 0.0: continue
		var w := f.get_string_size(q[0], 0, -1, q[1]).x
		c.draw_set_transform(Vector2(960, q[2]), 0.0, Vector2.ONE * lerpf(2.4, 1.0, k))
		var p := Vector2(-w * 0.5, 0)
		c.draw_string_outline(f, p, q[0], 0, -1, q[1], 80, Color(q[4], 0.18))
		for i in 7: c.draw_string_outline(f, p + Vector2(2.6, 3.4) * i, q[0], 0, -1, q[1], 38, K)
		c.draw_string_outline(f, p, q[0], 0, -1, q[1], 44, q[4])
		c.draw_string_outline(f, p, q[0], 0, -1, q[1], 30, K)
		c.draw_string(f, p, q[0], 0, -1, q[1], q[3])
	if t > 1.714:                                       # on the next bar
		c.draw_set_transform(Vector2(1420, 250), -0.16, Vector2.ONE * lerpf(3.0, 1.0, minf(1.0, (t - 1.714) * 8.0)))
		c.draw_rect(Rect2(-190, -56, 380, 116), Color(K, 0.8))
		c.draw_rect(Rect2(-190, -56, 380, 116), Ui.RED, false, 10.0)
		Ui.text(c, Vector2(-190, -52), "OVERDUE", 84, Ui.RED, {"title": true, "w": 380.0, "al": 1})
	c.draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
	if t > 3.4: Ui.text(c, Vector2(0, 760), "Payment is due on impact.", 46, Ui.TEXT, {"w": W, "al": 1, "ink": 12})

# ---------- between the worlds ----------
static func _wreck(c: Control, r: RandomNumberGenerator, t: float) -> void:
	sky(c, Color("0c1030"), Color("ff7a4a"), 0, 760)
	towers(c, r, 760, 30, 120, Color("2a1838"), Color("ffc24d"), 0.3)
	c.draw_rect(Rect2(0, 740, W, 340), Color("1c2a24"))
	smoke(c, Vector2(640, 520), t, 1.5)
	smoke(c, Vector2(1240, 460), t + 2.0, 1.7)
	c.draw_set_transform(Vector2(960, 560), 0.13, Vector2.ONE)                              # nine decks, now at an angle
	c.draw_polyline(Ui.closed(pv([[-560, 40], [-470, -110], [380, -130], [560, -20], [520, 130], [-480, 150]])), K, 18.0, true)
	c.draw_colored_polygon(pv([[-560, 40], [-470, -110], [380, -130], [560, -20], [520, 130], [-480, 150]]), Color("5a6a48"))
	for i in 3: box(c, -330 + i * 40, -170 - i * 56, 480 - i * 110, 56, Color("6f8058").darkened(i * 0.08), 6.0)
	for i in 13: c.draw_circle(Vector2(-430 + i * 72, 20), 16, Color("ffd27a") if r.randf() < 0.3 else K)
	Ui.text(c, Vector2(-300, 56), "GENERAL PUBLIC", 70, Color("e8dcb8"), {"title": true})
	c.draw_colored_polygon(pv([[200, -130], [260, -40], [230, 20], [320, 70], [300, 135], [420, 132], [380, -130]]), K)
	c.draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
	for p in [[600, 560, 46], [1240, 500, 64], [1360, 640, 40], [880, 420, 30]]: flame(c, Vector2(p[0], p[1]), p[2], t + p[0])
	for i in 7:                                          # houses, and somebody with a hose
		var x := 60.0 + i * 280.0
		box(c, x, 760, 130, 80, Color("e8d8c0").darkened(0.35), 5.0)
		c.draw_colored_polygon(pv([[-16, 0], [65, -58], [146, 0]], Vector2(x, 760)), Color("8a3a3a"))
	person(c, Vector2(820, 770), 0.6, Color("28b6d8"))
	for k in 10: c.draw_circle(Vector2(840 + k * 20, 780 - sin(k / 10.0 * PI) * 90.0 + sin(t * 20.0 + k) * 3.0), 6, Color("9be8ff"))

static func _bills(c: Control, r: RandomNumberGenerator, t: float) -> void:
	c.draw_rect(Rect2(0, 0, W, H), Color("16261f"))
	for i in 9: c.draw_line(Vector2(0, i * 130 + 40), Vector2(W, i * 130 + 64), Color("0f1c17"), 8.0)
	c.draw_circle(Vector2(960, 430), 640, Color(1.0, 0.85, 0.5, 0.08), true, -1.0, true)
	for i in 11:
		var u := clampf(t * 2.6 - i * 0.42, 0.0, 1.0)
		if u <= 0.0: continue
		c.draw_set_transform(Vector2(350 + (i % 6) * 245 + (110 if i > 5 else 0), 250 + (i / 6) * 330) + Vector2(0, -500.0 * (1.0 - ease(u, 0.3))), r.randf_range(-0.14, 0.14), Vector2.ONE)
		paper(c, Vector2(-120, -150), 240, 300)
		Ui.text(c, Vector2(-104, -140), "YEAR %d" % (i + 1), 40, Ui.PAPER_INK, {"title": true})
		c.draw_line(Vector2(-104, -88), Vector2(104, -88), Ui.PAPER_INK, 4.0)
		Ui.text(c, Vector2(-104, -72), "1 x bridge", 34, Ui.PAPER_INK)
		for k in 3: c.draw_line(Vector2(-104, -10 + k * 22), Vector2(80 - k * 30, -10 + k * 22), Color(Ui.PAPER_INK, 0.35), 4.0)
		Ui.text(c, Vector2(-110, 74), "PAID", 60, Color("0d8a4f"), {"title": true, "w": 220.0, "al": 1})
	c.draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)

static func _way(c: Control, r: RandomNumberGenerator, t: float, a: String, b: String, ca: String, cb: String) -> void:
	sky(c, Color("04030b"), Color("141038"))
	stars(c, r, 190, t)
	var pa := Vector2(330, 610)
	var pb := Vector2(1500, 330)
	Celestial.body(c, a, pa, 190, Color(ca), t)
	Celestial.body(c, b, pb, 270, Color(cb), t)
	var m := Vector2(900, 130)
	var u := clampf(t / 5.0, 0.0, 1.0)
	for i in 40:
		var v := 0.16 + i / 40.0 * 0.64
		if i % 2 == 0 and v < 0.16 + u * 0.64: c.draw_line(pa.lerp(m, v).lerp(m.lerp(pb, v), v), pa.lerp(m, v + 0.016).lerp(m.lerp(pb, v + 0.016), v + 0.016), Ui.GOLD, 7.0, true)
	var v := 0.16 + u * 0.64
	var p := pa.lerp(m, v).lerp(m.lerp(pb, v), v)
	var q := pa.lerp(m, v + 0.02).lerp(m.lerp(pb, v + 0.02), v + 0.02)
	c.draw_set_transform(p, (q - p).angle(), Vector2.ONE)
	craft(c, Vector2.ZERO, 1.1, 1.0, Color("e08a3c"))
	c.draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)

static func _rig(c: Control, r: RandomNumberGenerator, t: float) -> void:
	sky(c, Color("020208"), Color("1c1a3a"), 0, 700)
	stars(c, r, 150, t, 640)
	Celestial.body(c, "earth", Vector2(420, 240), 120, Color("28e6ff"), t)
	c.draw_colored_polygon(pv([[-10, 700], [400, 660], [900, 690], [1400, 650], [1930, 700], [1930, 1080], [-10, 1080]]), Color("5a5680"))
	for i in 9: c.draw_colored_polygon(Ui.shift(pv([[-70, 0], [-40, -14], [40, -14], [70, 0], [40, 16], [-40, 16]]), Vector2(r.randf() * W, r.randf_range(720, 860))), Color("3e3a62"))
	smoke(c, Vector2(1080, 430), t, 1.5, Color("2c2844"))
	for q in [[[760, 660], [860, 470], [900, 490], [820, 670]], [[1320, 660], [1240, 450], [1200, 480], [1270, 670]], [[1000, 680], [980, 520], [1030, 520], [1060, 690]]]:
		c.draw_polyline(Ui.closed(pv(q)), K, 12.0, true)
		c.draw_colored_polygon(pv(q), Color("8a80b8"))
	c.draw_set_transform(Vector2(1050, 460), -0.2, Vector2.ONE)
	box(c, -250, -110, 500, 170, Color("b9a4ff").darkened(0.35), 9.0)
	box(c, -170, -200, 230, 90, Color("d8ccff").darkened(0.3), 8.0)
	Ui.text(c, Vector2(-250, -76), "TO LET", 110, Ui.GOLD, {"title": true, "w": 500.0, "al": 1, "ink": 12})
	c.draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
	for p in [[1240, 420, 44], [880, 480, 34]]: flame(c, Vector2(p[0], p[1]), p[2], t + p[0])
	for i in 6:                                          # tenants, celebrating
		var p := Vector2(170 + i * 96, 690 - maxf(0.0, sin(t * 2.2 + i * 1.3)) * 56.0)
		person(c, p, 0.7, Color("e8e4f8").darkened(0.1 * (i % 3)))
		c.draw_circle(p + Vector2(0, -14), 10, Color("28b6d8"))
		c.draw_line(p + Vector2(18, 10), p + Vector2(42, -26), Color("e8e4f8"), 8.0, true)

static func _foundry(c: Control, r: RandomNumberGenerator, t: float) -> void:
	sky(c, Color("1c0a12"), Color("a8401c"), 0, 720)
	for i in 6:
		var x := 60.0 + i * 330.0
		var h := r.randf_range(260, 520)
		c.draw_colored_polygon(pv([[0, 0], [24, -h], [106, -h], [130, 0]], Vector2(x, 720)), Color("2c1018"))
		if i % 2: smoke(c, Vector2(x + 65, 720 - h), t * 0.6 + i, 0.6, Color("4a1c20"))
	c.draw_rect(Rect2(0, 700, W, 380), Color("3a1614"))
	for i in 24: box(c, r.randf() * W, r.randf_range(700, 800), r.randf_range(40, 130), r.randf_range(20, 60), Color("5a2a20").darkened(r.randf() * 0.4), 4.0)
	c.draw_colored_polygon(pv([[700, 0], [1220, 0], [1420, 800], [500, 800]]), Color(1.0, 0.85, 0.5, 0.12))
	var o := Vector2(960, 700)                                                                 # the urn
	box(c, 800, 700, 320, 60, Color("8a5a2c"), 8.0)
	var q := pv([[-120, 0], [-140, -60], [-130, -250], [-90, -300], [90, -300], [130, -250], [140, -60], [120, 0]], o)
	c.draw_polyline(Ui.closed(q), K, 16.0, true)
	c.draw_colored_polygon(q, Color("d8dcf0"))
	c.draw_colored_polygon(pv([[-100, -20], [-112, -70], [-104, -240], [-70, -270], [-50, -20]], o), Color("ffffff"))
	box(c, 900, 370, 120, 30, Color("a8b0d0"), 6.0)
	c.draw_circle(Vector2(960, 352), 18, K)
	c.draw_circle(Vector2(960, 352), 12, Color("d01838"))
	Ui.text(c, o + Vector2(-140, -210), "TEA", 100, Color("d01838"), {"title": true, "w": 280.0, "al": 1})
	box(c, 940, 640, 40, 22, Color("a8b0d0"), 5.0)
	c.draw_line(Vector2(960, 662), Vector2(960, 676 + 14 * fmod(t, 1.0)), Color("c87a3c"), 6.0)
	for i in 3: c.draw_polyline(pv([[0, 0], [16, -30], [-6, -64], [12, -100]], Vector2(920 + i * 40, 330 - 10 * sin(t * 2.0 + i))), Color(1, 1, 1, 0.45), 7.0, true)

static func _books(c: Control, r: RandomNumberGenerator, t: float) -> void:
	c.draw_rect(Rect2(0, 0, W, H), Color("3a1812"))
	for i in 9: c.draw_line(Vector2(0, i * 130 + 30), Vector2(W, i * 130), Color("2a100c"), 8.0)
	for s in 2:
		var o := Vector2(170 + s * 830, 110)
		c.draw_rect(Rect2(o + Vector2(16, 20), Vector2(750, 640)), Color(0, 0, 0, 0.5))
		box(c, o.x, o.y, 750, 640, Color("c8323c") if s == 0 else Color("2a6ab0"), 8.0)
		box(c, o.x + 24, o.y + 20, 702, 600, Color("ffd8cc"), 0.0)
		c.draw_line(o + Vector2(375, 20), o + Vector2(375, 620), Color("b07a6a"), 6.0)
		Ui.text(c, o + Vector2(24, 34), "WORKERS" if s == 0 else "MANAGEMENT", 58, Color("4a1420"), {"title": true, "w": 702.0, "al": 1})
		var g := RandomNumberGenerator.new()
		g.seed = 77                                       # the same figures in both
		for i in 14:
			var v := str(g.randi_range(1000, 99000))
			if t * 9.0 > i: Ui.text(c, o + Vector2(50 + (i / 7) * 350, 130 + (i % 7) * 56), v, 38, Color("4a1420"), {"w": 270.0, "al": 2})
		c.draw_line(o + Vector2(50, 532), o + Vector2(700, 532), Color("4a1420"), 5.0)
		if t > 2.0: Ui.text(c, o + Vector2(50, 540), "= 0", 66, Color("d01838"), {"title": true, "w": 640.0, "al": 2})

static func _dunes(c: Control, r: RandomNumberGenerator, t: float) -> void:
	sky(c, Color("2c0c18"), Color("ff8a4a"), 0, 560)
	c.draw_circle(Vector2(1400, 260), 90, Color("ffe0a8"), true, -1.0, true)
	for k in 4:
		var q := PackedVector2Array([Vector2(-20, H)])
		for i in 33: q.append(Vector2(-20 + i * 62, 430 + k * 70 + sin(i * 0.35 + k * 1.9) * 40.0))
		q.append(Vector2(W + 20, H))
		c.draw_colored_polygon(q, Color("a8401c").darkened(0.12 + k * 0.13))
	var u := ease(clampf(t / 3.5, 0.0, 1.0), -1.6)                                                  # the paint comes off
	var m := Vector2(960, 760)
	var hole := Ui.burst(m, 960.0 * u + 30.0, 270.0 * u + 10.0, 22, 0.82, 3)
	c.draw_colored_polygon(hole, Color("04140c"))
	for i in range(-22, 23):
		for l in Geometry2D.intersect_polyline_with_polygon(PackedVector2Array([Vector2(960 + i * 40, 480), Vector2(960 + i * 170, 1080)]), hole): c.draw_polyline(l, Color("4dff9a", 0.75), 3.0, true)
	for i in 14:
		var y := 490.0 + pow(i / 13.0, 1.7) * 580.0
		for l in Geometry2D.intersect_polyline_with_polygon(PackedVector2Array([Vector2(-20, y), Vector2(W + 20, y)]), hole): c.draw_polyline(l, Color("4dff9a", 0.6), 3.0, true)
	c.draw_polyline(Ui.closed(hole), Color("ffd8a8"), 9.0, true)
	craft(c, Vector2(500 + t * 60, 300 + sin(t * 2.0) * 10.0), 1.3, 1.0, Color("e08a3c"))

# ---------- the end ----------
static func _worlds(c: Control, r: RandomNumberGenerator, t: float) -> void:
	sky(c, Color("04030b"), Color("141038"))
	stars(c, r, 200, t)
	var a := [["earth", Vector2(420, 480), 210.0, "28e6ff"], ["moon", Vector2(960, 300), 150.0, "b9a4ff"], ["mars", Vector2(1490, 500), 200.0, "ff7a3c"]]
	for i in 3:
		var stop := 2.4 + i * 1.7
		Celestial.body(c, a[i][0], a[i][1], a[i][2], Color(a[i][3]), t * 0.4)
		for k in 6:
			var p: Vector2 = a[i][1] + Vector2.from_angle(r.randf() * TAU) * r.randf() * a[i][2] * 0.8
			var at := floorf(t * 1.1 + k * 0.17)
			if t < stop: boom(c, p, 50.0, t * 1.1 + k * 0.17 - at, k)
		if t > stop:
			var u := minf(1.0, (t - stop) * 1.2)
			c.draw_arc(a[i][1], a[i][2] * (1.0 + u * 0.5), 0, TAU, 60, Color(1, 1, 1, (1.0 - u) * 0.8), 6.0, true)
			Ui.text(c, a[i][1] + Vector2(-200, a[i][2] + 26), "CEASEFIRE (UNPAID)", 34, Color(Ui.TEXT, u), {"title": true, "w": 400.0, "al": 1})

static func _sunset(c: Control, r: RandomNumberGenerator, t: float) -> void:
	sky(c, Color("1a0a3a"), Color("ff7a5a"), 0, 700)
	stars(c, r, 60, t, 280)
	c.draw_circle(Vector2(960, 600), 270, Color("ffd27a"), true, -1.0, true)
	for i in 6: c.draw_rect(Rect2(660, 640 + i * 34, 600, 5.0 + i * 3.0), Color("f0705c"))
	c.draw_rect(Rect2(0, 700, W, 380), Color("2a1040"))
	for i in 26:
		var y := 712.0 + i * 13.0
		var w := (330.0 - i * 9.0) * (0.7 + 0.3 * sin(t * 1.8 + i * 1.3))
		c.draw_line(Vector2(960 - w, y), Vector2(960 + w, y), Color(1.0, 0.75, 0.45, 0.65 - i * 0.02), 5.0)
	for x in [250.0, 1670.0]:                             # the bridge. It has been rebuilt
		c.draw_rect(Rect2(x - 22, 330, 44, 480), Color("170a26"))
		for k in 7:
			c.draw_line(Vector2(x, 340), Vector2(x + (k + 1) * 92.0, 660), Color("170a26"), 4.0, true)
			c.draw_line(Vector2(x, 340), Vector2(x - (k + 1) * 92.0, 660), Color("170a26"), 4.0, true)
	c.draw_rect(Rect2(-10, 656, W + 20, 26), Color("170a26"))
	for i in 9:
		var x := fmod(i * 230.0 + t * (50.0 + (i % 3) * 14.0), W + 100.0) - 50.0
		c.draw_circle(Vector2(x, 648), 6, Color("ffe9a8"))
