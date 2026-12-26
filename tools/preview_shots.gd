extends Node
## Every weapon at two levels in the shop preview: OUTDIR [ids, comma separated: fewer and larger pictures]
func _ready() -> void:
	Game.p = Game.new_profile()
	var out: String = OS.get_cmdline_user_args()[0]
	var ids := DB.all("weapons").map(func(w): return w.id)
	var args := OS.get_cmdline_user_args()
	if args.size() > 1: ids = Array(args[1].split(","))
	var g := GridContainer.new()
	g.columns = 6 if args.size() < 2 else 4
	add_child(g)
	for lv in [1, 7]:
		for c in g.get_children(): c.free()
		var vs := []
		for id in ids:
			var w := WeaponPreview.new()
			w.custom_minimum_size = Vector2(316, 206) if args.size() < 2 else Vector2(476, 480)
			g.add_child(w)
			w.show_part({"id": id, "lvl": lv})
			var l := Label.new()
			l.text = id
			w.add_child(l)
			w.m.manual = true
			vs.append(w)
		for k in 75:
			for w in vs: w.m.step(1.0 / 60)
		for w in vs: w.m.draw()
		for f in 3: await get_tree().process_frame
		await RenderingServer.frame_post_draw
		get_viewport().get_texture().get_image().save_png(out + "/preview_%d.png" % lv)
	get_tree().quit()
