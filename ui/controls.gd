class_name UiControls
extends Control
## Every flight action with its key and its gamepad button; accept on a cell, then press the new one. Opened from the title and the options.
const NAMES := {"fire": "FIRE", "swap": "SWAP MAIN GUN", "missile": "MISSILE", "special": "SPECIAL", "fury": "OVERTIME", "mode": "TURN SIDE GUNS", "up": "UP", "down": "DOWN", "left": "LEFT", "right": "RIGHT"}
const PADS := ["auto", "xbox", "deck", "8bitdo"]
const PAD_NAMES := {"auto": "AUTOMATIC", "xbox": "XBOX", "deck": "STEAM DECK", "8bitdo": "8BITDO / SWITCH"}
const TIPS := {
	"xbox": "The stick and the d-pad always steer. Start always pauses.",
	"deck": "Back buttons: Steam > controller settings > give them a key, for example Z and V. Those keys work here.",
	"8bitdo": "On this pad A is on the right and B is below. If OK and back feel the wrong way round, swap them above."}
const WAIT := 5.0
const TOP := 274.0          ## first row of the table
const PITCH := 57.0
var back: Control
var btns := []
var catching := []          ## [action, on_pad] while waiting for a press
var left := 0.0
var quiet_t := 0.0          ## swallow everything for a moment: the press that opened or ended it
var box: UiPanel

static func open(parent: Control) -> UiControls:
	var o := UiControls.new()
	o.back = parent.get_viewport().gui_get_focus_owner()
	o.size = parent.size
	o.z_index = 42
	parent.add_child(o)
	return o

func _ready() -> void:
	var w := 1360.0
	var h := 1008.0
	box = UiPanel.make(self, Rect2((size.x - w) * 0.5, (size.y - h) * 0.5, w, h), Ui.CYAN, _paint)
	Pad.device_changed.connect(_redraw)
	var top := UiBtn.at(box, Rect2(44, 104, w - 88, 56), "", func(): _pad(1), {"snd": "", "on_side": _pad})
	top.painter = func(c: UiBtn, _heat: float, ink: Color):
		Ui.text(c, Vector2(30, 7), "MY GAMEPAD IS", 32, ink, {"title": true})
		var v: String = Pad.chosen()
		Ui.text(c, Vector2(420, 7), PAD_NAMES.get(v, "AUTOMATIC") + (" (%s)" % PAD_NAMES[Pad.model()] if v == "auto" else ""), 32, ink, {"title": true, "w": 780.0, "al": 1})
	btns.append(top)
	var ab := UiBtn.at(box, Rect2(44, 164, w - 88, 56), "", _swap, {"on_side": func(_d): _swap()})
	ab.painter = func(c: UiBtn, _heat: float, ink: Color):
		Ui.text(c, Vector2(30, 7), "SWAP A AND B", 32, ink, {"title": true})
		Ui.text(c, Vector2(420, 7), "%s.  %s: OK   %s: BACK" % ["ON" if Pad.swapped() else "OFF", Pad.label(Pad.pads_of("ui_accept")[0]), Pad.label(Pad.pads_of("ui_cancel")[0])], 32, ink, {"title": true, "w": 780.0, "al": 1})
	btns.append(ab)
	var y := TOP
	var cells := []
	for a in Pad.FLIGHT:
		var row := []
		for on_pad in [false, true]:
			var steer: bool = on_pad and a in ["up", "down", "left", "right"]
			if steer: continue
			var b := UiBtn.at(box, Rect2(470 + (430 if on_pad else 0), y, 410, PITCH - 3.0), "", _catch.bind(a, on_pad))
			b.painter = _cell.bind(a, on_pad)
			row.append(b)
			btns.append(b)
		cells.append(row)
		y += PITCH
	var foot := [UiBtn.at(box, Rect2(44, h - 92, 620, 68), "BACK TO DEFAULTS", _reset, {"center": true, "accent": Ui.RED}), UiBtn.at(box, Rect2(696, h - 92, 620, 68), "DONE", close, {"center": true, "accent": Ui.GOLD, "snd": "ui_back"})]
	btns.append_array(foot)
	var rows := [[top], [ab]] + cells + [foot]
	for i in rows.size():
		for k in rows[i].size():
			var b: UiBtn = rows[i][k]
			var up: Array = rows[(i - 1 + rows.size()) % rows.size()]
			var dn: Array = rows[(i + 1) % rows.size()]
			b.focus_neighbor_top = b.get_path_to(up[mini(k, up.size() - 1)])
			b.focus_neighbor_bottom = b.get_path_to(dn[mini(k, dn.size() - 1)])
			b.focus_neighbor_left = b.get_path_to(rows[i][maxi(0, k - 1)])
			b.focus_neighbor_right = b.get_path_to(rows[i][mini(rows[i].size() - 1, k + 1)])
	Ui.grab(top)
	Ui.pop(box)

func _paint(c: Control) -> void:
	Ui.text(c, Vector2(50, 26), "CONTROLS", 60, Ui.CYAN, {"title": true})
	Ui.text(c, Vector2(350, 48), _whose(), 26, Ui.DIM)
	Ui.text(c, Vector2(470, 228), "KEYBOARD", 32, Ui.GOLD, {"title": true, "w": 400.0, "al": 1})
	Ui.text(c, Vector2(900, 228), "GAMEPAD", 32, Ui.GOLD, {"title": true, "w": 400.0, "al": 1})
	for i in Pad.FLIGHT.size():
		Ui.text(c, Vector2(74, TOP + 5.0 + i * PITCH), NAMES[Pad.FLIGHT[i]], 34, Ui.TEXT, {"title": true})
		if i >= 6: Ui.text(c, Vector2(900, TOP + 11.0 + i * PITCH), "STICK OR D-PAD", 26, Ui.DIM, {"w": 400.0, "al": 1})
	Ui.text(c, Vector2(50, 866), TIPS[Pad.model()], 26, Ui.DIM, {"w": 1260.0, "al": 1})

func _whose() -> String:
	var n := Input.get_joy_name(Pad.dev)
	return "Blame them for everything." if n == "" else "For %s. Every pad remembers its own." % n.left(36)

func _cell(c: UiBtn, _heat: float, ink: Color, a: String, on_pad: bool) -> void:
	var s := ""
	if catching == [a, on_pad]: s = "PRESS A %s... %d" % ["BUTTON" if on_pad else "KEY", ceili(left)]
	elif on_pad: s = "   ".join(Pad.pads_of(a).map(func(q): return Pad.label(q)))
	else: s = "   ".join(Pad.keys_of(a).map(func(k): return Pad.key_name(int(k))))
	Ui.text(c, Vector2(0, 7), s, 30, ink, {"title": true, "w": c.size.x - 8.0, "al": 1})

func _redraw() -> void:
	box.queue_redraw()
	for b in btns: b.queue_redraw()

func _pad(d: int) -> void:
	Sfx.play("ui_move")
	Pad.choose(PADS[posmod(PADS.find(Pad.chosen()) + d, PADS.size())])

## After this press is over: with the letters changed, the same press would mean "back".
func _swap() -> void:
	quiet_t = 0.25
	Pad.swap_ab.call_deferred()

func _reset() -> void:
	Pad.reset()
	_redraw()

func _catch(a: String, on_pad: bool) -> void:
	catching = [a, on_pad]
	left = WAIT
	quiet_t = 0.2
	_redraw()

func _process(dt: float) -> void:
	quiet_t -= dt
	if catching.is_empty(): return
	left -= dt
	if left <= 0.0: _stop("ui_deny")
	_redraw()

func _stop(snd: String) -> void:
	catching = []
	quiet_t = 0.25
	Sfx.play(snd)
	_redraw()

## Before everybody else: while it waits, no press may reach the menu.
func _input(e: InputEvent) -> void:
	if catching.is_empty():
		if quiet_t > 0.0 and (e is InputEventKey or e is InputEventJoypadButton or e is InputEventJoypadMotion): get_viewport().set_input_as_handled()
		return
	if not (e is InputEventKey or e is InputEventJoypadButton or e is InputEventJoypadMotion or e is InputEventMouseButton): return
	get_viewport().set_input_as_handled()
	if quiet_t > 0.0 or e.is_echo(): return
	if e is InputEventMouseButton:
		if e.pressed: _stop("ui_back")
	elif e is InputEventKey:
		if not e.pressed: return
		var k: int = e.physical_keycode if e.physical_keycode != 0 else e.keycode
		if k == KEY_ESCAPE: _stop("ui_back")
		elif not catching[1]: _take(k)
	elif catching[1]:
		if e is InputEventJoypadButton and e.pressed:
			Pad.use(e.device)
			if e.button_index in [JOY_BUTTON_START, JOY_BUTTON_GUIDE, JOY_BUTTON_DPAD_UP, JOY_BUTTON_DPAD_DOWN, JOY_BUTTON_DPAD_LEFT, JOY_BUTTON_DPAD_RIGHT]: Sfx.play("ui_deny")
			else: _take("b%d" % e.button_index)
		elif e is InputEventJoypadMotion and e.axis in [JOY_AXIS_TRIGGER_LEFT, JOY_AXIS_TRIGGER_RIGHT] and e.axis_value > 0.6:
			Pad.use(e.device)
			_take("a%d" % e.axis)

func _take(code) -> void:
	Pad.bind(catching[0], code, catching[1])
	_stop("ui_stamp")

func close() -> void:
	if is_queued_for_deletion(): return
	queue_free()
	if back and is_instance_valid(back): Ui.grab(back)

func _draw() -> void: draw_rect(Rect2(Vector2(-900, 0), size + Vector2(1800, 0)), Color(Ui.INK, 0.8))

func _unhandled_input(e: InputEvent) -> void:
	for a in Pad.MENU:
		if e.is_action_pressed(a):
			get_viewport().set_input_as_handled()
			if a in ["ui_cancel", "pause"]:
				Sfx.play("ui_back")
				close()
			return
