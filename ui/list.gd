class_name UiList
extends ScrollContainer
## Vertical list of UiBtn rows and headings that scrolls with the focus. Rows have a key, so a rebuilt list can keep its place.
var box: VBoxContainer
var rows := []
var keys := []

static func make(parent: Node, r: Rect2) -> UiList:
	var l := UiList.new()
	l.position = r.position
	l.size = r.size
	l.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	l.follow_focus = true
	var m := MarginContainer.new()
	m.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	for s in ["left", "right", "top", "bottom"]: m.add_theme_constant_override("margin_" + s, 10)
	l.box = VBoxContainer.new()
	l.box.add_theme_constant_override("separation", 4)
	m.add_child(l.box)
	l.add_child(m)
	var bar := l.get_v_scroll_bar()
	for n in ["scroll", "grabber", "grabber_highlight", "grabber_pressed"]:
		var sb := StyleBoxFlat.new()
		sb.bg_color = Color(Ui.INK, 0.5) if n == "scroll" else Color(Ui.CYAN, 0.7)
		sb.content_margin_left = 5
		sb.content_margin_right = 5
		sb.set_corner_radius_all(5)
		bar.add_theme_stylebox_override(n, sb)
	parent.add_child(l)
	return l

func clear() -> void:
	for c in box.get_children():
		box.remove_child(c)
		c.queue_free()
	rows.clear()
	keys.clear()

func heading(s: String, col := Ui.GOLD, note := "") -> void:
	var c := UiPanel.new()
	c.frame = false
	c.mouse_filter = Control.MOUSE_FILTER_IGNORE
	c.custom_minimum_size = Vector2(0, 46)
	c.painter = func(q):
		var w := Ui.text(q, Vector2(8, 4), s, 30, col, {"title": true})
		if note != "": Ui.text(q, Vector2(w + 28, 9), note, 24, Ui.DIM, {"w": q.size.x - w - 40.0})
	box.add_child(c)

func row(key: String, b: UiBtn) -> UiBtn:
	b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	box.add_child(b)
	rows.append(b)
	keys.append(key)
	return b

func done() -> void: Ui.chain(rows)

func focused() -> int:
	for i in rows.size():
		if rows[i].has_focus(): return i
	return -1

func grab(key := "", idx := 0) -> bool:
	if rows.is_empty(): return false
	var i := keys.find(key)
	if i < 0: i = clampi(idx, 0, rows.size() - 1)
	Ui.grab(rows[i])
	return true
