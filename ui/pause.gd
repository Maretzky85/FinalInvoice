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
	var vs := get_viewport_rect().size
	position = Vector2.ZERO
	size = vs
	root = Control.new()
	root.size = Vector2(1920, vs.y)
	root.position.x = (vs.x - 1920.0) * 0.5
	root.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(root)
	var box := UiPanel.make(root, Rect2(560, vs.y * 0.5 - 319, 800, 618), Ui.CYAN, func(c):
		Ui.text(c, Vector2(0, 26), "UNPAID BREAK", 84, Ui.CYAN, {"title": true, "w": 800.0, "al": 1})
		Ui.text(c, Vector2(0, 126), "The war is on hold. Your invoice is not.", 28, Ui.DIM, {"w": 800.0, "al": 1}))
	btns = [
		UiBtn.at(box, Rect2(80, 190, 640, 88), "BACK TO WORK", func(): resume.emit(), {"center": true, "accent": Ui.GREEN, "font_size": 42}),
		UiBtn.at(box, Rect2(80, 288, 640, 88), "HANDBOOK", func(): UiHandbook.open(root), {"center": true, "accent": Ui.GOLD, "font_size": 42}),
		UiBtn.at(box, Rect2(80, 386, 640, 88), "OPTIONS", func(): UiOptions.open(root), {"center": true, "font_size": 42}),
		UiBtn.at(box, Rect2(80, 484, 640, 88), "ABANDON CONTRACT", _ask, {"center": true, "accent": Ui.RED, "font_size": 42})]
	if Dev.on(): btns.append(UiBtn.at(root, Rect2(1400, vs.y * 0.5 - 319, 420, 84), "TEST LAB", func(): UiDev.open(root, Game.screen), {"center": true, "accent": Ui.GREEN, "font_size": 38}))
	Ui.chain(btns)
	_goals(vs)
	footer = UiFooter.new()
	footer.position = Vector2(0, vs.y - 60)
	footer.size = Vector2(1920, 60)
	root.add_child(footer)
	footer.show_prompts([["move", "Choose"], ["ui_accept", "OK"], ["ui_cancel", "Back to work"]])
	Ui.pop(box)
	Ui.grab(btns[0])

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

func _ask() -> void:
	UiModal.ask(root, "WALK OUT?", "No pay, no cargo, a repair bill, and a note in your file.", [["STAY", Callable()], ["ABANDON CONTRACT", func(): abandon.emit(), {"accent": Ui.RED}]], Ui.RED)

func _draw() -> void: draw_rect(Rect2(Vector2.ZERO, size), Color(Ui.INK, 0.6))

func _unhandled_input(e: InputEvent) -> void:
	if e.is_action_pressed("ui_cancel") or (e.is_action_pressed("pause") and not e.is_echo()):
		get_viewport().set_input_as_handled()
		Sfx.play("ui_back")
		resume.emit()
