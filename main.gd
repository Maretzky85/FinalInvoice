extends Node
## Hosts exactly one screen at a time. Screens are scripts listed in Game.SCREENS.
func _ready() -> void:
	Game.host = self
	if UiFeedback.ON: add_child(UiFeedback.new())
	add_child(Updater.new())
	Game.goto("title")

func _unhandled_key_input(e: InputEvent) -> void:
	if e is InputEventKey and e.pressed and not e.echo and e.keycode == KEY_F12: UiDev.key()
