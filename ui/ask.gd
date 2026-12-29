class_name UiAsk
extends Control
## One line of text from the player: UiAsk.open(parent, title, example, start, func(s)). Enter = done, Escape = never mind (with `always`: the same as nothing written; a pad can close it with any of its two buttons).
var back: Control
var line: LineEdit
var cb: Callable
var always := false
var on_cancel := Callable()      ## instead of what Escape or B would do

static func open(parent: Control, title: String, hint: String, start: String, then: Callable, always := false) -> UiAsk:
	var o := UiAsk.new()
	o.cb = then
	o.always = always
	o.back = parent.get_viewport().gui_get_focus_owner()
	o.size = parent.size
	o.z_index = 40                 # like a question box: above MY NOTES (38)
	parent.add_child(o)
	var w := 1300.0
	var box := UiPanel.make(o, Rect2((o.size.x - w) * 0.5, o.size.y * 0.5 - 130, w, 240), Ui.GOLD, func(c):
		Ui.text(c, Vector2(44, 24), title, 50, Ui.GOLD, {"title": true})
		Ui.text(c, Vector2(46, 88), hint, 26, Ui.DIM, {"w": w - 90.0}), {"fill": Ui.INK})
	o.line = LineEdit.new()
	o.line.position = Vector2(44, 138)
	o.line.size = Vector2(w - 88, 64)
	o.line.add_theme_font_size_override("font_size", 32)
	o.line.text = start
	o.line.max_length = 300
	box.add_child(o.line)
	o.line.text_submitted.connect(o._done)
	o.line.grab_focus()
	o.line.caret_column = start.length()
	return o

func _done(s: String) -> void:
	_shut()
	cb.call(s)

func _shut() -> void:
	queue_free()
	if back and is_instance_valid(back): Ui.grab(back)

func _input(e: InputEvent) -> void:
	if e is InputEventKey and e.keycode == KEY_BACKSPACE:          # also means "back" in the menus, and then a LineEdit stops typing
		get_viewport().set_input_as_handled()
		if not e.pressed: return
		if line.has_selection(): line.delete_text(line.get_selection_from_column(), line.get_selection_to_column())
		else: line.delete_char_at_caret()
	elif e.is_action_pressed("ui_cancel") and not (e is InputEventKey and e.keycode != KEY_ESCAPE):
		get_viewport().set_input_as_handled()
		if on_cancel.is_valid():
			_shut()
			on_cancel.call()
		elif always: _done("")
		else: _shut()
	elif always and e is InputEventJoypadButton and e.is_action_pressed("ui_accept"):
		get_viewport().set_input_as_handled()
		_done(line.text)

## No key gets past the box to the page behind it, where a space or a P would sign and leave.
func _unhandled_input(e: InputEvent) -> void:
	if not e is InputEventKey and not e is InputEventJoypadButton: return
	get_viewport().set_input_as_handled()
	if not line.has_focus(): line.grab_focus()

func _draw() -> void: draw_rect(Rect2(Vector2(-900, 0), size + Vector2(1800, 0)), Color(Ui.INK, 0.7))
