class_name Celestial
extends RefCounted
## What stands in the middle of a system (field "star" in data/systems) and the open black hole. Shared by both levels of the star map.
const ROUND := ["earth", "moon", "mars", "ledger", "beta", "gold"]

static func body(c: CanvasItem, kind: String, p: Vector2, r: float, col: Color, t: float) -> void:
	c.draw_circle(p, r * 1.22, Color(col, 0.07), true, -1.0, true)
	var P := func(a: Array) -> PackedVector2Array:
		var o := PackedVector2Array()
		for q in a: o.append(p + Vector2(q[0], q[1]) * r)
		return o
	var w := maxf(2.0, r * 0.035)
	if kind in ROUND:
		c.draw_circle(p, r * 1.06, Ui.INK, true, -1.0, true)
		c.draw_circle(p, r, Color("0e1430").lerp(col, 0.24), true, -1.0, true)
		c.draw_circle(p + Vector2(r, r) * 0.13, r * 0.84, Color("0a0c20").lerp(col, 0.15), true, -1.0, true)
	var rng := RandomNumberGenerator.new()
	rng.seed = hash(kind)
	match kind:
		"earth", "moon", "mars":
			for i in 7:
				var q := p + Vector2.from_angle(rng.randf() * TAU) * r * rng.randf_range(0.1, 0.62)
				var s := r * rng.randf_range(0.10, 0.30)
				if kind == "earth": c.draw_colored_polygon(Ui.burst(q, s * 1.3, s, 7, 0.75, i), Color(Color("4dff9a"), 0.34))
				else:
					c.draw_circle(q, s, Color(Ui.INK, 0.35), true, -1.0, true)
					c.draw_arc(q, s, 0.6, 3.6, 14, Color(col, 0.6), w, true)
			if kind == "mars": c.draw_polyline(P.call([[-0.7, 0.1], [-0.3, -0.05], [0.1, 0.12], [0.45, 0.0], [0.8, 0.1]]), Color(col, 0.7), w * 1.4, true)
		"ledger":
			for i in range(-4, 5):
				var h := sqrt(maxf(0.0, r * r - pow(i * r / 4.5, 2)))
				c.draw_line(p + Vector2(i * r / 4.5, -h), p + Vector2(i * r / 4.5, h), Color(col, 0.4), maxf(1.0, w * 0.6), true)
				c.draw_line(p + Vector2(-h, i * r / 4.5), p + Vector2(h, i * r / 4.5), Color(col, 0.4), maxf(1.0, w * 0.6), true)
			for i in 5: c.draw_rect(Rect2(p + Vector2(((i * 2 + int(t * 1.5)) % 6 - 3) * r / 4.5, (i - 2) * r / 4.5), Vector2.ONE * r / 4.6), Color(col, 0.6))
		"beta":
			for i in 8:
				for j in 8:
					var q := Vector2(i - 4, j - 4) * r / 4.0
					if (i + j) % 2 == 0 and (q + Vector2.ONE * r / 8.0).length() < r * 0.88: c.draw_rect(Rect2(p + q, Vector2.ONE * r / 4.0), Color(col, 0.7 if i < 5 else 0.2))
			Ui.text(c, p + Vector2(-r, -r * 0.3), "TODO", int(r * 0.45), Color.WHITE, {"title": true, "w": r * 2.0, "al": 1, "ink": int(r * 0.12)})
		"gold":
			for i in 9:
				var a := TAU * i / 9.0 + t * 0.1
				c.draw_colored_polygon(PackedVector2Array([p + Vector2.from_angle(a - 0.12) * r * 1.12, p + Vector2.from_angle(a) * r * 1.42, p + Vector2.from_angle(a + 0.12) * r * 1.12]), Color(col, 0.7))
			c.draw_colored_polygon(P.call([[-0.6, 0.3], [0.62, 0.3], [0.5, 0.5], [0, 0.62], [-0.45, 0.5]]), Color("f0d9a0"))          # one island, one palm
			c.draw_polyline(P.call([[0.1, 0.32], [0.16, -0.05], [0.05, -0.35]]), Color("8a5a30"), w * 2.4, true)
			for a in [-2.9, -2.3, -0.9, -0.3, 0.3]:
				var d := Vector2.from_angle(a) * r * 0.5
				var o := p + Vector2(0.05, -0.35) * r
				c.draw_colored_polygon(PackedVector2Array([o, o + d * 0.6 + Vector2(0, -0.14 * r), o + d + Vector2(0, 0.08 * r)]), Color("34b06c"))
		"bags":
			for i in 11:                                                         # suitcases that found an orbit
				var a := TAU * i / 11.0 + t * 0.16
				var s := r * (0.17 + 0.05 * (i % 3))
				c.draw_set_transform(p + Vector2(cos(a) * 1.05, sin(a) * 0.52 + (i % 3 - 1) * 0.12) * r, a * 0.7 + i, Vector2.ONE)
				Ui.ink_poly(c, PackedVector2Array([Vector2(-s, -s * 0.7), Vector2(s, -s * 0.7), Vector2(s, s * 0.7), Vector2(-s, s * 0.7)]), [col, Ui.PINK, Color("3a8ab0"), Color("a8483a")][i % 4], w)
				c.draw_arc(Vector2(0, -s * 0.7), s * 0.35, PI, TAU, 10, Ui.INK, w * 1.4, true)
				c.draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
			Ui.text(c, p + Vector2(-r, -r * 0.42), "?", int(r * 0.7), col, {"title": true, "w": r * 2.0, "al": 1, "ink": int(r * 0.1)})
		"pirate":
			for i in 9:                                                          # hulls welded into a ball
				var a := TAU * i / 9.0 + t * 0.05
				c.draw_set_transform(p + Vector2.from_angle(a) * r * 0.6, a + 0.7, Vector2.ONE * r / 52.0)
				Ui.ink_poly(c, PackedVector2Array([Vector2(0, -34), Vector2(12, 0), Vector2(26, 18), Vector2(0, 12), Vector2(-26, 18), Vector2(-12, 0)]), [Color("5a3a4a"), Color("3a3a5a"), Color("6a4a3a")][i % 3], 1.6)
				c.draw_line(Vector2(-8, 4), Vector2(8, 4), Color(col, 0.8), 2.0)
				c.draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
			Ui.icon(c, "skull", p, r * 0.42, col)
		"queue":
			for i in 34:                                                         # one long spiral of ships
				var u := fposmod((i + t * 0.25) / 34.0, 1.0)
				var a := u * TAU * 2.6
				var q := p + Vector2(cos(a), sin(a) * 0.8) * r * (0.22 + 1.0 * u)
				c.draw_circle(q, r * (0.045 + 0.03 * u), Ui.INK, true, -1.0, true)
				c.draw_circle(q, r * (0.030 + 0.025 * u), col if i % 5 else Ui.GOLD, true, -1.0, true)
			Ui.ink_poly(c, P.call([[-0.17, -0.2], [0.17, -0.2], [0.17, 0.17], [-0.17, 0.17]]), Color("22304a"), w)
			c.draw_rect(Rect2(p + Vector2(-0.1, -0.12) * r, Vector2(0.2, 0.14) * r), Color(Ui.GOLD, 0.6 + 0.4 * signf(sin(t * 3.0))))
		"sunset":
			for i in 14:                                                         # a striped sun that stays up for nobody
				var y0 := -0.97 + i * 0.139
				var y1 := y0 + (0.139 if i < 6 else 0.139 - 0.013 * (i - 5))
				var x0 := sqrt(maxf(0.0, 1.0 - y0 * y0))
				var x1 := sqrt(maxf(0.0, 1.0 - y1 * y1))
				c.draw_colored_polygon(P.call([[-x0, y0], [x0, y0], [x1, y1], [-x1, y1]]), Ui.GOLD.lerp(col, i / 13.0))
	if kind in ROUND: c.draw_arc(p, r, 0, TAU, 60, Color(col, 0.9), maxf(2.0, w), true)
	c.draw_arc(p, r * 1.18, t * 0.3, t * 0.3 + 4.0, 40, Color(col, 0.35), 2.0, true)

## An open black hole: a dark disc that eats a spiral of light.
static func hole(c: CanvasItem, p: Vector2, r: float, t: float) -> void:
	for i in 4: c.draw_circle(p, r * (1.9 - i * 0.22), Color(Ui.PURPLE, 0.06 + 0.02 * i), true, -1.0, true)
	for arm in 5:
		var pts := PackedVector2Array()
		var cols := PackedColorArray()
		for i in 22:
			var u := i / 21.0
			var a := TAU * arm / 5.0 - t * 1.5 + u * 4.2
			pts.append(p + Vector2(cos(a), sin(a) * 0.72) * r * lerpf(1.95, 0.8, u))
			var k: Color = [Ui.PURPLE, Ui.PINK, Ui.CYAN, Ui.PURPLE, Ui.GOLD][arm]
			cols.append(Color(k.lerp(Color.WHITE, u * 0.6), u))
		c.draw_polyline_colors(pts, cols, maxf(2.0, r * 0.11), true)
	c.draw_circle(p, r * 0.82, Color("020104"), true, -1.0, true)
	c.draw_arc(p, r * 0.84, 0, TAU, 40, Color.WHITE, maxf(2.0, r * 0.06), true)
	c.draw_arc(p, r * 0.94, 0, TAU, 40, Color(Ui.PURPLE, 0.6 + 0.3 * sin(t * 4.0)), maxf(2.0, r * 0.08), true)
