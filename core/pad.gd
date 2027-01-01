extends Node
## Input actions, made in code. Keyboard + any gamepad. Also tells the UI which prompts to show.
signal device_changed
var using_pad := false
const KEYS := {
	"left": [KEY_LEFT, KEY_A], "right": [KEY_RIGHT, KEY_D], "up": [KEY_UP, KEY_W], "down": [KEY_DOWN, KEY_S],
	"fire": [KEY_SPACE, KEY_J], "special": [KEY_X, KEY_K, KEY_SHIFT], "overtime": [KEY_C, KEY_L, KEY_CTRL], "swap": [KEY_Z, KEY_U], "missile": [KEY_V, KEY_I], "mode": [KEY_B, KEY_O],
	"pause": [KEY_ESCAPE, KEY_P], "tab_prev": [KEY_Q], "tab_next": [KEY_E], "alt": [KEY_F], "sell": [KEY_R], "feedback": [KEY_F1],
	"ui_accept": [KEY_ENTER, KEY_SPACE, KEY_KP_ENTER], "ui_cancel": [KEY_ESCAPE, KEY_BACKSPACE],
	"ui_left": [KEY_LEFT, KEY_A], "ui_right": [KEY_RIGHT, KEY_D], "ui_up": [KEY_UP, KEY_W], "ui_down": [KEY_DOWN, KEY_S]}
const BUTTONS := {
	"left": [JOY_BUTTON_DPAD_LEFT], "right": [JOY_BUTTON_DPAD_RIGHT], "up": [JOY_BUTTON_DPAD_UP], "down": [JOY_BUTTON_DPAD_DOWN],
	"fire": [JOY_BUTTON_A], "special": [JOY_BUTTON_X], "overtime": [JOY_BUTTON_Y], "swap": [JOY_BUTTON_LEFT_SHOULDER], "missile": [JOY_BUTTON_B], "mode": [JOY_BUTTON_RIGHT_SHOULDER],          # shoulders change guns, the others do something
	"pause": [JOY_BUTTON_START], "tab_prev": [JOY_BUTTON_LEFT_SHOULDER], "tab_next": [JOY_BUTTON_RIGHT_SHOULDER], "alt": [JOY_BUTTON_X], "sell": [JOY_BUTTON_Y], "feedback": [JOY_BUTTON_BACK],
	"ui_accept": [JOY_BUTTON_A], "ui_cancel": [JOY_BUTTON_B],
	"ui_left": [JOY_BUTTON_DPAD_LEFT], "ui_right": [JOY_BUTTON_DPAD_RIGHT], "ui_up": [JOY_BUTTON_DPAD_UP], "ui_down": [JOY_BUTTON_DPAD_DOWN]}
const AXES := {
	"left": [JOY_AXIS_LEFT_X, -1.0], "right": [JOY_AXIS_LEFT_X, 1.0], "up": [JOY_AXIS_LEFT_Y, -1.0], "down": [JOY_AXIS_LEFT_Y, 1.0],
	"fire": [JOY_AXIS_TRIGGER_RIGHT, 1.0], "special": [JOY_AXIS_TRIGGER_LEFT, 1.0]}          # the stick in menus: MenuStick

## What a menu listens to; a window on top of another one swallows all of it.
const MENU := ["ui_cancel", "tab_prev", "tab_next", "alt", "sell", "pause", "ui_accept"]
## Actions the player may change (menus/controls.gd). Changes live in Game.settings: "keys" {action: [physical keycodes]}, the buttons of each pad in PadBook. "swap_ab": the lower and the right button change places, in menus too.
## Menus, sticks, d-pad, Esc and Start always keep working, so nobody can lock themselves out.
const FLIGHT := ["fire", "swap", "missile", "special", "overtime", "mode", "up", "down", "left", "right"]
## What is printed on the pad. Godot numbers buttons by POSITION: button 0 is the lower one, whatever letter it carries.
const LABELS := {
	"xbox": {"b0": "A", "b1": "B", "b2": "X", "b3": "Y", "b9": "LB", "b10": "RB", "a4": "LT", "a5": "RT", "b4": "VIEW", "b6": "START"},
	"deck": {"b0": "A", "b1": "B", "b2": "X", "b3": "Y", "b9": "L1", "b10": "R1", "a4": "L2", "a5": "R2", "b4": "VIEW", "b6": "MENU"},
	"8bitdo": {"b0": "B", "b1": "A", "b2": "Y", "b3": "X", "b9": "L", "b10": "R", "a4": "L2", "a5": "R2", "b4": "-", "b6": "+"}}
const COMMON := {"b7": "L3", "b8": "R3", "b16": "P1", "b17": "P2", "b18": "P3", "b19": "P4", "b11": "D-UP", "b12": "D-DOWN", "b13": "D-LEFT", "b14": "D-RIGHT", "b5": "HOME", "b15": "EXTRA"}
var dev := 0                ## the pad used last
var stick := MenuStick.new()
var devices := []           ## those in the input map
var pad_at := -99999        ## when, in ms

func _enter_tree() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS

func _ready() -> void:
	Input.joy_connection_changed.connect(_plugged)
	apply()

func _plugged(d: int, there: bool) -> void:
	if there: apply()
	else:
		PadBook.forget(d)
		var rest := InputEventJoypadMotion.new()          # pulled out while pushed: let go
		rest.device = d
		rest.axis = JOY_AXIS_LEFT_X
		stick.at.erase(d)
		_steer(rest)
		stick.forget(d)

## This pad is in the player's hands now: the prompts and the CONTROLS page are about it.
func use(d: int) -> void:
	if d == dev: return
	dev = d
	if d in devices: device_changed.emit()
	else: apply()

## Builds the input map from the defaults and the player's changes. Every pad has its own events, so two pads may differ.
func apply() -> void:
	devices = Input.get_connected_joypads()
	if not dev in devices: devices.append(dev)
	for a in KEYS:
		if InputMap.has_action(a): InputMap.erase_action(a)
		InputMap.add_action(a, 0.5 if a.begins_with("ui_") else 0.2)
		for k in keys_of(a):
			var e := InputEventKey.new()
			e.physical_keycode = int(k)
			InputMap.action_add_event(a, e)
		for d in devices: for b in pads_of(a, d) + (_codes(a) if a in ["up", "down", "left", "right"] else []):
			var e := event_of(b, d)
			if not InputMap.action_has_event(a, e): InputMap.action_add_event(a, e)
	device_changed.emit()

func keys_of(a: String) -> Array:
	return Game.settings.get("keys", {}).get(a, KEYS[a]).map(func(k): return int(k)) if a in FLIGHT else KEYS[a]      # JSON knows only decimals

func pads_of(a: String, d := dev) -> Array:
	return PadBook.page(d).get("pads", {}).get(a, _defaults(a, d)) if a in FLIGHT else _defaults(a, d)

func _defaults(a: String, d: int) -> Array: return _codes(a).map(_other) if swapped(d) else _codes(a)

static func _other(c: String) -> String: return {"b0": "b1", "b1": "b0"}.get(c, c)

func swapped(d := dev) -> bool: return PadBook.page(d).get("swap_ab", false)

## A and B of this pad change places everywhere, also in what the player chose for flying.
func swap_ab() -> void:
	var own: Dictionary = PadBook.page(dev).get("pads", {}).duplicate()
	for a in own: own[a] = own[a].map(_other)
	PadBook.write(dev, "pads", own)
	PadBook.write(dev, "swap_ab", not swapped())
	apply()

static func _codes(a: String) -> Array:
	var o: Array = BUTTONS.get(a, []).map(func(b): return "b%d" % b)
	if AXES.has(a): o.append(("a%d" if AXES[a][1] > 0.0 else "n%d") % AXES[a][0])
	return o

static func event_of(c: String, d: int) -> InputEvent:
	if c[0] == "b":
		var e := InputEventJoypadButton.new()
		e.button_index = int(c.substr(1)) as JoyButton
		e.device = d
		return e
	var m := InputEventJoypadMotion.new()
	m.axis = int(c.substr(1)) as JoyAxis
	m.axis_value = 1.0 if c[0] == "a" else -1.0
	m.device = d
	return m

## Gives an input to an action. Whoever had it loses it; an action left with nothing gets what this one had before.
func bind(a: String, code, on_pad: bool) -> void:
	var now := {}
	for q in FLIGHT: now[q] = (pads_of(q) if on_pad else keys_of(q)).duplicate()
	var old: Array = now[a].duplicate()
	old.erase(code)
	for q in FLIGHT:
		if q == a or not code in now[q]: continue
		now[q].erase(code)
		if now[q].is_empty() and not old.is_empty(): now[q] = [old[0]]
	now[a] = [code]
	if on_pad: PadBook.write(dev, "pads", now)
	else:
		Game.settings.keys = now
		Game.save_settings()
	apply()

## The keyboard and this pad.
func reset() -> void:
	Game.settings.erase("keys")
	PadBook.clear(dev)
	apply()

func chosen() -> String: return PadBook.page(dev).get("pad", "auto")

func choose(model_name: String) -> void:
	PadBook.write(dev, "pad", model_name)
	device_changed.emit()

## "xbox", "deck" or "8bitdo". On automatic: the name of the pad, then the machine. Steam hides pads behind its own one, so the player can choose. Whoever swaps A and B most likely holds a pad with Nintendo letters.
func model() -> String:
	var want := chosen()
	if LABELS.has(want): return want
	return "8bitdo" if swapped() else guess(Input.get_joy_name(dev), int(Input.get_joy_info(dev).get("vendor_id", 0)), OS.get_environment("SteamDeck") == "1")

static func guess(pad_name: String, vendor: int, on_deck: bool) -> String:
	var n := pad_name.to_lower()
	if vendor == 0x057e or "nintendo" in n or "switch" in n or "pro controller" in n: return "8bitdo"      # over Bluetooth the 8BitDo Ultimate speaks Switch
	if "steam deck" in n or on_deck: return "deck"
	return "xbox"

func label(c: String) -> String: return LABELS[model()].get(c, COMMON.get(c, "BUTTON " + c.substr(1)))

static func key_name(k: int) -> String:
	var here := k
	if DisplayServer.get_name() != "headless": here = DisplayServer.keyboard_get_keycode_from_physical(k as Key)       # as printed on this keyboard
	var s := OS.get_keycode_string(here if here != 0 else k).to_upper()
	return {"ESCAPE": "ESC", "KP ENTER": "ENTER"}.get(s, s)

func _steer(e: InputEventJoypadMotion) -> void:
	for a in stick.read(e): Input.parse_input_event(a)

func _input(e: InputEvent) -> void:
	if e is InputEventJoypadMotion: _steer(e)
	var p := using_pad
	var ms := Time.get_ticks_msec()
	if e is InputEventJoypadButton or (e is InputEventJoypadMotion and absf(e.axis_value) > 0.5):
		p = true
		pad_at = ms
		use(e.device)
	# Steam can turn the back buttons into keys: a key in the middle of flying with the pad does not mean a keyboard
	elif e is InputEventMouseButton or (e is InputEventKey and (ms - pad_at > 1500 or not using_pad)): p = false
	if p != using_pad:
		using_pad = p
		device_changed.emit()

## Button name to print in prompts.
func glyph(action: String) -> String:
	if using_pad:
		var b := pads_of(action) if KEYS.has(action) else []
		return label(b[0]) if not b.is_empty() else "-"
	var k := keys_of(action) if KEYS.has(action) else []
	return key_name(int(k[0])) if not k.is_empty() else "-"

func rumble(weak: float, strong: float, secs: float) -> void:
	if using_pad and Game.settings.get("rumble", true):
		Input.start_joy_vibration(dev, weak, strong, secs)      # only the one in your hands
