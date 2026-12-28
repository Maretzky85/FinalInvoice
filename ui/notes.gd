class_name UiNotes
extends Control
## MY NOTES on the title: everything written with the feedback button, newest first. Read, change, delete, and pack it all into one file for the maker.
const COLORS := {"good": Ui.GREEN, "annoying": Ui.ORANGE, "unclear": Ui.CYAN, "broken": Ui.RED}
var back: Control
var list: UiList
var after := Callable()

static func open(parent: Control, then := Callable()) -> UiNotes:
	var o := UiNotes.new()
	o.back = parent.get_viewport().gui_get_focus_owner()
	o.after = then
	o.size = parent.size
	o.z_index = 38                 # below a question box
	parent.add_child(o)
	return o

func _ready() -> void:
	var h := minf(960.0, size.y - 80.0)
	var box := UiPanel.make(self, Rect2(260, (size.y - h) * 0.5, 1400, h), Ui.GOLD, func(c):
		Ui.text(c, Vector2(50, 24), "MY NOTES", 60, Ui.GOLD, {"title": true})
		Ui.text(c, Vector2(52, 98), ("New ones go to %s. Change or delete one here, and it changes there too." % Courier.host() if Courier.allowed() else "Only on this computer, until you send them yourself. Choose one to change or delete it."), 26, Ui.DIM)
		Ui.text(c, Vector2(50, h - 52), "%s: OPEN     %s: BACK" % [Pad.glyph("ui_accept"), Pad.glyph("ui_cancel")], 26, Ui.DIM, {"title": true}), {"fill": Ui.INK})
	list = UiList.make(box, Rect2(40, 140, 1320, h - 210))
	_fill()
	list.grab()
	Ui.pop(box)

func _fill() -> void:
	list.clear()
	var all := Notebook.all()
	if not all.is_empty(): list.row("pack", UiBtn.make("PACK THEM INTO ONE FILE", _pack, {"accent": Ui.GOLD, "icon": "crate", "sub": "Then send that file to the maker.", "h": 84.0}))
	for i in range(all.size() - 1, -1, -1):
		var q: Dictionary = all[i]
		list.row(str(i), UiBtn.make(q.text if q.text != "" else str(q.mood).to_upper(), _one.bind(i), {"plain": true, "font_size": 28, "accent": COLORS.get(q.mood, Ui.DIM), "sub": "%s   %s" % [q.get("place", ""), str(q.date).replace("T", " ").left(16)], "right": _state(q), "right_col": Ui.DIM, "h": 84.0}))
	list.row("close", UiBtn.make("BACK" if not all.is_empty() else "NOTHING WRITTEN YET. BACK", close, {"accent": Ui.DIM, "h": 70.0}))
	list.done()

func _state(q: Dictionary) -> String:
	if not Courier.ready(): return ""
	if not q.get("send", false): return "ONLY HERE"
	return {"sent": "SENT", "refused": "REFUSED"}.get(q.get("state", ""), "WAITING")

func _one(i: int) -> void:
	var q: Dictionary = Notebook.all()[i]
	UiModal.ask(get_parent(), "THIS NOTE", q.text if q.text != "" else "No words, only: %s." % q.mood, [["LEAVE IT", Callable()],
		["CHANGE THE WORDS", func(): UiAsk.open.call_deferred(get_parent(), "CHANGE THE WORDS", "Enter saves it, Escape leaves it as it was.", q.text, _change.bind(i)), {"accent": Ui.CYAN}],
		["DELETE IT", _change.bind("", i, true), {"accent": Ui.RED}]], Ui.GOLD, 0, 1100.0)

func _change(s: String, i: int, gone := false) -> void:
	if gone: Notebook.remove(i)
	else: Notebook.edit(i, s.strip_edges())
	if Courier.me: Courier.me.hurry()
	_fill()
	list.grab.call_deferred("" if gone else str(i))

func _pack() -> void:
	var f := Notebook.pack()
	if f != "" and DisplayServer.get_name() != "headless": OS.shell_show_in_file_manager(f)
	UiModal.ask(get_parent(), "PACKED" if f != "" else "THAT DID NOT WORK", "Send this file to the maker: %s" % f if f != "" else "The file could not be written.", [["OK", Callable()]], Ui.GOLD, 0, 1200.0)

func close() -> void:
	Sfx.play("ui_back")
	queue_free()
	if back and is_instance_valid(back): Ui.grab(back)
	if after.is_valid(): after.call()

func _draw() -> void: draw_rect(Rect2(Vector2(-900, 0), size + Vector2(1800, 0)), Color(Ui.INK, 0.8))

func _unhandled_input(e: InputEvent) -> void:
	for a in Pad.MENU:
		if e.is_action_pressed(a):
			get_viewport().set_input_as_handled()
			if a == "ui_cancel": close()
			return
