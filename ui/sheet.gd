class_name UiSheet
extends Control
## Whatever lies on top of a page: questions, options, handbook. The base takes care of layers, focus, the menu buttons and a window that changes its shape.
## The tree is the stack: a sheet opened later is a later child of the same page, or a child of the sheet it was opened from. So it is drawn above and gets the buttons first.
##
## A kind of sheet has: open(), which sets its fields and calls lay(); build(), which makes everything for the present `size` from those fields and grabs a button.
## build() runs again when the window changes: keep state (tab, page, text) in fields, start lists of buttons empty. What only the old controls know is saved in keep().
signal closed
const Z := 40
var back: Control           ## what had the focus before
var shade := 0.8
var _lost := false          ## that is gone, the page was laid out anew and is not the same any more

func build() -> void: pass
func keep() -> void: pass
## A menu button. True = dealt with; otherwise back and pause close the sheet. No button ever reaches the page below.
func on_key(_a: String) -> bool: return false

func lay(on: Control) -> void:
	back = on.get_viewport().gui_get_focus_owner()
	size = on.size
	z_index = (2 if _in_sheet(on) else Z) + 2 * over(on).size()          # even numbers: a button with the focus is one above its own sheet
	on.add_child(self)

func _ready() -> void: build()

func leave() -> void:
	Sfx.play("ui_back")
	close()

func close() -> void:
	if is_queued_for_deletion(): return
	queue_free()
	if is_instance_valid(back): Ui.grab(back)
	elif _lost and Game.screen is UiScreen: Game.screen.refocus()
	closed.emit()

func _draw() -> void: draw_rect(Rect2(Vector2(-900, 0), size + Vector2(1800, 0)), Color(Ui.INK, shade))

func _unhandled_input(e: InputEvent) -> void:
	for a in Pad.MENU:
		if e.is_action_pressed(a):
			get_viewport().set_input_as_handled()
			if not on_key(a) and a in ["ui_cancel", "pause"]: leave()
			return

# ---------- the stack ----------
## The sheets that lie directly on a page or on another sheet, lowest first.
static func over(on: Node) -> Array: return on.get_children().filter(func(c): return c is UiSheet and not c.is_queued_for_deletion())

static func _in_sheet(n: Node) -> bool:
	while n != null and not n is UiSheet: n = n.get_parent()
	return n != null

## The window has another shape: `make` lays out the page anew and returns it. The sheets on the old page move over, are built for the new size, and are open where they were.
static func carry(page: Control, make: Callable) -> void:
	var open := over(page)
	var all := []
	for s in open: _all(s, all)
	var focus := _place(page.get_viewport().gui_get_focus_owner(), page) if not open.is_empty() else []
	var backs := all.map(func(s): return _place(s.back, page))
	for s in open: page.remove_child(s)
	var now: Control = make.call()
	for s in open:
		now.add_child(s)
		s._refit(now.size)
	for i in all.size():
		all[i].back = _at(backs[i], page, now)
		all[i]._lost = all[i].back == null
	var f := _at(focus, page, now)
	if f: Ui.grab.call_deferred(f)

static func _all(s: UiSheet, out: Array) -> void:
	out.append(s)
	for c in over(s): _all(c, out)

func _refit(sz: Vector2) -> void:
	keep()
	var above := over(self)
	for c in get_children(): if not c in above:
		c.hide()
		c.queue_free()
	size = sz
	build()
	queue_redraw()
	for c in above:
		move_child(c, -1)
		c._refit(sz)

## Everything on a page or sheet that can have the focus, without what lies above it.
static func _spots(n: Node, out := []) -> Array:
	for c in n.get_children():
		if c is UiSheet or c.is_queued_for_deletion() or (c is CanvasItem and not c.visible): continue
		if c is Control and c.focus_mode == FOCUS_ALL: out.append(c)
		_spots(c, out)
	return out

## Where a control is: [its sheet or page, the how manieth, of how many]. The same page built again has the same controls in the same order.
static func _place(c: Variant, page: Control) -> Array:
	if not is_instance_valid(c): return []
	var on: Node = c
	while on != null and on != page and not on is UiSheet: on = on.get_parent()
	if on == null: return []
	var all := _spots(on)
	return [on, all.find(c), all.size()] if c in all else []

static func _at(place: Array, page: Control, now: Control) -> Control:
	if place.is_empty(): return null
	var all := _spots(now if place[0] == page else place[0])
	return all[place[1]] if all.size() == place[2] else null
