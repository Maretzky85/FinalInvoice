class_name UiJump
extends Control
## The flight through a gate: a light tunnel from one system colour to the next with the name stamped at the end. LEN seconds, or BRIEF for a system one only passes; skip() hurries it.
## var j := UiJump.make(parent, from, to, brief); j.middle = when the view behind it may change; await j.done
signal middle
signal done
const LEN := 2.8
const BRIEF := 1.0
var a := Ui.CYAN
var b := Ui.PINK
var title := ""
var t := 0.0
var rate := 1.0
var half := false

static func make(parent: Node, from: String, to: String, brief := false) -> UiJump:
	var j := UiJump.new()
	if brief: j.rate = LEN / BRIEF
	j.a = Ui.col_of(Systems.info(from))
	j.b = Ui.col_of(Systems.info(to))
	j.title = Systems.info(to).name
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
	var w := clampf((t - 0.42) / 0.12, 0.0, 1.0)
	if w > 0.0: Ui.text(self, Vector2(0, c.y - size.y * 0.36), title, int(170.0 + 90.0 * (1.0 - w)), Color(b.lerp(Color.WHITE, 0.25), w), {"title": true, "w": size.x, "al": 1, "ink": 30, "ink_col": Color(Ui.INK, w)})
	var flash := maxf(1.0 - absf(t - 0.08) / 0.08, 1.0 - absf(t - 0.95) / 0.07)
	if flash > 0.0: draw_rect(Rect2(Vector2.ZERO, size), Color(1, 1, 1, 0.7 * flash))
