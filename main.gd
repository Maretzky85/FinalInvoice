extends Node
## Hosts exactly one screen at a time. Screens are scripts listed in Game.SCREENS.
func _ready() -> void:
	Game.host = self
	Game.goto("title")
