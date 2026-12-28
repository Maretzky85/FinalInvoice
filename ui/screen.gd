class_name UiScreen
extends Control
## Base of every menu screen: a centred 1920-wide stage, a prompt footer, a comic wipe between screens, toasts.
## Override build() (called again when the window changes shape), on_cancel(), on_action(name).
var stage: Control
var W := 1920.0
var H := 1080.0
var footer: UiFooter
var wipe: UiWipe
var leaving := false
var music := ""
var _shape := Vector2.ZERO

func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	if music != "": Sfx.play_music(music)
	_rebuild()
	get_viewport().size_changed.connect(func():
		if get_viewport_rect().size.distance_to(_shape) > 2.0: _rebuild())
	wipe = UiWipe.new()
	add_child(wipe)
	wipe.open()

func _rebuild() -> void:
	_shape = get_viewport_rect().size
	H = _shape.y
	# an open question survives a change of the window: it moves over to the new stage, with its focus and what was typed
	var open := stage.get_children().filter(func(c): return (c is UiModal or c is UiAsk or c is UiNotes or c.has_meta("hold")) and not c.is_queued_for_deletion()) if is_instance_valid(stage) else []
	var held := get_viewport().gui_get_focus_owner() if not open.is_empty() else null
	for c in open: c.get_parent().remove_child(c)
	for c in get_children():
		if c != wipe:            # deferred: a button inside may be the caller
			c.hide()
			c.queue_free()
	stage = Control.new()
	stage.mouse_filter = Control.MOUSE_FILTER_IGNORE
	stage.size = Vector2(W, H)
	stage.position = Vector2((_shape.x - W) * 0.5, 0)
	backdrop()
	add_child(stage)
	footer = UiFooter.new()
	footer.position = Vector2(0, H - 60)
	footer.size = Vector2(W, 60)
	stage.add_child(footer)
	UiReceipt.make(stage, Rect2(W - 1040, H - 51, 1000, 46))
	build()
	for c in open:
		stage.add_child(c)
		c.size.y = H
	if is_instance_valid(held) and held.is_inside_tree(): held.grab_focus.call_deferred()
	if wipe: move_child(wipe, -1)

func backdrop() -> void: pass
func build() -> void: pass
func refocus() -> void: pass          ## a direction was pressed while nothing has the focus
func on_cancel() -> void: pass
func on_action(_a: String) -> void: pass

func prompts(a: Array) -> void: footer.show_prompts(a + ([["pause", "Menu"]] if Pad.using_pad and a.size() < 4 else []))

## START, or P: the same small menu everywhere, everything behind it stands still. The port and the flight have larger ones.
func menu() -> void:
	get_tree().paused = true
	var hold := Control.new()
	hold.set_meta("hold", true)
	hold.size = stage.size
	hold.z_index = 45
	hold.mouse_filter = Control.MOUSE_FILTER_IGNORE
	hold.process_mode = Node.PROCESS_MODE_ALWAYS
	stage.add_child(hold)
	var done := func():
		get_tree().paused = false
		hold.queue_free()
	var o := [["GO ON", done]]
	if UiFeedback.me: o.append(["FEEDBACK", func():
		done.call()
		UiFeedback.me.open.call_deferred(), {"accent": Ui.GOLD}])
	o.append(["OPTIONS", func(): (func(): UiOptions.open(hold).closed.connect(done)).call_deferred()])
	UiModal.ask(hold, "ONE MOMENT", "Everything waits for you.", o).on_cancel = done

func leave(to: String, a := {}) -> void:
	leave_by(func(): Game.goto(to, a))

func leave_by(cb: Callable) -> void:
	if leaving: return
	leaving = true
	Sfx.play("ui_page")
	wipe.close(cb)

func _input(_e: InputEvent) -> void:
	if leaving: get_viewport().set_input_as_handled()

func _unhandled_input(e: InputEvent) -> void:
	if leaving or e.is_echo(): return
	if e is InputEventMouseMotion: return
	if get_viewport().gui_get_focus_owner() == null:
		for a in ["ui_left", "ui_right", "ui_up", "ui_down", "ui_accept"]:
			if e.is_action_pressed(a): refocus()
	if e is InputEventJoypadMotion: return
	for a in Pad.MENU:
		if e.is_action_pressed(a):
			get_viewport().set_input_as_handled()
			if a == "ui_cancel": on_cancel()
			elif a == "pause": menu()
			else: on_action(a)
			return

func toast(s: String, col := Ui.GOLD) -> void:
	var w := Ui.title_font().get_string_size(s, 0, -1, 38).x + 90.0
	var p := UiPanel.make(stage, Rect2((W - w) * 0.5, H * 0.42, w, 86), col, func(c): Ui.text(c, Vector2(0, 18), s, 38, col, {"title": true, "w": w, "al": 1}), {"fill": Ui.INK})
	p.z_index = 50
	Ui.pop(p)
	var tw := p.create_tween()
	tw.tween_interval(1.1)
	tw.tween_property(p, "modulate:a", 0.0, 0.25)
	tw.tween_callback(p.queue_free)
