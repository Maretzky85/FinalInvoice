class_name UiPause
extends Control
## Pause menu for the mission. Add it to a CanvasLayer (or any parent) and pause the tree; it keeps working while paused.
signal resume
signal abandon
var btns := []
var root: Control
var footer: UiFooter

func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	_page()
	get_viewport().size_changed.connect(func(): _reshape.call_deferred())

func _reshape() -> void: if get_viewport_rect().size.distance_to(size) > 2.0: UiSheet.carry(root, _page)

func _page() -> Control:
	var vs := get_viewport_rect().size
	if root:
		root.hide()
		root.queue_free()
	btns = []
	position = Vector2.ZERO
	size = vs
	root = Control.new()
	root.size = Vector2(1920, vs.y)
	root.position.x = (vs.x - 1920.0) * 0.5
	root.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(root)
	var box := UiPanel.make(root, Rect2(560, vs.y * 0.5 - 319, 800, 618), Ui.CYAN, func(c):
		Ui.text(c, Vector2(0, 26), "UNPAID BREAK", 84, Ui.CYAN, {"title": true, "w": 800.0, "al": 1})
		Ui.text(c, Vector2(0, 114), "The war is on hold. Your invoice is not.", 28, Ui.DIM, {"w": 800.0, "al": 1})
		Ui.text(c, Vector2(0, 150), Game.level_name(), 26, Ui.GOLD, {"title": true, "w": 800.0, "al": 1}))
	var rows := [["BACK TO WORK", func(): resume.emit(), Ui.GREEN], ["HANDBOOK", func(): UiHandbook.open(root), Ui.GOLD], ["OPTIONS", func(): UiOptions.open(root), Ui.CYAN], ["ABANDON CONTRACT", _ask, Ui.RED]]
	if Game.screen is Mission and Game.screen.school: rows[-1] = ["SKIP THE REST", func(): abandon.emit(), Ui.RED]
	if UiFeedback.me: rows.insert(3, ["FEEDBACK", func(): UiFeedback.me.open(self), Ui.GOLD])
	var step := 388.0 / rows.size()
	for i in rows.size(): btns.append(UiBtn.at(box, Rect2(80, 200 + i * step, 640, step - 8.0), rows[i][0], rows[i][1], {"center": true, "accent": rows[i][2], "font_size": 42}))
	if Dev.on(): btns.append(UiBtn.at(root, Rect2(1400, vs.y * 0.5 - 319, 420, 84), "TEST LAB", func(): UiDev.open(root, Game.screen), {"center": true, "accent": Ui.GREEN, "font_size": 38}))
	Ui.chain(btns)
	_goals(vs)
	_keys(vs)
	footer = UiFooter.new()
	footer.position = Vector2(0, vs.y - 60)
	footer.size = Vector2(1920, 60)
	root.add_child(footer)
	footer.show_prompts([["move", "Choose"], ["ui_accept", "OK"], ["ui_cancel", "Back to work"]])
	Ui.pop(box)
	Ui.grab(btns[0])
	return root

## The extra goals of this story mission, below the menu.
func _goals(vs: Vector2) -> void:
	var def: Dictionary = Game.args.get("mission", {})
	var all := Goals.of(str(def.get("id", ""))) if def.get("story", false) else []
	if all.is_empty() or vs.y < 960.0: return
	var have := Goals.have(def.id)
	UiPanel.make(root, Rect2(560, vs.y * 0.5 + 308, 800, 128), Ui.GOLD, func(c):
		for i in all.size():
			Ui.icon(c, "check" if i in have else "star", Vector2(50, 30 + i * 35), 12, Ui.GREEN if i in have else Ui.GOLD)
			Ui.text(c, Vector2(80, 13 + i * 35), Goals.text(all[i]), 27, Ui.DIM if i in have else Ui.TEXT, {"w": 690.0}))

## What was that button again? Left of the menu.
func _keys(vs: Vector2) -> void:
	var c := UiPanel.make(root, Rect2(60, vs.y * 0.5 - 319, 470, 618), Ui.GOLD, func(c):
		Ui.text(c, Vector2(30, 22), "YOUR BUTTONS", 44, Ui.GOLD, {"title": true})
		PadMap.draw(c, Vector2(235, 226 if Pad.using_pad else 180), 30.0, func(_a): return PadMap.READY)
		for i in PadMap.ACTIONS.size():
			var a: String = PadMap.ACTIONS[i]
			Ui.icon(c, PadMap.ICONS[a], Vector2(56, 378 + i * 38), 14, PadMap.COLORS[a])
			Ui.text(c, Vector2(86, 360 + i * 38), UiControls.NAMES[a], 27, Ui.TEXT, {"title": true})
			Ui.text(c, Vector2(300, 360 + i * 38), "  ".join(Pad.pads_of(a).map(func(q): return Pad.label(q))) if Pad.using_pad else Pad.glyph(a), 27, Ui.GOLD, {"title": true, "w": 140.0, "al": 2}))
	Pad.device_changed.connect(c.queue_redraw)

func _ask() -> void:
	UiModal.ask(root, "WALK OUT?", "No pay, no cargo, a repair bill, and a note in your file.", [["STAY", Callable()], ["ABANDON CONTRACT", func(): abandon.emit(), {"accent": Ui.RED}]], Ui.RED)

func _draw() -> void: draw_rect(Rect2(Vector2.ZERO, size), Color(Ui.INK, 0.6))

func _unhandled_input(e: InputEvent) -> void:
	if e.is_action_pressed("ui_cancel") or (e.is_action_pressed("pause") and not e.is_echo()):
		get_viewport().set_input_as_handled()
		Sfx.play("ui_back")
		resume.emit()
