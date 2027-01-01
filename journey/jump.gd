class_name UiJump
extends Control
## The flight through a gate: a light tunnel from one system colour to the next. It says what is left, passed or reached, and shows the whole way below.
## LEN seconds, or BRIEF for a system one only passes; skip() hurries it.
## var j := UiJump.make(parent, way, i) for the jump from way[i] to way[i + 1] (system ids, Systems.path); j.middle = when the view behind it may change; await j.done
signal middle
signal done
const LEN := 2.8
const BRIEF := 1.0
var a := Ui.CYAN
var b := Ui.PINK
var way := []
var leg := 0
var passing := false        ## there is another gate behind this one
var t := 0.0
var rate := 1.0
var half := false

static func make(parent: Node, systems: Array, i: int) -> UiJump:
	var j := UiJump.new()
	j.way = systems
	j.leg = i
	j.passing = i + 2 < systems.size()
	if j.passing: j.rate = LEN / BRIEF
	j.a = Ui.col_of(Systems.info(systems[i]))
	j.b = Ui.col_of(Systems.info(systems[i + 1]))
	j.z_index = 80
	j.mouse_filter = Control.MOUSE_FILTER_IGNORE
	parent.add_child(j)
	j.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	return j

func skip() -> void: rate = maxf(rate, 4.0)

func _process(dt: float) -> void:
	t += minf(dt, 0.05) * rate / LEN
	if t > 0.5 and not half:
		half = true
		middle.emit()
	queue_redraw()
	if t >= 1.0:
		set_process(false)
		done.emit()
		queue_free()

func _draw() -> void:
	var c := size * 0.5
	var col := a.lerp(b, smoothstep(0.35, 0.75, t))
	var open := clampf(t / 0.16, 0.0, 1.0) * clampf((1.0 - t) / 0.14, 0.0, 1.0)      # the tunnel opens as a hexagon and closes again
	var far := size.length() * 0.62
	var hex := func(r: float, rot: float) -> PackedVector2Array:
		var q := PackedVector2Array()
		for i in 7: q.append(c + Vector2.from_angle(rot + TAU * i / 6.0) * r * Vector2(1.25, 0.86))
		return q
	draw_colored_polygon(hex.call(far * 1.3 * open + 1.0, 0.0).slice(0, 6), Color("05030d").lerp(col, 0.06))
	var fly := t * t * 7.0 + t * 4.0
	var rng := RandomNumberGenerator.new()
	rng.seed = 7
	for i in 6:                                                                        # rails along the corners
		var d := Vector2.from_angle(TAU * i / 6.0) * Vector2(1.25, 0.86)
		draw_line(c + d * 30.0, c + d * far * 1.3 * open, Color(col, 0.5), 3.0, true)
	for i in 14:                                                                       # lit wall plates between the rails
		var z := fposmod(float(i) / 14.0 + fly * 0.35, 1.0)
		var r := 26.0 * pow(far * 1.4 / 26.0, z)
		var r2 := r * 1.34
		if r2 > far * 1.3 * open: continue
		var k := (i * 5) % 6
		for m in [k, (k + 3) % 6]:
			var e := Vector2.from_angle(TAU * m / 6.0) * Vector2(1.25, 0.86)
			var g := Vector2.from_angle(TAU * (m + 1) / 6.0) * Vector2(1.25, 0.86)
			draw_colored_polygon(PackedVector2Array([c + e * r, c + g * r, c + g * r2, c + e * r2]), Color(col.lerp(Ui.PINK, 0.6 if i % 3 == 0 else 0.0), 0.1 + 0.34 * z))
	for i in 16:                                                                       # frames rushing at the viewer
		var z := fposmod(float(i) / 16.0 + fly * 0.35, 1.0)
		var r := 26.0 * pow(far * 1.4 / 26.0, z)
		if r > far * 1.3 * open: continue
		var k: Color = [col, Color.WHITE, col, a.lerp(Ui.PINK, 0.5)][i % 4]
		draw_polyline(hex.call(r, 0.05 * sin(fly + i)), Color(k, 0.16 * z), 3.0 + 26.0 * z, true)
		draw_polyline(hex.call(r, 0.05 * sin(fly + i)), Color(k, 0.25 + 0.75 * z), 1.5 + 7.0 * z * z, true)
	for i in 70:                                                                       # speed lines
		var d := Vector2.from_angle(rng.randf() * TAU)
		var z := fposmod(rng.randf() + fly * (0.5 + 0.5 * rng.randf()), 1.0)
		var r0 := 60.0 + far * z * z
		if r0 > far * 1.2 * open: continue
		draw_line(c + d * r0, c + d * (r0 + 30.0 + 420.0 * z * z), Color([col, Color.WHITE, Ui.GOLD][i % 3], 0.2 + 0.7 * z), 1.0 + 4.0 * z, true)
	draw_circle(c, 90.0, Color(col, 0.35 * open), true, -1.0, true)
	draw_circle(c, 34.0 + 10.0 * sin(t * 40.0), Color(1, 1, 1, 0.9 * open), true, -1.0, true)
	if open > 0.4:                                                                     # your ship, seen from behind
		var p := c + Vector2(sin(t * 17.0) * 26.0, size.y * 0.20 + cos(t * 13.0) * 14.0)
		var rot := sin(t * 11.0) * 0.16
		var s := size.y / 1080.0 * 2.3
		for q in [-14.0, 14.0]:
			var e := p + Vector2(q, 12).rotated(rot) * s
			draw_colored_polygon(PackedVector2Array([e + Vector2(-7, 0) * s, e + Vector2(7, 0) * s, e + Vector2(0, 46 + 14 * sin(t * 90.0)) * s]), Color(Ui.CYAN, 0.75))
		var pts := PackedVector2Array()
		for q in [[0, -26], [9, -10], [46, 6], [52, 16], [20, 14], [12, 20], [-12, 20], [-20, 14], [-52, 16], [-46, 6], [-9, -10]]: pts.append(p + Vector2(q[0], q[1]).rotated(rot) * s)
		Ui.ink_poly(self, pts, Color("e9eef8"), 7.0)
		Ui.neon(self, Ui.closed(pts), Ui.CYAN, 3.0)
		for q in [-14.0, 14.0]: draw_circle(p + Vector2(q, 14).rotated(rot) * s, 6.0 * s, Color.WHITE, true, -1.0, true)
	if passing: _sign("PASSING THROUGH", leg + 1, b, clampf(t / 0.12, 0.0, 1.0))
	else:
		_sign("LEAVING", leg, a, clampf(t / 0.08, 0.0, 1.0) * clampf((0.42 - t) / 0.05, 0.0, 1.0))
		_sign("ARRIVING AT", leg + 1, b, clampf((t - 0.44) / 0.12, 0.0, 1.0))
	_draw_way()
	var flash := maxf(1.0 - absf(t - 0.08) / 0.08, 1.0 - absf(t - 0.95) / 0.07)
	if flash > 0.0: draw_rect(Rect2(Vector2.ZERO, size), Color(1, 1, 1, 0.7 * flash))

## A small line and under it the name of a system. k: 0 = not there, 1 = stamped.
func _sign(what: String, i: int, col: Color, k: float) -> void:
	if k <= 0.0: return
	var y := size.y * 0.09
	Ui.text(self, Vector2(0, y), what, 54, Color(Ui.TEXT, k), {"title": true, "w": size.x, "al": 1, "ink": 14, "ink_col": Color(Ui.INK, k)})
	Ui.text(self, Vector2(0, y + 58.0), Systems.info(way[i]).name, int(150.0 + 70.0 * (1.0 - k)), Color(col.lerp(Color.WHITE, 0.25), k), {"title": true, "w": size.x, "al": 1, "ink": 30, "ink_col": Color(Ui.INK, k)})

## Every system on the way, and the ship between the two of this jump.
func _draw_way() -> void:
	var gap := minf(420.0, (size.x - 300.0) / maxf(1.0, way.size() - 1.0))
	var from := Vector2(size.x * 0.5 - gap * (way.size() - 1) * 0.5, size.y - 150.0)
	draw_colored_polygon(PackedVector2Array([Vector2(0, from.y - 50), Vector2(size.x, from.y - 62), Vector2(size.x, from.y + 86), Vector2(0, from.y + 98)]), Color(Ui.INK, 0.8))
	var now := leg + smoothstep(0.1, 0.9, t)
	draw_line(from, from + Vector2(gap * (way.size() - 1), 0), Ui.DIM, 5.0, true)
	draw_line(from, from + Vector2(gap * now, 0), Ui.GOLD, 9.0, true)
	for i in way.size():
		var p := from + Vector2(gap * i, 0)
		var on := i == leg + 1
		draw_circle(p, 22.0, Ui.INK, true, -1.0, true)
		draw_circle(p, 16.0, Ui.col_of(Systems.info(way[i])), true, -1.0, true)
		Ui.text(self, p + Vector2(-gap * 0.5, 28), Systems.info(way[i]).name, 34, Ui.GOLD if on else Ui.TEXT, {"title": true, "w": gap, "al": 1})
	var s := from + Vector2(gap * now, 0)
	Ui.ink_poly(self, PackedVector2Array([s + Vector2(26, 0), s + Vector2(-16, -17), s + Vector2(-8, 0), s + Vector2(-16, 17)]), Color.WHITE, 6.0)
