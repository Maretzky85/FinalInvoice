class_name UiOptions
extends Control
## Settings panel, used by the title and the pause menu. Emits closed.
signal closed
const CHOICES := {"quality": Gfx.LEVELS, "band": ["mixed", "synth", "rock"], "hud": ["normal", "large", "huge"], "dolores": ["explains", "chats", "silent"]}
const ROWS := [["music", "MUSIC", "s"], ["band", "MUSIC STYLE", "c"], ["sfx", "SOUND EFFECTS", "s"], ["voice", "VOICES", "s"], ["shake", "SCREEN SHAKE", "s"], ["dolores", "DOLORES", "c"], ["hud", "SIZE OF DISPLAY", "c"], ["autofire", "AUTOFIRE", "b"], ["rumble", "RUMBLE", "b"], ["fullscreen", "FULLSCREEN", "b"], ["quality", "GRAPHICS", "c"], ["fps", "SHOW FPS", "b"]]
var back: Control
var btns := []

static func open(parent: Control) -> UiOptions:
	var o := UiOptions.new()
	o.back = parent.get_viewport().gui_get_focus_owner()
	o.size = parent.size
	o.z_index = 41
	parent.add_child(o)
	return o

func _ready() -> void:
	var w := 900.0
	var pitch := 60.0 if Courier.ready() else 64.0
	var h := 126.0 + (ROWS.size() + (3 if Courier.ready() else 2)) * pitch
	var box := UiPanel.make(self, Rect2((size.x - w) * 0.5, (size.y - h) * 0.5, w, h), Ui.CYAN, func(c):
		Ui.text(c, Vector2(50, 26), "OPTIONS", 60, Ui.CYAN, {"title": true})
		Ui.text(c, Vector2(320, 48), "Complaints are not among them.", 26, Ui.DIM))
	var y := 112.0
	for r in ROWS:
		var key: String = r[0]
		var slider: bool = r[2] == "s"
		var b := UiBtn.at(box, Rect2(44, y, w - 88, pitch - 6.0), "", func(): _change(key, 1, true), {"snd": "", "on_side": func(d): _change(key, d, false)})
		b.painter = func(c: UiBtn, heat: float, ink: Color):
			Ui.text(c, Vector2(30, 7), r[1], 32, ink, {"title": true})
			var x := c.size.x - 360.0
			if slider:
				var v: float = Game.settings.get(key, 1.0)
				Ui.bar(c, Rect2(x, 19, 230, 22), v, Ui.CYAN if heat < 0.5 else Ui.INK)
				Ui.text(c, Vector2(x + 250, 12), "%d%%" % int(round(v * 100.0)), 28, ink)
			elif r[2] == "c":
				Ui.text(c, Vector2(x, 9), str(Game.settings.get(key, CHOICES[key][0])).to_upper(), 32, ink if heat > 0.5 else Ui.CYAN, {"title": true, "w": 230.0, "al": 1})
			else:
				var on: bool = Game.settings.get(key, false)
				Ui.text(c, Vector2(x, 9), "ON" if on else "OFF", 32, ink if heat > 0.5 else (Ui.GREEN if on else Ui.DIM), {"title": true, "w": 230.0, "al": 1})
		btns.append(b)
		y += pitch
	btns.append(UiBtn.at(box, Rect2(44, y, w - 88, pitch - 6.0), "CONTROLS", func(): UiControls.open(self)))
	y += pitch
	if Courier.ready():
		btns.append(UiBtn.at(box, Rect2(44, y, w - 88, pitch - 6.0), "MY REPORTS", _reports))
		y += pitch
	btns.append(UiBtn.at(box, Rect2(44, y, w - 88, pitch - 6.0), "DONE", close, {"center": true, "accent": Ui.GOLD, "snd": "ui_back"}))
	Ui.chain(btns)
	Ui.grab(btns[0])
	Ui.pop(box)

func _change(key: String, d: int, wrap_it: bool) -> void:
	var v = Game.settings.get(key)
	if v is bool: v = not v
	elif v is String: v = CHOICES[key][posmod(CHOICES[key].find(v) + d, CHOICES[key].size())]
	else:
		v = snappedf(float(v) + 0.1 * d, 0.1)
		if v > 1.001: v = 0.0 if wrap_it else 1.0
		v = maxf(0.0, v)
	Game.settings[key] = v
	Game.save_settings()
	if key == "fullscreen": Ui.apply_window()
	if key in ["quality", "fps"]: Gfx.apply()
	if key == "band" and Game.screen is Mission and Game.screen.state == "play" and Game.screen.bosses.is_empty(): Sfx.play_music(Game.screen.band.tune())
	if key == "rumble" and v: Pad.rumble(0.5, 0.5, 0.2)
	if key == "voice": Sfx.talk("handler", "a", 0, 1)
	else: Sfx.play("ui_move")
	for b in btns: b.queue_redraw()

## What is sent, and the way out of it.
func _reports() -> void:
	UiModal.ask(self, "MY REPORTS", Courier.terms(), [["BACK", Callable()], ["DELETE MY REPORTS SO FAR", _wipe], ["DELETE THEM AND STOP: ENDS THE GAME", _stop, {"accent": Ui.RED}]], Ui.CYAN, 0, 1500.0)

func _wipe() -> void:
	Recorder.wipe()
	UiModal.ask(self, "SHREDDED", "Nobody saw anything. Officially, you have never missed.\n\nIn plain words: your reports are deleted on this computer. The server is told to delete them right away, or as soon as there is internet while the game runs. Your notes are not touched: delete those under MY NOTES.", [["OK", Callable()]], Ui.CYAN)

## Waits a little for the server, so that nothing is left behind; if it does not answer, it is told at the next start.
func _stop() -> void:
	Game.settings.erase("agreed")
	Recorder.wipe()
	for i in 30:
		await get_tree().create_timer(0.1).timeout
		if not Game.settings.has("wipe"): break
	UiFeedback.me.quit.call()

func close() -> void:
	if is_queued_for_deletion(): return
	queue_free()
	if back and is_instance_valid(back): Ui.grab(back)
	closed.emit()

func _draw() -> void: draw_rect(Rect2(Vector2(-900, 0), size + Vector2(1800, 0)), Color(Ui.INK, 0.72))

func _unhandled_input(e: InputEvent) -> void:
	for a in Pad.MENU:
		if e.is_action_pressed(a):
			get_viewport().set_input_as_handled()
			if a in ["ui_cancel", "pause"]:
				Sfx.play("ui_back")
				close()
			return
