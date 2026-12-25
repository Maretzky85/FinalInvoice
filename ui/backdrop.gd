class_name UiBackdrop
extends Control
## Animated scene behind the menus: Tron grid + a skyline chosen by the location's "look".
const LOOKS := {
	"title": {"line": "28e6ff", "top": "05030d", "low": "43104f", "sun": 0.25, "sun_col": "ff2e88", "sp": 0.7},
	"map": {"line": "3a5cff", "top": "04030b", "low": "0d1030", "sun": 0.0, "sp": 0.15, "hor": 0.86},
	"paper": {"line": "5a3cff", "top": "07050f", "low": "1a1038", "sun": 0.0, "sp": 0.2, "hor": 0.7},
	"port": {"line": "28e6ff", "top": "060a1c", "low": "14506e", "sun": 0.15, "sun_col": "ff9a2e", "sp": 0.25},
	"yard": {"line": "a8d84a", "top": "0a0d10", "low": "4a5a1c", "sun": 0.13, "sun_col": "ffb02e", "sp": 0.15},
	"dome": {"line": "8ff5ff", "top": "04040c", "low": "2a2f55", "sun": 0.12, "sun_col": "4a8cff", "sp": 0.12},
	"casino": {"line": "ff5fa8", "top": "0b0312", "low": "5a1050", "sun": 0.0, "sp": 0.3},
	"mine": {"line": "ff7a3c", "top": "14060a", "low": "7a2a14", "sun": 0.09, "sun_col": "ffd9a0", "sp": 0.12},
	"bazaar": {"line": "ffc24d", "top": "160812", "low": "8a3c1c", "sun": 0.17, "sun_col": "ff6a3c", "sp": 0.12},
	"gate": {"line": "4dff9a", "top": "010806", "low": "06402c", "sun": 0.0, "sp": 0.8},
	"core": {"line": "c45cff", "top": "05020c", "low": "2c1060", "sun": 0.0, "sp": 1.2},
}
var look := "title"
var dim := 0.0             ## darkening for screens full of panels
var sky: ColorRect
var t := 0.0
var _hy := 0.0

static func make(parent: Node, l: String, darken := 0.0) -> UiBackdrop:
	var b := UiBackdrop.new()
	b.look = l if LOOKS.has(l) or Skyline.LOOKS.has(l) else "port"
	b.dim = darken
	parent.add_child(b)
	return b

func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	var d := info()
	sky = ColorRect.new()
	sky.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	sky.mouse_filter = Control.MOUSE_FILTER_IGNORE
	sky.show_behind_parent = true
	var m := ShaderMaterial.new()
	m.shader = load("res://ui/grid.gdshader")
	for k in [["line", "line"], ["sky_top", "top"], ["sky_low", "low"], ["sun_col", "sun_col"]]:
		if d.has(k[1]): m.set_shader_parameter(k[0], Color(d[k[1]]))
	m.set_shader_parameter("sun", d.sun)
	m.set_shader_parameter("speed", d.sp)
	m.set_shader_parameter("px", size)
	m.set_shader_parameter("horizon", d.get("hor", 0.6))
	m.set_shader_parameter("sun_pos", Vector2(0.5, 0.42) if look == "title" else Vector2(0.72, 0.34))
	sky.material = m
	add_child(sky)
	_hy = size.y * float(d.get("hor", 0.6))

func info() -> Dictionary: return LOOKS[look] if LOOKS.has(look) else Skyline.LOOKS[look]

func _process(dt: float) -> void:
	t += dt
	if look in ["casino", "gate", "core", "port", "yard", "bazaar"] or Skyline.LOOKS.has(look): queue_redraw()

func _draw() -> void:
	var col := Color(info().line)
	var rng := RandomNumberGenerator.new()
	rng.seed = hash(look)
	match look:
		"port": _port(rng, col)
		"yard": _yard(rng, col)
		"dome": _dome(rng, col)
		"casino": _casino(rng, col)
		"mine": _mine(rng, col)
		"bazaar": _bazaar(rng, col)
		"gate": _gate(rng, col)
		"core": _core(rng, col)
		_: if Skyline.LOOKS.has(look): Skyline.draw(self, look, _hy, t, rng, col)
	if dim > 0.0: draw_rect(Rect2(Vector2.ZERO, size), Color(Ui.INK, dim))

const DARK := Color("0b0a18")

func _shape(pts: Array, col := DARK, edge := Color.TRANSPARENT, ox := 0.0) -> void:
	var q := PackedVector2Array()
	for p in pts: q.append(Vector2(ox + p[0], _hy + p[1]))
	draw_colored_polygon(q, col)
	if edge.a > 0.0: Ui.neon(self, Ui.closed(q), edge, 2.0, 0.8)

func _rect(x: float, y: float, w: float, h: float, col := DARK, edge := Color.TRANSPARENT) -> void:
	_shape([[x, y], [x + w, y], [x + w, y + h], [x, y + h]], col, edge)

func _towers(rng: RandomNumberGenerator, col: Color, hmin: float, hmax: float) -> void:
	var x := -20.0
	while x < size.x:
		var w := rng.randf_range(50, 130)
		var h := rng.randf_range(hmin, hmax)
		_rect(x, -h, w, h + 2, DARK.lerp(col, 0.07))
		for i in int(w * h / 1500.0):
			if rng.randf() < 0.55:
				draw_rect(Rect2(x + 8 + floorf(rng.randf() * (w - 16) / 14.0) * 14.0, _hy - h + 10 + floorf(rng.randf() * (h - 14) / 18.0) * 18.0, 6, 9), Color(col.lerp(Ui.GOLD, rng.randf()), 0.75))
		x += w + rng.randf_range(-6, 26)

func _port(rng: RandomNumberGenerator, col: Color) -> void:
	_towers(rng, col, 40, 190)
	for x in [size.x * 0.17, size.x * 0.44, size.x * 0.87]:          # rockets on their pads
		_shape([[-26, 0], [-26, -190], [0, -270], [26, -190], [26, 0]], Color("1a1838"), Color(col, 0.8), x)
		_shape([[-26, -50], [-62, 0], [-26, 0]], Color("ff5240"), Color.TRANSPARENT, x)
		_shape([[26, -50], [62, 0], [26, 0]], Color("ff5240"), Color.TRANSPARENT, x)
		draw_circle(Vector2(x, _hy - 170), 11, col, true, -1.0, true)
		_rect(x + 74, -250, 12, 250, DARK, Color(Ui.ORANGE, 0.5))
		_rect(x + 30, -140, 46, 8)
	for i in 3:                                                        # traffic
		var tx := fposmod(t * (60.0 + 25.0 * i) + i * 700.0, size.x + 400.0) - 200.0
		var y := _hy - 330.0 - i * 70.0
		Ui.neon(self, PackedVector2Array([Vector2(tx - 150, y), Vector2(tx, y)]), Color(Ui.ORANGE, 0.6), 2.0)
		draw_circle(Vector2(tx, y), 5, Color.WHITE)

func _yard(rng: RandomNumberGenerator, col: Color) -> void:
	for k in 7:
		var x := size.x * (k + 0.2) / 6.6
		var pts := [[-230, 2]]
		for i in 9: pts.append([-190 + i * 46 + rng.randf_range(-12, 12), -sin(PI * (i + 0.5) / 9.0) * rng.randf_range(90, 210) - rng.randf_range(0, 24)])
		pts.append([230, 2])
		_shape(pts, DARK.lerp(col, 0.05 + 0.05 * (k % 2)), Color(col, 0.35), x)
		for i in 4: _shape([[0, 0], [rng.randf_range(20, 70), -8], [rng.randf_range(20, 60), -22], [4, -16]], DARK.lerp(Color("ff7a3c"), rng.randf_range(0.2, 0.5)), Color.TRANSPARENT, x + rng.randf_range(-120, 80))
	var cx := size.x * 0.62 + sin(t * 0.4) * 90.0                      # magnet crane
	_rect(size.x * 0.52, -430, 18, 430, DARK, Color(Ui.GOLD, 0.7))
	_rect(size.x * 0.48, -440, 520, 16, DARK, Color(Ui.GOLD, 0.7))
	draw_line(Vector2(cx, _hy - 425), Vector2(cx, _hy - 270), Color("8890a8"), 3.0)
	_shape([[-44, -270], [44, -270], [34, -244], [-34, -244]], Color("ff5240"), Color.TRANSPARENT, cx)
	_shape([[-40, -244], [20, -240], [46, -214], [-10, -206]], Color("3a3a55"), Color(col, 0.6), cx)

func _dome(rng: RandomNumberGenerator, col: Color) -> void:
	var pts := [[0, 2]]
	for i in 24: pts.append([size.x * i / 23.0, -20 - rng.randf_range(0, 60)])
	pts.append([size.x, 2])
	_shape(pts, Color("171833"))
	for d in [[0.2, 170.0], [0.5, 240.0], [0.84, 150.0]]:
		var a := []
		for i in 17: a.append([cos(PI - PI * i / 16.0) * d[1], -sin(PI * i / 16.0) * d[1] * 0.75])
		_shape(a, Color("1d2146"), Color(col, 0.8), size.x * d[0])
		for i in range(-2, 3): _shape([[i * d[1] * 0.3 - 20, -8], [i * d[1] * 0.3 - 20, -58], [i * d[1] * 0.3 + 20, -58], [i * d[1] * 0.3 + 20, -8]], Color("0f1128"), Color(Ui.GOLD if i % 2 == 0 else col, 0.55), size.x * d[0])
	for i in 8: _rect(size.x * (0.29 + i * 0.012), -34 - (i % 3) * 26, 20, 26, Color("2a2f5a"), Color(col, 0.25))

func _casino(rng: RandomNumberGenerator, col: Color) -> void:
	_towers(rng, col, 50, 230)
	_rect(size.x * 0.33, -330, 420, 332, Color("1c0a30"), col)
	for i in 14:
		var on := (i + int(t * 8.0)) % 3 == 0
		draw_circle(Vector2(size.x * 0.33 + 15 + i * 30, _hy - 318), 7, Ui.GOLD if on else Color("5a3a20"), true, -1.0, true)
	Ui.text(self, Vector2(size.x * 0.33, _hy - 290), "NO REFUNDS", 74, col.lerp(Color.WHITE, 0.35 + 0.25 * sin(t * 5.0)), {"title": true, "w": 420.0, "al": 1})
	for d in [[0.15, -420.0, 0.5], [0.73, -470.0, 1.4], [0.88, -330.0, 2.6]]:   # floating dice
		var c := Vector2(size.x * d[0], _hy + d[1] + sin(t * 0.8 + d[2]) * 26.0)
		var q := PackedVector2Array()
		for i in 4: q.append(c + Vector2.from_angle(t * 0.3 * d[2] + PI / 2 * i) * 62.0)
		Ui.ink_poly(self, q, Color("f3ecd8"), 5.0)
		for i in 5: draw_circle(c + (Vector2.from_angle(t * 0.3 * d[2] + PI / 2 * i) * 32.0 if i < 4 else Vector2.ZERO), 7, Ui.PINK, true, -1.0, true)

func _mine(rng: RandomNumberGenerator, col: Color) -> void:
	for lay in 2:
		var pts := [[0, 2]]
		for i in 14: pts.append([size.x * i / 13.0, -rng.randf_range(60, 210) * (1.0 - 0.45 * lay)])
		pts.append([size.x, 2])
		_shape(pts, Color("4a1a14") if lay == 0 else Color("25101a"))
	for x in [size.x * 0.24, size.x * 0.58, size.x * 0.86]:
		_shape([[-60, 0], [-12, -260], [12, -260], [60, 0], [44, 0], [0, -220], [-44, 0]], DARK, Color(col, 0.7), x)
		draw_arc(Vector2(x, _hy - 272), 26, 0, TAU, 20, Ui.GOLD, 5.0, true)
		_rect(x - 150, -56, 100, 58, DARK, Color(Ui.GOLD, 0.4))
		for i in 3: draw_rect(Rect2(x - 138 + i * 30, _hy - 40, 16, 14), Color(Ui.GOLD, 0.8))

func _bazaar(rng: RandomNumberGenerator, col: Color) -> void:
	_towers(rng, col, 20, 90)
	for k in 9:
		var x := size.x * (k + 0.5) / 9.0
		var h := rng.randf_range(110, 210)
		var c: Color = [Ui.PINK, Ui.CYAN, Ui.GOLD, Ui.ORANGE][k % 4]
		_shape([[-100, -h * 0.5], [0, -h], [100, -h * 0.5], [84, 0], [-84, 0]], DARK.lerp(c, 0.2), Color(c, 0.7), x)
		_shape([[-30, 0], [0, -h * 0.55], [30, 0]], Color("070510"), Color.TRANSPARENT, x)
	for r in 2:
		var pts := PackedVector2Array()
		for i in 41:
			var u := i / 40.0
			pts.append(Vector2(size.x * u, _hy - 300 - r * 80 + sin(u * PI * 4.0) * 0.0 + absf(sin(u * PI * 4.0)) * 60.0 + sin(t + u * 20.0) * 4.0))
		draw_polyline(pts, Color("3a2430"), 3.0, true)
		for i in range(1, 40, 2): draw_circle(pts[i] + Vector2(0, 10), 8, [Ui.GOLD, Ui.PINK, Ui.CYAN][i % 3], true, -1.0, true)

func _gate(rng: RandomNumberGenerator, col: Color) -> void:
	for i in 40:                                                       # falling digits
		var x := rng.randf() * size.x
		var sp := rng.randf_range(40, 130)
		for j in 5: Ui.text(self, Vector2(x, fposmod(t * sp + rng.randf() * 900.0, _hy + 100) - 100 - j * 30), str((int(t * 6.0) + i * 7 + j * 3) % 10), 26, Color(col, 0.5 - 0.09 * j))
	var c := size.x * 0.5
	for i in 4:
		var g := 250.0 + i * 70.0 + 10.0 * sin(t * 2.0 - i)
		_shape([[-g, 0], [-g, -g * 0.9], [-g * 0.6, -g * 1.2], [g * 0.6, -g * 1.2], [g, -g * 0.9], [g, 0]], Color(DARK, 0.35), Color(col, 0.8 - i * 0.18), c)

func _core(rng: RandomNumberGenerator, col: Color) -> void:
	for i in 26:
		var p := Vector2(rng.randf() * size.x, rng.randf() * _hy * 0.95 + sin(t * 0.7 + i) * 14.0)
		var s := rng.randf_range(16, 70)
		var c: Color = [col, Ui.CYAN, Ui.PINK][i % 3]
		var a := [Vector2(0, -s), Vector2(s * .87, -s * .5), Vector2(s * .87, s * .5), Vector2(0, s), Vector2(-s * .87, s * .5), Vector2(-s * .87, -s * .5)]
		var q := PackedVector2Array()
		for v in a: q.append(p + v)
		draw_colored_polygon(q, Color(DARK.lerp(c, 0.12), 0.9))
		Ui.neon(self, Ui.closed(q), Color(c, 0.7), 2.0, 0.6)
		for j in [1, 3, 5]: draw_line(p, q[j], Color(c, 0.6), 2.0, true)
	Ui.text(self, Vector2(size.x * 0.3, _hy - 260), "THE ROUNDING ERR", 84, Color(Ui.PINK, 0.9 if fmod(t, 3.1) > 0.12 else 0.25), {"title": true})
