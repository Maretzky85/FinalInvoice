class_name UiOptions
extends Control
## Settings in four tabs, used by the title and the pause menu. Emits closed.
signal closed
const CHOICES := {"quality": Gfx.LEVELS, "band": ["mixed", "synth", "rock"], "hud": ["normal", "large", "huge"], "dolores": ["explains", "chats", "silent"]}
## [name, [setting, label, kind]...]. s: slider, c: choice, b: on or off, go: a button, the first word says which (_row).
const TABS := [
	["SOUND", ["music", "MUSIC", "s"], ["band", "MUSIC STYLE", "c"], ["sfx", "SOUND EFFECTS", "s"], ["voice", "VOICES", "s"]],
	["PICTURE", ["fullscreen", "FULLSCREEN", "b"], ["quality", "GRAPHICS", "c"], ["gpu", "GRAPHICS CARD", "go"], ["hud", "SIZE OF DISPLAY", "c"], ["shake", "SCREEN SHAKE", "s"], ["fps", "SHOW FPS", "b"]],
	["CONTROLS", ["controls", "KEYS AND BUTTONS", "go"], ["autofire", "AUTOFIRE", "b"], ["rumble", "RUMBLE", "b"]],
	["GAME", ["dolores", "DOLORES", "c"], ["pad_map", "SHOW BUTTONS IN FLIGHT", "b"], ["reports", "MY REPORTS", "go"]]]
const W := 1100.0
const PITCH := 72.0
static var last := 0        ## the tab that was open
var back: Control
var tabs := []
var rows := []
var body: Control
var done: UiBtn

static func open(parent: Control) -> UiOptions:
	var o := UiOptions.new()
	o.back = parent.get_viewport().gui_get_focus_owner()
	o.size = parent.size
	o.z_index = 41
	parent.add_child(o)
	return o

func _ready() -> void:
	var h: float = 310.0 + PITCH * TABS.map(func(q): return _rows_of(q).size()).max()
	var box := UiPanel.make(self, Rect2((size.x - W) * 0.5, (size.y - h) * 0.5, W, h), Ui.CYAN, func(c):
		Ui.text(c, Vector2(50, 26), "OPTIONS", 60, Ui.CYAN, {"title": true})
		Ui.text(c, Vector2(320, 48), "Complaints are not among them.", 26, Ui.DIM)
		Ui.text(c, Vector2(W - 350, 48), "%s  %s: NEXT PAGE" % [Pad.glyph("tab_prev"), Pad.glyph("tab_next")], 26, Ui.DIM, {"w": 300.0, "al": 2}))
	Pad.device_changed.connect(box.queue_redraw)
	var w := (W - 88.0) / TABS.size()
	for i in TABS.size(): tabs.append(UiBtn.at(box, Rect2(44 + i * w, 112, w - 8.0, 66), TABS[i][0], show_tab.bind(i), {"center": true, "snd": "", "on_side": _turn}))
	body = Control.new()
	box.add_child(body)
	done = UiBtn.at(box, Rect2(44, h - 92, W - 88, 66), "DONE", close, {"center": true, "accent": Ui.GOLD, "snd": "ui_back"})
	show_tab(last, true)
	Ui.pop(box)

func _turn(d: int) -> void: show_tab(posmod(last + d, TABS.size()))

func show_tab(i: int, first := false) -> void:
	last = i
	if not first: Sfx.play("ui_page")
	for k in tabs.size():
		tabs[k].accent = Ui.GOLD if k == i else Ui.CYAN
		tabs[k].queue_redraw()
	Ui.grab(tabs[i])
	for b in rows: b.queue_free()
	rows = []
	for r in _rows_of(TABS[i]): rows.append(_row(r, Rect2(44, 200 + rows.size() * PITCH, W - 88, PITCH - 8.0)))
	Ui.chain([tabs[i]] + rows + [done])
	for t in tabs: for side in ["top", "bottom"]: t.set("focus_neighbor_" + side, t.get_path_to(done if side == "top" else rows[0]))

## Some are not for everybody.
func _rows_of(tab: Array) -> Array:
	return tab.slice(1).filter(func(r): return {"reports": Courier.ready(), "gpu": Gpu.can_choose() and not Game.screen is Mission}.get(r[0], true))

func _row(r: Array, at: Rect2) -> UiBtn:
	var key: String = r[0]
	if r[2] == "go": return UiBtn.at(body, at, r[1], {"controls": func(): UiControls.open(self), "reports": _reports, "gpu": UiGpuBox.open.bind(self)}[key], {"right": Gpu.name_of(Gpu.chosen()) if key == "gpu" else "", "right_col": Ui.CYAN})
	var b := UiBtn.at(body, at, "", func(): _change(key, 1, true), {"snd": "", "on_side": func(d): _change(key, d, false)})
	b.painter = _paint.bind(key, r[1], r[2])
	return b

func _paint(c: UiBtn, heat: float, ink: Color, key: String, label: String, kind: String) -> void:
	Ui.text(c, Vector2(30, 11), label, 32, ink, {"title": true})
	var x := c.size.x - 400.0
	match kind:
		"s":
			var v: float = Game.settings.get(key, 1.0)
			Ui.bar(c, Rect2(x, 23, 230, 22), v, Ui.CYAN if heat < 0.5 else Ui.INK)
			Ui.text(c, Vector2(x + 250, 16), "%d%%" % int(round(v * 100.0)), 28, ink)
		"c": Ui.text(c, Vector2(x, 13), str(Game.settings.get(key, CHOICES[key][0])).to_upper(), 32, ink if heat > 0.5 else Ui.CYAN, {"title": true, "w": 230.0, "al": 1})
		"b":
			var on: bool = Game.settings[key]
			Ui.text(c, Vector2(x, 13), "ON" if on else "OFF", 32, ink if heat > 0.5 else (Ui.GREEN if on else Ui.DIM), {"title": true, "w": 230.0, "al": 1})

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
	for b in rows: b.queue_redraw()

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
			if a in ["tab_prev", "tab_next"]: _turn(-1 if a == "tab_prev" else 1)
			elif a in ["ui_cancel", "pause"]:
				Sfx.play("ui_back")
				close()
			return
