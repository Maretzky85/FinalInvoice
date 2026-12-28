class_name UiFeedback
extends CanvasLayer
## The feedback button of a development version: F1, VIEW on a pad, or the tab at the right edge, on every screen. Stops everything, asks for a few words, adds the place and a picture. Read later under MY NOTES (ui/notes.gd).
## Lies above all screens and belongs to none (main.gd makes it). What is written and where to: core/notebook.gd.
const ON := true                 ## false = a version without feedback
const MOODS := [["GOOD", "good", "More of this.", Ui.GREEN], ["ANNOYING", "annoying", "It works, but I do not like it.", Ui.ORANGE], ["I DON'T GET IT", "unclear", "What is this, or what should I do?", Ui.CYAN], ["BROKEN", "broken", "This cannot be meant to happen.", Ui.RED]]
static var me: UiFeedback
var tab: UiPanel
var stage: Control
var busy := false
var was_paused := false
var asleep := []                 ## [node, mode]: what would have gone on running behind the questions
var shot: Image
var where := {}
var asked := false

func _ready() -> void:
	me = self
	Courier.setup()
	add_child(Courier.new())
	add_child(Recorder.new())
	layer = 90
	process_mode = Node.PROCESS_MODE_ALWAYS
	tab = UiPanel.make(self, Rect2(0, 0, 30, 176), Ui.GOLD, func(c):
		c.draw_set_transform(Vector2(1, 170), -PI / 2, Vector2.ONE)
		Ui.text(c, Vector2.ZERO, "FEEDBACK  %s" % Pad.glyph("feedback"), 23, Ui.GOLD, {"title": true, "w": 164.0, "al": 1})
		if Recorder.allowed(): c.draw_circle(Vector2(158, 13), 5.0, Ui.RED)          # as on a camera: it is recording
		c.draw_set_transform(Vector2.ZERO), {"fill": Ui.INK})
	tab.mouse_filter = Control.MOUSE_FILTER_STOP
	tab.gui_input.connect(func(e: InputEvent): if e is InputEventMouseButton and e.pressed and e.button_index == MOUSE_BUTTON_LEFT: open())
	Pad.device_changed.connect(tab.queue_redraw)
	get_viewport().size_changed.connect(_place)
	_place()

func _place() -> void:
	var vs := get_viewport().get_visible_rect().size
	tab.position = Vector2(vs.x - 31, vs.y * 0.5 - 88)
	if is_instance_valid(stage): stage.position.x = (vs.x - 1920.0) * 0.5

func _process(_dt: float) -> void:
	tab.visible = not busy and not Game.screen is Mission          # in flight the hull bar is there
	if Input.is_action_just_pressed("feedback"): open()
	if not asked and not busy and Courier.ready() and Game.settings.get("track", "ask") == "ask" and Game.screen is UiScreen and not Game.screen.leaving and Game.screen.get_script().resource_path == Game.SCREENS.title:
		asked = true
		_welcome()

## At the first start: may the game record how it is played? Nothing is recorded before a yes.
func _welcome() -> void:
	_begin()
	var answer := func(v: String):
		Game.settings.track = v
		Game.save_settings()
		tab.queue_redraw()
		_close()
	UiModal.ask(stage, "HELP TO MAKE THIS GAME BETTER?", Recorder.terms(), [["YES, RECORD HOW I PLAY", answer.bind("yes"), {"accent": Ui.GREEN}], ["NO, JUST PLAY", answer.bind("no"), {"accent": Ui.RED}], ["ASK ME NEXT TIME", _close]], Ui.GOLD, 2, 1400.0).on_cancel = _close

## cover: something to leave out of the picture, like the pause menu.
func open(cover: CanvasItem = null) -> void:
	if busy or not is_instance_valid(Game.screen): return
	busy = true
	where = Notebook.place()
	was_paused = get_tree().paused
	get_tree().paused = true
	if cover: cover.hide()
	tab.hide()
	if DisplayServer.get_name() != "headless":
		await RenderingServer.frame_post_draw
		await RenderingServer.frame_post_draw
		shot = get_viewport().get_texture().get_image()
	if cover: cover.show()
	var m := Game.screen as Mission
	if m and m.pause_ui == null and not was_paused and m.state in ["play", "intro"]:          # back to the pause menu afterwards, not into the bullets
		m.pause()
		was_paused = true
	_begin()
	_ask()

## Everything below stands still; questions go on `stage`.
func _begin() -> void:
	if not busy:
		busy = true
		was_paused = get_tree().paused
		get_tree().paused = true
	_sleep(Game.screen)
	stage = Control.new()
	stage.size = Vector2(1920, get_viewport().get_visible_rect().size.y)
	add_child(stage)
	_place()

func _sleep(n: Node) -> void:
	for c in n.get_children(): _sleep(c)
	if n.process_mode == Node.PROCESS_MODE_ALWAYS:
		asleep.append([n, n.process_mode])
		n.process_mode = Node.PROCESS_MODE_PAUSABLE

## With a keyboard: write at once. With a pad typing is a chore, so four answers that say something without a word come first.
func _ask() -> void:
	if not Pad.using_pad:
		_words("note", "FEEDBACK")
		return
	var o := MOODS.map(func(q): return [q[0], _words.bind(q[1], q[0]), {"sub": q[2], "accent": q[3], "h": 88.0}])
	UiModal.ask(stage, "FEEDBACK", "About this place, right now. A picture of it is added. " + ("It goes to %s." % Courier.host() if Courier.allowed() else "It stays on this computer."), o, Ui.GOLD, 0, 1000.0).on_cancel = _close

func _words(mood: String, title: String) -> void:
	var a := UiAsk.open(stage, title, "%s Enter %s, Escape forgets it." % ["What is good, annoying, unclear or broken here?" if mood == "note" else "A few words, if you like.", "sends it with a picture to " + Courier.host() if Courier.allowed() else "saves it with a picture on this computer"], "", func(s: String):
		if mood != "note" or s.strip_edges() != "":
			Notebook.add(mood, s.strip_edges(), where, shot)
			Sfx.play("ui_stamp")
			if Courier.allowed(): Courier.me.hurry()
			elif Courier.ready() and Game.settings.get("send", "ask") == "ask":
				_may_i.call_deferred()
				return
		_close(), true)
	a.line.max_length = 600

## Once, after the first note: may it leave this computer? Saying nothing means no, and the question comes back with the next note.
func _may_i() -> void:
	var answer := func(yes: bool):
		Game.settings.send = "yes" if yes else "no"
		Game.save_settings()
		if yes:
			Notebook.send_last()
			Courier.me.hurry()
		_close()
	UiModal.ask(stage, "SEND IT TO THE MAKER?", Courier.terms(), [["YES, SEND THIS NOTE AND LATER ONES", answer.bind(true), {"accent": Ui.GREEN}], ["NO, KEEP THEM ON THIS COMPUTER", answer.bind(false), {"accent": Ui.RED}], ["ASK ME NEXT TIME", _close]], Ui.GOLD, 2, 1300.0)          # preselected: a second Enter must not agree to anything.on_cancel = _close

func _close() -> void:
	for q in asleep: if is_instance_valid(q[0]): q[0].process_mode = q[1]
	asleep.clear()
	shot = null
	stage.queue_free()
	await get_tree().process_frame          # the key that closed it is not meant for what lies below
	await get_tree().process_frame
	get_tree().paused = was_paused
	busy = false
