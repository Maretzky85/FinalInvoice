class_name UiFeedback
extends CanvasLayer
## The feedback button of a development version: F1, VIEW on a pad, or the tab at the right edge, on every screen. Stops everything, asks for a few words, adds the place and a picture. Read later under MY NOTES (menus/notes.gd).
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
var since := -1                  ## when the first screen was first shown, ms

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
	if not busy and Courier.ready() and not Courier.allowed() and Game.screen is UiScreen and not Game.screen.leaving and Game.screen.get_script().resource_path == Game.SCREENS.title:
		_welcome()

## The first screen of a test version: agree, or quit. Nothing is recorded or sent before.
func _welcome() -> void:
	_begin()
	if since < 0: since = Time.get_ticks_msec()          # from the first time: asking again must not start the second anew
	var agree := func():
		if Time.get_ticks_msec() - since > 1000:          # a key hammered through the start is no answer: it asks again
			Game.settings.agreed = Courier.TERMS
			Game.save_settings()
			tab.queue_redraw()
		_close()
	# Back must not answer: on Nintendo and 8BitDo pads it carries the letter A, and the screen would close and open for ever.
	UiModal.ask(stage, "THIS IS A TEST VERSION", Courier.terms() + "\n\nOn a gamepad: the LOWEST of the four round buttons chooses, whatever letter is on it.", [["I AGREE, WATCH ME CRASH", agree, {"accent": Ui.GREEN}], ["NO, I QUIT", quit, {"accent": Ui.RED}]], Ui.GOLD, 0, 1500.0).must = true

## Tests put their own here.
var quit := func(): get_tree().quit()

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
	UiModal.ask(stage, "FEEDBACK", "About this place, right now. A picture of it is added. " + ("It goes to %s." % Courier.host() if Courier.allowed() else "It waits on this computer until a version of the game can send it."), o, Ui.GOLD, 0, 1000.0).on_cancel = _close

func _words(mood: String, title: String) -> void:
	var a := UiAsk.open(stage, title, "%s %s %s, %s." % ["What is good, annoying, unclear or broken here?" if mood == "note" else "A few words, if you like.", "A or Enter" if Pad.using_pad else "Enter", "sends it with a picture to " + Courier.host() if Courier.allowed() else "saves it with a picture, to be sent later", "B goes back" if Pad.using_pad else "Escape forgets it"], "", func(s: String):
		if mood != "note" or s.strip_edges() != "":
			Notebook.add(mood, s.strip_edges(), where, shot)
			Sfx.play("ui_stamp")
			if Courier.allowed(): Courier.me.hurry()
		_close(), true)
	a.line.max_length = 600
	a.on_cancel = _close if mood == "note" else (func(): _ask.call_deferred())          # one step back, nothing is written

func _close() -> void:
	for q in asleep: if is_instance_valid(q[0]): q[0].process_mode = q[1]
	asleep.clear()
	shot = null
	stage.queue_free()
	await get_tree().process_frame          # the key that closed it is not meant for what lies below
	await get_tree().process_frame
	get_tree().paused = was_paused
	busy = false
