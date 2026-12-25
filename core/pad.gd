extends Node
## Input actions, made in code. Keyboard + any gamepad. Also tells the UI which prompts to show.
signal device_changed
var using_pad := false
const KEYS := {
	"left": [KEY_LEFT, KEY_A], "right": [KEY_RIGHT, KEY_D], "up": [KEY_UP, KEY_W], "down": [KEY_DOWN, KEY_S],
	"fire": [KEY_SPACE, KEY_J], "special": [KEY_X, KEY_K, KEY_SHIFT], "fury": [KEY_C, KEY_L, KEY_CTRL], "swap": [KEY_Z, KEY_U], "missile": [KEY_V, KEY_I],
	"pause": [KEY_ESCAPE, KEY_P], "tab_prev": [KEY_Q], "tab_next": [KEY_E], "alt": [KEY_F],
	"ui_accept": [KEY_ENTER, KEY_SPACE, KEY_KP_ENTER], "ui_cancel": [KEY_ESCAPE, KEY_BACKSPACE],
	"ui_left": [KEY_LEFT, KEY_A], "ui_right": [KEY_RIGHT, KEY_D], "ui_up": [KEY_UP, KEY_W], "ui_down": [KEY_DOWN, KEY_S]}
const BUTTONS := {
	"left": [JOY_BUTTON_DPAD_LEFT], "right": [JOY_BUTTON_DPAD_RIGHT], "up": [JOY_BUTTON_DPAD_UP], "down": [JOY_BUTTON_DPAD_DOWN],
	"fire": [JOY_BUTTON_A], "special": [JOY_BUTTON_X], "fury": [JOY_BUTTON_Y], "swap": [JOY_BUTTON_B, JOY_BUTTON_LEFT_SHOULDER], "missile": [JOY_BUTTON_RIGHT_SHOULDER],
	"pause": [JOY_BUTTON_START], "tab_prev": [JOY_BUTTON_LEFT_SHOULDER], "tab_next": [JOY_BUTTON_RIGHT_SHOULDER], "alt": [JOY_BUTTON_X],
	"ui_accept": [JOY_BUTTON_A], "ui_cancel": [JOY_BUTTON_B],
	"ui_left": [JOY_BUTTON_DPAD_LEFT], "ui_right": [JOY_BUTTON_DPAD_RIGHT], "ui_up": [JOY_BUTTON_DPAD_UP], "ui_down": [JOY_BUTTON_DPAD_DOWN]}
const AXES := {
	"left": [JOY_AXIS_LEFT_X, -1.0], "right": [JOY_AXIS_LEFT_X, 1.0], "up": [JOY_AXIS_LEFT_Y, -1.0], "down": [JOY_AXIS_LEFT_Y, 1.0],
	"fire": [JOY_AXIS_TRIGGER_RIGHT, 1.0], "special": [JOY_AXIS_TRIGGER_LEFT, 1.0],
	"ui_left": [JOY_AXIS_LEFT_X, -1.0], "ui_right": [JOY_AXIS_LEFT_X, 1.0], "ui_up": [JOY_AXIS_LEFT_Y, -1.0], "ui_down": [JOY_AXIS_LEFT_Y, 1.0]}

func _enter_tree() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	for a in KEYS:
		if InputMap.has_action(a): InputMap.erase_action(a)
		InputMap.add_action(a, 0.5 if a.begins_with("ui_") else 0.2)
		for k in KEYS[a]:
			var e := InputEventKey.new()
			e.physical_keycode = k
			InputMap.action_add_event(a, e)
		for b in BUTTONS.get(a, []):
			var e := InputEventJoypadButton.new()
			e.button_index = b
			e.device = -1
			InputMap.action_add_event(a, e)
		if AXES.has(a):
			var e := InputEventJoypadMotion.new()
			e.axis = AXES[a][0]
			e.axis_value = AXES[a][1]
			e.device = -1
			InputMap.action_add_event(a, e)

func _input(e: InputEvent) -> void:
	var p := using_pad
	if e is InputEventKey or e is InputEventMouseButton: p = false
	elif e is InputEventJoypadButton or (e is InputEventJoypadMotion and absf(e.axis_value) > 0.5): p = true
	if p != using_pad:
		using_pad = p
		device_changed.emit()

## Button name to print in prompts.
func glyph(action: String) -> String:
	if using_pad:
		return {"fire": "A", "special": "X", "fury": "Y", "swap": "LB", "missile": "RB", "pause": "START", "tab_prev": "LB", "tab_next": "RB", "alt": "X", "ui_accept": "A", "ui_cancel": "B"}.get(action, action)
	return {"fire": "SPACE", "special": "X", "fury": "C", "swap": "Z", "missile": "V", "pause": "ESC", "tab_prev": "Q", "tab_next": "E", "alt": "F", "ui_accept": "ENTER", "ui_cancel": "ESC"}.get(action, action)

func rumble(weak: float, strong: float, secs: float) -> void:
	if using_pad and Game.settings.get("rumble", true):
		for d in Input.get_connected_joypads(): Input.start_joy_vibration(d, weak, strong, secs)
