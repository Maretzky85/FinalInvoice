class_name UiModal
extends Control
## Question box: UiModal.ask(parent, title, text, [[label, callable, {button opts}], ...]). Cancel closes it. Traps focus, gives it back.
## A text that is too long for the screen scrolls: left and right on any button, or the mouse wheel.
signal closed
var back: Control
var box: UiPanel
var on_cancel := Callable()
var must := false          ## only a button answers it: back shakes the box and leaves it open

## aside = room kept free on the right for a picture.
static func ask(parent: Control, title: String, text: String, options: Array, col := Ui.CYAN, start := 0, w := 900.0, aside := 0.0) -> UiModal:
	var m := UiModal.new()
	m.back = parent.get_viewport().gui_get_focus_owner()
	m.z_index = 40
	parent.add_child(m)
	var sz := parent.size
	m.position = Vector2(-600, 0)
	m.size = sz + Vector2(1200, 0)
	var th := Ui.para_h(text, w - 100.0, 28) if text != "" else 0.0
	var bh := 0.0
	for o in options: bh += float((o[2] if o.size() > 2 else {}).get("h", 76.0)) + 10.0
	var room := sz.y - 60.0 - 154.0 - bh
	var long := th > room
	if long: th = room
	var h := 130.0 + th + bh + 24.0
	m.box = UiPanel.make(m, Rect2(600 + (sz.x - w - aside) * 0.5, (sz.y - h) * 0.5, w, h), col, func(c):
		Ui.text(c, Vector2(50, 28), title, 56, col, {"title": true, "w": w - 100.0})
		if long: Ui.text(c, Vector2(50, 66 + th), "Left and right: read on", 24, Ui.DIM)
		else: Ui.para(c, Vector2(50, 100), text, w - 100.0, 28))
	var page: UiList = _page(m.box, Rect2(40, 90, w - 80.0, th - 30.0), text) if long else null
	var y := 116.0 + th
	var btns := []
	for o in options:
		var op: Dictionary = (o[2] if o.size() > 2 else {}).duplicate()
		var oh: float = op.get("h", 76.0)
		op.erase("h")
		var cb: Callable = o[1]
		var b := UiBtn.at(m.box, Rect2(44, y, w - 88, oh), o[0], func():
			m.close()
			if cb.is_valid(): cb.call(), op)
		if long: b.on_side = func(d): page.scroll_vertical += d * 190
		y += oh + 10.0
		btns.append(b)
	Ui.chain(btns)
	Ui.grab(btns[start])
	Ui.pop(m.box)
	return m

static func _page(on: Control, r: Rect2, text: String) -> UiList:
	var l := UiList.make(on, r)
	var c := UiPanel.new()
	c.frame = false
	c.mouse_filter = Control.MOUSE_FILTER_IGNORE
	c.custom_minimum_size = Vector2(0, Ui.para_h(text, r.size.x - 50.0, 28))
	c.painter = func(q): Ui.para(q, Vector2.ZERO, text, r.size.x - 50.0, 28)
	l.box.add_child(c)
	return l

func close() -> void:
	closed.emit()
	if back and is_instance_valid(back): Ui.grab(back)
	queue_free()

func _draw() -> void: draw_rect(Rect2(Vector2.ZERO, size), Color(Ui.INK, 0.72))

func _unhandled_input(e: InputEvent) -> void:
	for a in Pad.MENU:
		if e.is_action_pressed(a):
			get_viewport().set_input_as_handled()
			if must and a in ["ui_cancel", "pause"]:
				Sfx.play("ui_deny")
				Ui.shake(box, 8.0, 0.2)
			elif a in ["ui_cancel", "pause"]:
				Sfx.play("ui_back")
				close()
				if on_cancel.is_valid(): on_cancel.call()
			return
