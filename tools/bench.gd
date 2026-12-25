extends Node
## Frame rate on this computer: the bot fights through busy scenes in real time, then the results are printed. Start with ./bench.sh
const RUNS := [["earth_1", 1, 20], ["mars_4", 3, 60], ["ledger_2", 5, 60], ["ledger_5", 5, 200]]
const SECS := 10.0
var out := []

func _ready() -> void:
	Game.slot = 96
	Game.host = self
	DisplayServer.window_set_vsync_mode(DisplayServer.VSYNC_DISABLED)
	Game.settings.quality = "high"
	Gfx.apply()
	var demo = load("res://tools/demo.gd")
	for r in RUNS:
		Game.p = Game.new_profile()
		var k: Dictionary = demo.KITS[r[1]]
		Game.p.ship = k.ship
		for sl in Game.SLOTS: Game.p.loadout[sl] = {"id": k[sl][0], "lvl": k[sl][1]} if k.has(sl) and Game.has_slot(sl) else null
		var m := Mission.new()
		m.def = DB.item("missions", r[0]).duplicate(true)
		m.def.events = m.def.events.filter(func(e): return float(e.t) >= r[2])
		for e in m.def.events: e.t = float(e.t) - r[2]
		m.manual = true
		m.god = true
		add_child(m)
		m.bot = Bot.new()
		m.bot.lag = 0.2
		var ms := []
		var t0 := Time.get_ticks_usec()
		var last := t0
		var owed := 0.0
		while (Time.get_ticks_usec() - t0) / 1e6 < SECS + 1.0 and m.state != "done":
			await get_tree().process_frame
			var now := Time.get_ticks_usec()
			var dt := (now - last) / 1e6
			last = now
			owed = minf(owed + dt, 0.1)
			while owed >= 1.0 / 60.0:
				owed -= 1.0 / 60.0
				m.bot.think(m)
				m.step(1.0 / 60.0)
			m.draw()
			if (now - t0) / 1e6 > 1.0: ms.append(dt * 1000.0)       # the first second loads shaders
		ms.sort()
		var sum := 0.0
		for v in ms: sum += v
		var low: float = ms[int(ms.size() * 0.99)] if ms.size() else 0.0
		out.append("%-10s average %4d fps   slowest 1%% %4d fps   draw calls %d" % [r[0], int(1000.0 * ms.size() / maxf(1.0, sum)), int(1000.0 / maxf(0.01, low)), int(RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_DRAW_CALLS_IN_FRAME))])
		m.queue_free()
		await get_tree().process_frame
	print("\nGraphics: ", RenderingServer.get_video_adapter_name(), "  window ", DisplayServer.window_get_size(), "  quality high")
	for l in out: print(l)
	get_tree().quit()
