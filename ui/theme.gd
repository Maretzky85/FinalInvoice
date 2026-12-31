class_name Ui
extends RefCounted
## Shared look: palette, fonts, comic/neon drawing helpers, small animations. Everything draws into any CanvasItem inside its _draw().
## Widgets built on this: UiPanel, UiBtn, UiScreen, UiPortrait, UiBackdrop, UiModel.
const INK := Color("07060d")
const BG := Color("0d0b18")
const PANEL := Color("15122a")
const PANEL2 := Color("241e45")
const CYAN := Color("28e6ff")
const PINK := Color("ff2e88")
const RED := Color("ff5240")
const ORANGE := Color("ff9a2e")
const GOLD := Color("ffd23d")
const GREEN := Color("4dff9a")
const PURPLE := Color("a970ff")
const TEXT := Color("eef7ff")
const DIM := Color("a3abd0")
const PAPER := Color("f3ecd8")
const PAPER_INK := Color("231d33")
const SMALL := 24           ## smallest text size used anywhere (1080p pixels)

static var _title: Font
static var _body: Font
static var _dots: ImageTexture
static var quiet := false   ## true while focus is moved by code: no ui_move sound

# ---------- fonts ----------
static func title_font() -> Font:
	if _title == null:
		var v := FontVariation.new()
		v.base_font = load("res://fonts/InvoiceTitle.ttf")
		v.spacing_glyph = 2
		_title = v
	return _title

static func body_font() -> Font:
	if _body == null: _body = load("res://fonts/ComicNeue-Bold.ttf")
	return _body

# ---------- numbers ----------
static func num(n: int) -> String:
	var s := str(absi(n))
	var out := ""
	while s.length() > 3:
		out = " " + s.right(3) + out
		s = s.left(-3)
	return ("-" if n < 0 else "") + s + out

## Money. Never a sign: red = you pay, green = you get.
static func cr(n: int) -> String: return num(absi(n)) + " cr"
static func cash(n: int) -> Color: return RED if n < 0 else GREEN

static func dec(v: float) -> String:
	return str(int(round(v))) if absf(v) >= 20.0 or is_equal_approx(v, round(v)) else "%.1f" % v

# ---------- text ----------
## Draws one line with its top-left corner at pos. o: title(bool), w(width: clip box, text shrinks to fit), al(0 left, 1 centre, 2 right), ink(outline px).
## Returns the drawn width.
static func text(ci: CanvasItem, pos: Vector2, s: String, size := 26, col := TEXT, o := {}) -> float:
	var f := title_font() if o.get("title", false) else body_font()
	var w: float = o.get("w", -1.0)
	var tw := f.get_string_size(s, HORIZONTAL_ALIGNMENT_LEFT, -1, size).x
	if w > 0.0 and tw > w:
		size = maxi(12, int(size * w / tw))
		tw = f.get_string_size(s, HORIZONTAL_ALIGNMENT_LEFT, -1, size).x
	var p := pos + Vector2(0, f.get_ascent(size))
	match int(o.get("al", 0)):
		1: p.x += ((w if w > 0.0 else 0.0) - tw) * 0.5
		2: p.x += (w if w > 0.0 else 0.0) - tw
	var ink: int = o.get("ink", 0)
	if ink > 0:
		if o.get("drop", true): ci.draw_string_outline(f, p + Vector2(ink, ink) * 0.5, s, HORIZONTAL_ALIGNMENT_LEFT, -1, size, ink, INK)
		ci.draw_string_outline(f, p, s, HORIZONTAL_ALIGNMENT_LEFT, -1, size, ink, o.get("ink_col", INK))
	ci.draw_string(f, p, s, HORIZONTAL_ALIGNMENT_LEFT, -1, size, col)
	return tw

## Wrapped paragraph; returns its height. chars >= 0 shows only that many characters (typewriter) without re-wrapping.
static func para(ci: CanvasItem, pos: Vector2, s: String, w: float, size := 26, col := TEXT, o := {}) -> float:
	var f := title_font() if o.get("title", false) else body_font()
	var chars: int = o.get("chars", -1)
	var y := pos.y
	var lh := f.get_height(size) * float(o.get("lh", 1.0))
	for line in wrap_text(s, w, size, f):
		var l: String = line
		if chars >= 0:
			var full := l.length()
			l = l.left(chars)
			chars = maxi(0, chars - full - 1)
		text(ci, Vector2(pos.x, y), l, size, col, {"title": o.get("title", false), "al": o.get("al", 0), "w": w if int(o.get("al", 0)) > 0 else -1.0})
		y += lh
	return y - pos.y

static func wrap_text(s: String, w: float, size: int, f: Font = null) -> PackedStringArray:
	if f == null: f = body_font()
	var out := PackedStringArray()
	for par in s.split("\n"):
		var cur := ""
		for word in par.split(" "):
			var t := word if cur == "" else cur + " " + word
			if cur != "" and f.get_string_size(t, HORIZONTAL_ALIGNMENT_LEFT, -1, size).x > w:
				out.append(cur)
				cur = word
			else: cur = t
		out.append(cur)
	return out

static func para_h(s: String, w: float, size := 26) -> float:
	return wrap_text(s, w, size).size() * body_font().get_height(size)

# ---------- shapes ----------
## Slightly crooked parallelogram inside r. The same seed gives the same crookedness.
static func quad(r: Rect2, skew := 10.0, jit := 4.0, sd := 0) -> PackedVector2Array:
	var h := func(i: int) -> float: return (float(hash(sd * 7 + i * 131) % 1000) / 1000.0 - 0.5) * 2.0 * jit
	return PackedVector2Array([
		r.position + Vector2(maxf(skew, 0.0) + h.call(0), h.call(1)),
		r.position + Vector2(r.size.x + minf(skew, 0.0) + h.call(2), h.call(3)),
		r.position + Vector2(r.size.x - maxf(skew, 0.0) + h.call(4), r.size.y + h.call(5)),
		r.position + Vector2(-minf(skew, 0.0) + h.call(6), r.size.y + h.call(7))])

static func shift(q: PackedVector2Array, d: Vector2) -> PackedVector2Array:
	var o := PackedVector2Array()
	for p in q: o.append(p + d)
	return o

static func closed(q: PackedVector2Array) -> PackedVector2Array:
	var c := q.duplicate()
	c.append(q[0])
	c.append(q[1])
	return c

static func neon(ci: CanvasItem, pts: PackedVector2Array, col: Color, w := 3.0, glow := 1.0) -> void:
	if glow > 0.0:
		ci.draw_polyline(pts, Color(col, 0.10 * glow), w * 6.0, true)
		ci.draw_polyline(pts, Color(col, 0.22 * glow), w * 3.0, true)
	ci.draw_polyline(pts, col, w, true)

## Halftone band: dots that grow towards the bottom edge of the quad.
static func halftone(ci: CanvasItem, q: PackedVector2Array, col: Color, frac := 0.6) -> void:
	if _dots == null:
		var cell := 16
		var n := 28
		var img := Image.create(cell * 2, cell * n, false, Image.FORMAT_RGBA8)
		for y in cell * n:
			for x in cell * 2:
				var a := 0.0
				for k in [Vector2(cell * 0.5, 0), Vector2(cell * 1.5, 0), Vector2(0, 1), Vector2(cell, 1), Vector2(cell * 2, 1)]:
					var row := floorf(float(y) / cell - k.y * 0.5)
					for rr in [row, row + 1.0]:
						var c := Vector2(k.x, (rr + 0.25 + k.y * 0.5) * cell)
						var rad := cell * 0.42 * clampf(c.y / (cell * n), 0.0, 1.0)
						a = maxf(a, clampf(rad - Vector2(x + 0.5, y + 0.5).distance_to(c) + 0.5, 0.0, 1.0))
				img.set_pixel(x, y, Color(1, 1, 1, a))
		_dots = ImageTexture.create_from_image(img)
	var h := (q[3].y - q[0].y) * frac
	if h < 6.0: return
	var a := q[3].lerp(q[0], frac)
	var b := q[2].lerp(q[1], frac)
	var th := float(_dots.get_height())
	var vy := minf(h, th)
	if h > th:
		a = q[3].lerp(q[0], frac * th / h)
		b = q[2].lerp(q[1], frac * th / h)
	var pts := PackedVector2Array([a, b, q[2], q[3]])
	var uv := PackedVector2Array()
	for p in pts: uv.append(Vector2(p.x / 32.0, 0))
	uv[0].y = 1.0 - vy / th; uv[1].y = 1.0 - vy / th; uv[2].y = 0.999; uv[3].y = 0.999
	ci.texture_repeat = CanvasItem.TEXTURE_REPEAT_ENABLED
	ci.draw_polygon(pts, PackedColorArray([col, col, col, col]), uv, _dots)

## The comic panel. o: fill, skew, jit, seed, glow, dots(Color or null), shadow(bool), ink(px). Returns its corners.
static func panel(ci: CanvasItem, r: Rect2, edge := CYAN, o := {}) -> PackedVector2Array:
	var q := quad(r, o.get("skew", 10.0), o.get("jit", 4.0), int(o.get("seed", int(r.size.x * 3.0 + r.size.y))))
	var ink: float = o.get("ink", 12.0)
	if o.get("shadow", true): ci.draw_colored_polygon(shift(q, Vector2(9, 11)), Color(INK, 0.8))
	ci.draw_colored_polygon(q, o.get("fill", PANEL))
	var d = o.get("dots", Color(edge, 0.10))
	if d != null: halftone(ci, q, d, o.get("dots_h", 0.6))
	var c := closed(q)
	ci.draw_polyline(c, INK, ink, true)
	neon(ci, c, edge, o.get("line", 3.0), o.get("glow", 1.0))
	return q

## Caption box (the small yellow box of a comic). Returns its width.
static func caption(ci: CanvasItem, pos: Vector2, s: String, size := 28, fill := GOLD, col := INK) -> float:
	var w := title_font().get_string_size(s, HORIZONTAL_ALIGNMENT_LEFT, -1, size).x + 32.0
	var h := title_font().get_height(size) + 6.0
	var q := quad(Rect2(pos, Vector2(w, h)), 8.0, 2.0, s.length())
	ci.draw_colored_polygon(shift(q, Vector2(5, 6)), Color(INK, 0.8))
	ci.draw_colored_polygon(q, fill)
	ci.draw_polyline(closed(q), INK, 4.0, true)
	text(ci, pos + Vector2(16, 3), s, size, col, {"title": true})
	return w

## Speech balloon with a tail to the point `to`.
static func balloon(ci: CanvasItem, r: Rect2, to: Vector2, fill := TEXT, edge := INK) -> void:
	var pts := PackedVector2Array()
	var c := r.get_center()
	var n := 44
	for i in n:
		var a := TAU * i / n
		var d := Vector2(cos(a), sin(a))
		# superellipse: roomy for text
		var e := Vector2(signf(d.x) * pow(absf(d.x), 0.42), signf(d.y) * pow(absf(d.y), 0.42))
		pts.append(c + e * r.size * 0.5)
	var dir := (to - c).normalized()
	var side := dir.orthogonal()
	var base := Vector2(clampf(to.x, r.position.x + 50, r.end.x - 50), clampf(to.y, r.position.y + 36, r.end.y - 36))
	var tail := PackedVector2Array([base + side * 22.0, to, base - side * 22.0])
	var cl := pts.duplicate()
	cl.append(pts[0]); cl.append(pts[1])
	ci.draw_polyline(cl, edge, 10.0, true)
	ci.draw_polyline(PackedVector2Array([tail[0], tail[1], tail[2]]), edge, 10.0, true)
	ci.draw_colored_polygon(pts, fill)
	ci.draw_colored_polygon(tail, fill)

## Jagged comic burst.
static func burst(c: Vector2, rx: float, ry: float, spikes := 16, depth := 0.72, sd := 1) -> PackedVector2Array:
	var pts := PackedVector2Array()
	for i in spikes * 2:
		var a := TAU * i / (spikes * 2)
		var k := (1.0 + 0.16 * (float(hash(sd * 31 + i) % 100) / 100.0 - 0.5)) if i % 2 == 0 else depth
		pts.append(c + Vector2(cos(a) * rx, sin(a) * ry) * k)
	return pts

static func ink_poly(ci: CanvasItem, pts: PackedVector2Array, fill: Color, w := 5.0, edge := INK) -> void:
	ci.draw_polyline(closed(pts), edge, w * 2.0, true)
	ci.draw_colored_polygon(pts, fill)

## Rays from a point: speed lines / sunburst clipped by nothing, so use inside a clipping control.
static func rays(ci: CanvasItem, c: Vector2, rad: float, n: int, col: Color, rot := 0.0) -> void:
	for i in n:
		var a := TAU * i / n + rot
		var b := a + PI / n
		ci.draw_colored_polygon(PackedVector2Array([c, c + Vector2.from_angle(a) * rad, c + Vector2.from_angle(b) * rad]), col)

## Stat bar. v is the filled share, was (0..1 or -1) the value to compare with: the difference is green or red.
static func bar(ci: CanvasItem, r: Rect2, v: float, col := CYAN, was := -1.0, better_up := true) -> void:
	var k := 6.0
	var seg := func(a: float, b: float) -> PackedVector2Array:
		var x0 := r.position.x + r.size.x * a
		var x1 := r.position.x + r.size.x * b
		return PackedVector2Array([Vector2(x0 + k, r.position.y), Vector2(x1 + k, r.position.y), Vector2(x1, r.end.y), Vector2(x0, r.end.y)])
	ci.draw_polyline(closed(seg.call(0.0, 1.0)), INK, 6.0, true)
	ci.draw_colored_polygon(seg.call(0.0, 1.0), Color("2d2850"))
	v = clampf(v, 0.0, 1.0)
	var base := v
	if was >= 0.0: base = minf(v, clampf(was, 0.0, 1.0))
	if base > 0.004: ci.draw_colored_polygon(seg.call(0.0, base), col)
	if was >= 0.0 and absf(v - was) > 0.004:
		var good := (v > was) == better_up
		ci.draw_colored_polygon(seg.call(base, maxf(v, clampf(was, 0.0, 1.0))), GREEN if good else RED)

## Key cap / pad button. Returns its width.
static func key(ci: CanvasItem, pos: Vector2, s: String, size := 24) -> float:
	var f := body_font()
	var w := maxf(38.0, f.get_string_size(s, HORIZONTAL_ALIGNMENT_LEFT, -1, size).x + 20.0)
	var col := TEXT
	if Pad.using_pad and Pad.model() != "8bitdo": col = {"A": GREEN, "B": RED, "X": Color("6fb0ff"), "Y": GOLD}.get(s, TEXT)
	var round_btn := Pad.using_pad and s in ["A", "B", "X", "Y"]
	if round_btn:
		ci.draw_circle(pos + Vector2(19, 21), 20, INK, true, -1.0, true)
		ci.draw_circle(pos + Vector2(19, 19), 18, col, true, -1.0, true)
		text(ci, pos + Vector2(0, 19 - f.get_height(size) * 0.5), s, size, INK, {"w": 38.0, "al": 1})
		return 38.0
	var sb := StyleBoxFlat.new()
	sb.bg_color = col
	sb.set_corner_radius_all(8)
	sb.set_border_width_all(2)
	sb.border_width_bottom = 6
	sb.border_color = Color("8790b8")
	ci.draw_style_box(sb, Rect2(pos, Vector2(w, 40)))
	text(ci, pos + Vector2(0, 17 - f.get_height(size) * 0.5), s, size, INK, {"w": w, "al": 1})
	return w

static func level_pips(ci: CanvasItem, pos: Vector2, lvl: int, mx: int, col := CYAN, s := 12.0, next := false) -> void:
	for i in mx:
		var x := pos.x + i * (s + 6.0)
		var q := PackedVector2Array([Vector2(x + 4, pos.y), Vector2(x + s + 4, pos.y), Vector2(x + s, pos.y + s * 1.5), Vector2(x, pos.y + s * 1.5)])
		ci.draw_polyline(closed(q), INK, 4.0, true)
		ci.draw_colored_polygon(q, col if i < lvl else (Color(GREEN, 0.9) if next and i == lvl else Color("3a3464")))

## Small ink icons drawn in a box of radius r around c.
## A price: a word on solid colour (red PAY, green GET), the number and the coin of the wallet. right = right edge, y = top. Returns the width.
static func price_tag(ci: CanvasItem, right: float, y: float, n: int, dull := false, word := "") -> float:
	var col := DIM if dull else (RED if n < 0 else GREEN)
	if word == "": word = "PAY" if n < 0 else "GET"
	if n == 0: word = "FREE"
	var f := title_font()
	var a := f.get_string_size(word, 0, -1, 26).x + 26.0
	var b := f.get_string_size(num(absi(n)), 0, -1, 32).x + 62.0 if n != 0 else 0.0
	var x := right - a - b
	ci.draw_colored_polygon(PackedVector2Array([Vector2(x + 5, y - 2), Vector2(right + 5, y - 2), Vector2(right - 3, y + 42), Vector2(x - 3, y + 42)]), INK)
	ci.draw_colored_polygon(PackedVector2Array([Vector2(x + 7, y + 1), Vector2(x + a + 4, y + 1), Vector2(x + a - 3, y + 39), Vector2(x, y + 39)]), col)
	text(ci, Vector2(x + 14, y + 4), word, 26, INK, {"title": true})
	if n != 0:
		var w := text(ci, Vector2(x + a + 12, y), num(absi(n)), 32, col, {"title": true})
		icon(ci, "coin", Vector2(x + a + 32 + w, y + 20), 13, GOLD if not dull else DIM)
	return a + b

static func icon(ci: CanvasItem, n: String, c: Vector2, r: float, col := CYAN) -> void:
	var P := func(a: Array) -> PackedVector2Array:
		var o := PackedVector2Array()
		for q in a: o.append(c + Vector2(q[0], q[1]) * r)
		return o
	var w := maxf(2.0, r * 0.14)
	match n:
		"missile": ink_poly(ci, P.call([[0, -1], [.3, -.5], [.3, .35], [.7, .9], [0, .6], [-.7, .9], [-.3, .35], [-.3, -.5]]), col, w)
		"front", "front2": 
			for x in [-0.45, 0.45]: ink_poly(ci, P.call([[x - .22, .8], [x - .22, -.3], [x, -.95], [x + .22, -.3], [x + .22, .8]]), col, w)
		"rear": 
			for x in [-0.45, 0.45]: ink_poly(ci, P.call([[x - .22, -.8], [x - .22, .3], [x, .95], [x + .22, .3], [x + .22, -.8]]), col, w)
		"left", "right", "side":
			var m := 1.0 if n == "right" else -1.0
			ink_poly(ci, P.call([[-.9 * m, -.35], [.1 * m, -.35], [.1 * m, -.85], [.95 * m, 0], [.1 * m, .85], [.1 * m, .35], [-.9 * m, .35]]), col, w)
		"special": ink_poly(ci, burst(c, r, r, 8, 0.5, 3), col, w)
		"shield": ink_poly(ci, P.call([[-.8, -.7], [0, -.95], [.8, -.7], [.7, .3], [0, 1], [-.7, .3]]), col, w)
		"generator", "energy": ink_poly(ci, P.call([[.2, -1], [-.6, .15], [-.05, .15], [-.25, 1], [.6, -.2], [.05, -.2]]), col, w)
		"lock":
			ci.draw_arc(c + Vector2(0, -.2) * r, r * 0.45, PI, TAU, 14, col, r * 0.24, true)
			ink_poly(ci, P.call([[-.7, -.15], [.7, -.15], [.7, .85], [-.7, .85]]), col, w)
			ci.draw_circle(c + Vector2(0, .3) * r, r * 0.16, INK)
		"coin":
			ci.draw_circle(c, r, INK, true, -1.0, true)
			ci.draw_circle(c, r * 0.84, col, true, -1.0, true)
			ci.draw_arc(c, r * 0.58, 0, TAU, 20, Color(INK, 0.55), r * 0.13, true)
			ci.draw_line(c + Vector2(0, -.32) * r, c + Vector2(0, .32) * r, INK, r * 0.2, true)
		"crate":
			ink_poly(ci, P.call([[-.8, -.7], [.8, -.7], [.8, .75], [-.8, .75]]), col, w)
			ci.draw_polyline(P.call([[-.8, -.7], [.8, .75]]), INK, w, true)
			ci.draw_polyline(P.call([[.8, -.7], [-.8, .75]]), INK, w, true)
		"skull":
			ink_poly(ci, P.call([[-.45, .4], [-.8, 0], [-.7, -.6], [-.3, -.95], [.3, -.95], [.7, -.6], [.8, 0], [.45, .4], [.4, .9], [-.4, .9]]), col, w)
			for x in [-.36, .36]: ci.draw_circle(c + Vector2(x, -.15) * r, r * 0.22, INK, true, -1.0, true)
			for x in [-.15, .15]: ci.draw_line(c + Vector2(x, .5) * r, c + Vector2(x, .88) * r, INK, w * 0.7)
		"up": ink_poly(ci, P.call([[0, -.85], [.85, .1], [.35, .1], [.35, .85], [-.35, .85], [-.35, .1], [-.85, .1]]), col, w)
		"down": ink_poly(ci, P.call([[0, .85], [.85, -.1], [.35, -.1], [.35, -.85], [-.35, -.85], [-.35, -.1], [-.85, -.1]]), col, w)
		"swap":          # two arrows, one up, one down
			for s in [-1.0, 1.0]: ink_poly(ci, P.call([[s * .5, s * .95], [s * .95, s * .3], [s * .68, s * .3], [s * .68, s * -.8], [s * .32, s * -.8], [s * .32, s * .3], [s * .05, s * .3]]), col, w)
		"arrow": ink_poly(ci, P.call([[-.6, -.85], [.8, 0], [-.6, .85], [-.2, 0]]), col, w)
		"star": 
			var pts := PackedVector2Array()
			for i in 10: pts.append(c + Vector2.from_angle(-PI / 2 + TAU * i / 10.0) * r * (1.0 if i % 2 == 0 else 0.45))
			ink_poly(ci, pts, col, w)
		"ship": ink_poly(ci, P.call([[0, -1], [.25, -.1], [.95, .5], [.95, .75], [.3, .6], [0, .85], [-.3, .6], [-.95, .75], [-.95, .5], [-.25, -.1]]), col, w)
		"check": ci.draw_polyline(P.call([[-.7, 0], [-.2, .6], [.8, -.6]]), col, w * 2.4, true)
		"cross":
			ci.draw_line(c + Vector2(-.6, -.6) * r, c + Vector2(.6, .6) * r, col, w * 2.4, true)
			ci.draw_line(c + Vector2(.6, -.6) * r, c + Vector2(-.6, .6) * r, col, w * 2.4, true)

# ---------- animation ----------
static func pop(c: Control, delay := 0.0, from := Vector2(0, 40)) -> void:
	c.pivot_offset = c.size * 0.5
	c.modulate.a = 0.0
	c.scale = Vector2(0.92, 0.92)
	var home := c.position
	c.position = home + from
	var tw := c.create_tween().set_parallel()
	tw.tween_property(c, "modulate:a", 1.0, 0.14).set_delay(delay)
	tw.tween_property(c, "scale", Vector2.ONE, 0.26).set_delay(delay).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	tw.tween_property(c, "position", home, 0.26).set_delay(delay).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)

static func shake(c: Control, amp := 14.0, secs := 0.35) -> void:
	amp *= float(Game.settings.get("shake", 1.0))
	if amp < 0.5: return
	if not c.has_meta("home"): c.set_meta("home", c.position)
	var home: Vector2 = c.get_meta("home")
	if c.has_meta("shaking"): c.get_meta("shaking").kill()      # two at once would leave it off its place
	var tw := c.create_tween()
	c.set_meta("shaking", tw)
	var n := int(secs / 0.03)
	for i in n:
		tw.tween_property(c, "position", home + Vector2(randf_range(-1, 1), randf_range(-1, 1)) * amp * (1.0 - float(i) / n), 0.03)
	tw.tween_property(c, "position", home, 0.03)
	tw.tween_callback(func():
		c.remove_meta("home")
		c.remove_meta("shaking"))

# ---------- focus ----------
static func grab(c: Control) -> void:
	if c == null or not is_instance_valid(c) or not c.is_inside_tree() or not c.is_visible_in_tree(): return
	quiet = true
	c.grab_focus()
	quiet = false

## Vertical list navigation: explicit neighbours, wraps around.
static func chain(a: Array, wrap_around := true) -> void:
	for i in a.size():
		var c: Control = a[i]
		var up: Control = a[(i - 1 + a.size()) % a.size()] if wrap_around or i > 0 else c
		var dn: Control = a[(i + 1) % a.size()] if wrap_around or i < a.size() - 1 else c
		c.focus_neighbor_top = c.get_path_to(up)
		c.focus_neighbor_bottom = c.get_path_to(dn)
		c.focus_neighbor_left = c.get_path_to(c)
		c.focus_neighbor_right = c.get_path_to(c)
		c.focus_next = c.focus_neighbor_bottom
		c.focus_previous = c.focus_neighbor_top

static func col_of(d: Dictionary, def := CYAN) -> Color:
	return Color(d.color) if d.has("color") else def

# ---------- settings ----------
static func apply_window() -> void:
	if DisplayServer.get_name() == "headless": return
	var want := DisplayServer.WINDOW_MODE_FULLSCREEN if Game.settings.get("fullscreen", true) else DisplayServer.WINDOW_MODE_WINDOWED
	if DisplayServer.window_get_mode() != want:
		DisplayServer.window_set_mode(want)
		if want == DisplayServer.WINDOW_MODE_WINDOWED: DisplayServer.window_set_size(Vector2i(1280, 720))

## Colour of the system (or region) a station is in.
static func color_station(station: Dictionary) -> Color:
	if station.has("system") and DB.has("systems", station.system): return col_of(DB.item("systems", station.system))
	return col_of(DB.item("regions", station.region)) if DB.has("regions", station.get("region", "")) else CYAN

static func panel_bar(ci: CanvasItem, r: Rect2, col: Color) -> void:
	ci.draw_colored_polygon(quad(r, 0.0, 2.0, 9), col)
