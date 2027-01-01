class_name Skyline
extends RefCounted
## Skylines of the independent stations, drawn by UiBackdrop (b: the backdrop, h: its horizon height).
const LOOKS := {
	"lost": {"line": "ffb84d", "top": "0a0710", "low": "4a3410", "sun": 0.0, "sp": 0.35},
	"sock": {"line": "ffd08a", "top": "120814", "low": "6a3450", "sun": 0.15, "sun_col": "ffb0c8", "sp": 0.1},
	"pirate": {"line": "ff4d6a", "top": "0a040c", "low": "4a1024", "sun": 0.2, "sun_col": "ff3048", "sp": 0.2},
	"queue": {"line": "6fb0ff", "top": "050814", "low": "1c3460", "sun": 0.0, "sp": 0.04},
	"queue2": {"line": "5a70b0", "top": "04050c", "low": "141c34", "sun": 0.0, "sp": 0.02},
	"sunset": {"line": "ff9fd0", "top": "2a1040", "low": "ff7a5a", "sun": 0.3, "sun_col": "ffd23d", "sp": 0.08},
	"haven": {"line": "ffd76a", "top": "0a1c30", "low": "2a8a9a", "sun": 0.18, "sun_col": "fff0c0", "sp": 0.12},
	"pobox": {"line": "e8c98a", "top": "0c0a10", "low": "4a3c24", "sun": 0.0, "sp": 0.2},
	"beta": {"line": "ff4dff", "top": "0a0410", "low": "3a1450", "sun": 0.0, "sp": 0.9},
}
const DARK := Color("0b0a18")

static func draw(b: Control, look: String, h: float, t: float, rng: RandomNumberGenerator, col: Color) -> void:
	var w: float = b.size.x
	match look:
		"lost":                                                          # the carousel, seen from the platform
			for k in 3:
				var y := h - 110.0 - k * 118.0
				var q := PackedVector2Array([Vector2(0, y), Vector2(w, y - 26), Vector2(w, y - 6), Vector2(0, y + 24)])
				b.draw_colored_polygon(q, Color("1c1826").lightened(0.05 * k))
				b.draw_line(q[0], q[1], Color(col, 0.7 - 0.15 * k), 3.0, true)
				for i in 11:
					var u := fposmod(i / 11.0 + t * (0.012 + 0.004 * k) * (1.0 if k % 2 == 0 else -1.0), 1.0)
					var p := Vector2(w * (u * 1.1 - 0.05), y - 26.0 * u)
					var s := 26.0 + (i * 7 + k * 5) % 24
					var c: Color = [Color("a8483a"), Color("3a7a8a"), Ui.PINK.darkened(0.3), Color("8a6a2a"), Color("5a4a8a")][(i + k) % 5].darkened(0.12 * k)
					Ui.ink_poly(b, PackedVector2Array([p + Vector2(-s, 0), p + Vector2(-s, -s * 1.3), p + Vector2(s, -s * 1.3), p + Vector2(s, 0)]), c, 3.0)
					b.draw_arc(p + Vector2(0, -s * 1.3), s * 0.35, PI, TAU, 8, Ui.INK, 5.0, true)
					b.draw_line(p + Vector2(-s, -s * 0.65), p + Vector2(s, -s * 0.65), Color(Ui.INK, 0.5), 3.0)
		"sock":                                                          # hills of single socks on washing lines
			for lay in 2:
				var q := PackedVector2Array([Vector2(0, h + 4)])
				for i in 25: q.append(Vector2(w * i / 24.0, h - 60 - lay * 0 - absf(sin(i * 0.55 + lay * 1.4)) * (190 - 90 * lay)))
				q.append(Vector2(w, h + 4))
				b.draw_colored_polygon(q, Color("5a3048") if lay == 0 else Color("3a2034"))
			for k in 2:
				var y := h - 290.0 - k * 110.0
				var last := Vector2(0, y)
				for i in range(1, 31):
					var p := Vector2(w * i / 30.0, y + sin(i / 30.0 * PI * 3.0) * 34.0)
					b.draw_line(last, p, Color("c8a0b0"), 3.0, true)
					last = p
					if i % 3 != k: continue
					var a := sin(t * 1.3 + i) * 0.16
					b.draw_set_transform(p, a, Vector2.ONE * (1.1 - 0.25 * k))
					var c: Color = [Color("ff8fb0"), Color("8fc8ff"), Color("ffd08a"), Color("a8e0a0")][(i / 3 + k) % 4]
					Ui.ink_poly(b, PackedVector2Array([Vector2(-15, 0), Vector2(15, 0), Vector2(15, 50), Vector2(44, 66), Vector2(38, 86), Vector2(0, 82), Vector2(-15, 62)]), c.darkened(0.15), 3.0)
					for j in 2: b.draw_line(Vector2(-15, 10 + j * 14), Vector2(15, 10 + j * 14), Color.WHITE, 5.0)
					b.draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
		"pirate":                                                        # a harbour of borrowed wrecks
			for k in 9:
				var x := w * (k + 0.4) / 8.6
				var s := rng.randf_range(0.8, 1.7)
				b.draw_set_transform(Vector2(x, h - 40.0 * s), rng.randf_range(-0.5, 0.5), Vector2(s, s))
				var q := PackedVector2Array([Vector2(0, -190), Vector2(26, -80), Vector2(84, 10), Vector2(84, 40), Vector2(26, 26), Vector2(0, 50), Vector2(-26, 26), Vector2(-84, 40), Vector2(-84, 10), Vector2(-26, -80)])
				b.draw_colored_polygon(q, Color("1c0f1e").lightened(0.03 * (k % 3)))
				Ui.neon(b, Ui.closed(q), Color(col, 0.35), 2.0, 0.5)
				for i in 3: b.draw_circle(Vector2(0, -110 + i * 34), 5, Color(Ui.GOLD, 0.7))
			b.draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
			var m := Vector2(w * 0.5, h - 312)
			for i in 2: b.draw_line(m + Vector2(-190, -70 + 0), m + Vector2(-190, 340), DARK if i == 0 else Color(col, 0.4), 16.0 - 12 * i)
			var f := PackedVector2Array()
			for i in 13: f.append(m + Vector2(-186 + i * 30, -66 + sin(t * 2.4 - i * 0.6) * 1.6 * i))
			for i in range(12, -1, -1): f.append(m + Vector2(-186 + i * 30, 60 + sin(t * 2.4 - i * 0.6) * 1.6 * i))
			Ui.ink_poly(b, f, Color("120a14"), 4.0, Color(col, 0.7))
			Ui.icon(b, "skull", m + Vector2(-6, -22 + sin(t * 2.4 - 3.6) * 9), 30, Ui.TEXT)
		"queue", "queue2":                                               # ships in line up to the horizon, and the sign
			for k in 5:
				var y := h - 30.0 - k * 74.0
				var s := 1.0 - k * 0.15
				for i in 15:
					var u := fposmod(i / 15.0 + floorf(t * 0.25) / 90.0 + smoothstep(0.0, 0.2, fmod(t * 0.25, 1.0)) / 90.0 + k * 0.03, 1.0)
					var p := Vector2(w * (u if k % 2 == 0 else 1.0 - u), y)
					b.draw_set_transform(p, (PI / 2 if k % 2 == 0 else -PI / 2), Vector2.ONE)
					Ui.icon(b, "ship", Vector2.ZERO, 25 * s, Color("2a3a5a").lerp(col, 0.12 * (i % 3)).darkened(0.1 * k))
					b.draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
					b.draw_circle(p + Vector2(-30 * s if k % 2 == 0 else 30 * s, 0), 4 * s, Color(Ui.RED, 0.5 + 0.5 * sin(t * 2.0 + i)))
			var r := Rect2(w * 0.5 - 300, h - 384, 600, 92)
			Ui.ink_poly(b, Ui.quad(r, 0, 3), Color("0a1020"), 5.0)
			Ui.neon(b, Ui.closed(Ui.quad(r, 0, 3)), col, 3.0)
			Ui.text(b, r.position + Vector2(0, 4), "NOW SERVING 4 117" if look == "queue" else "CLOSED FOR LUNCH", 46, Ui.GOLD if look == "queue" else Ui.RED, {"title": true, "w": 600.0, "al": 1})
			Ui.text(b, r.position + Vector2(0, 56), "Your number is 9 002 556. Thank you for your youth." if look == "queue" else "Lunch began in 1993.", 24, Ui.DIM, {"w": 600.0, "al": 1})
		"sunset":                                                        # bungalows, palms, one tank each
			for i in 26: b.draw_line(Vector2(w * rng.randf(), h - 14 - i * 1.0), Vector2(w * rng.randf(), h - 14 - i * 1.0), Color(Ui.GOLD, 0.10), 5.0)
			for k in 7:
				var x := w * (k + 0.5) / 7.0
				var c := Color("4a2440").lightened(0.04 * (k % 3))
				b.draw_colored_polygon(PackedVector2Array([Vector2(x - 95, h), Vector2(x - 95, h - 74), Vector2(x + 95, h - 74), Vector2(x + 95, h)]), c)
				b.draw_colored_polygon(PackedVector2Array([Vector2(x - 116, h - 70), Vector2(x, h - 134), Vector2(x + 116, h - 70)]), c.darkened(0.3))
				for j in [-60, 34]: b.draw_rect(Rect2(x + j, h - 54, 28, 24), Color(Ui.GOLD, 0.85))
				var tx := x + 128
				b.draw_colored_polygon(PackedVector2Array([Vector2(tx - 40, h), Vector2(tx - 46, h - 20), Vector2(tx + 46, h - 20), Vector2(tx + 40, h)]), Color("2a1830"))
				b.draw_colored_polygon(PackedVector2Array([Vector2(tx - 22, h - 20), Vector2(tx - 16, h - 40), Vector2(tx + 16, h - 40), Vector2(tx + 22, h - 20)]), Color("2a1830"))
				b.draw_line(Vector2(tx, h - 32), Vector2(tx + 62, h - 44), Color("2a1830"), 7.0)
			for x in [w * 0.12, w * 0.47, w * 0.9]:
				b.draw_polyline(PackedVector2Array([Vector2(x, h), Vector2(x + 12, h - 170), Vector2(x - 4, h - 330)]), Color("1c0e24"), 14.0, true)
				for i in 7:
					var a := -PI * i / 6.0 + sin(t * 0.7 + i) * 0.04
					var o := Vector2(x - 4, h - 330)
					b.draw_colored_polygon(PackedVector2Array([o, o + Vector2(cos(a) * 60, sin(a) * 44 - 22), o + Vector2(cos(a) * 124, sin(a) * 40 + 30)]), Color("1c0e24"))
		"haven":                                                         # sea, yachts, brass plates
			b.draw_rect(Rect2(0, h - 90, w, 92), Color("0e4a5c"))
			for i in 40:
				var x := fposmod(rng.randf() * w + t * 12.0, w)
				var y := h - 84 + rng.randf() * 78
				b.draw_line(Vector2(x, y), Vector2(x + rng.randf_range(20, 70), y), Color(Ui.TEXT, 0.35), 3.0)
			for k in 5:
				var x := fposmod(w * (k + 0.3) / 5.0 + t * (4.0 + k), w + 300) - 150
				var y := h - 62.0 + sin(t + k) * 4.0
				Ui.ink_poly(b, PackedVector2Array([Vector2(x - 90, y - 22), Vector2(x + 110, y - 22), Vector2(x + 78, y + 10), Vector2(x - 74, y + 10)]), Color("f3ecd8"), 3.0)
				Ui.ink_poly(b, PackedVector2Array([Vector2(x - 50, y - 22), Vector2(x - 38, y - 52), Vector2(x + 40, y - 52), Vector2(x + 62, y - 22)]), Color("d8c8a0"), 3.0)
				for i in 4: b.draw_rect(Rect2(x - 34 + i * 20, y - 45, 13, 12), Color("14303c"))
				b.draw_line(Vector2(x, y - 52), Vector2(x, y - 86), Ui.INK, 4.0)
			var m := Vector2(w * 0.5, h - 90)
			var q := PackedVector2Array()
			for i in 41:
				var a := PI + PI * i / 40.0
				q.append(m + Vector2(cos(a) * 420, sin(a) * 350 * (0.93 + 0.07 * absf(sin(i * PI / 5.0)))))
			Ui.ink_poly(b, q, Color("e8cf98").darkened(0.35), 5.0)
			for i in range(5, 40, 5): b.draw_line(m, q[i], Color(Ui.INK, 0.35), 6.0, true)
			for i in 40:
				var p: Vector2 = m + Vector2.from_angle(PI + PI * rng.randf_range(0.08, 0.92)) * Vector2(420, 350) * rng.randf_range(0.3, 0.86)
				b.draw_rect(Rect2(p, Vector2(12, 16)), Color(Ui.GOLD, 0.8))
		"pobox":                                                         # a wall of boxes; some of them blink
			var i := 0
			for y in range(5):
				for x in range(int(w / 150.0) + 1):
					i += 1
					var r := Rect2(x * 150 + 6, h - 96 - y * 100, 138, 88)
					b.draw_rect(r, Color("2c2418").lightened(0.05 * (hash(i) % 4)))
					b.draw_rect(r, Color(col, 0.35), false, 3.0)
					b.draw_rect(Rect2(r.position + Vector2(24, 20), Vector2(90, 9)), Ui.INK)
					Ui.text(b, r.position + Vector2(0, 40), str(1000 + hash(i * 7) % 899999), 24, Color(col, 0.55), {"title": true, "w": 138.0, "al": 1})
					if fposmod(t * 0.3 + (hash(i * 3) % 100) / 100.0, 1.0) < 0.06: b.draw_colored_polygon(PackedVector2Array([r.position + Vector2(34, 24), r.position + Vector2(104, 24), r.position + Vector2(112, 58), r.position + Vector2(26, 58)]), Ui.PAPER)
		"beta":                                                          # untextured hills, z-fighting, a floating tree
			for i in 26:
				var x := w * i / 25.0
				var y0 := h - 60 - 120 * absf(sin(i * 0.7))
				var y1 := h - 60 - 120 * absf(sin((i + 1) * 0.7))
				var x1 := w * (i + 1) / 25.0
				b.draw_colored_polygon(PackedVector2Array([Vector2(x, y0), Vector2(x1, y1), Vector2(x1, h + 2), Vector2(x, h + 2)]), Color(col, 0.30) if i % 2 == 0 else Color("16101c"))
				b.draw_polyline(PackedVector2Array([Vector2(x, h), Vector2(x, y0), Vector2(x1, y1), Vector2(x, h)]), Color(col, 0.6), 2.0, true)
			for k in 4:
				var p := Vector2(w * (0.14 + 0.25 * k), h - 330 + 40 * sin(k * 2.0) + sin(t + k) * 12)
				if fmod(t + k * 1.3, 4.0) < 0.15: p.x += 60
				b.draw_rect(Rect2(p, Vector2(150, 96)), Color("20102c"))
				for i in 6: for j in 4: if (i + j) % 2 == 0: b.draw_rect(Rect2(p + Vector2(i * 25, j * 24), Vector2(25, 24)), Color(col, 0.55))
				b.draw_rect(Rect2(p, Vector2(150, 96)), Color.WHITE, false, 2.0)
				Ui.text(b, p + Vector2(0, 32), ["cloud_02.png", "BUILDING?", "sun (missing)", "NULL"][k], 24, Color.WHITE, {"w": 150.0, "al": 1})
			Ui.text(b, Vector2(w - 620, h - 470), "fps: 11   build 0.0.4_old_FINAL", 26, Ui.GREEN, {"w": 560.0, "al": 2})
