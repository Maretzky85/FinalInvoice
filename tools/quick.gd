extends Mission
## Try the combat right away: ./quick.sh [mission id] [kit 0-5]. Nothing is saved.
func _ready() -> void:
	var u := OS.get_cmdline_user_args()
	Game.slot = 98
	Game.p = Game.new_profile()
	var k: Dictionary = Dev.KITS[int(u[1]) if u.size() > 1 else 2]
	Loadout.from_kit(k)
	def = DB.item("missions", u[0] if u.size() > 0 else "earth_1")
	super()
func finish(_win: bool) -> void: get_tree().quit()
