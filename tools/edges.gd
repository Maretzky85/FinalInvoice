extends Node
func _ready() -> void:
	Game.p = Game.new_profile()
	var m := Mission.new(); m.def = DB.item("missions","t_1"); m.manual = true; add_child(m)
	await get_tree().process_frame
	for q in [Vector2(-14.6,7.8),Vector2(14.6,7.8),Vector2(14.6,4),Vector2(14.6,-11.5),Vector2(0,7.8),Vector2(0,-11.5),Vector2(0,-14.5)]:
		m.player.pos=q; m._camera(0.0); print(q, m.cam.unproject_position(m.v3(q)), get_viewport().get_visible_rect().size)
	get_tree().quit()
