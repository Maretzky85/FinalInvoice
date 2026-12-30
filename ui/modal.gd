class_name UiModal
extends UiSheet
## Question box: UiModal.ask(parent, title, text, [[label, callable, {button opts}], ...]). Cancel closes it. Traps focus, gives it back.
## A text that is too long for the screen scrolls: left and right on any button, or the mouse wheel.
var box: UiPanel
var on_cancel := Callable()
var must := false          ## only a button answers it: back shakes the box and leaves it open

## Pictures and the like that somebody else puts on the box: called whenever it is laid out.
var dress := Callable()
var _title := ""
var _text := ""
var _options := []
var _col := Ui.CYAN
var _start := 0
var _w := 900.0
var _aside := 0.0
var _page_of: UiList        ## the text, if it is too long for the screen
var _read := 0

## aside = room kept free on the right for a picture.
static func ask(parent: Control, title: String, text: String, options: Array, col := Ui.CYAN, start := 0, w := 900.0, aside := 0.0, pic := Callable()) -> UiModal:
	var m := UiModal.new()
	m._title = title
	m._text = text
	m._options = options
	m._col = col
	m._start = start
	m._w = w
	m._aside = aside
	m.dress = pic
	m.shade = 0.72
	m.lay(parent)
	return m

func build() -> void:
	var w := _w
	var th := Ui.para_h(_text, w - 100.0, 28) if _text != "" else 0.0
	var bh := 0.0
	for o in _options: bh += float((o[2] if o.size() > 2 else {}).get("h", 76.0)) + 10.0
	var room := size.y - 60.0 - 154.0 - bh
	var long := th > room
	if long: th = room
	var h := 130.0 + th + bh + 24.0
	box = UiPanel.make(self, Rect2((size.x - w - _aside) * 0.5, (size.y - h) * 0.5, w, h), _col, func(c):
		Ui.text(c, Vector2(50, 28), _title, 56, _col, {"title": true, "w": w - 100.0})
		if long: Ui.text(c, Vector2(50, 66 + th), "Left and right: read on", 24, Ui.DIM)
		else: Ui.para(c, Vector2(50, 100), _text, w - 100.0, 28))
	_page_of = _page(box, Rect2(40, 90, w - 80.0, th - 30.0), _text) if long else null
	var y := 116.0 + th
	var btns := []
	for o in _options:
		var op: Dictionary = (o[2] if o.size() > 2 else {}).duplicate()
		var oh: float = op.get("h", 76.0)
		op.erase("h")
		var cb: Callable = o[1]
		var b := UiBtn.at(box, Rect2(44, y, w - 88, oh), o[0], func():
			close()
			if cb.is_valid(): cb.call(), op)
		if long: b.on_side = func(d): _page_of.scroll_vertical += d * 190
		y += oh + 10.0
		btns.append(b)
	Ui.chain(btns)
	if dress.is_valid(): dress.call(self)
	Ui.grab(btns[_start])
	if long: _page_of.set_deferred("scroll_vertical", _read)
	Ui.pop(box)

func keep() -> void: _read = _page_of.scroll_vertical if _page_of else 0

func on_key(a: String) -> bool:
	if not a in ["ui_cancel", "pause"]: return false
	if must:
		Sfx.play("ui_deny")
		Ui.shake(box, 8.0, 0.2)
	else:
		leave()
		if on_cancel.is_valid(): on_cancel.call()
	return true

static func _page(on: Control, r: Rect2, text: String) -> UiList:
	var l := UiList.make(on, r)
	var c := UiPanel.new()
	c.frame = false
	c.mouse_filter = Control.MOUSE_FILTER_IGNORE
	c.custom_minimum_size = Vector2(0, Ui.para_h(text, r.size.x - 50.0, 28))
	c.painter = func(q): Ui.para(q, Vector2.ZERO, text, r.size.x - 50.0, 28)
	l.box.add_child(c)
	return l
