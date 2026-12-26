class_name UiBtn
extends BaseButton
## Comic button. Works with pad, keyboard and mouse: hover = focus, click / accept = go, right click / "alt" action = alt.
signal go
signal alt
var title := ""
var sub := ""
var right := ""            ## text on the right side (prices)
var right_sub := ""
var money := false         ## the right side is a price: keeps its colour when chosen
var price := 0:            ## money: below 0 = the player pays (red), above 0 = the player gets it (green)
	set(v):
		price = v
		right = Ui.cr(v)
		right_col = Ui.cash(v)
		money = true
var right_col := Ui.GOLD
var accent := Ui.CYAN
var icon := ""
var font_size := 32
var dull := false          ## can be focused but not used: plays "denied"
var pips := Vector2i.ZERO  ## (level, max)
var painter := Callable()  ## func(btn, heat, ink_color): extra drawing
var on_side := Callable()  ## func(dir: int): left/right while focused (sliders)
var snd := "ui_ok"
var center := false
var plain := false         ## no title font
var badge := ""
var heat := 0.0
var skew := 10.0
var t := 0.0

static func make(text: String, cb := Callable(), o := {}) -> UiBtn:
	var b := UiBtn.new()
	b.title = text
	for k in o:
		if k == "h": b.custom_minimum_size.y = o[k]
		elif k == "w": b.custom_minimum_size.x = o[k]
		elif k == "on_alt": b.alt.connect(o[k])
		elif k == "on_focus": b.focus_entered.connect(o[k])
		else: b.set(k, o[k])
	if b.custom_minimum_size.y == 0.0: b.custom_minimum_size.y = 64
	if cb.is_valid(): b.go.connect(cb)
	return b

static func at(parent: Node, r: Rect2, text: String, cb := Callable(), o := {}) -> UiBtn:
	var b := make(text, cb, o)
	b.position = r.position
	b.custom_minimum_size = r.size
	b.size = r.size
	parent.add_child(b)
	return b

func _init() -> void:
	focus_mode = Control.FOCUS_ALL
	action_mode = BaseButton.ACTION_MODE_BUTTON_PRESS
	mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	mouse_entered.connect(func():
		if not has_focus() and is_visible_in_tree(): grab_focus())
	focus_entered.connect(func():
		if not Ui.quiet: Sfx.play("ui_move", -6.0)
		set_process(true))
	focus_exited.connect(func(): set_process(true))

func _pressed() -> void:
	if dull:
		Sfx.play("ui_deny")
		Ui.shake(self, 8.0, 0.2)
		return
	if snd != "": Sfx.play(snd)
	go.emit()

func _gui_input(e: InputEvent) -> void:
	if on_side.is_valid():
		for d in [["ui_left", -1], ["ui_right", 1]]:
			if e.is_action_pressed(d[0], true) and (not e is InputEventJoypadMotion or Input.is_action_just_pressed(d[0])):
				on_side.call(d[1])
				accept_event()
				return
	var rmb: bool = e is InputEventMouseButton and e.pressed and e.button_index == MOUSE_BUTTON_RIGHT
	if rmb or (e.is_action_pressed("alt") and not e.is_echo()):
		if alt.get_connections().size() > 0:
			alt.emit()
			accept_event()

func _process(dt: float) -> void:
	t += dt
	var want := 1.0 if has_focus() else 0.0
	heat = move_toward(heat, want, dt * 9.0)
	pivot_offset = size * 0.5
	var s := 1.0 + 0.018 * heat
	scale = Vector2(s, s)
	z_index = 1 if heat > 0.0 else 0
	queue_redraw()
	if want == 0.0 and heat == 0.0: set_process(false)

func _draw() -> void:
	var r := Rect2(Vector2(4, 4), size - Vector2(12, 12))
	var q := Ui.quad(r, skew, 2.5, int(size.x) + title.length())
	var ac := accent if not dull else accent.lerp(Color("6a6a85"), 0.55)
	draw_colored_polygon(Ui.shift(q, Vector2(6, 7)), Color(Ui.INK, 0.8))
	draw_colored_polygon(q, Ui.PANEL2.lerp(ac, heat))
	Ui.halftone(self, q, Color(ac.lerp(Color.WHITE, heat * 0.6), 0.12 + 0.18 * heat), 0.75)
	var c := Ui.closed(q)
	draw_polyline(c, Ui.INK, 8.0, true)
	var pulse := 0.75 + 0.25 * sin(t * 7.0)
	Ui.neon(self, c, Color(ac, 0.5).lerp(Color.WHITE, heat * 0.85), 2.0 + 1.6 * heat, heat * pulse * 1.6)
	var ink := Ui.TEXT.lerp(Ui.INK, 1.0 if heat > 0.5 else 0.0)
	if dull and heat <= 0.5: ink = Ui.DIM
	if painter.is_valid():
		painter.call(self, heat, ink)
		if title == "": return
	var x := 26.0
	if icon != "":
		Ui.icon(self, icon, Vector2(x + 18, size.y * 0.5 - 2), minf(22, size.y * 0.3), ac if heat <= 0.5 else Ui.TEXT)
		x += 52.0
	var rw := 0.0
	if right != "":
		var rc := right_col if heat <= 0.5 or money else Ui.INK
		if money and dull: rc = Ui.DIM
		var ry := size.y * 0.5 - 21.0 if right_sub == "" else size.y * 0.5 - 34.0
		if money and heat > 0.5:            # red on a bright button cannot be read: dark plate
			var pw := Ui.title_font().get_string_size(right, 0, -1, 32).x
			draw_rect(Rect2(size.x - 92 - pw, ry - 1, pw + 72, 42), Ui.INK)
		rw = Ui.text(self, Vector2(size.x - 330, ry), right, 32, rc, {"title": true, "w": 300.0, "al": 2})
		if money:
			Ui.cash_icon(self, Vector2(size.x - 30 - rw - 32, ry + 20), 12.0, price < 0 or right_col == Ui.RED, rc)
			rw += 56.0
		if right_sub != "": rw = maxf(rw, Ui.text(self, Vector2(size.x - 330, size.y * 0.5 + 2), right_sub, 24, ink if heat > 0.5 else Ui.DIM, {"w": 300.0, "al": 2}))
		rw += 24.0
	var w := size.x - x - 26.0 - rw
	var f := Ui.body_font() if plain else Ui.title_font()
	var h := f.get_height(font_size)
	var two := sub != "" or pips.y > 0
	var y := (size.y - h) * 0.5 - 2.0
	if two: y = size.y * 0.5 - h * 0.5 - 17.0
	Ui.text(self, Vector2(x, y), title, font_size, ink, {"title": not plain, "w": w, "al": 1 if center else 0})
	var sx := x
	if pips.y > 0:
		Ui.level_pips(self, Vector2(sx, size.y * 0.5 + 9), pips.x, pips.y, ac if heat <= 0.5 else Ui.TEXT)
		sx += pips.y * 18.0 + 14.0
	if sub != "": Ui.text(self, Vector2(sx, size.y * 0.5 + 2), sub, 24, ink if heat > 0.5 else Ui.DIM, {"w": w - (sx - x), "al": 1 if center else 0})
	if badge != "": Ui.caption(self, Vector2(size.x - 40 - Ui.title_font().get_string_size(badge, 0, -1, 24).x, -10), badge, 24, Ui.PINK, Color.WHITE)
