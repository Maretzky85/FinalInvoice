extends Node
## Opens every menu screen with a sample profile and saves PNGs. Uses save slot 9 only and deletes it afterwards.
## xvfb-run -a -s "-screen 0 1920x1080x24" godot --path . --audio-driver Dummy res://tools/ui_shots.tscn -- <output dir> [name filter,...] [late]
var out := ""
var only: PackedStringArray = []
var late := false
var failed := 0

func _ready() -> void:
	var a := OS.get_cmdline_user_args()
	out = a[0] if a.size() > 0 else "user://shots"
	if a.size() > 1 and a[1] != "all": only = a[1].split(",")
	late = "late" in a
	DirAccess.make_dir_recursive_absolute(out)
	Game.host = self
	fill_missing()
	await run()
	print("all done")
	DirAccess.remove_absolute(ProjectSettings.globalize_path(Game.save_path(9)))
	get_tree().quit()

## Stand-ins, in memory only, for regions whose content is not written yet.
static func fill_missing() -> void:
	for c in ["pools", "missions"]:
		if not DB.tables.has(c): DB.tables[c] = {}
	for r in ["earth", "moon", "mars", "ledger"]:
		if not DB.has("pools", r): DB.tables.pools[r] = {"id": r, "small": ["x"], "medium": ["x"], "large": ["x"], "ground": [], "mini": []}
		if Game.story(r).is_empty():
			var nx: String = {"earth": "moon", "moon": "mars", "mars": "ledger", "ledger": ""}[r]
			for i in 3:
				var m := {"id": "demo_%s_%d" % [r, i], "region": r, "order": i + 1, "name": ["Aggressive Onboarding", "Hostile Merger", "Final Reminder"][i], "story": true, "reward": 1800 + 900 * i, "events": [], "brief": [{"who": "accounts", "text": "Dear Contractor. Attached is a list of aircraft. Please make it shorter."}, {"who": "you", "text": "How much shorter?"}]}
				if i == 2 and nx != "": m.unlocks = nx
				DB.tables.missions[m.id] = m

func sample() -> void:
	Game.slot = 9
	Game.p = Game.new_profile("normal")
	Game.p.seed = 4242
	Game.p.credits = 4350
	Game.p.day = 6
	Game.p.stats.missions = 5
	Game.p.stats.kills = 412
	Game.p.stats.earned = 21800
	Game.p.cargo = {"noodles": 4, "bolts": 2}
	Game.p.loadout.front = {"id": "spread", "lvl": 3}
	Game.p.loadout.left = {"id": "side_drone", "lvl": 2}
	Game.p.loadout.special = {"id": "sp_bomb", "lvl": 1}
	Game.p.stash = [{"id": "pulse", "lvl": 2}, {"id": "loot_earth", "lvl": 1}, {"id": "vulcan", "lvl": 3, "clause": "punitive", "found": true, "lvl0": 3}]
	for m in Game.story("earth").slice(0, 2): Game.p.done.append(m.id)
	Game.p.flags = {"landed": "earth_port", "prices": {"earth_yard": {"scrap": [16, 4], "noodles": [40, 4], "bolts": [77, 4], "decaf": [141, 4], "oxygen": [255, 4], "apology": [330, 4]}}}
	if late:
		Game.p.credits = 86400
		Game.p.regions = ["earth", "moon", "mars"]
		Game.p.station = "mars_bazaar"
		Game.p.flags.landed = "mars_bazaar"
		Game.p.ships.append("mule")
		Game.p.ship = "mule"
		Game.p.loadout.front = {"id": "plasma", "lvl": 5}
		Game.p.loadout.generator = {"id": "gen_3", "lvl": 3}

func worldly() -> void:
	Game.p.cargo = {"noodles": 3, "fun": 1}
	Game.p.flags.rep = {"parcel": 34, "grave": 58, "wellness": -41, "legal": -6}
	Game.p.flags.news_day = int(Game.p.day)
	Game.p.flags.news = [{"id": "noodle_craze", "until": int(Game.p.day) + 3}, {"id": "bolts_recall", "until": int(Game.p.day) + 2}]
	Game.p.flags.passenger = "goose"
	Game.p.flags.buffs = ["plating", "leak"]

func want(n: String) -> bool:
	if only.is_empty(): return true
	for o in only:
		if n.begins_with(o) or o.begins_with(n + "_"): return true
	return false

func shot(n: String, wait := 1.0) -> void:
	await get_tree().create_timer(wait).timeout
	await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_png(out.path_join(n + ".png"))
	print("shot ", n)

func press(a: String, wait := 0.35) -> void:
	for d in [true, false]:
		var e := InputEventAction.new()
		e.action = a
		e.pressed = d
		Input.parse_input_event(e)
		await get_tree().process_frame
	await get_tree().create_timer(wait).timeout

func run() -> void:
	sample()
	if want("cast"):
		var c := Control.new()
		add_child(c)
		var i := 0
		for ch in DB.all("characters"):
			UiPortrait.make(c, Rect2(20 + (i % 6) * 316, 20 + (i / 6) * 350, 300, 330), ch.id).talking = 99.0 if i % 2 else 0.0
			i += 1
		await shot("cast")
		c.free()
	if want("update"):                                   # the question after some skipped versions; HISTORY = a file with [{version, notes}]
		Game.goto("title")
		await get_tree().create_timer(0.6).timeout
		var up := Updater.new()
		add_child(up)
		var past = JSON.parse_string(FileAccess.get_file_as_string(OS.get_environment("HISTORY")))
		if not past is Array: past = range(9, 0, -1).map(func(i): return {"version": "99.%d" % i, "notes": "Something new, and something old that works again."})
		ProjectSettings.set_setting("application/config/version", past[-1].version)
		up.target = "x"
		up.news = {"version": past[0].version, "notes": past[0].notes, "history": past, "size": 2.6e8}
		up.asked = true
		up.state = "offer"
		Game.screen.find_children("*", "UiUpdateBar", true, false)[0].ask(0)
		await shot("update_many", 0.5)
		await press("ui_right")
		await shot("update_many_2", 0.3)
		Game.screen.find_children("*", "UiModal", true, false)[0].close()
		up.news.history = past.slice(0, 1)
		Game.screen.find_children("*", "UiUpdateBar", true, false)[0].ask(0)
		await shot("update_one", 0.5)
		up.queue_free()
	if want("title"):
		Game.goto("title")
		await shot("title")
		await press("ui_accept")
		await shot("title_new")
		await press("ui_cancel")
		Game.screen.show_options()
		await shot("title_options", 0.6)
		var uc := UiControls.open(Game.screen.stage)
		await shot("title_controls", 0.5)
		for k in ["deck", "8bitdo"]:
			Pad.choose(k)
			Pad.using_pad = true
			Pad.device_changed.emit()
			await shot("title_controls_" + k, 0.3)
		uc._catch("missile", true)
		await shot("title_controls_wait", 0.3)
		uc.close()
		Pad.reset()
		Pad.using_pad = false
	if want("jump"):                                      # moments of a flight over two systems, and of a short one
		sample()
		Game.p.regions = ["earth", "moon", "mars", "ledger"]
		for q in [["pass", ["earth", "moon", "mars"], 0, 0.5], ["leave", ["earth", "moon", "mars"], 1, 0.25], ["arrive", ["earth", "moon", "mars"], 1, 0.7], ["short", ["moon", "queue"], 0, 0.7]]:
			var j := UiJump.make(self, q[1], q[2])
			j.set_process(false)
			j.t = q[3]
			await shot("jump_" + q[0], 0.2)
			j.free()
	if want("lab"):
		DirAccess.remove_absolute(ProjectSettings.globalize_path(Game.save_path(Dev.SLOT)))
		Game.goto("title")
		await shot("lab_title", 0.8)
		UiDev.key()
		await shot("lab", 1.6)
		for p in ["pilot", "ship", "mission", "rules", "port", "more"]:
			Game.screen._show(p)
			Game.screen._enter()
			await shot("lab_" + p, 0.4)
		Game.screen._show("ship")
		Game.screen._go("sets")
		await shot("lab_sets", 0.4)
		Game.screen._go("")
		Game.screen._go("front")
		await press("ui_down")
		await shot("lab_part", 1.5)
		Game.screen.bench.list.grab("leg_fee")
		await shot("lab_legend", 1.5)
		Game.screen._go("")
		Game.screen._go("shield")
		await shot("lab_shield", 0.4)
		DirAccess.remove_absolute(ProjectSettings.globalize_path(Game.save_path(Dev.SLOT)))
	if want("tests"):                                    # the test list and its questions
		Game.settings.test_list = true
		Game.goto("lab")
		await shot("tests_lab", 1.6)
		Game.screen._show("more")
		await shot("tests_switch", 0.4)
		Checklist.begin(DB.item("tests", "guns-sweep"), 1)
		var def: Dictionary = Game.screen.def
		Game.goto("results", {"mission": def, "result": Game.finish_mission(def, {"win": true, "money": 4000, "kills": 80, "total": 100, "time": 190.0, "loot": []})})
		await wait(1.0)
		UiVerdict.ask(Game.screen, def, Callable())
		await shot("tests_verdict", 0.8)
		await press("ui_accept")
		await shot("tests_words", 0.8)
		await press("ui_up")
		await press("ui_accept")
		await shot("tests_own", 0.8)
		Game.goto("lab")
		await wait(1.0)
		UiVerdict.go_on(Game.screen, def)
		await shot("tests_next", 0.8)
		var petty: Dictionary = DB.item("tests", "guns-equal").duplicate(true)
		petty.merge({"name": "PETTY CASH, OLD OR NEW?", "flights": [{"mission": {"kind": "story_mission", "id": "mars_1"}, "parts": {"front": ["vulcan", 5]}}], "change": [{"in": "weapons", "id": "vulcan", "mul": {"dmg": 1.25}}]}, true)
		var was: Dictionary = DB.tables.tests["guns-equal"]
		DB.tables.tests["guns-equal"] = petty
		var key := Courier.lab
		Courier.lab = {"url": "https://127.0.0.1/x", "key": "x"}
		Checklist.silent = true
		Game.goto("lab")
		await shot("tests_compare", 1.6)
		Checklist.silent = false
		Checklist.begin(petty, 1)
		await wait(4.0)
		await press("pause")
		await shot("tests_pause", 0.8)
		def = Game.screen.def
		Game.goto("results", {"mission": def, "result": Game.finish_mission(def, {"win": true, "money": 4000, "kills": 80, "total": 100, "time": 190.0, "loot": []})})
		await wait(1.0)
		UiVerdict.ask(Game.screen, def, Callable())
		await shot("tests_which", 0.8)
		Game.goto("lab")
		await wait(1.0)
		UiVerdict.go_on(Game.screen, def, "new")
		await shot("tests_truth", 0.8)
		DB.tables.tests["guns-equal"] = was
		Courier.lab = key
		Game.settings.erase("test_list")
	if want("scheme"):
		sample()
		Game.p.stats.best_combo = 72
		Streak.cycle(2, 1)
		Game.goto("base", {"tab": "hangar"})
		await shot("scheme_hangar", 1.2)
		UiScheme.open(Game.screen.stage)
		await shot("scheme", 0.8)
	for n: String in UiPort.PAGES:
		if not want("base_" + n): continue
		sample()
		Game.goto("base", {"tab": n})
		await shot("base_" + n, 1.4)
		if n in ["outfit", "hangar"]:
			await press("ui_right")
			await press("ui_down")
			await press("ui_down")
			await shot("base_" + n + "_2", 0.5)
			if n == "outfit":
				await press("ui_down")
				await shot("base_outfit_3", 1.2)
				await press("alt")
				await shot("base_outfit_4", 0.4)
				await press("ui_cancel")
				await press("sell")
				await press("ui_right")
				await shot("base_outfit_5", 0.8)
				Game.p.credits = 100
				Game.screen.page.refresh()
				await shot("base_outfit_6", 0.6)
	if want("mounts"):                                    # where does it go?
		sample()
		Game.goto("base", {"tab": "outfit"})
		await shot("mounts_shop", 1.0)
		UiMountAsk.open(Game.screen.stage, {"id": "plasma", "lvl": 4}, ["front", "front2"], "front2", func(_sl): pass)
		await shot("mounts", 1.2)
		Game.screen.show_tab("sell")
	if want("extras"):                                    # module bay and co-pilot, open and in use
		sample()
		Game.p.credits = 11000
		Game.p.regions = ["earth", "moon", "mars"]
		Game.p.flags.modules = ["magnet"]
		Game.p.flags.module = "magnet"
		Game.p.flags.crew = "gran"
		Game.goto("base", {"tab": "extras"})
		await shot("extras_module", 1.2)
		for i in 7: await press("ui_down", 0.1)
		await shot("extras_crew", 0.6)
		Game.goto("base", {"tab": "news"})
		await shot("extras_news", 1.2)
	if want("mods"):
		sample()
		Game.p.loadout.front = {"id": "vulcan", "lvl": 5, "mods": {"3": Arms.mods_for("vulcan", 3)[0].id}}
		Game.goto("base")
		await get_tree().create_timer(0.8).timeout
		await press("tab_next")
		await press("tab_next")
		await press("tab_next")
		await press("ui_right")
		await press("ui_down")
		await press("ui_down")
		await shot("mods_list", 0.8)
		await press("ui_accept")
		await shot("mods_pick", 0.8)
	if want("dock"):                                      # every station; names like dock_mars_dig
		for l in DB.all("stations"):
			if not want("dock_" + l.id): continue
			travelled(l.id)
			Game.goto("base")
			await shot("dock_" + l.id, 1.3)
	if want("bar"):
		for q in [["earth_port", 6], ["mars_bazaar", 9], ["haven_shell", 7], ["sunset_home", 12]]:
			if not want("bar_" + q[0]): continue
			travelled(q[0])
			Game.p.day = q[1]
			Game.p.flags.last_job = {"win": true, "grade": "A", "kind": "story", "name": "Rush Hour", "day": q[1], "hits": 3}
			Game.goto("base", {"tab": "bar"})
			await shot("bar_" + q[0], 2.4)
			await press("ui_accept")
			await press("ui_accept", 1.8)
			await shot("bar_" + q[0] + "_2", 0.4)
	if want("bar_tender"):                                # charts for sale, a drink, a result
		sample()
		Game.p.station = "earth_port"
		Game.goto("base", {"tab": "bar"})
		await get_tree().create_timer(0.8).timeout
		await press("ui_left")
		await shot("bar_tender", 1.5)
		await press("ui_accept")
		await press("ui_accept")
		await shot("bar_tender_2", 1.5)
	if want("faces"):                                     # everybody who may sit in a bar
		if Game.screen: Game.screen.queue_free()
		Game.screen = null
		var ids := {}
		for q in DB.all("people"): if q.has("who"): ids[q.who] = true
		for l in DB.all("stations"): ids[l.keeper.id] = true
		ids["gerald"] = true
		var c := Control.new()
		add_child(c)
		var i := 0
		for id in ids:
			UiPortrait.make(c, Rect2(8 + (i % 9) * 212, 8 + (i / 9) * 212, 205, 205), id)
			i += 1
		await shot("faces", 0.6)
		c.free()
	if want("base_arrive"):
		sample()
		Game.p.flags.landed = ""
		Game.goto("base")
		await shot("base_arrive", 0.9)
	if want("map"):                                      # both levels, a rift, the jump
		sample()
		Game.goto("map")
		await shot("map", 1.2)
		await press("ui_cancel")
		await shot("map_galaxy_new", 0.6)
		await travelled("queue_w3")
		Game.goto("map")
		await shot("map_queue", 1.2)
		await press("ui_cancel")
		await shot("map_galaxy", 0.6)
		if want("map_all"):
			for s in DB.all("systems"):
				Game.screen.look(false, s.id)
				await shot("map_all_" + s.id, 0.3)
		for r in Systems.rifts():
			Game.p.station = Systems.stations(r.system)[0].id
			Game.goto("map")
			await get_tree().create_timer(0.8).timeout
			Ui.grab(Game.screen.nodes["rift:" + str(r.id)])
			await shot("map_rift", 0.4)
			await press("ui_accept")
			await shot("map_rift_ask", 0.5)
			break
		sample()
		Game.goto("map")
		await get_tree().create_timer(0.8).timeout
		var j := UiJump.make(Game.screen, ["earth", "queue"], 0)
		j.set_process(false)
		for u in [0.3, 0.62]:
			j.t = u
			j.queue_redraw()
			await shot("map_jump_%d" % int(u * 100), 0.1)
	if want("base_news"):                                # news, a passenger, buffs, moods and the client list
		sample()
		worldly()
		Game.goto("base")
		await shot("base_news_dock", 1.4)
		UiCompany.open(Game.screen)
		await shot("base_news_clients", 0.6)
		Game.goto("map")
		await shot("base_news_map", 1.2)
	if want("enc"):
		for id in (["toll", "ghost", "goose", "inspection"] if not "every" in OS.get_cmdline_user_args() else DB.all("encounters").map(func(e): return e.id)):
			sample()
			worldly()
			var rs: Array = DB.item("encounters", id).get("if", {}).get("regions", [])
			if not rs.is_empty(): Game.p.station = DB.all("stations").filter(func(l): return l.region == rs[0])[0].id
			Game.goto("encounter", {"id": id, "to": Game.p.station})
			await shot("enc_" + id, 3.2)
			if id in ["toll", "ghost", "goose"]:
				Game.screen._pick({"toll": 1, "ghost": 0, "goose": 1}[id])
				await shot("enc_" + id + "_2", 3.0)
	if want("ambush"):
		sample()
		Game.goto("map")
		await get_tree().create_timer(0.6).timeout
		Game.screen._ambush(Jobs.make("ambush", "earth", 5, 0.2))
		await shot("ambush", 0.9)
	if want("job"): await jobs()
	if want("brief"):
		sample()
		Game.goto("brief", {"mission": demo_mission()})
		await shot("brief_1", 1.6)
		await press("ui_accept")
		await press("ui_accept", 1.2)
		await press("ui_accept")
		await press("ui_accept", 0.5)
		await press("ui_accept", 0.5)
		await shot("brief_2", 0.8)
	if want("results"):
		sample()
		var m := demo_mission()
		var r: Dictionary = Game.finish_mission(m, {"win": true, "money": 1830, "kills": 141, "total": 150, "best_combo": 88, "time": 203.0, "loot": [{"id": "rear_flak", "lvl": 2, "clause": "viral", "found": true}, {"id": "loot_earth", "lvl": 1}], "crates": {"scrap": 2, "decaf": 1}, "bosses": 1, "hits": 4})
		Game.goto("results", {"mission": m, "result": r})
		await shot("results_1", 1.4)
		await shot("results_2", 5.0)
		if m.has("unlocks") or true:
			await press("ui_accept", 1.4)
			await shot("results_3", 1.0)
		sample()
		r = Game.finish_mission({"id": "zz", "name": "Routine Patrol", "region": "earth"}, {"win": false, "money": 310, "kills": 20, "total": 150, "best_combo": 9, "time": 40.0, "hits": 9})
		Game.goto("results", {"mission": {"id": "zz", "name": "Routine Patrol", "region": "earth"}, "result": r})
		await shot("results_fail", 5.0)
	if want("handbook"):
		sample()
		Game.goto("base")
		await get_tree().create_timer(0.5).timeout
		var hb := UiHandbook.open(Game.screen.stage)
		for k in hb.PAGES.size():
			await shot("handbook_%d" % k, 0.6)
			hb.turn(1)
	if want("coach"):
		Game.slot = 9
		Game.p = Game.new_profile("normal")
		for k in ["dock", "story", "outfit"]:
			Game.goto("base", {"tab": k})
			await shot("coach_%s" % k, 2.6)
		Game.p.loadout.front.lvl = 3
		Game.goto("base", {"tab": "dock"})
		await shot("coach_story", 2.6)
		Game.goto("map")
		await shot("coach_map", 1.5)
	for d in DB.all("tales"):
		if not want("tale_" + d.id): continue
		Game.goto("tale", {"tale": d.id, "to": "title"})
		await get_tree().create_timer(0.4).timeout
		var scr: Control = Game.screen
		for n in d.shots.size():
			for at in ([0.1, 0.8] if d.shots.size() > 9 else [0.7]):
				scr.st = maxf(scr.st, scr.dur() * at)
				scr.typed = 999.0
				await shot("tale_%s_%02d_%d" % [d.id, n, int(at * 100)], 0.15)
			if n < d.shots.size() - 1: scr._next()
	if want("ending"):
		sample()
		var e: Script = load("res://journey/ending.gd")
		e.start({"id": "z", "region": "ledger", "name": "Closing Balance", "finale": true, "outro": [{"who": "auditor", "text": "Recount. I demand a recount. You are a rounding error with a spaceship."}, {"who": "accounts", "text": "Balance: zero. For the first time since the beginning, nobody owes anybody anything. Please advise."}, {"who": "handler", "text": "So. Ten percent of zero. Fantastic."}]})
		await shot("ending_1", 1.5)
		for i in 5: await press("ui_accept", 0.3)
		await shot("ending_2", 2.5)
	if want("pause"):
		if Game.screen: Game.screen.queue_free()
		var story_mission := Mission.new()                          # only for its name
		story_mission.def = DB.item("missions", "earth_5")
		Game.screen = story_mission
		var p: Control = load("res://menus/pause.gd").new()
		add_child(p)
		await shot("pause", 0.8)
		UiOptions.open(p.root)
		await shot("options", 0.8)
		p.find_children("*", "UiOptions", true, false)[0].show_tab(3)
		await shot("options_game", 0.4)
		p.find_children("*", "UiOptions", true, false)[0].show_tab(0)
		await shot("options_sound", 0.4)
		p.queue_free()
		Game.screen = null
		story_mission.free()

## A late profile with every region and lane open, standing at a station.
func travelled(station: String) -> void:
	sample()
	worldly()
	Game.p.regions = ["earth", "moon", "mars", "ledger"]
	for r in ["earth", "moon"]: for m in Game.story(r): if not m.id in Game.p.done: Game.p.done.append(m.id)
	for l in Systems.lanes(): Systems.reveal(l.id)
	Game.p.station = station
	Game.p.flags.landed = station

func demo_mission() -> Dictionary:
	return {"id": "shot_demo", "region": "earth", "order": 9, "name": "HOSTILE MERGER", "story": true, "reward": 2600, "unlocks": "moon", "events": [],
		"brief": [{"who": "accounts", "text": "Dear Contractor. Attached is a list of aircraft. Please make it shorter."},
			{"who": "handler", "text": "I read the contract. All of it. I would like that hour of my life back, and hazard pay for my eyes."},
			{"who": "overhead", "text": "I have nine hundred consultants and a tank. Between them they own one idea: you, on fire."},
			{"who": "you", "text": "Do I get paid per idea?"}],
		"outro": "General Overhead has been restructured across four counties. Accounts sends its regards, and a map of the Moon."}

## The job board at the casino with riders, a part as payment, the gold envelope, Overtime; and the time sheet.
func jobs() -> void:
	sample()
	for m in Game.story("earth"): if not m.id in Game.p.done: Game.p.done.append(m.id)
	Game.p.regions = ["earth", "moon"]
	Game.p.station = "moon_casino"
	Game.p.flags.landed = "moon_casino"
	Game.p.stats.jobs = 3
	Game.p.stats.best_combo = 64
	for d in 40:                    # a day with two riders and a part on the board
		Game.p.day = 10 + d
		var b := Game.jobs()
		if b.any(func(m): return m.riders.size() == 2) and b.any(func(m): return m.has("part")): break
	Game.goto("base", {"tab": "jobs"})
	await shot("job_1", 1.4)
	for i in 7:
		await press("ui_down", 0.4)
		await shot("job_%d" % (i + 2), 0.2)
	Game.p.stats.jobs = 5
	Game.p.stats.best_combo = 120
	Game.goto("base", {"tab": "jobs"})
	await get_tree().create_timer(1.0).timeout
	await press("ui_down")
	await shot("job_founder", 0.5)
	for t in [312.0, 545.0, 198.0, 401.0]:
		var o := Jobs.endless()
		var r := Game.finish_mission(o, {"win": false, "money": int(t * 21), "kills": int(t * 1.3), "total": 900, "best_combo": 88, "time": t, "shift": 1 + int(t / 120), "job": ["Shifts started", str(1 + int(t / 120))], "loot": [{"id": "rear_flak", "lvl": 2, "clause": "viral", "found": true}]})
		if t == 401.0:
			Game.goto("results", {"mission": o, "result": r})
			await shot("job_endless", 6.0)
	var e := Jobs.make("escort", "moon", 7, 0.4, 4, ["deposit", "blackout"])
	Game.goto("results", {"mission": e, "result": Game.finish_mission(e, {"win": true, "money": 900, "kills": 80, "total": 120, "best_combo": 31, "time": 130.0, "hits": 4, "fee": 0.0, "cuts": [["Deposit withheld (4 hits)", -0.32]], "job": ["Convoy ship delivered", "0% of it"], "loot": [], "crates": {}})})
	await shot("job_disputed", 6.0)

func wait(t: float) -> void: await get_tree().create_timer(t).timeout
