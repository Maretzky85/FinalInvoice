extends Node
## Walks the menus with synthetic pad and keyboard events: first a scripted tour with checks, then a random monkey.
## Run through tools/ui_nav.sh (own user:// folder; save files 7-9 only). Prints FAIL lines and "nav ok" / "nav FAILED".
const Shots := preload("res://tools/ui_shots.gd")
var fails := 0
var seen := {}
var steps := 1500
var pad := true

func _ready() -> void:
	var a := OS.get_cmdline_user_args()
	if a.size() > 0: steps = int(a[0])
	load("res://menus/title.gd").first_slot = 7
	load("res://menus/title.gd").can_quit = false
	for i in [7, 8, 9]: wipe_slot(i)
	Shots.fill_missing()
	Game.host = self
	var keep := Game.settings.duplicate()
	Game.settings.fullscreen = false
	seed(int(a[1]) if a.size() > 1 else 77)
	for part: Callable in [tour, workshop, orientation, chapters, options, stick, controls, feedback, credits, answers, reshape, laboratory, checklist, keeper, trip, monkey]:          # PART=tour,feedback: only these; feedback and answers need tour before them
		if OS.get_environment("PART") == "" or str(part.get_method()) in OS.get_environment("PART").split(","): await part.call()
	Game.settings = keep
	Game.save_settings()
	for i in [7, 8, 9]: wipe_slot(i)
	print("screens seen: ", seen)
	print("nav ok" if fails == 0 else "nav FAILED: %d" % fails)
	print("all done")
	get_tree().quit(1 if fails else 0)

## The keeper of the shop has an opinion about what one looks at, for beginners (who have tips of Dolores on the screen) as well.
func keeper() -> void:
	for flown in [3, 20]:
		Game.start_new(9, "normal")
		Game.p.stats.missions = flown
		Game.p.credits = 50000
		Game.p.flags.landed = Game.p.station
		load("res://port/page_workshop.gd").slot = "front"
		Game.goto("base")
		await wait(0.8)
		Game.screen.show_tab("outfit")
		await wait(0.4)
		var b = Game.screen
		var page = b.page
		var shelf: Array = page.list.keys.filter(func(k): return k.begins_with("buy"))
		await wait(6.5)
		var heard := []
		for i in 3:
			var old: String = b.line
			page.list.grab(shelf[i])
			await wait(0.3)
			if b.line != old and b.strip.visible: heard.append(b.line)
			await wait(4.2)
		check(heard.size() >= 2, "keeper: talks about the shelf after %d flights, said %s" % [flown, heard])
		page.list.grab("levels")
		var was: String = b.line
		await hits("ok")
		check(b.line != was and b.strip.visible, "keeper: a word for every upgrade, after %d flights" % flown)
	wipe_slot(9)

## The test lab: a place of its own; what is chosen stays lit, is remembered, and FLY leads there and back.
## The test list: on the screen only for the maker, one press to the flight, questions afterwards, all of it with a pad too.
func checklist() -> void:
	var whole := Checklist.only_first()
	wipe_slot(Dev.SLOT)
	for f in [Dev.PATH, Checklist.PATH]: DirAccess.remove_absolute(ProjectSettings.globalize_path(f))
	pad = false
	Game.goto("lab")
	await wait(1.2)
	check(Game.screen.test == null and focus() == Game.screen.fly, "tests: hidden from everybody else")
	Game.screen._show("more")
	Game.screen.list.grab("TEST LIST")
	await hits("ok")
	await wait(0.6)
	check(Game.screen.test != null and Checklist.shown(), "tests: the switch brings the list")
	for p in [false, true]:
		pad = p
		var n := "tests, pad" if p else "tests"
		DirAccess.remove_absolute(ProjectSettings.globalize_path(Checklist.PATH))
		Game.goto("lab")
		await wait(1.2)
		var s := Game.screen
		check(focus() == s.test and s.page == "tests" and s.test.sub == Checklist.next().name, n + ": the next one has the focus")
		for b in [s.test, s.fly, s.fair, s.fresh, s.home] + s.steps.values(): check(b.position.y + b.size.y <= s.H - 60.0, n + ": room for " + b.title)
		await hits("r")
		check(s.list.focused() == 0 and s.list.rows.size() == DB.all("tests").size() + 2, n + ": right leads into the page")
		await hits("d ok")
		check(Checklist.next().id == "guns-sweep" and s.test.sub == Checklist.next().name, n + ": skipped")
		await hits("no")
		check(focus() == s.test, n + ": and back")
		await hits("ok")
		await flying(n, "guns-sweep", 0)
		# walked out: nothing is answered, the first flight again
		Game.screen.pause_ui = null
		Game.goto("lab")
		await wait(1.2)
		check(Checklist.next().id == "guns-sweep" and focus() == Game.screen.test, n + ": walked out, still to fly")
		await hits("ok")
		await flying(n, "guns-sweep", 0)
		await landed_test()
		await hits("ok")                               # DO NOT COUNT THIS ONE
		await wait(1.2)
		check(at() == "lab" and Checklist.state("guns-sweep") == "TO FLY", n + ": not counted, is " + at())
		await hits("ok")
		await flying(n, "guns-sweep", 0)
		await landed_test()
		await rated()
		check(Checklist.state("guns-sweep") == "TO FLY" and focus() is UiBtn and focus().title == "FLY NUMBER 2 OF 2", n + ": the second flight is offered")
		await hits("ok")
		await flying(n, "guns-sweep", 1)
		await landed_test()
		await rated()
		check("DID YOU HAVE TO AIM?" in says(), n + ": its own question first")
		await hits("d ok")                             # the second answer
		await wait(0.4)
		check("SHOULD I CHANGE THESE GUNS?" in says() and "You said: Only with one of them" in says(), n + ": then what to do")
		await hits("d ok")                             # YES, CHANGE IT
		await wait(0.4)
		check(Checklist.state("guns-sweep") == "CHANGE IT" and Checklist._read().done["guns-sweep"].says == DB.item("tests", "guns-sweep").picks[1], n + ": written down")
		check(BlackBox.last == null and focus() is UiBtn and focus().title.begins_with("NEXT: "), n + ": and the next test is offered")
		await hits("ok")
		await flying(n, "guns-found", 0)
		await landed_test()
		await rated()
		await hits("u ok")                             # in own words
		await wait(0.4)
		check(focus() is LineEdit, n + ": own words")
		if not p: focus().text = "too short"
		await hits("ok")
		await wait(0.4)
		await hits("d d ok")                           # NOT SURE, FLY AGAIN
		await wait(0.4)
		check(Checklist.state("guns-found") == "TO FLY" and Checklist.waiting()[-1].id == "guns-found", n + ": again, behind the others")
		await hits("d ok")
		await wait(1.2)
		check(at() == "lab", n + ": enough for today, is " + at())
	await compared()
	await from_boss()
	# nothing left
	for t in DB.all("tests"): Checklist.answer(t.id, "right", "")
	Game.goto("lab", {"tab": "tests", "say": "Nothing left to fly."})
	await wait(1.2)
	check(focus() == Game.screen.fly and Game.screen.test.title == "NOTHING LEFT TO FLY" and Game.screen.word == "Nothing left to fly.", "tests: nothing left")
	Ui.grab(Game.screen.test)
	await hits("ok")
	check(at() == "lab" and Game.screen.list.focused() == 0, "tests: only the page opens")
	Game.screen._show("more")
	Game.screen.list.grab("TEST LIST")
	await hits("ok")
	await wait(0.6)
	check(Game.screen.test == null and focus() != null, "tests: switched off")
	DB.tables.tests = whole
	DirAccess.remove_absolute(ProjectSettings.globalize_path(Checklist.PATH))
	pad = false
	Game.goto("title")
	await wait(0.6)

func flying(n: String, id: String, flight: int) -> void:
	await wait(1.2)
	check(at() == "mission" and Game.screen.def.get("test", {}).get("id", "") == id and int(Game.screen.def.test.flight) == flight, "%s: flies %s %d, is %s" % [n, id, flight, at()])

## Every word on the screen that is drawn by a control of ours.
func says() -> String:
	var a := []
	for c in get_tree().root.find_children("*", "", true, false): for k in ["text", "title", "sub", "_text", "_title", "right"]: if k in c and c.get(k) is String: a.append(c.get(k))
	return " ".join(a)

## Old or new numbers: two flights that look the same, a question, and then the truth. A new list arrives in between.
func compared() -> void:
	var built: Dictionary = DB.tables.tests
	for p in [false, true]:
		pad = p
		var n := "compare, pad" if p else "compare"
		for f in [Checklist.PATH, Checklist.LIST]: DirAccess.remove_absolute(ProjectSettings.globalize_path(f))
		var petty: Dictionary = built["guns-equal"].duplicate(true)
		petty.merge({"id": "petty", "name": "PETTY CASH, OLD OR NEW?", "order": 0, "flights": [{"mission": {"kind": "story_mission", "id": "mars_1"}, "parts": {"front": ["vulcan", 5]}}], "change": [{"in": "weapons", "id": "vulcan", "mul": {"dmg": 1.25}}]}, true)
		DB.tables.tests = {"petty": petty, "guns-equal": built["guns-equal"]}
		Game.goto("lab")
		await wait(1.2)
		check(Checklist.next().id == "petty", n + ": is next")
		await hits("ok")
		var new := 0
		for i in 2:
			await flying(n, "petty", i)
			if Trials.on(): new = i
			check(Trials.on() == Game.screen.def.has("trial") and not "25%" in says() and not "DPS" in says(), "%s: flight %d does not tell" % [n, i])
			await hits("pause")
			await wait(0.5)
			check(not "25%" in says() and not "damage on" in says(), "%s: nor does the pause menu" % n)
			Game.screen.pause_ui = null
			if i == 0: Checklist.take(JSON.stringify({"format": 1, "rev": 50 + int(p), "needs": "0.1", "tests": [built["guns-sweep"]]}))
			await landed_test()
			check(not Trials.on(), n + ": today's numbers again")
			await rated()
			if i == 0:
				check(focus() is UiBtn and focus().title == "FLY NUMBER 2 OF 2" and not "25%" in says() and DB.has("tests", "petty"), n + ": the second one, the list stays")
				await hits("ok")
		check(focus() is UiBtn and focus().title == "THE FIRST", n + ": which was better")
		await hits("d ok")                             # THE SECOND
		await wait(0.4)
		check(not "25%" in says(), n + ": not told yet")
		await hits("ok")
		await wait(0.4)
		var want := "The %s had 25%% more damage on Petty Cash." % ["first", "second"][new]
		check(Checklist._read().done.petty.verdict == ("new" if new == 1 else "old") and want in says(), "%s: the truth: %s" % [n, want])
		check(not DB.has("tests", "petty") and focus() is UiBtn and focus().title == "NEXT: " + built["guns-sweep"].name, n + ": and then the new list")
		await hits("d ok")
		await wait(1.2)
		check(at() == "lab" and not Trials.on(), n + ": enough")
		Checklist.rev = Checklist.REV
		Checklist.stored = 0
	for f in [Checklist.PATH, Checklist.LIST]: DirAccess.remove_absolute(ProjectSettings.globalize_path(f))
	DB.tables.tests = built

## A test that starts just before the boss: so does every new try, and nobody asks what was before it.
func from_boss() -> void:
	var was: Dictionary = DB.tables.tests
	DB.tables.tests = {"late": {"id": "late", "item": "story-climb", "order": 0, "round": 1, "name": "LATE", "watch": "x", "ask": "Fair?", "picks": ["a", "b", "c"], "about": "this boss", "flights": [{"mission": {"kind": "story_mission", "id": "mars_2"}, "late": true}]}}
	pad = false
	Checklist.begin(DB.item("tests", "late"))
	await flying("late", "late", 0)
	check(Game.screen.def.has("whole"), "late: starts at the boss")
	UiDev.key()
	await wait(0.6)
	check("FROM THE BEGINNING" in says() and not "JUST BEFORE THE BOSS" in says(), "late: one way to start again")
	var sheets := get_tree().root.find_children("*", "UiDev", true, false)
	check(sheets.size() == 1, "late: the lab's menu is open")
	if sheets.size() == 1:
		sheets[0].list.grab("FROM THE BEGINNING")
		await hits("ok")
		await flying("late, again", "late", 0)
		check(Game.screen.def.has("whole"), "late: again from the boss")
	var m: Dictionary = Game.screen.def
	Game.goto("results", {"mission": m, "result": Game.finish_mission(m, {"win": false, "money": 0, "kills": 3, "total": 100, "time": 30.0, "met": 1, "loot": []})})
	await wait(0.8)
	await hits("ok")
	await wait(0.8)
	await hits("ok")
	await wait(0.4)
	check("1 OF 2: WAS IT FUN?" in says(), "late: two questions")
	await hits("d ok")
	await wait(0.4)
	check("2 OF 2: THE BOSS, HOW HARD?" in says() and not "BEFORE THE BOSS" in says(), "late: only about the boss")
	await hits("ok")
	await wait(0.4)
	check("FAIR?" in says(), "late: then its own question")
	Game.goto("lab")
	await wait(1.2)
	DB.tables.tests = was

## To the first question after a flight.
func landed_test() -> void:
	result(Game.screen.def, true)
	await wait(0.8)
	await hits("ok")
	await wait(0.8)
	await hits("ok")
	await wait(0.4)

## GREAT, and JUST RIGHT.
func rated() -> void:
	await hits("d ok")
	await wait(0.3)
	await hits("ok")
	await wait(0.4)

func laboratory() -> void:
	wipe_slot(Dev.SLOT)
	DirAccess.remove_absolute(ProjectSettings.globalize_path(Dev.PATH))
	pad = false
	Game.goto("title")
	await wait(0.6)
	UiDev.key()
	await wait(1.2)
	check(at() == "lab" and Dev.on(), "lab: F12 on the title, is %s" % at())
	check(get_tree().root.find_children("*", "UiArrival", true, false).is_empty(), "lab: no port behind it")
	var s := Game.screen
	check(focus() == s.fly, "lab: FLY has the focus")
	# up to the pilot, take the third next one, and back
	Ui.grab(s.steps.pilot)
	await hit("ui_accept")
	check(s.list.focused() == 2, "lab: goes to the pilot that is chosen, is %d" % s.list.focused())
	await hits("d ok")
	check(Dev.setup.pilot == "3" and s.list.focused() == 3 and s.list.rows[3].on and not s.list.rows[2].on, "lab: the next pilot is chosen and stays lit")
	await hit("ui_cancel")
	check(focus() == s.steps.pilot, "lab: back leads to the left side")
	await hits("d r")
	check(s.page == "ship" and s.list.focused() == 0, "lab: right leads into the page")
	Ui.grab(s.list.rows[s.list.keys.find("front")])
	await hit("ui_accept")
	check(s.deep == "front" and s.bench.list.keys[s.bench.list.focused()] == Game.p.loadout.front.id, "lab: a slot opens at the part on the ship")
	var gun: String = Game.p.loadout.front.id
	var lvl := int(Game.p.loadout.front.lvl)
	await hits("r")
	check(int(Game.p.loadout.front.lvl) == lvl + 1 and s.bench.list.focused() >= 0, "lab: right raises its level")
	await hits("d")
	var next: String = s.bench.list.keys[s.bench.list.focused()]
	check(next != gun and Game.p.loadout.front.id == gun and s.bench.view.cand.id == next and s.bench.view.duel, "lab: the next one is only shown, beside the old one")
	await hits("l")
	check(int(Game.p.loadout.front.lvl) == lvl + 1 and int(s.bench.view.cand.lvl) == lvl, "lab: left lowers what is shown, not what is fitted")
	await hits("ok")
	check(Game.p.loadout.front.id == next and int(Game.p.loadout.front.lvl) == lvl and s.bench.list.keys[s.bench.list.focused()] == next, "lab: and taken, and the focus stays")
	await hit("ui_cancel")
	check(s.deep == "" and s.bench == null and s.list.keys[s.list.focused()] == "front", "lab: and closes, back at the slot")
	s.list.grab("LEVEL OF ALL PARTS")
	await hits("r")
	check(int(Game.p.loadout.shield.lvl) == mini(lvl + 1, Loadout.max_level(Game.p.loadout.shield.id)) and s.list.keys[s.list.focused()] == "LEVEL OF ALL PARTS", "lab: one level for all, and the focus stays")
	s.list.grab("sets")
	await hits("ok d ok")
	check(LabSets.worn(LabSets.SETS[1].parts) and int(Game.p.loadout.front.lvl) == lvl + 1 and s.list.rows[1].on, "lab: a set is fitted and stays lit")
	await hit("ui_cancel")
	check(s.list.keys[s.list.focused()] == "sets", "lab: back from the sets")
	s._show("pilot")
	s._enter()
	await hits("u ok")
	check(not UiSheet.over(s.stage).is_empty() and Dev.setup.pilot == "3", "lab: asks before a ship put together by hand is gone")
	await hits("ok")
	await wait(0.3)
	check(Dev.setup.pilot == "2" and LabSets.worn(LabSets.SETS[1].parts), "lab: a new pilot, the same ship")
	s.list.grab("MARS")
	await hits("ok d ok")
	await wait(0.3)
	check(Dev.setup.pilot == "3" and Game.p.ship == Challenge.flown(DB.item("missions", Dev.FIRST[3])).ship and not Dev.changed(), "lab: or the ship of the new one")
	Ui.grab(s.fair)
	await hits("ok")
	check(s.match_.fair and s.fair.dull, "lab: made fair")
	var signed: Dictionary = Dev.setup.mission.duplicate()
	var fair_ship: Dictionary = Game.p.loadout.duplicate(true)
	s._sign_up("story_mission", "ledger_3")
	s._fill()
	check(s.match_.fair and Game.p.loadout.hash() != fair_ship.hash(), "lab: another war, its own fair ship")
	Dev.remember()
	Dev._recall()
	s._sign_up("story_mission", "mars_2")
	s._fill()
	check(s.match_.fair and Dev.fair(), "lab: and back to an earlier one")
	Dev.set_level("front", 1)
	var own: Dictionary = Game.p.loadout.duplicate(true)
	s._sign_up("story_mission", "moon_1")
	check(Game.p.loadout.hash() == own.hash(), "lab: a ship changed by hand stays")
	s._sign_up(signed.kind, signed.id)
	Ui.grab(s.fair)
	s._fair()
	s._show("ship")
	s._enter()
	await hits("no d r")
	check(s.page == "mission" and s.list.rows[s.lit].on, "lab: the mission that is chosen")
	# every page can be laid out, also in a window of another shape
	for p in ["pilot", "ship", "mission", "rules", "port", "more"]:
		s._show(p)
		check(not s.list.rows.is_empty() and s.steps[p].on, "lab: page " + p)
	for d in ["walk", "yours", "sets", "shield", "left", "front2"]:
		s._go("")
		s._go(d)
		check((s.bench.list if s.bench else s.list).focused() >= 0, "lab: page behind a page, " + d)
	var was := get_tree().root.size
	get_tree().root.size = Vector2i(1280, 800)
	await wait(0.4)
	check(s.deep == "front2" and s.bench.list.focused() >= 0, "lab: a slot in another window")
	s._go("")
	check(s.fly.get_global_rect().end.y < s.stage.size.y, "lab: another window")
	get_tree().root.size = was
	await wait(0.4)
	# the port of its pilot
	s._go("")
	s._port()
	await wait(1.2)
	check(at() == "base" and get_tree().root.find_children("*", "UiArrival", true, false).is_empty(), "lab: the port, without a landing")
	UiDev.key()
	await wait(1.2)
	check(at() == "lab" and "mars" in Game.p.regions, "lab: F12 in the port, with the same pilot")
	# fly, win, and everything is as before
	var before := JSON.stringify(Game.p)
	await hit("ui_accept")
	await wait(1.6)
	check(at() == "mission" and Game.screen.def.get("lab", false) and Game.screen.lab != null, "lab: FLY flies, is %s" % at())
	get_tree().paused = true
	var layer := CanvasLayer.new()
	layer.process_mode = Node.PROCESS_MODE_ALWAYS
	Game.screen.add_child(layer)
	var desk := Control.new()
	desk.size = Vector2(1920, 1080)
	layer.add_child(desk)
	var menu := UiDev.open(desk, Game.screen)
	for p in ["kinds", "parts_front", "parts_shield", "main"]:
		menu._to(p)
		check(menu.list.focused() == 0, "lab: menu in flight, " + p)
	await hit("ui_accept")
	check(Dev.rules.now.god, "lab: a switch in flight")
	await hit("ui_accept")
	check(not Dev.rules.now.god, "lab: and back")
	layer.queue_free()
	get_tree().paused = false
	Game.p.credits = 1
	var r := Game.finish_mission(Game.screen.def, {"win": true, "money": 100, "kills": 5, "total": 10, "best_combo": 4, "time": 60.0, "hits": 1})
	Game.goto("results", {"mission": Game.args.mission, "result": r})
	await wait(0.4)
	Game.screen.rated = true
	Game.screen._dock()
	await wait(1.2)
	check(at() == "lab" and focus() == Game.screen.fly, "lab: a test leads back to FLY, is %s" % at())
	check(JSON.stringify(Game.p) == before, "lab: nothing of the test is kept")
	# the balance walk has its own pilot and its own rules
	Dev.rules.now.god = true
	Dev.remember()
	before = JSON.stringify(Game.p)
	var chosen := Dev.setup.duplicate(true)
	for i in 2:
		Dev.walk(DB.item("missions", "earth_1"))
		await wait(1.6)
		check(at() == "mission" and not Dev.rules.now.god, "lab: the walk flies without the switches, is %s" % at())
	Game.goto("lab")
	await wait(0.6)
	check(JSON.stringify(Game.p) == before and Dev.setup == chosen and Dev.rules.now.god, "lab: the walk leaves the setup alone")
	await hit("ui_cancel")
	await wait(1.2)
	check(at() == "title", "lab: back leads to the title, is %s" % at())
	wipe_slot(Dev.SLOT)

## A long flight: one full jump, however many systems lie on the way, and a day for each.
func trip() -> void:
	Game.slot = 7
	for far in [1, 2, 3]:
		Game.p = Game.new_profile()
		Game.p.regions = ["earth", "moon", "mars", "ledger"]
		Game.p.stats.missions = 0                  # nobody bothers a beginner on the way
		var dest := ""
		for l in DB.all("stations"): if dest == "" and Systems.path("earth", Systems.of(l.id)).size() == far + 1: dest = l.id
		check(dest != "", "trip: there is something %d systems away" % far)
		if dest == "": continue
		Game.goto("map")
		await wait(0.6)
		var map := Game.screen
		var full := {}
		var brief := {}
		var frames := Engine.get_process_frames()
		map.fly(dest)
		while is_instance_valid(map) and not map.leaving and Engine.get_process_frames() - frames < 60 * 40:
			if map.jump: (brief if map.jump.passing else full)[map.jump.get_instance_id()] = true
			await get_tree().process_frame
		var secs := (Engine.get_process_frames() - frames) / 60.0
		print("nav trip, %d systems: %.1f s" % [far, secs])
		check(full.size() == 1 and brief.size() == far - 1, "trip of %d: %d full jumps and %d brief ones" % [far, full.size(), brief.size()])
		check(secs < 6.0 + 2.2 * (far - 1), "trip of %d takes %.1f s" % [far, secs])
		check(Game.p.station == dest and int(Game.p.day) == 1 + far, "trip of %d: at %s on day %d" % [far, Game.p.station, int(Game.p.day)])
		await wait(1.0)

func wipe_slot(i: int) -> void:
	if FileAccess.file_exists(Game.save_path(i)): DirAccess.remove_absolute(ProjectSettings.globalize_path(Game.save_path(i)))

func check(ok: bool, what: String) -> void:
	if not ok:
		fails += 1
		print("FAIL: ", what)

func at() -> String:
	var s: Script = Game.screen.get_script() if is_instance_valid(Game.screen) and Game.screen else null
	return s.resource_path.get_file().get_basename() if s else "none"

func wait(t: float) -> void: await get_tree().create_timer(t).timeout

func hit(a: String) -> void:
	for down in [true, false]:
		var e: InputEvent
		if pad and Pad.BUTTONS.has(a):
			e = InputEventJoypadButton.new()
			e.button_index = Pad.BUTTONS[a][0]
		else:
			e = InputEventKey.new()
			e.physical_keycode = Pad.KEYS[a][0]
			e.keycode = Pad.KEYS[a][0]
		e.pressed = down
		Input.parse_input_event(e)
		await get_tree().process_frame
	await get_tree().process_frame

## The banner on landing takes the first press, and only that.
func landed() -> void:
	if get_tree().paused: return
	for b in get_tree().root.find_children("*", "UiArrival", true, false):
		if not b.is_processing(): continue
		var was := [at(), focus(), Game.screen.get("tab")]
		await hit("ui_accept")
		check(was == [at(), focus(), Game.screen.get("tab")] and (not is_instance_valid(b) or not b.is_processing()), "arrival: a press sends the banner away and does nothing else")

func hits(s: String) -> void:
	await landed()
	for a in s.split(" ", false):
		await hit({"l": "ui_left", "r": "ui_right", "u": "ui_up", "d": "ui_down", "ok": "ui_accept", "no": "ui_cancel", "<": "tab_prev", ">": "tab_next", "x": "alt", "y": "sell"}.get(a, a))

func focus() -> Control: return get_viewport().gui_get_focus_owner()

func press_key(k: int) -> void:
	for down in [true, false]:
		var e := InputEventKey.new()
		e.physical_keycode = k as Key
		e.pressed = down
		Input.parse_input_event(e)
		await get_tree().process_frame

func press_pad(b: int, device := 0) -> void:
	for down in [true, false]:
		var e := InputEventJoypadButton.new()
		e.button_index = b as JoyButton
		e.device = device
		e.pressed = down
		Input.parse_input_event(e)
		await get_tree().process_frame

func trigger(axis: int) -> void:
	for v in [0.4, 1.0, 0.0]:
		var e := InputEventJoypadMotion.new()
		e.axis = axis as JoyAxis
		e.axis_value = v
		Input.parse_input_event(e)
		await get_tree().process_frame

func held(k: InputEvent, a: String) -> bool: return InputMap.event_is_action(k, a)

## A push of the stick as a real pad sends it: many small steps, several in one frame.
func push(way: Vector2, device := 0) -> void:
	for steps_ in [[0.2, 0.45, 0.55, 0.7, 0.9], [1.0, 0.98, 1.0], [0.52, 0.47, 0.53, 0.48, 0.51], [0.3, 0.1, 0.0]]:
		for v in steps_:
			for ax in 2:
				var e := InputEventJoypadMotion.new()
				e.axis = [JOY_AXIS_LEFT_X, JOY_AXIS_LEFT_Y][ax]
				e.device = device
				e.axis_value = way[ax] * v
				Input.parse_input_event(e)
		await get_tree().process_frame
		await get_tree().process_frame

## One push is one step, wherever it is.
func stick() -> void:
	pad = true
	UiOptions.last = 0
	Game.goto("title")
	await wait(0.8)
	var s = Game.screen
	s.cards[0].grab_focus()
	await push(Vector2.RIGHT)
	check(focus() == s.cards[1], "stick: one file to the right, is %d" % s.cards.find(focus()))
	await push(Vector2.LEFT)
	check(focus() == s.cards[0], "stick: and back, is %d" % s.cards.find(focus()))
	s.show_options()
	await wait(0.3)
	var o: UiOptions = s.find_children("*", "UiOptions", true, false)[0]
	for want in [1, 2, 3, 0]:
		await push(Vector2.RIGHT)
		check(UiOptions.last == want, "stick: one tab to the right: %d, is %d" % [want, UiOptions.last])
	await push(Vector2(-1.0, 0.7))
	check(UiOptions.last == 3 and focus() == o.tabs[3], "stick: a slanted push goes only one way, tab %d" % UiOptions.last)
	o.show_tab(0)
	await push(Vector2.DOWN)
	check(focus() == o.rows[0], "stick: one row down, is %d" % o.rows.find(focus()))
	var v: float = Game.settings.music
	await push(Vector2.LEFT)
	check(is_equal_approx(Game.settings.music, v - 0.1), "stick: one notch quieter, %.1f to %.1f" % [v, Game.settings.music])
	Game.settings.music = v
	await push(Vector2.DOWN, 1)
	check(focus() == o.rows[1], "stick: the second pad too, is %d" % o.rows.find(focus()))
	o.close()
	UiOptions.last = 0
	Pad.use(0)
	pad = false

## The options: every setting on exactly one tab, all of them reached and changed with the pad.
func options() -> void:
	pad = true
	UiOptions.last = 0
	Game.goto("title")
	await wait(0.6)
	Game.screen.show_options()
	await wait(0.3)
	var o: UiOptions = Game.screen.find_children("*", "UiOptions", true, false)[0]
	var keys := []
	for t in UiOptions.TABS: for r in t.slice(1): keys.append(r[0])
	for k in ["music", "band", "sfx", "voice", "shake", "dolores", "hud", "autofire", "rumble", "fullscreen", "quality", "gpu", "fps", "controls", "pad_map", "hell", "reports"]: check(keys.count(k) == 1, "options: %s is there once" % k)
	check(focus() == o.tabs[0], "options: opens on the first tab")
	await hits("r")
	check(UiOptions.last == 1 and focus() == o.tabs[1] and o.rows.size() == 5, "options: right leads to the next tab")
	await hits("> > >")
	check(UiOptions.last == 0 and focus() == o.tabs[0], "options: the shoulder buttons go round")
	var v: float = Game.settings.music
	await hits("d l")
	check(focus() == o.rows[0] and Game.settings.music < v, "options: down to the music, left makes it quieter")
	await hits("r u u")
	check(focus() == o.done, "options: up from the tabs is DONE")
	await hits("u")
	check(focus() == o.rows[-1], "options: and the last row above it")
	await hits("< <")
	check(UiOptions.last == 2 and is_instance_valid(focus()), "options: a tab changed from inside a row keeps the focus")
	await hits("d ok")
	await wait(0.3)
	check(o.find_children("*", "UiControls", true, false).size() == 1, "options: keys and buttons open")
	await hits("no")
	await wait(0.2)
	check(focus() == o.rows[0], "options: and give the focus back")
	await hits("no")
	await wait(0.2)
	check(not is_instance_valid(o), "options: back closes")
	Game.screen.show_options()
	await wait(0.2)
	check(UiOptions.last == 2, "options: open where they were left")
	await hits("no")
	UiOptions.last = 0
	pad = false

## Every pad keeps its own buttons; what 0.50 saved for all of them is where a new one starts.
func two_pads(c: UiControls) -> void:
	Pad.use(1)
	Pad.reset()
	Pad.use(0)
	Ui.grab(c.btns[1])
	await hits("r")                                       # the stick is enough
	await wait(0.4)
	check(Pad.swapped(0) and not Pad.swapped(1) and is_instance_valid(c), "two pads: only the first one is swapped")
	Ui.grab(c.btns[2])
	await press_pad(JOY_BUTTON_A, 1)                      # OK on the second pad, back on the first
	check(is_instance_valid(c) and Pad.dev == 1 and c.catching == ["fire", false] and Pad.label("b0") == "A", "two pads: A of the second one is OK, and the page is about it")
	await wait(0.3)
	await press_key(KEY_ESCAPE)
	await wait(0.4)
	Ui.grab(c.btns[3])
	await press_pad(JOY_BUTTON_A, 1)
	await wait(0.3)
	await press_pad(JOY_BUTTON_Y, 0)
	check(Pad.pads_of("fire", 0) == ["b3"] and Pad.pads_of("fire", 1) == ["b0", "a5"], "two pads: a button goes to the pad that pressed it")
	await wait(0.4)
	Pad.reset()
	Game.settings.swap_ab = true
	PadBook.forget(2)
	Pad.use(2)
	check(Pad.swapped(2) and not Pad.swapped(0) and not Pad.swapped(1), "two pads: a new one starts with the shared setup of 0.50")
	Game.settings.erase("swap_ab")
	Pad.use(0)

## Remapping with real presses: keys, buttons, triggers, swaps, giving up, saving, defaults.
func controls() -> void:
	pad = false
	Pad.reset()
	Game.goto("title")
	await wait(0.6)
	Game.screen.show_options()
	var c := UiControls.open(Game.screen.stage)
	await wait(0.3)
	check(focus() == c.btns[0], "controls: focus on the first row")
	await hits("d d ok")                                  # fire, keyboard
	check(c.catching == ["fire", false], "controls: waits for a key, is " + str(c.catching))
	await wait(0.3)
	await press_key(KEY_X)
	check(Pad.keys_of("fire") == [KEY_X] and not KEY_X in Pad.keys_of("special") and not Pad.keys_of("special").is_empty(), "controls: X fires now, special keeps other keys")
	await wait(0.4)
	check(is_instance_valid(c) and focus() == c.btns[2], "controls: the new key did not press anything in the menu")
	await hits("r ok")                                    # fire, gamepad: a trigger
	await wait(0.3)
	await trigger(JOY_AXIS_TRIGGER_LEFT)
	check(Pad.pads_of("fire") == ["a4"] and Pad.pads_of("special") == ["b2"], "controls: left trigger fires, is %s, special %s" % [Pad.pads_of("fire"), Pad.pads_of("special")])
	await wait(0.4)
	await hits("d d ok")                                  # missile, gamepad: Y belongs to overtime
	await wait(0.3)
	await press_pad(JOY_BUTTON_Y)
	check(Pad.pads_of("missile") == ["b3"] and Pad.pads_of("overtime") == ["b1"], "controls: Y and B change places")
	await wait(0.4)
	await hits("ok")
	await wait(0.3)
	await press_pad(JOY_BUTTON_START)
	check(not c.catching.is_empty(), "controls: Start cannot be given away")
	await press_key(KEY_ESCAPE)
	await wait(0.4)
	check(c.catching.is_empty() and is_instance_valid(c) and Pad.pads_of("missile") == ["b3"], "controls: Esc gives up and stays on the page")
	for a in Pad.FLIGHT: check(not Pad.keys_of(a).is_empty() and not Pad.pads_of(a).is_empty(), "controls: %s still has inputs" % a)
	var disk = JSON.parse_string(FileAccess.get_file_as_string("user://settings.json"))
	Game.settings.merge(disk, true)
	Pad.apply()
	var e := InputEventKey.new()
	e.physical_keycode = KEY_X
	check(held(e, "fire") and not held(e, "special") and Pad.keys_of("fire") == [KEY_X], "controls: survives saving and loading")
	Pad.bind("special", KEY_X, false)
	check(Pad.keys_of("special") == [KEY_X] and not Pad.keys_of("fire").is_empty(), "controls: changing places works after loading")
	Pad.choose("8bitdo")
	check(Pad.label("b0") == "B" and Pad.guess("Nintendo Switch Pro Controller", 0x057e, true) == "8bitdo" and Pad.guess("Steam Deck", 0x28de, false) == "deck" and Pad.guess("Xbox 360 Controller", 0x045e, false) == "xbox", "controls: pad labels")
	Pad.reset()
	check(Pad.keys_of("fire") == Pad.KEYS.fire and Pad.pads_of("swap") == ["b9"] and Pad.pads_of("missile") == ["b1"] and Pad.pads_of("mode") == ["b10"], "controls: defaults come back")
	await wait(0.4)
	Ui.grab(c.btns[1])
	await press_pad(JOY_BUTTON_A)
	await wait(0.4)
	check(is_instance_valid(c) and Pad.swapped() and Pad.pads_of("ui_accept") == ["b1"] and Pad.pads_of("ui_cancel") == ["b0"], "controls: A and B are swapped in menus, the page stays")
	check(Pad.pads_of("fire") == ["b1", "a5"] and Pad.pads_of("missile") == ["b0"] and Pad.glyph("ui_accept") == "A" and Pad.glyph("ui_cancel") == "B", "controls: and in flight, and in the prompts")
	disk = JSON.parse_string(FileAccess.get_file_as_string("user://settings.json"))
	check(disk.pad_book.values().any(func(q): return q.get("swap_ab", false)), "controls: the swap is saved")
	Pad.bind("missile", "b1", true)
	await press_pad(JOY_BUTTON_B)                         # the new OK takes it back
	await wait(0.4)
	check(is_instance_valid(c) and not Pad.swapped() and Pad.pads_of("ui_accept") == ["b0"] and Pad.pads_of("missile") == ["b0"], "controls: swapped back, with the player's own buttons")
	Pad.swap_ab()
	Pad.reset()
	check(not Pad.swapped() and Pad.pads_of("ui_accept") == ["b0"], "controls: defaults take the swap away")
	Pad.swap_ab()
	await press_pad(JOY_BUTTON_A)
	await wait(0.4)
	check(not is_instance_valid(c), "controls: swapped, the old OK is back and closes the page")
	Pad.reset()
	c = UiControls.open(Game.screen.stage)
	await wait(0.3)
	await two_pads(c)
	await hits("no")
	check(not is_instance_valid(c) or c.is_queued_for_deletion(), "controls: Esc closes")
	Game.p = Game.new_profile()
	Game.goto("base")
	await wait(0.6)
	var was := focus()
	var hb := UiHandbook.open(Game.screen.stage)
	hb.n = 0
	await hits("r > l l")
	check(hb.n == 0, "handbook: pages turn both ways, is %d" % hb.n)
	await hits("no")
	check(focus() == was, "handbook: closes and gives the focus back")

## Boss -> invoice -> story scene -> next screen, for every chapter.
## The feedback button: everywhere, and it leaves everything as it was.
func feedback() -> void:
	pad = false                                                       # with a pad four answers come first
	Pad.using_pad = false                                             # the parts before this one may have used it a moment ago
	var fb := UiFeedback.new()
	add_child(fb)
	Game.start_new(9, "normal")
	Game.p.stats.missions = 5
	Game.goto("base")
	await wait(0.8)
	Game.screen.show_tab("outfit")
	await wait(0.5)
	var before := focus()
	var n := Notebook.count()
	await hit("feedback")
	await wait(0.3)
	check(fb.busy and get_tree().paused, "feedback: opens in the port and stops it")
	fb.stage.find_children("*", "UiAsk", true, false)[0].line.text_submitted.emit("za \"du\u017co\", tekstu")
	await wait(0.3)
	check(not fb.busy and not get_tree().paused and focus() == before, "feedback: closed, everything goes on, same focus")
	check(Notebook.count() == n + 1, "feedback: one more note")
	var q = JSON.parse_string(FileAccess.get_file_as_string(Notebook.PATH).strip_edges().split("\n")[-1])
	check(q is Dictionary and q.mood == "note" and q.section == "B" and q.text == "za \"du\u017co\", tekstu" and q.place.begins_with("port: outfit, "), "feedback: mood, words and place, is " + str(q))
	await hit("feedback")
	await wait(0.2)
	var box: UiAsk = fb.stage.find_children("*", "UiAsk", true, false)[0]
	for k in [KEY_A, KEY_B, KEY_BACKSPACE, KEY_C]:
		for down in [true, false]:
			var e := InputEventKey.new()
			e.keycode = k
			e.physical_keycode = k
			e.unicode = k + 32 if k < 128 else 0
			e.pressed = down
			Input.parse_input_event(e)
			await get_tree().process_frame
	check(box.line.text == "ac", "feedback: backspace deletes a letter and typing goes on, is " + box.line.text)
	await hits("no")
	await wait(0.2)
	check(not fb.busy and not get_tree().paused and at() == "base" and Notebook.count() == n + 1, "feedback: escape writes nothing and stays here")
	var z := ZIPReader.new()
	check(z.open(Notebook.pack()) == OK and "notes.jsonl" in z.get_files(), "feedback: packed")
	for to in [["brief", {"mission": DB.item("missions", "earth_1")}], ["title", {}], ["map", {}]]:
		Game.goto(to[0], to[1])
		await wait(0.8)
		await press_pad(JOY_BUTTON_START)
		check(at() != "base" and get_tree().paused, "menu: opens on " + to[0])
		await hits("d ok")
		await wait(0.4)
		check(fb.busy, "menu: feedback from " + to[0])
		await hits("no")
		await wait(0.3)
		check(not fb.busy and not get_tree().paused, "menu: everything goes on in " + to[0])
	Game.goto("mission", {"mission": DB.item("missions", "earth_1")})
	await wait(1.5)
	await hit("feedback")
	await wait(0.4)
	var m: Mission = Game.screen
	check(fb.busy and m.pause_ui != null, "feedback: in flight the pause menu waits below")
	var t := m.clock
	await hits("no")
	await wait(0.3)
	check(not fb.busy and m.pause_ui != null and get_tree().paused and m.clock == t, "feedback: and nothing moved")
	await hits("no")
	await wait(0.3)
	check(m.pause_ui == null and not get_tree().paused and m.clock > t, "feedback: the flight goes on")
	await wait(0.2)
	Pad.using_pad = true
	fb.open()
	await wait(0.3)
	Pad.using_pad = true
	fb._words("good", "GOOD")
	fb.stage.find_children("*", "UiAsk", true, false)[0].line.text_submitted.emit("")
	await wait(0.3)
	Pad.using_pad = false
	check(Notebook.count() == n + 2 and Notebook.all()[-1].section == "A", "feedback: with a pad a mood without words is enough")
	Game.goto("title")
	await wait(0.8)
	var mine := UiNotes.open(Game.screen.stage)
	await wait(0.2)
	mine._one(n)
	await wait(0.2)
	await hits("d ok")
	await wait(0.2)
	var words: Array = Game.screen.stage.find_children("*", "UiAsk", true, false)
	check(words.size() == 1 and words[0].line.has_focus() and words[0].z_index > mine.z_index, "notes: the box for new words lies above the page")
	if not words.is_empty(): words[0].line.text_submitted.emit("better words")
	await wait(0.2)
	mine._change("", n + 1, true)
	await wait(0.2)
	check(Notebook.count() == n + 1 and Notebook.all()[n].text == "better words" and focus() != null, "feedback: notes can be changed and deleted")
	await hits("d ok")
	await wait(0.2)
	await hits("no")
	await wait(0.2)
	await hits("no")
	await wait(0.2)
	check(not is_instance_valid(mine) and at() == "title", "feedback: back to the title")
	fb.queue_free()
	UiFeedback.me = null
	await wait(0.1)

## The licences are there, on four pages, and Escape leads back to the title.
func credits() -> void:
	Game.goto("title")
	await wait(0.8)
	var before := focus()
	var c := UiCredits.open(Game.screen.stage)
	await wait(0.2)
	for i in 4:
		check(c.page == i and c.body.text.length() > [200, 8000, 900, 20000][i], "credits: page %d has %d letters" % [i, c.body.text.length()])
		await hits("r")
	check(c.page == 0, "credits: round and round")
	await hits("no")
	await wait(0.3)
	check(not is_instance_valid(c) and focus() == before, "credits: back to the title")

## The questions after a flight, with the window changing its shape in the middle of them: nothing may get lost.
func answers() -> void:
	Game.settings.rate = true
	var m := DB.item("missions", "earth_2")
	var r := {"win": true, "money": 1, "kills": 1, "total": 1, "met": 1, "lines": [["Wrecks", 100]], "total_pay": 100, "grade": "A"}
	Logbook.write(m, r)
	Game.goto("results", {"mission": m, "result": r})
	await wait(0.6)
	Game.screen._finish()
	await wait(1.0)
	Game.screen._dock()
	await wait(0.3)
	await hits("d d")
	var on: String = focus().get("title") if focus() else "nothing"
	Game.screen._rebuild()
	await wait(0.3)
	check(focus() != null and focus().get("title") == on, "answers: a new window shape keeps the question and the choice")
	await hits("ok")
	await wait(0.3)
	await hits("ok")
	await wait(0.3)
	await hits("u ok")
	await wait(0.3)
	var box: Array = Game.screen.find_children("*", "UiAsk", true, false)
	check(box.size() == 1, "answers: the note box is there")
	if box.is_empty(): return
	box[0].line.text = "half a sentence"
	Game.screen._rebuild()
	await wait(0.3)
	check(is_instance_valid(box[0]) and box[0].line.has_focus() and box[0].line.text == "half a sentence", "answers: a new window shape keeps the note")
	box[0].line.release_focus()
	await press_key(KEY_SPACE)
	await press_key(KEY_P)
	await wait(0.2)
	check(is_instance_valid(box[0]) and not Game.screen.leaving, "answers: keys do not get past the note")
	box[0].line.text_submitted.emit("half a sentence")
	await wait(0.3)
	var log_end := FileAccess.get_file_as_string(Logbook.PATH).strip_edges().right(26)
	check(log_end.ends_with(",0,-1,\"half a sentence\""), "answers: all in the log, is " + log_end)
	# lost before the boss came: nothing is asked about it
	await wait(0.8)
	Logbook.write(m, r)
	Game.goto("results", {"mission": m, "result": {"win": false, "money": 1, "kills": 1, "total": 1, "met": 0, "lines": [["Wrecks", 100]], "total_pay": 100, "grade": "F"}})
	await wait(0.6)
	Game.screen._finish()
	await wait(1.0)
	Game.screen._dock()
	await wait(0.3)
	await hits("d ok")
	await wait(0.3)
	await hits("ok")
	await wait(0.3)
	box = Game.screen.find_children("*", "UiAsk", true, false)
	check(box.size() == 1, "answers: no question about a boss one never met")
	if box.is_empty(): return
	box[0].line.text_submitted.emit("")
	await wait(0.3)
	log_end = FileAccess.get_file_as_string(Logbook.PATH).strip_edges().right(12)
	check(log_end.ends_with(",0,,\"\""), "answers: and the log has none, is " + log_end)
	Game.settings.rate = false
	await wait(0.8)

## The window gets another shape while something is open: it is laid out anew, open where it was, and gives the focus back in the end.
func reshape() -> void:
	var root := get_tree().root
	var was := root.size
	var shapes := [Vector2i(1280, 1024), Vector2i(1280, 720)]
	var turn := func():
		root.size = shapes[0]
		shapes.reverse()
		await wait(0.2)
	pad = true
	root.size = shapes[1]
	Game.p = Game.new_profile()
	Game.p.stats.missions = 9
	Notebook.add("good", "one", {})
	Notebook.add("good", "two", {})
	Game.goto("base")
	await wait(0.8)
	await landed()
	Ui.grab(Game.screen.page.find_children("*", "UiBtn", true, false).filter(func(b): return b.is_visible_in_tree() and b.focus_mode == Control.FOCUS_ALL)[1])
	var home := spot()
	var long := "word ".repeat(900)
	for x in [["options", func(on): UiOptions.open(on), "> d d"], ["handbook", func(on): UiHandbook.open(on), "> >"], ["scheme", func(on): UiScheme.open(on), "d d"],
			["small print", func(on): UiPactSheet.open(on, Jobs.make("patrol", "earth", 3, 0.2)), "d d ok"], ["notes", func(on): UiNotes.open(on), "d"], ["controls", func(on): UiControls.open(on), "d d d"],
			["question", func(on): UiModal.ask(on, "A", "b", [["ONE", Callable()], ["TWO", Callable()], ["THREE", Callable()]]), "d d"], ["long question", func(on): UiModal.ask(on, "A", long, [["ONE", Callable()], ["TWO", Callable()]]), "d r r"],
			["credits", func(on): UiCredits.open(on), "r"], ["companies", func(on): UiCompany.open(Game.screen), "d d"]]:
		x[1].call(Game.screen.stage)
		await wait(0.2)
		await hits(x[2])
		var look := func(): return [spot(), UiOptions.last, UiHandbook.last] + Game.screen.find_children("*", "UiCredits", true, false).map(func(c): return c.page)
		var before: Array = look.call()
		for i in 2:
			await turn.call()
			check(look.call() == before, "reshape: %s, was %s, is %s" % [x[0], before, look.call()])
			var top: Array = Game.screen.stage.get_children().filter(func(c): return c is Control and c.z_index >= 38 and c.size.x >= 1900 and not c.is_queued_for_deletion())
			check(top.size() == 1 and is_equal_approx(top[0].size.y, Game.screen.stage.size.y), "reshape: %s has the height of the window" % x[0])
		await hits("no")
		await wait(0.2)
		check(spot() == home, "reshape: %s gives the focus back, %s, is %s" % [x[0], home, spot()])
	# one on top of the other, and a press that is waited for
	var o := UiOptions.open(Game.screen.stage)
	await wait(0.2)
	o.show_tab(2)
	await hits("d ok")
	await wait(0.3)
	await hits("d d ok")
	await turn.call()
	var c: Array = Game.screen.find_children("*", "UiControls", true, false).filter(func(q): return not q.is_queued_for_deletion())
	check(c.size() == 1 and c[0].catching == ["fire", false], "reshape: still waits for a key")
	await press_key(KEY_ESCAPE)
	await wait(0.4)
	await hits("no")
	await wait(0.2)
	check(UiOptions.last == 2 and focus() == o.rows[0], "reshape: from the controls back to the options")
	await hits("no")
	await wait(0.2)
	check(spot() == home, "reshape: and from there to the page")
	# in the pause menu of a flight
	Game.goto("mission", {"mission": DB.item("missions", "earth_1")})
	await wait(0.8)
	Game.screen.pause()
	await wait(0.2)
	UiOptions.open(Game.screen.pause_ui.root)
	await wait(0.2)
	await turn.call()
	var pause: Control = Game.screen.pause_ui
	check(is_equal_approx(pause.root.size.y, pause.get_viewport_rect().size.y) and pause.find_children("*", "UiOptions", true, false).filter(func(q): return not q.is_queued_for_deletion()).size() == 1, "reshape: the options of a flight")
	await hits("no")
	await wait(0.2)
	check(focus() == pause.btns[0], "reshape: back in the pause menu")
	await hits("no")
	await wait(0.2)
	check(not get_tree().paused, "reshape: and back to the flight")
	root.size = was
	UiOptions.last = 0
	Game.goto("title")
	await wait(0.6)

## What has the focus, in a way that survives a rebuilt page.
func spot() -> String:
	var f := focus()
	if f == null: return "nothing"
	return "%s|%s|%d" % [f.get_class(), f.get("title") if f is UiBtn else "", f.get_index() if not f is UiBtn or f.get("title") == "" else 0]

func chapters() -> void:
	for id in ["earth_5", "moon_5", "mars_5", "ledger_5"]:
		Game.p = Game.new_profile()
		var m: Dictionary = DB.item("missions", id)
		for q in Game.story(m.region): if q.id != id: Game.p.done.append(q.id)
		var r: Dictionary = Game.finish_mission(m, {"win": true, "money": 1830, "kills": 141, "total": 150, "best_combo": 88, "time": 203.0, "loot": [], "crates": {}, "bosses": 1, "hits": 4})
		Game.goto("results", {"mission": m, "result": r})
		var seen := []
		for i in 90:
			if not at() in seen: seen.append(at())
			if at() in ["base", "title"]: break
			await hits("ok")
			await wait(0.3)
		var want := ["results", "tale", "ending", "title"] if id == "ledger_5" else ["results", "tale", "base"]
		seen.erase("loot")                    # a bounty may have been paid with a part
		check(seen == want, id + ": the way home is " + str(seen))

## ORIENTATION leads back to where it was started, with the same pilot.
func orientation() -> void:
	Game.start_new(9, "normal")
	var real := Game.p
	Game.goto("mission", {"mission": School.def(), "back": ["title", {}]})
	await wait(3.2)
	check(at() == "mission" and Game.screen.school.lesson() == "move" and not Game.screen.hud.hints.is_empty(), "orientation: the first lesson, is " + str(at()))
	await hit("pause")
	await wait(0.2)
	check(get_tree().paused, "orientation: pause")
	await hits("u ok")
	await wait(0.8)
	check(at() == "title" and is_same(Game.p, real), "orientation: skipped, back to the title with the real pilot, is " + at())
	Game.goto("mission", {"mission": School.def()})
	await wait(0.3)
	Game.goto("base")
	check(is_same(Game.p, real), "orientation: left in any other way, the real pilot is back at once")
	await wait(0.5)

## The workshop with the keys: empty slots, trying levels on, the ship picture, junk and buying back.
func workshop() -> void:
	Game.start_new(9, "normal")
	Game.p.stats.missions = 5
	Game.p.credits = 50000
	var shop = load("res://port/page_workshop.gd")
	shop.slot = "front2"
	Game.goto("base")
	await wait(0.8)
	Game.screen.show_tab("outfit")
	await wait(0.4)
	await hits("ok")
	var keys: Array = Game.screen.page.list.keys
	check(not "welded" in Game.screen.line and Game.screen.page.list.focused() == 0 and str(keys[0]).begins_with("buy"), "workshop: an empty slot leads to the shelf, has " + str(keys))
	await hits("no")
	await hits("y")
	check(focus() == Game.screen.page.slots.get("shield") and not Game.screen.page.slots.has("front"), "workshop: one key shows the defense, without the guns")
	await hits("u r")
	check(focus() == Game.screen.page.systems and Game.screen.page.slot == "stash", "workshop: the bar above the slots does the same")
	await hits("l d r")
	var page = Game.screen.page
	var c := int(Game.p.credits)
	check(focus() == page.bar and page.bar.level == 2, "workshop: the level bar offers the next level")
	await hits("r")
	check(page.bar.level == 3 and int(Game.p.credits) == c and int(Game.p.loadout.shield.lvl) == 1, "workshop: trying a level costs nothing")
	check(page.view.cand.lvl == 3, "workshop: and it is shown")
	await hits("ok")
	check(int(Game.p.loadout.shield.lvl) == 3 and int(Game.p.credits) < c, "workshop: two levels in one deal")
	await hits("l l l l ok")
	check(int(Game.p.loadout.shield.lvl) == 1 and int(Game.p.credits) == c, "workshop: and back for the same money")
	await hits("ok ok")
	check(int(Game.p.loadout.shield.lvl) == 1 and focus() == page.bar, "workshop: another Enter does not buy it again")
	Game.p.credits = Loadout.upgrade_cost(Game.p.loadout.shield.id, 1)
	page.stay = false
	page.refresh()
	await hits("r r r r")
	check(page.bar.level == 2, "workshop: no level is shown that cannot be paid, is %d" % page.bar.level)
	Game.p.credits = 5
	page.refresh()
	await hits("r ok")
	check(page.bar.level == 1 and int(Game.p.credits) == 5 and int(Game.p.loadout.shield.lvl) == 1, "workshop: without money it stays where it is")
	Game.p.credits = 50000
	await hits("no y y")
	check(focus() == page.slots.get("front"), "workshop: round and back to the guns")
	page.list.grab("buyspread")
	await hits("ok")
	await wait(0.2)
	check(Game.p.loadout.front.id == "pulse" and focus() is UiBtn and focus().title == "MAIN GUN 2", "workshop: the twin slot is empty, so the ship asks where")
	await hits("ok")
	check(Game.p.loadout.front.id == "pulse" and Game.p.loadout.front2.id == "spread", "workshop: bought for the second slot")
	await hits("no")
	page.list.grab("buyspread")
	await hits("ok")
	check(Game.p.loadout.front.id == "spread" and Game.p.stash.size() == 1, "workshop: with both taken it replaces this one")
	Game.screen.show_tab("sell")
	await wait(0.4)
	await hits("x")
	check(Loadout.junk().size() == 1 and Game.screen.page.list.keys[0] == "junk", "sell: marked as junk")
	c = int(Game.p.credits)
	await hits("y")
	check(Game.p.stash.is_empty() and int(Game.p.credits) > c, "sell: all junk in one go")
	check("back0" in Game.screen.page.list.keys, "sell: it can be bought back")
	Game.screen.page.list.grab("back0")
	await hits("ok")
	check(Game.p.stash.size() == 1 and int(Game.p.credits) == c and not Game.p.stash[0].has("junk"), "sell: bought back for the same money")
	shop.slot = "front"

func tour() -> void:
	for p in [true, false]:
		pad = p
		var n := "pad" if p else "keys"
		load("res://port/page_workshop.gd").slot = "front"
		Game.goto("title")
		await wait(0.6)
		check(focus() != null, n + ": title has focus")
		await hits("d ok")                                           # options
		check(Game.screen.find_children("*", "UiOptions", true, false).size() == 1, n + ": options open")
		await hits("r l d d d ok ok no")
		await wait(0.1)
		check(focus() != null, n + ": focus returns after options")
		wipe_slot(7)
		await hits("u ok")                                            # new game in the first file
		await hits("ok")
		await wait(0.2)
		check(at() == "title" and focus() != null, n + ": the flying lesson is a question of its own")
		await hits("d ok")
		await wait(0.7)
		check(at() == "tale", n + ": a new game starts with the intro, is " + at())
		await hits("ok ok no")
		await wait(0.7)
		check(at() == "base", n + ": the intro ends in base, is " + at())
		check(Game.screen.coach.id == "gun1" and Game.screen.coach.visible, n + ": Dolores points at the outfitter, is " + Game.screen.coach.id)
		await hits("> >")
		check(Game.screen.tab == "outfit", n + ": before the first flight there is only the story and the outfitter")
		Game.screen.show_tab("bar")
		check(Game.screen.tab == "outfit", n + ": the bar is still closed")
		Game.p.stats.missions = 5                                     # from here on a pilot who may go everywhere
		await wait(0.1)
		var up := Loadout.upgrade_cost("pulse", 1)
		var c := int(Game.p.credits)
		await hits("x")
		check(int(Game.p.credits) == c - up and int(Game.p.loadout.front.lvl) == 2, n + ": alt upgrades the front gun")
		check(Game.screen.coach.id == "up2", n + ": and she goes on to the next upgrade, is " + Game.screen.coach.id)
		await hits("d d d r ok")
		check(Game.p.loadout.left != null, n + ": buy a sidekick")
		await hits("no >")
		check(Game.screen.tab == "sell" and Game.screen.page.list.keys[Game.screen.page.list.focused()] == "on_front", n + ": the next page sells, first the main gun")
		await hits("ok ok")
		check(int(Game.p.loadout.front.lvl) == 2, n + ": asks first, KEEP IT is chosen")
		await hits("ok d ok")
		await wait(0.1)
		check(int(Game.p.loadout.front.lvl) == 1, n + ": the level is refunded")
		check(not "on_front" in Game.screen.page.list.keys, n + ": but the main gun itself is not for sale")
		Game.screen.page.list.grab("on_left")
		await hits("ok d ok")
		await wait(0.1)
		check(Game.p.loadout.left == null and int(Game.p.credits) == c, n + ": sold for the full price")
		check(focus() != null or Game.screen.page.list.rows.is_empty(), n + ": focus stays in the list")
		await hits(">")
		check(Game.screen.tab == "hangar", n + ": hangar")
		await hits("d ok u > > >")
		check(Game.screen.tab == "news", n + ": extras, paint, news, is " + Game.screen.tab)
		await wait(0.1)
		await hits("no")
		check(Game.screen.tab == "dock", n + ": cancel goes to the dock")
		check(focus() == Game.screen.page.spots.news, n + ": back in front of the building you came from")
		await hits("l l l ok")                                    # outfitter, exchange, dealer, jobs, bar
		await wait(0.2)
		check(Game.screen.tab == "bar", n + ": the bar opens from the dock")
		var seats: Array = Game.screen.page.seats
		check(seats.size() > 1 and focus() == seats[1], n + ": a guest has the focus")
		await hits("l")
		check(focus() == seats[0], n + ": left goes to the bartender")
		await hits("r ok")
		check(focus() in Game.screen.page.acts, n + ": accept goes to the answers")
		await hits("no")
		check(focus() == seats[1], n + ": cancel goes back to the guest")
		if seats[1].g.p.kind == "rumour":
			await hits("ok ok")
			check(not Game.screen.page.out.is_empty() and focus() == seats[1], n + ": a guest talks")
		await hits("no")
		check(Game.screen.tab == "dock", n + ": cancel leaves the bar")
		check(focus() == Game.screen.page.spots.bar, n + ": and in front of the bar")
		Game.screen.page.plate.grab_focus()
		await hits("l ok")                                            # the pad: star map
		await wait(0.8)
		check(at() == "starmap", n + ": star map opens, is " + at())
		await hits("r")
		check(Game.screen.sel in ["station:earth_yard", "gate:lost"], n + ": map selects a neighbour, is " + str(Game.screen.sel))
		await hits("no")
		check(Game.screen.galaxy and focus() == Game.screen.nodes["sys:earth"], n + ": cancel goes up to the galaxy")
		await hits("ok")
		check(not Game.screen.galaxy and focus() == Game.screen.nodes["station:earth_port"], n + ": accept goes back into the system")
		Game.p.cargo = {}
		Ui.grab(Game.screen.nodes["station:earth_yard"])
		await hits("ok")
		await wait(3.2)
		check(Game.p.station == "earth_yard" and at() == "base", n + ": a local flight ends in a station, is " + at())
		Game.goto("map")
		await wait(0.6)
		Ui.grab(Game.screen.nodes["gate:lost"])
		await hits("ok")
		await wait(0.3)
		check(at() == "starmap" and Game.screen.sys == "lost" and Systems.of() == "earth" and not Game.screen.flying, n + ": a gate shows the system, nobody has jumped")
		check(focus() == Game.screen.nodes["station:" + str(Systems.stations("lost")[0].id)], n + ": and the cursor is on a station")
		await hits("ok")
		await wait(0.2)
		await hits("ok")                                              # the second half of a double press
		check(Game.screen.flying and Game.screen.hurry == 1.0, n + ": a double press does not rush the flight")
		await wait(1.2)
		await hits("ok")
		check(Game.screen.hurry > 1.0, n + ": a later press hurries it")
		await wait(3.6)
		check(Systems.of() == "lost" and at() in ["base", "mission", "encounter", "starmap"], n + ": a jump arrives, is %s at %s" % [at(), Game.p.station])
		await wait(2.4)
		Game.goto("base")
		await wait(0.6)
		var had_done: Array = Game.p.done.duplicate()                 # a rift: map, briefing, in
		var day := int(Game.p.day)
		for q in Game.story("earth"): Game.p.done.append(q.id)
		for d in 60:
			if not Systems.rifts().is_empty(): break
			Game.p.day = int(Game.p.day) + 1
		check(not Systems.rifts().is_empty(), n + ": a rift opens")
		if not Systems.rifts().is_empty():
			var h: Dictionary = Systems.rifts()[0]
			Game.p.station = Systems.stations(h.system)[0].id
			Game.goto("map")
			await wait(0.6)
			Ui.grab(Game.screen.nodes["rift:" + str(h.id)])
			await hits("ok")
			await wait(0.3)
			await hits("ok")
			await wait(0.8)
			check(at() in ["mission", "briefing"], n + ": into the rift, is " + at())
		Game.p.done = had_done
		Game.p.day = day
		var done: Array = Game.p.done.duplicate()                     # with Earth finished the plate flies to the Moon
		for q in Game.story("earth"): Game.p.done.append(q.id)
		Game.p.regions = ["earth", "moon"]
		Game.goto("base")
		await wait(0.6)
		await hits("ok")
		await wait(7.0)
		check(Systems.of() == "moon" or at() in ["mission", "encounter"], n + ": one press flies to the story, is at " + str(Game.p.station))
		await wait(1.0)
		Game.p.done = done
		Game.p.regions = ["earth"]
		Game.p.station = "earth_port"
		Game.goto("base")
		await wait(0.6)
		await hits("ok")
		check(at() == "base", n + ": a mission asks before it starts")
		await hits("no")
		await wait(0.3)
		check(at() == "base", n + ": and takes no for an answer")
		await hits("ok ok")
		await wait(0.8)
		check(at() == "briefing", n + ": story job opens the briefing, is " + at())
		var m: Dictionary = Game.screen.m if at() == "briefing" else Game.next_story("earth")
		await hits("ok ok")
		result(m, true)
		await wait(0.4)
		check(at() == "results", n + ": results")
		await hits("ok")
		await wait(0.8)
		await hits("ok")
		await wait(0.8)
		if at() == "results": await hits("ok"); await wait(0.8)
		if at() == "loot": await hits("no"); await wait(0.8)
		await loot(n)
		check(at() == "base", n + ": results lead to base, is " + at())
		Game.screen.show_tab("news")
		await hits("ok")                                              # the client list: only to read
		check(Game.screen.find_children("*", "UiCompanyList", true, false).size() == 1, n + ": client list opens")
		var purse := int(Game.p.credits)
		await hits("ok")
		check(Game.screen.find_children("*", "UiCompanyList", true, false).is_empty() and int(Game.p.credits) == purse and at() == "base" and focus() != null, n + ": client list closes, costs nothing")
		Game.goto("encounter", {"id": "snax", "to": "moon_base"})
		await wait(0.7)
		await hits("d ok")
		check(not Game.screen.res.is_empty() and Game.p.cargo.size() + Encounters.buffs().size() > 0, n + ": a choice has consequences")
		await hits("ok")
		await wait(0.8)
		check(at() in ["starmap", "base"], n + ": the flight goes on, is " + at())
		Game.goto("encounter", {"id": "toll", "to": str(Game.p.station)})
		await wait(0.7)
		Game.screen.res = Encounters.choose(Game.screen.e, 1, 1)
		Game.screen._rebuild()
		await wait(0.1)
		await hits("ok")
		await wait(0.8)
		check(at() == "mission", n + ": a fight starts, is " + at())
		Game.goto("base")
		await wait(0.5)
		var ps: Control = load("res://menus/pause.gd").new()
		add_child(ps)
		var got := [0, 0]
		ps.resume.connect(func(): got[0] += 1)
		ps.abandon.connect(func(): got[1] += 1)
		get_tree().paused = true
		await get_tree().process_frame
		await hits("ok")
		await hits("d ok no d ok d r no")                                  # options inside a paused tree
		await hits("d ok d ok")
		check(got[0] == 1 and got[1] == 1, n + ": pause signals %s" % str(got))
		get_tree().paused = false
		ps.free()

## Three finds: fit one, sell one, leave the last.
func loot(n: String) -> void:
	for q in [{"id": "rear_tail", "lvl": 2, "clause": "binding", "found": true, "rare": 1}, {"id": "vulcan", "lvl": 1, "clause": "", "found": true, "rare": 0}, {"id": "wave", "lvl": 3, "clause": "punitive", "found": true, "rare": 3}]: Loadout.give_part(q)
	var finds: Array = Game.p.stash.slice(-3)
	var had: int = Game.p.stash.size()
	Game.p.loadout.rear = null
	Game.goto("loot", {"parts": finds, "to": "base"})
	await wait(1.3)
	await hits("ok")
	check(is_same(Game.p.loadout.rear, finds[0]), n + ": loot is fitted")
	var c := int(Game.p.credits)
	await hits("x")
	check(int(Game.p.credits) > c and Game.p.stash.size() == had - 2, n + ": loot is sold")
	await hits("x")
	check(Game.p.stash.size() == had - 2, n + ": a good find is not sold without asking")
	await hits("no")
	var gun: Dictionary = {"id": "spread", "lvl": 2, "clause": "", "found": true, "rare": 0}
	Loadout.give_part(gun)
	Game.p.loadout.front = {"id": "vulcan", "lvl": 1}
	Game.p.loadout.front2 = {"id": "wave", "lvl": 1}
	Game.goto("loot", {"parts": Game.p.stash.slice(-1), "to": "base"})
	await wait(1.3)
	await hits("ok")
	check(Game.p.loadout.front.id == "vulcan" and Game.p.loadout.front2.id == "wave", n + ": two gun slots: asks first")
	await hits("d ok")
	check(Game.p.loadout.front.id == "vulcan" and Game.p.loadout.front2.id == "spread", n + ": the second gun was chosen, is " + str(Game.p.loadout.front2.id))
	await hits("no")
	await wait(0.8)
	check(at() == "base", n + ": loot leads to base, is " + at())

func result(m: Dictionary, win: bool) -> void:
	var r := Game.finish_mission(m, {"win": win, "money": randi_range(200, 9000), "kills": 90, "total": 100, "best_combo": 40, "time": 190.0, "hits": 2, "bosses": 0, "loot": [{"id": "loot_earth", "lvl": 1}, Arms.roll(2.0)] if win and randf() < 0.3 else [], "crates": {"scrap": 1} if win else {}})
	Game.goto("results", {"mission": m, "result": r})

func sold_out() -> bool:
	return at() == "base" and not Game.screen.leaving and Game.screen.tab == "sell" and Game.screen.page.list.rows.is_empty()

func monkey() -> void:
	Game.goto("title")
	await wait(0.5)
	for l in Systems.lanes(): if randf() < 0.5 and not Game.p.is_empty(): Systems.reveal(l.id)
	var acts := ["ui_left", "ui_right", "ui_up", "ui_down", "ui_down", "ui_right", "ui_accept", "ui_accept", "ui_accept", "ui_cancel", "tab_next", "tab_next", "alt", "sell", "pause"]
	for i in steps:
		var s := at()
		seen[s] = int(seen.get(s, 0)) + 1
		if s == "mission":
			var m: Dictionary = Game.args.mission
			result(m, randf() < 0.8)
		if i % 100 == 50 and not Game.p.is_empty(): Game.p.credits = int(Game.p.credits) + 20000
		pad = randf() < 0.5
		await hit(acts.pick_random())
		if randf() < 0.12: await wait(0.25)
		if not Game.p.is_empty():
			check(int(Game.p.credits) >= 0, "negative credits")
			check(Game.cargo_used() <= Game.cargo_max(), "hold overfull")
		if focus() == null and sold_out():                    # nothing to choose there: the page buttons must lead out
			await hit("tab_next")
			await wait(0.3)
			check(focus() != null, "the empty SELL page is a dead end, step %d" % i)
		if at() in ["title", "base", "encounter"] and not Game.screen.leaving and focus() == null:
			await get_tree().process_frame
			await get_tree().process_frame
			if at() in ["title", "base", "encounter"] and focus() == null: check(false, "no focus on %s, step %d" % [at(), i]); Game.goto("title")
