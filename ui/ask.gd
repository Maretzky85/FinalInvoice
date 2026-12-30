class_name UiAsk
extends UiSheet
## One line of text from the player: UiAsk.open(parent, title, example, start, func(s)). Enter = done, Escape = never mind (with `always`: the same as nothing written; a pad can close it with any of its two buttons).
var line: LineEdit
var cb: Callable
var always := false
var on_cancel := Callable()      ## instead of what Escape or B would do

var _title := ""
var _hint := ""
var _text := ""
var _caret := 0
var _most := 300

static func open(parent: Control, title: String, hint: String, start: String, then: Callable, always_ := false) -> UiAsk:
	var o := UiAsk.new()
	o.cb = then
	o.always = always_
	o._title = title
	o._hint = hint
	o._text = start
	o._caret = start.length()
	o.shade = 0.7
	o.lay(parent)
	return o

func build() -> void:
	var w := 1300.0
	var box := UiPanel.make(self, Rect2((size.x - w) * 0.5, size.y * 0.5 - 130, w, 240), Ui.GOLD, func(c):
		Ui.text(c, Vector2(44, 24), _title, 50, Ui.GOLD, {"title": true})
		Ui.text(c, Vector2(46, 88), _hint, 26, Ui.DIM, {"w": w - 90.0}), {"fill": Ui.INK})
	line = LineEdit.new()
	line.position = Vector2(44, 138)
	line.size = Vector2(w - 88, 64)
	line.add_theme_font_size_override("font_size", 32)
	line.max_length = _most
	line.text = _text
	box.add_child(line)
	line.text_submitted.connect(_done)
	line.grab_focus()
	line.caret_column = _caret

func keep() -> void:
	_text = line.text
	_caret = line.caret_column
	_most = line.max_length

func _done(s: String) -> void:
	close()
	cb.call(s)

func _input(e: InputEvent) -> void:
	if e is InputEventKey and e.keycode == KEY_BACKSPACE:          # also means "back" in the menus, and then a LineEdit stops typing
		get_viewport().set_input_as_handled()
		if not e.pressed: return
		if line.has_selection(): line.delete_text(line.get_selection_from_column(), line.get_selection_to_column())
		else: line.delete_char_at_caret()
	elif e.is_action_pressed("ui_cancel") and not (e is InputEventKey and e.keycode != KEY_ESCAPE):
		get_viewport().set_input_as_handled()
		if on_cancel.is_valid():
			close()
			on_cancel.call()
		elif always: _done("")
		else: close()
	elif always and e is InputEventJoypadButton and e.is_action_pressed("ui_accept"):
		get_viewport().set_input_as_handled()
		_done(line.text)

## No key gets past the box to the page behind it, where a space or a P would sign and leave.
func _unhandled_input(e: InputEvent) -> void:
	if not e is InputEventKey and not e is InputEventJoypadButton: return
	get_viewport().set_input_as_handled()
	if not line.has_focus(): line.grab_focus()
