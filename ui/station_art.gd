class_name StationArt
extends RefCounted
## Comic buildings, people and clutter for the dock and the bar, one style per station look (data/looks: wall, trim, glow, roof, folk, prop, signs).
## A building is drawn in two layers: facade() once, alive() every frame. Both use the button's own coordinates; the ground is at y = r.end.y.
const K := Color("07060d")

static func style(look: String) -> Dictionary:
	var d: Dictionary = DB.item("looks", look if DB.has("looks", look) else "port")
	return {"wall": Color(d.wall), "trim": Color(d.trim), "glow": Color(d.glow), "roof": d.roof, "folk": d.folk, "prop": d.prop, "signs": d.signs}

static func box(c: CanvasItem, x: float, y: float, w: float, h: float, col: Color, ink := 3.0) -> PackedVector2Array:
	var q := PackedVector2Array([Vector2(x, y), Vector2(x + w, y), Vector2(x + w, y + h), Vector2(x, y + h)])
	if ink > 0.0: Ui.ink_poly(c, q, col, ink)
	else: c.draw_colored_polygon(q, col)
	return q

static func pv(o: Vector2, a: Array, s := 1.0) -> PackedVector2Array:
	var q := PackedVector2Array()
	for p in a: q.append(o + Vector2(p[0], p[1]) * s)
	return q

static func fan(m: Vector2, rx: float, ry: float, a0: float, a1: float, n := 18) -> PackedVector2Array:
	var q := PackedVector2Array()
	for i in n + 1: q.append(m + Vector2(cos(lerpf(a0, a1, float(i) / n)) * rx, sin(lerpf(a0, a1, float(i) / n)) * ry))
	return q

# ---------- facades ----------
## r: the front wall. side: -1 left flank visible, 1 right flank, 0 none.
static func facade(c: CanvasItem, role: String, r: Rect2, side: int, S: Dictionary) -> void:
	var wall: Color = S.wall
	var trim: Color = S.trim
	var x := r.position.x
	var y := r.position.y
	var w := r.size.x
	var h := r.size.y
	c.draw_colored_polygon(fan(Vector2(r.get_center().x, r.end.y + 4), w * 0.62, 26, 0, TAU, 28), Color(K, 0.55))
	if side != 0:
		var ex := x + w if side > 0 else x
		var q := PackedVector2Array([Vector2(ex, y + 6), Vector2(ex + 44 * side, y + 26), Vector2(ex + 44 * side, r.end.y - 16), Vector2(ex, r.end.y)])
		Ui.ink_poly(c, q, wall.darkened(0.5), 4.0)
		Ui.halftone(c, q, Color(K, 0.4), 0.9)
		for i in 3: c.draw_line(Vector2(ex + 10 * side, y + 60 + i * 44), Vector2(ex + 34 * side, y + 66 + i * 42), Color(S.glow, 0.5), 7.0)
	_roof(c, r, S)
	var q := box(c, x, y, w, h, wall, 4.0)
	Ui.halftone(c, q, Color(wall.lightened(0.35), 0.5), 0.55)
	c.draw_colored_polygon(PackedVector2Array([Vector2(x, y), Vector2(x + w, y), Vector2(x + w, y + 13), Vector2(x, y + 22)]), Color(K, 0.4))
	match S.roof:                                                    # what the walls are made of
		"stack": for i in int(w / 16.0): c.draw_line(Vector2(x + 8 + i * 16, y + 4), Vector2(x + 8 + i * 16, r.end.y - 4), Color(K, 0.28), 3.0)
		"wool": for j in int(h / 22.0): for i in int(w / 22.0): c.draw_polyline(pv(Vector2(x + i * 22 + 4, y + j * 22 + 6), [[0, 0], [7, 9], [14, 0]]), Color(S.trim if j % 4 == 1 else wall.lightened(0.25), 0.55), 3.0)
		"grid": for j in int(h / 26.0) + 1: for i in int(w / 26.0) + 1: if (i + j) % 2 == 0: c.draw_rect(Rect2(x + i * 26, y + j * 26, 26, 26).intersection(r), Color(trim, 0.22))
		"hull":
			for j in int(h / 34.0): c.draw_line(Vector2(x + 4, y + 34 + j * 34), Vector2(x + w - 4, y + 30 + j * 34), Color(K, 0.45), 3.0)
			for i in 9: c.draw_circle(Vector2(x + 14 + i * (w - 28) / 8.0, r.end.y - 14), 3.5, Color(trim, 0.6))
		"shell": for i in int(w / 34.0): c.draw_arc(Vector2(x + 17 + i * 34, r.end.y), 17, PI, TAU, 10, Color(trim, 0.45), 3.0, true)
		"gable", "tent": for i in int(w / 30.0): c.draw_line(Vector2(x + 15 + i * 30, y + 6), Vector2(x + 15 + i * 30, r.end.y), Color(K, 0.2), 4.0)
		_: for j in 3: c.draw_line(Vector2(x + 4, y + h * (0.3 + 0.25 * j)), Vector2(x + w - 4, y + h * (0.3 + 0.25 * j)), Color(K, 0.25), 3.0)
	match role:
		"bar": _bar(c, r, S)
		"jobs": _jobs(c, r, S)
		"hangar": _hangar(c, r, S)
		"market": _market(c, r, S)
		"outfit": _outfit(c, r, S)
	Ui.neon(c, PackedVector2Array([Vector2(x, r.end.y), Vector2(x, y), Vector2(x + w, y), Vector2(x + w, r.end.y)]), trim, 3.0, 0.7)

static func _roof(c: CanvasItem, r: Rect2, S: Dictionary) -> void:
	var x := r.position.x
	var y := r.position.y
	var w := r.size.x
	var m := x + w * 0.5
	var col: Color = S.wall.darkened(0.22)
	var trim: Color = S.trim
	match S.roof:
		"flat":
			box(c, x - 8, y - 16, w + 16, 20, col)
			box(c, x + w * 0.68, y - 44, w * 0.18, 30, col.lightened(0.08))
			c.draw_line(Vector2(x + 34, y - 16), Vector2(x + 34, y - 84), K, 7.0)
			c.draw_line(Vector2(x + 34, y - 16), Vector2(x + 34, y - 82), trim, 3.0)
			for i in 3: c.draw_line(Vector2(x + 22 - i * 3, y - 42 - i * 14), Vector2(x + 46 + i * 3, y - 42 - i * 14), trim, 2.0)
		"stack":
			var cs := [Color("a8483a"), Color("3a7a8a"), S.wall.lightened(0.1)]
			var q := box(c, x + w * 0.06, y - 46, w * 0.52, 46, cs[int(w) % 3])
			var q2 := box(c, x + w * 0.5, y - 86 if w > 300 else y - 40, w * 0.44, 40 if w > 300 else 40, cs[(int(w) + 1) % 3])
			if w > 300: box(c, x + w * 0.6, y - 46, w * 0.36, 46, cs[(int(w) + 2) % 3])
			for p in [q, q2]: for i in 9: c.draw_line(p[0].lerp(p[1], (i + 1) / 10.0) + Vector2(0, 5), p[3].lerp(p[2], (i + 1) / 10.0) - Vector2(0, 5), Color(K, 0.4), 3.0)
		"dome":
			var q := fan(Vector2(m, y + 4), w * 0.5, minf(w * 0.34, 105), PI, TAU)
			Ui.ink_poly(c, q, col.lightened(0.06), 4.0)
			Ui.halftone(c, q, Color(trim, 0.25), 0.8)
			for a in [-0.55, 0.0, 0.55]: c.draw_polyline(PackedVector2Array([Vector2(m + a * w * 0.86, y), Vector2(m + a * w * 0.62, y - minf(w * 0.34, 105) * (0.62 if a != 0.0 else 0.95))]), Color(trim, 0.5), 2.0, true)
			Ui.neon(c, q, trim, 2.0, 0.6)
		"crown":
			for i in 5:
				var u := (i + 0.5) / 5.0
				var hh := 46.0 + 56.0 * sin(u * PI)
				var q := PackedVector2Array([Vector2(x + w * (u - 0.1), y + 2), Vector2(x + w * u, y - hh), Vector2(x + w * (u + 0.1), y + 2)])
				Ui.ink_poly(c, q, col.lerp(trim, 0.12 + 0.08 * (i % 2)), 3.0)
				Ui.neon(c, q, [trim, S.glow][i % 2], 2.0, 0.6)
				c.draw_circle(q[1], 6, S.glow, true, -1.0, true)
		"tent":
			var n := 6
			for i in n:
				var a := Vector2(m, y - minf(w * 0.4, 120))
				c.draw_colored_polygon(PackedVector2Array([a, Vector2(x - 18 + (w + 36) * i / n, y + 10), Vector2(x - 18 + (w + 36) * (i + 1) / n, y + 10)]), [trim, S.glow, Color("f3ecd8")][i % 3].darkened(0.25))
			var q := PackedVector2Array([Vector2(m, y - minf(w * 0.4, 120)), Vector2(x + w + 18, y + 10), Vector2(x - 18, y + 10)])
			c.draw_polyline(Ui.closed(q), K, 7.0, true)
			c.draw_line(q[0], q[0] - Vector2(0, 34), K, 6.0)
			c.draw_colored_polygon(PackedVector2Array([q[0] - Vector2(0, 34), q[0] - Vector2(-34, 25), q[0] - Vector2(0, 16)]), Ui.PINK)
		"gable":
			var top := y - minf(w * 0.3, 92)
			var q := PackedVector2Array([Vector2(x - 20, y + 8), Vector2(m, top), Vector2(x + w + 20, y + 8)])
			box(c, x + w * 0.72, top + 8, 30, 56, Color("6a3a3a"))
			Ui.ink_poly(c, q, col.darkened(0.15), 4.0)
			for j in 3: c.draw_line(q[1].lerp(q[0], 0.3 + j * 0.24), q[1].lerp(q[2], 0.3 + j * 0.24), Color(trim, 0.35), 3.0)
			Ui.neon(c, q, trim, 3.0, 0.6)
			c.draw_circle(Vector2(m, y - 24), 13, K, true, -1.0, true)
			c.draw_circle(Vector2(m, y - 24), 10, S.glow, true, -1.0, true)
		"shell":
			var hh := minf(w * 0.42, 130)
			var q := PackedVector2Array()
			for i in 29:
				var a := PI + PI * i / 28.0
				q.append(Vector2(m + cos(a) * w * 0.54, y + 6 + sin(a) * hh * (0.9 + 0.1 * absf(sin(i * PI / 4.0)))))
			Ui.ink_poly(c, q, Color("f0dcae").lerp(S.wall, 0.45), 4.0)
			for i in range(4, 28, 4): c.draw_line(Vector2(m, y + 4), q[i], Color(K, 0.4), 4.0, true)
			Ui.neon(c, q, trim, 2.0, 0.6)
		"wool":
			var q := fan(Vector2(m, y + 4), w * 0.52, 62, PI, TAU)
			Ui.ink_poly(c, q, S.trim.darkened(0.25), 4.0)
			for i in 9: c.draw_line(q[i * 2], Vector2(lerpf(x, x + w, i / 8.0), y + 4), Color("f3ecd8", 0.4), 4.0)
			c.draw_circle(Vector2(m, y - 62), 25, K, true, -1.0, true)
			c.draw_circle(Vector2(m, y - 62), 21, Color("ff8fb0"), true, -1.0, true)
			for a in 3: c.draw_arc(Vector2(m, y - 62), 7 + a * 6, a, a + 3.5, 10, Color("f3ecd8", 0.7), 2.0, true)
		"hull":                                                           # a ship on its back is a roof
			var q := PackedVector2Array([Vector2(x - 26, y - 22), Vector2(x + w * 0.2, y - 58), Vector2(x + w * 0.75, y - 66), Vector2(x + w + 30, y - 28), Vector2(x + w - 6, y + 8), Vector2(x + 6, y + 8)])
			Ui.ink_poly(c, q, col.lerp(Color("5a4a6a"), 0.4), 4.0)
			for i in 4: c.draw_circle(Vector2(x + w * (0.22 + i * 0.18), y - 24), 9, S.glow if i != 2 else K, true, -1.0, true)
			c.draw_line(Vector2(x + w * 0.5, y - 62), Vector2(x + w * 0.5, y - 128), K, 8.0)
			var f := pv(Vector2(x + w * 0.5, y - 128), [[0, 0], [62, 8], [54, 22], [64, 40], [0, 36]])
			Ui.ink_poly(c, f, Color("14101c"), 3.0, trim)
			Ui.icon(c, "skull", f[0] + Vector2(28, 20), 12, Ui.TEXT)
		"box":
			var q := PackedVector2Array([Vector2(x - 6, y + 4), Vector2(x + w * 0.1, y - 40), Vector2(x + w * 0.9, y - 40), Vector2(x + w + 6, y + 4)])
			Ui.ink_poly(c, q, col.lightened(0.06), 4.0)
			Ui.ink_poly(c, fan(Vector2(x + w - 24, y - 40), 8, 30, PI, TAU, 6) + PackedVector2Array([Vector2(x + w - 16, y - 20), Vector2(x + w - 32, y - 20)]), Ui.RED, 3.0)
		"grid":
			var q := PackedVector2Array([Vector2(x, y), Vector2(x + 34, y - 54), Vector2(x + w + 34, y - 54), Vector2(x + w, y)])
			for i in 9: c.draw_line(q[0].lerp(q[3], i / 8.0), q[1].lerp(q[2], i / 8.0), Color(trim, 0.7), 2.0, true)
			for i in 4: c.draw_line(q[0].lerp(q[1], i / 3.0), q[3].lerp(q[2], i / 3.0), Color(trim, 0.7), 2.0, true)
			Ui.text(c, Vector2(x + 20, y - 46), "MISSING ROOF", 24, Color.WHITE, {"title": true, "ink": 6})

static func _window(c: CanvasItem, r: Rect2, S: Dictionary) -> void:
	Ui.ink_poly(c, Ui.quad(r, 0.0, 0.0), Color("20140c").lerp(S.glow, 0.62), 4.0)
	c.draw_rect(Rect2(r.position, Vector2(r.size.x, r.size.y * 0.35)), Color(S.glow.lightened(0.4), 0.35))

static func _door(c: CanvasItem, x: float, y: float, w: float, h: float, S: Dictionary) -> void:
	box(c, x, y, w, h, Color("0c0a16"), 4.0)
	c.draw_colored_polygon(PackedVector2Array([Vector2(x + 4, y + 4), Vector2(x + w - 4, y + 4), Vector2(x + w - 4, y + h), Vector2(x + 4, y + h)]), Color(S.glow, 0.35))
	c.draw_colored_polygon(PackedVector2Array([Vector2(x, y + h), Vector2(x + w, y + h), Vector2(x + w + 20, y + h + 24), Vector2(x - 20, y + h + 24)]), Color(S.glow, 0.16))

static func _bar(c: CanvasItem, r: Rect2, S: Dictionary) -> void:
	_window(c, Rect2(r.position + Vector2(20, 66), Vector2(r.size.x - 128, r.size.y - 118)), S)
	_door(c, r.end.x - 86, r.end.y - 134, 64, 134, S)
	for i in 5: c.draw_circle(Vector2(r.end.x - 54, r.end.y - 104), 13 - i * 2, Color(S.glow, 0.25), true, -1.0, true)
	box(c, r.position.x + 12, r.end.y - 52, r.size.x - 112, 14, S.wall.lightened(0.18))

static func _jobs(c: CanvasItem, r: Rect2, S: Dictionary) -> void:
	box(c, r.position.x + 18, r.position.y + 62, r.size.x - 96, r.size.y - 110, Color("6a4a30"), 4.0)
	_door(c, r.end.x - 66, r.end.y - 122, 50, 122, S)
	box(c, r.position.x + 22, r.end.y - 48, 10, 48, Color("4a3220"))
	box(c, r.end.x - 92, r.end.y - 48, 10, 48, Color("4a3220"))

static func _hangar(c: CanvasItem, r: Rect2, S: Dictionary) -> void:
	var o := Rect2(r.position + Vector2(34, 84), Vector2(r.size.x - 68, r.size.y - 84))
	box(c, o.position.x, o.position.y, o.size.x, o.size.y, Color("0a0916"), 5.0)
	c.draw_colored_polygon(PackedVector2Array([o.position + Vector2(o.size.x * 0.3, 0), o.position + Vector2(o.size.x * 0.7, 0), o.end - Vector2(20, 0), Vector2(o.position.x + 20, o.end.y)]), Color(S.glow, 0.13))
	for i in 3: c.draw_line(o.position + Vector2(8, 10 + i * 9), Vector2(o.end.x - 8, o.position.y + 10 + i * 9), S.wall.lightened(0.15 - i * 0.04), 6.0)
	for s in 2:                                                              # warning stripes on both posts
		for i in int(o.size.y / 26.0):
			var px := r.position.x + 8 if s == 0 else r.end.x - 26
			c.draw_colored_polygon(pv(Vector2(px, o.position.y + i * 26), [[0, 12], [18, 0], [18, 13], [0, 25]]), Ui.GOLD.darkened(0.12))

static func _market(c: CanvasItem, r: Rect2, S: Dictionary) -> void:
	_window(c, Rect2(r.position + Vector2(20, 104), Vector2(r.size.x - 40, r.size.y - 170)), S)
	var n := 8
	for i in n:                                                              # awning
		var a := lerpf(r.position.x + 6, r.end.x - 6, float(i) / n)
		var b := lerpf(r.position.x + 6, r.end.x - 6, float(i + 1) / n)
		var q := PackedVector2Array([Vector2(a, r.position.y + 88), Vector2(b, r.position.y + 88), Vector2(b + (b - r.get_center().x) * 0.12, r.position.y + 126), Vector2(a + (a - r.get_center().x) * 0.12, r.position.y + 126)])
		Ui.ink_poly(c, q, S.trim.darkened(0.15) if i % 2 == 0 else Color("f3ecd8"), 2.0)
	box(c, r.position.x + 6, r.end.y - 66, r.size.x - 12, 66, S.wall.lightened(0.12), 4.0)
	var gs := DB.all("goods")
	for i in 5:                                                              # goods on the counter
		var x := r.position.x + 24 + i * (r.size.x - 60) / 5.0
		var col := Color(gs[(i * 3 + 1) % gs.size()].color)
		if i % 2 == 0: Ui.icon(c, "crate", Vector2(x + 18, r.end.y - 86), 19, col)
		else: for k in 3: c.draw_circle(Vector2(x + 6 + k * 13, r.end.y - 76 - (10 if k == 1 else 0)), 9, col, true, -1.0, true)

static func _outfit(c: CanvasItem, r: Rect2, S: Dictionary) -> void:
	var o := Rect2(r.position + Vector2(18, 70), Vector2(r.size.x - 110, r.size.y - 124))
	_window(c, o, S)
	for i in 4:                                                              # missiles on the rack
		var x := o.position.x + 18 + i * (o.size.x - 24) / 4.0
		Ui.ink_poly(c, pv(Vector2(x, o.end.y - 6), [[0, 0], [0, -46], [9, -64], [18, -46], [18, 0], [26, 6], [-8, 6]]), [Ui.RED, Ui.TEXT, Ui.CYAN, Ui.GOLD][i], 2.5)
	_door(c, r.end.x - 74, r.end.y - 128, 58, 128, S)
	Ui.ink_poly(c, fan(Vector2(r.position.x + r.size.x * 0.40, r.position.y - 12), 46, 34, PI, TAU, 10), S.wall.lightened(0.2), 4.0)      # the foot of the big gun

# ---------- the moving parts ----------
static func alive(c: CanvasItem, role: String, r: Rect2, S: Dictionary, t: float, heat: float, sign: String) -> void:
	var on := 0.75 + 0.25 * sin(t * 5.0)
	if fmod(t + r.position.x * 0.01, 5.3) < 0.09: on = 0.25                    # neon that needs a visit
	var sc: Color = {"bar": Ui.PINK, "jobs": Ui.GOLD, "hangar": Ui.CYAN, "market": Ui.GREEN, "outfit": Ui.ORANGE}[role]
	var fs := 34
	while fs > 22 and Ui.title_font().get_string_size(sign, 0, -1, fs).x > r.size.x - 44.0: fs -= 1
	var b := Rect2(r.position + Vector2(10, 12), Vector2(r.size.x - 20, 44))
	Ui.ink_poly(c, Ui.quad(b, 0.0, 2.0, int(r.size.x)), Color("0b0914"), 3.0)
	Ui.neon(c, Ui.closed(Ui.quad(b.grow(-3), 0.0, 1.0)), Color(sc, 0.5 + 0.5 * heat), 2.0, 0.5 + heat)
	Ui.text(c, b.position + Vector2(8, (44.0 - Ui.title_font().get_height(fs)) * 0.5), sign, fs, Color(sc.lerp(Color.WHITE, 0.25 + 0.35 * heat), on), {"title": true, "w": b.size.x - 16, "al": 1})
	match role:
		"bar": _bar_live(c, r, S, t, on)
		"jobs":
			for i in 8:                                                      # papers in the draught
				var p := r.position + Vector2(30 + (i % 4) * (r.size.x - 124) / 4.0, 74 + (i / 4) * (r.size.y - 120) * 0.46)
				var pw := (r.size.x - 124) / 4.0 - 9
				var f := sin(t * 3.0 + i * 1.7) * 5.0
				Ui.ink_poly(c, pv(p, [[0, 0], [pw, 2], [pw + f * 0.6, (r.size.y - 132) * 0.4], [f, (r.size.y - 132) * 0.42]]), [Ui.PAPER, Color("ffd9e6"), Ui.PAPER, Color("d9f4ff")][(i * 3) % 4], 2.0)
				for k in 3: c.draw_line(p + Vector2(7, 14 + k * 9), p + Vector2(pw - 8 - (k * 7) % 11, 15 + k * 9), Color(Ui.PAPER_INK, 0.6), 2.5)
				c.draw_circle(p + Vector2(pw * 0.5, 4), 4, Ui.RED, true, -1.0, true)
		"hangar": _hangar_live(c, r, S, t)
		"market": _market_live(c, r, S, t)
		"outfit":
			var m := r.position + Vector2(r.size.x * 0.40, -34)
			var a := -0.55 + 0.38 * sin(t * 0.6)
			var kick := maxf(0.0, 1.0 - fmod(t, 4.0) * 5.0) * 14.0
			c.draw_set_transform(m, a, Vector2.ONE)
			box(c, -34 - kick, -17, 66, 34, S.wall.lightened(0.28), 4.0)
			box(c, 30 - kick, -9, 92, 18, Color("8890a8"), 4.0)
			box(c, 116 - kick, -14, 24, 28, Color("5a6078"), 4.0)
			if kick > 6.0: Ui.ink_poly(c, Ui.burst(Vector2(168, 0), 34, 24, 8, 0.5, int(t)), Ui.GOLD, 3.0)
			c.draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
			if fmod(t, 2.6) < 1.1: sparks(c, Vector2(r.end.x - 45, r.end.y - 40), t)

static func sparks(c: CanvasItem, p: Vector2, t: float) -> void:
	c.draw_circle(p, 22 + 8 * sin(t * 50.0), Color(Ui.CYAN, 0.25), true, -1.0, true)
	c.draw_circle(p, 6, Color.WHITE, true, -1.0, true)
	for i in 8:
		var u := fposmod(t * 2.3 + i * 0.37, 1.0)
		var d := Vector2(cos(i * 2.4) * 60.0 * u, -40.0 * u + 90.0 * u * u)
		c.draw_line(p + d * 0.8, p + d, Color([Ui.GOLD, Color.WHITE][i % 2], 1.0 - u), 3.0)

static func _bar_live(c: CanvasItem, r: Rect2, S: Dictionary, t: float, on: float) -> void:
	var o := Rect2(r.position + Vector2(20, 66), Vector2(r.size.x - 128, r.size.y - 118))
	for i in 3:                                                              # drinkers behind the glass
		var x := o.position.x + o.size.x * (0.2 + 0.3 * i)
		var up := clampf(sin(t * 0.9 + i * 2.1) * 3.0 - 1.6, 0.0, 1.0)
		var y := o.end.y + sin(t * 1.4 + i) * 2.0
		c.draw_colored_polygon(fan(Vector2(x, y), 25, 34, PI, TAU, 8), Color("1a0c14"))
		c.draw_circle(Vector2(x, y - 46), 15, Color("1a0c14"), true, -1.0, true)
		c.draw_line(Vector2(x + 18, y - 16), Vector2(x + 26 - 8 * up, y - 24 - 22 * up), Color("1a0c14"), 8.0)
		c.draw_rect(Rect2(x + 20 - 8 * up, y - 40 - 22 * up, 11, 15), Color(Ui.TEXT, 0.8))
	var g := Vector2(r.end.x - 54, r.position.y - 46 if r.position.y > 130 else r.position.y - 30)              # a cocktail in neon tubes
	for q in [[[-34, -30], [34, -30], [0, 8], [-34, -30]], [[0, 8], [0, 36]], [[-16, 38], [16, 38]], [[4, -22], [28, -48]]]: Ui.neon(c, pv(g, q), Color(Ui.PINK if q.size() > 2 else Ui.CYAN, on), 4.0, 1.2)
	c.draw_circle(g + Vector2(-8, -18), 6, Color(Ui.GREEN, on), true, -1.0, true)

static func _hangar_live(c: CanvasItem, r: Rect2, S: Dictionary, t: float) -> void:
	var o := Rect2(r.position + Vector2(34, 118), Vector2(r.size.x - 68, r.size.y - 118))
	for i in 3:                                                              # stock on the lifts
		var p := o.position + Vector2(o.size.x * (0.2 + 0.3 * i), o.size.y * 0.36 + sin(t * 0.8 + i * 2.0) * 5.0)
		Ui.icon(c, "ship", p, minf(38.0, o.size.x * 0.11), [S.trim, Color("d8dcf0"), S.glow][i].darkened(0.25))
		c.draw_line(p + Vector2(0, 38), Vector2(p.x, o.end.y), Color("5a6078"), 6.0)
	if fmod(t, 3.4) < 1.8: sparks(c, o.position + Vector2(o.size.x * 0.62, o.size.y * 0.5), t)
	for x in [r.position.x + 22, r.end.x - 22]:                                # rotating lamps
		var a := t * 4.0
		var p := Vector2(x, r.position.y - 20 if S.roof in ["flat", "grid"] else r.position.y + 66)
		c.draw_colored_polygon(PackedVector2Array([p, p + Vector2(cos(a) * 120.0, -26), p + Vector2(cos(a) * 120.0, 26)]), Color(Ui.ORANGE, 0.16))
		c.draw_circle(p, 9, K, true, -1.0, true)
		c.draw_circle(p, 7, Ui.ORANGE.lerp(Color.WHITE, 0.5 + 0.5 * cos(a)), true, -1.0, true)

static func _market_live(c: CanvasItem, r: Rect2, S: Dictionary, t: float) -> void:
	var tick := Rect2(r.position + Vector2(10, 60), Vector2(r.size.x - 20, 28))      # prices of the day
	c.draw_rect(tick, Color("06120c"))
	var gs := Game.goods_here()
	if not gs.is_empty():
		var i := int(t / 1.6) % gs.size()
		var u := fmod(t, 1.6)
		Ui.text(c, tick.position + Vector2(8, 0), "%s %d" % [gs[i].name, Game.price(gs[i].id)], 22, Color(Ui.GREEN, clampf(minf(u, 1.6 - u) * 6.0, 0.0, 1.0)), {"w": tick.size.x - 16.0, "al": 1})
	var m := Vector2(r.position.x + r.size.x * 0.2, r.position.y - 2)              # crane on the roof
	var top := m - Vector2(0, 112)
	for w in [[13.0, K], [7.0, Ui.GOLD]]:
		c.draw_line(m, top, w[1], w[0])
		c.draw_line(top - Vector2(34, 0), top + Vector2(r.size.x * 0.62, 0), w[1], w[0])
	var x := top.x + r.size.x * (0.34 + 0.20 * sin(t * 0.5))
	var y := top.y + 44.0 + 14.0 * sin(t * 0.9)
	var sway := sin(t * 1.9) * 7.0
	c.draw_line(Vector2(x, top.y), Vector2(x + sway, y), Color("c8d0e8"), 3.0, true)
	Ui.icon(c, "crate", Vector2(x + sway, y + 17), 19, Ui.ORANGE)

# ---------- people and clutter ----------
## A passer-by about 74 px tall at s = 1, feet at p. ph: step phase, dir: -1 / 1 walks, 0 stands.
static func person(c: CanvasItem, p: Vector2, s: float, folk: String, n: int, ph: float, dir: float) -> void:
	var cols := [Color("d86a4a"), Color("4a8ad8"), Color("c8b04a"), Color("7a5ac8"), Color("4ab890"), Color("d85a94")]
	var col: Color = cols[absi(n) % cols.size()]
	var skin: Color = [Color("e8b088"), Color("a8704a"), Color("8fd8a0"), Color("d8c8e8")][absi(n * 7) % 4]
	var step := sin(ph) * 9.0 * absf(dir)
	var bob := absf(cos(ph)) * 3.0 * absf(dir)
	var o := p - Vector2(0, bob * s)
	var f := 1.0 if dir >= 0.0 else -1.0
	var P := func(a: Array) -> PackedVector2Array:
		var q := PackedVector2Array()
		for v in a: q.append(o + Vector2(v[0] * f, v[1]) * s)
		return q
	c.draw_colored_polygon(fan(p, 20 * s, 5 * s, 0, TAU, 12), Color(K, 0.5))
	if folk == "tpose":
		var g := Color("8a8a9a") if n % 2 else Color("ff4dff")
		for q in [[[-6, 0], [-6, -30], [6, -30], [6, 0]], [[-30, -50], [30, -50], [30, -42], [-30, -42]], [[-10, -52], [10, -52], [8, -28], [-8, -28]], [[-8, -72], [8, -72], [8, -55], [-8, -55]]]: Ui.ink_poly(c, P.call(q), g, 2.0)
		return
	for l in [step, -step]: c.draw_polyline(P.call([[0, -28], [l * 0.6, -14], [l, -2]]), K, 9.0 * s, true)
	var robe := folk in ["monk", "suit", "knit"] and n % 2 == 0
	var body := [[-11, -56], [11, -56], [15 if robe else 11, -10 if robe else -24], [-15 if robe else -11, -10 if robe else -24]]
	if folk == "suit": col = col.lerp(Color("20243a"), 0.65)
	if folk == "monk": col = Color("a85a28") if n % 3 else Color("e0a030")
	Ui.ink_poly(c, P.call(body), col, 3.0 * s)
	c.draw_polyline(P.call([[0, -50], [7 - step * 0.6, -36], [10 - step, -26]]), K, 7.0 * s, true)
	var hd := o + Vector2(1.0 * f, -65) * s
	c.draw_circle(hd, 13 * s, K, true, -1.0, true)
	c.draw_circle(hd, 10 * s, skin, true, -1.0, true)
	c.draw_circle(hd + Vector2(5 * f, -1) * s, 2.0 * s, K, true, -1.0, true)
	match folk:
		"crew": 
			if n % 2: Ui.ink_poly(c, P.call([[-12, -66], [-9, -78], [9, -78], [12, -68], [18, -66]]), Ui.GOLD, 2.0 * s)
			else: c.draw_arc(hd, 13 * s, 0, TAU, 14, Color(Ui.CYAN, 0.7), 3.0 * s, true)
		"suit": Ui.ink_poly(c, P.call([[-14, -70], [-9, -71], [-9, -86], [9, -86], [9, -71], [14, -70]]), Color("14121f"), 2.0 * s, Color(Ui.DIM, 0.6))
		"monk": Ui.ink_poly(c, P.call([[-13, -58], [-13, -74], [0, -84], [6, -76], [-3, -70], [-5, -58]]), col, 2.0 * s)
		"pirate":
			Ui.ink_poly(c, P.call([[-18, -72], [0, -86], [18, -72]]), Color("14121f"), 2.0 * s, Color(Ui.RED, 0.8))
			c.draw_line(hd + Vector2(0, -3) * s, hd + Vector2(9 * f, 1) * s, K, 4.0 * s)
		"old":
			c.draw_arc(hd + Vector2(0, -2) * s, 10 * s, PI, TAU, 10, Color.WHITE, 5.0 * s, true)
			c.draw_line(o + Vector2(12 * f, -30) * s, p + Vector2(16 * f, 0) * s, Color("c8a070"), 4.0 * s, true)
		"knit":
			c.draw_circle(hd + Vector2(-3 * f, -11) * s, 8 * s, Color("ff8fb0"), true, -1.0, true)
			for i in 3: c.draw_line(o + Vector2(-10, -52 + i * 9) * s, o + Vector2(10, -52 + i * 9) * s, Color(Ui.TEXT, 0.6), 3.0 * s)
		"queue": Ui.ink_poly(c, P.call([[13, -44], [27, -46], [28, -30], [14, -28]]), Ui.PAPER, 2.0 * s)
		"glitch":
			for i in 3: if hash(n + i + int(ph * 2.0)) % 3 == 0: c.draw_rect(Rect2(o + Vector2(-20 + i * 7, -60 + i * 16) * s, Vector2(24, 6) * s), Color([Ui.CYAN, Ui.PINK, Ui.GREEN][i], 0.8))

static func prop(c: CanvasItem, kind: String, p: Vector2, s: float, n: int) -> void:
	c.draw_colored_polygon(fan(p, 30 * s, 7 * s, 0, TAU, 12), Color(K, 0.5))
	match kind:
		"cones":
			Ui.ink_poly(c, pv(p, [[-18, 0], [-5, -40], [5, -40], [18, 0]], s), Ui.ORANGE, 3.0)
			c.draw_line(p + Vector2(-10, -18) * s, p + Vector2(10, -18) * s, Ui.TEXT, 7.0 * s)
		"scrap":
			for i in 4: Ui.ink_poly(c, pv(p + Vector2(-20 + i * 13, -(i % 2) * 14) * s, [[-14, 0], [-8, -18], [12, -14], [16, 0]], s), [Color("8890a8"), Color("a8583a"), Color("5a6078"), Color("a8d84a").darkened(0.4)][(i + n) % 4], 3.0)
		"crates", "barrels":
			if kind == "crates" or n % 3 == 0: for i in 1 + n % 2: Ui.icon(c, "crate", p + Vector2(i * 30, -20 - i * 4) * s, 22 * s, [Ui.ORANGE, Color("8a94b8"), Ui.GOLD][(n + i) % 3].darkened(0.2))
			else:
				Ui.ink_poly(c, pv(p, [[-17, 0], [-20, -24], [-17, -48], [17, -48], [20, -24], [17, 0]], s), Color("7a4a2a"), 3.0)
				for y in [-12, -36]: c.draw_line(p + Vector2(-18, y) * s, p + Vector2(18, y) * s, Color("c8a070"), 4.0 * s)
		"dice":
			Ui.ink_poly(c, pv(p, [[-20, 0], [-20, -38], [18, -38], [18, 0]], s), Ui.TEXT if n % 2 else Ui.PINK, 3.0)
			for i in 5: c.draw_circle(p + Vector2([-10, 8, -1, -10, 8][i], [-29, -29, -19, -9, -9][i]) * s, 3.6 * s, K, true, -1.0, true)
		"rocks": Ui.ink_poly(c, pv(p, [[-30, 0], [-22, -24], [-4, -32], [16, -22], [28, 0]], s), Color("6a3020").lightened(0.1 * (n % 3)), 3.0)
		"rugs":
			for i in 3:
				c.draw_circle(p + Vector2(-20 + i * 20, -11) * s, 12 * s, K, true, -1.0, true)
				for k in 3: c.draw_circle(p + Vector2(-20 + i * 20, -11) * s, (10 - k * 3.4) * s, [Ui.PINK, Ui.GOLD, Color("8a3c5c")][(k + i + n) % 3], true, -1.0, true)
		"cubes":
			var q := pv(p + Vector2(0, -24) * s, [[0, -22], [20, -11], [20, 11], [0, 22], [-20, 11], [-20, -11]], s)
			Ui.ink_poly(c, q, Color("1a1430"), 3.0)
			for i in [1, 3, 5]: c.draw_line(p + Vector2(0, -24) * s, q[i], [Ui.CYAN, Ui.PINK, Ui.GREEN][n % 3], 3.0)
			Ui.neon(c, Ui.closed(q), [Ui.CYAN, Ui.PINK, Ui.GREEN][n % 3], 2.0, 0.6)
		"bags":
			for i in 1 + n % 3:
				var o := p + Vector2(i * 24 - 12, 0) * s
				Ui.ink_poly(c, pv(o, [[-17, 0], [-17, -34 - i * 8], [15, -34 - i * 8], [15, 0]], s), [Ui.PINK, Color("3a8ab0"), Color("a8483a"), Ui.GOLD][(n + i) % 4].darkened(0.1), 3.0)
				c.draw_arc(o + Vector2(-1, -34 - i * 8) * s, 7 * s, PI, TAU, 8, Ui.TEXT, 3.0 * s, true)
		"yarn":
			c.draw_circle(p + Vector2(0, -20) * s, 23 * s, K, true, -1.0, true)
			c.draw_circle(p + Vector2(0, -20) * s, 20 * s, [Color("ff8fb0"), Color("8fc8ff"), Color("ffd08a")][n % 3], true, -1.0, true)
			for i in 3: c.draw_arc(p + Vector2(0, -20) * s, (6 + i * 5) * s, i * 2.0, i * 2.0 + 3.6, 12, Color(K, 0.45), 2.0, true)
			c.draw_line(p + Vector2(-26, -48) * s, p + Vector2(22, -2) * s, Ui.TEXT, 4.0 * s, true)
		"posts":
			for i in 3:
				c.draw_line(p + Vector2(i * 46 - 46, 0) * s, p + Vector2(i * 46 - 46, -36) * s, Ui.GOLD, 6.0 * s)
				c.draw_circle(p + Vector2(i * 46 - 46, -38) * s, 6 * s, Ui.GOLD, true, -1.0, true)
				if i < 2: c.draw_arc(p + Vector2(i * 46 - 23, -44) * s, 26 * s, 0.5, PI - 0.5, 10, Ui.RED, 5.0 * s, true)
		"gnomes":
			Ui.ink_poly(c, pv(p, [[-13, 0], [-10, -22], [10, -22], [13, 0]], s), Color("4a8ad8"), 3.0)
			c.draw_circle(p + Vector2(0, -25) * s, 8 * s, Color("e8b088"), true, -1.0, true)
			Ui.ink_poly(c, pv(p, [[-11, -28], [0, -56], [11, -28]], s), Ui.RED, 3.0)
			Ui.ink_poly(c, pv(p, [[-8, -24], [8, -24], [0, -8]], s), Color.WHITE, 1.0)
		"palms":
			Ui.ink_poly(c, pv(p, [[-18, 0], [-14, -18], [14, -18], [18, 0]], s), Color("a8783a"), 3.0)
			c.draw_polyline(pv(p, [[0, -18], [5, -46], [0, -74]], s), Color("8a5a30"), 7.0 * s, true)
			for a in [-2.9, -2.2, -1.0, -0.2, 0.4]: Ui.ink_poly(c, PackedVector2Array([p + Vector2(0, -74) * s, p + Vector2(cos(a) * 20, -88 + sin(a) * 12) * s, p + Vector2(cos(a) * 40, -70 + sin(a) * 22) * s]), Color("34b06c"), 1.5)
		"letters":
			for i in 4: Ui.ink_poly(c, pv(p + Vector2((i % 2) * 14 - 10, -i * 8) * s, [[-20, 0], [-18, -14], [22, -13], [20, 1]], s), Ui.PAPER.darkened(0.08 * (i % 2)), 2.0)
			c.draw_circle(p + Vector2(8, -34) * s, 4 * s, Ui.RED, true, -1.0, true)
