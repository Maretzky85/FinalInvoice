extends Mission
## Try the combat right away: ./quick.sh [mission id] [kit 0-5]. Nothing is saved.
func _ready() -> void:
	var u := OS.get_cmdline_user_args()
	Game.slot = 98
	Game.p = Game.new_profile()
	var k: Dictionary = load("res://tools/demo.gd").KITS[int(u[1]) if u.size() > 1 else 2]
	Game.p.ship = k.ship
	for sl in Game.SLOTS: Game.p.loadout[sl] = {"id": k[sl][0], "lvl": k[sl][1]} if k.has(sl) and Game.has_slot(sl) else null
	def = DB.item("missions", u[0] if u.size() > 0 else "earth_1")
	super()
func finish(_win: bool) -> void: get_tree().quit()
