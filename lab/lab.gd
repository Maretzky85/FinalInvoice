extends UiScreen
## The test lab: put a test together on the left (pilot, ship, mission, rules), choose on the right, press FLY. What is chosen stays lit and is remembered (core/dev.gd).
## Every flight starts from exactly this; what happens in it is thrown away. The port of the lab's pilot is a page of its own, and keeps what is bought there.
const PAGES := [["pilot", "PILOT"], ["ship", "SHIP"], ["mission", "MISSION"], ["rules", "RULES"], ["port", "THE PORT"], ["more", "MORE"]]
const LEFT := 640.0
static var page := "pilot"
var deep := ""             ## a page behind a page: a slot of the ship, "sets", "walk" or "yours"
var word := Dev.PROMISE
var test: UiBtn            ## the next one of the test list (core/checklist.gd), null = not on this computer
var steps := {}            ## page -> its button on the left
var fly: UiBtn
var fair: UiBtn
var fresh: UiBtn
var fit: UiPanel           ## does this ship fit this mission?
var match_ := {}           ## the answer (LabFit)
var home: UiBtn
var bench: UiLabParts      ## the page of a slot, while it is open
var list: UiList
var head: UiPanel
var lit := 0               ## the row that is chosen, where the focus goes first

func _init() -> void:
	music = "title"
	Dev.enter()
	Checklist.adopt()
	if Game.args.get("tab", "") == "tests": page = "tests"
	elif page == "tests": page = "pilot"
	word = Game.args.get("say", word)

func backdrop() -> void: UiBackdrop.make(self, "gate", 0.45)

func build() -> void:
	head = UiPanel.make(stage, Rect2(0, 0, W, 104), Ui.GREEN, func(c):
		c.draw_rect(Rect2(-600, 0, W + 1200, 98), Color(Ui.INK, 0.88))
		Ui.text(c, Vector2(44, 14), "TEST LAB", 62, Ui.GREEN, {"title": true})
		Ui.text(c, Vector2(360, 40), word, 28, Ui.TEXT, {"w": W - 400.0}), {"frame": false})
	steps.clear()
	var y := 116.0
	test = null
	if Checklist.shown():
		test = UiBtn.at(stage, Rect2(36, y, LEFT, 78), "", _fly_test, {"accent": Ui.GREEN, "right": ">", "on_focus": _show.bind("tests")})
		y += 80.0
	for i in PAGES.size():
		var id: String = PAGES[i][0]
		var h := (84.0 if i < 4 else 60.0) if test == null else (78.0 if i < 4 else 52.0)          # one more button: the others make room
		if i == 4: y += 8.0
		steps[id] = UiBtn.at(stage, Rect2(36, y, LEFT, h), PAGES[i][1], _enter, {"accent": Ui.CYAN if i < 4 else Ui.PURPLE, "right": ">", "on_focus": _show.bind(id)})
		y += h + 2.0
	y += 8.0
	fit = UiPanel.make(stage, Rect2(36, y, LEFT, 118), Ui.DIM, _draw_fit)
	y += 122.0
	fly = UiBtn.at(stage, Rect2(36, y, LEFT, 96), "FLY", _fly, {"accent": Ui.GREEN, "icon": "special", "font_size": 50, "snd": "go"})
	var low := 58.0 if test == null else 50.0
	fair = UiBtn.at(stage, Rect2(36, y + 98, LEFT, low), "MAKE IT FAIR", _fair, {"accent": Ui.CYAN, "snd": "ui_equip"})
	fresh = UiBtn.at(stage, Rect2(36, y + 100 + low, LEFT, low), "START FRESH", _ask_fresh, {"accent": Ui.RED})
	home = UiBtn.at(stage, Rect2(36, y + 102 + 2.0 * low, LEFT, low), "BACK TO THE TITLE", leave.bind("title"), {"accent": Ui.GOLD})
	Ui.chain(([test] if test else []) + steps.values() + [fly, fair, fresh, home])
	list = UiList.make(stage, Rect2(LEFT + 60, 112, W - LEFT - 90, H - 112 - 70))
	bench = null
	_fill()
	refocus.call_deferred()
	if Courier.me and not Courier.me.tests_came.is_connected(_news):
		Courier.me.tests_came.connect(_news)
		Courier.ask_tests()

## The server answered. Nothing changes under somebody who is being asked something: then the next visit brings it.
func _news() -> void:
	if leaving or bench or not UiSheet.over(stage).is_empty() or (UiFeedback.me and UiFeedback.me.busy): return
	var other := Checklist.adopt()
	if other or page == "tests": _fill()
	if other and get_viewport().gui_get_focus_owner() == null: refocus()

func refocus() -> void:
	if bench: bench.list.grab(bench._fitted())
	else: Ui.grab(test if test and not Checklist.next().is_empty() else fly)

func on_cancel() -> void:
	if bench: _go("")
	elif list.focused() < 0: leave("title")
	elif deep != "": _go("")
	else: Ui.grab(_left())
	Sfx.play("ui_back")

func _fly() -> void:
	if Dev.mission().is_empty(): _say("That mission is gone. Choose another one.")
	else: leave_by(Dev.fly)

func _ask_fresh() -> void:
	UiModal.ask(stage, "START FRESH?", "The pilot, the ship, the mission and the rules of the lab go back to how they were on the first day. Your own files stay as they are.", [["KEEP IT", Callable()], ["START FRESH", func():
		Dev.fresh()
		deep = ""
		_say("Everything is as on the first day."), {"accent": Ui.RED}]], Ui.RED)

# ---------- left and right ----------
func _show(id: String) -> void:
	if id == page and deep == "": return
	page = id
	deep = ""
	_fill()

func _enter() -> void: list.grab("", lit)

## The button on the left that the open page belongs to.
func _left() -> UiBtn: return test if page == "tests" else steps[page]

## Behind a page, or with "" back to it.
func _go(to: String) -> void:
	var was := deep
	deep = to
	if was != "" and to == "" and bench: word = Dev.PROMISE
	_fill()
	if bench: return
	if to != "" or not list.grab(was): list.grab("", lit)

func _say(s: String) -> void:
	word = s
	_fill()

## A slot has a page as wide as the screen, with the part in action.
func _bench() -> bool:
	var want := Loadout.SLOTS.has(deep)
	head.queue_redraw()
	if want and bench != null: return true
	for c in ([test] if test else []) + steps.values() + [fit, fly, fair, fresh, home, list]: c.visible = not want
	if want:
		bench = UiLabParts.put(stage, Rect2(36, 112, W - 72, H - 112 - 70), deep)
		bench.said.connect(func(s):
			word = s
			head.queue_redraw())
		bench._see(bench._fitted())
	elif bench != null:
		bench.queue_free()
		bench = null
	prompts([["move", "Choose"], ["ui_left", "Level down"], ["ui_right", "Level up"], ["ui_accept", "Put it on the ship"], ["ui_cancel", "Back"]] if want else [["move", "Choose"], ["ui_accept", "OK"], ["ui_cancel", "Back"]])
	return want

func _fill() -> void:
	if _bench(): return
	var at := list.focused()
	var key: String = list.keys[at] if at >= 0 else ""
	list.clear()
	lit = -1
	call("_page_" + (page if deep == "" else deep))
	if deep != "": _row("BACK", _go.bind(""), {"accent": Ui.GOLD})
	list.done()
	lit = maxi(lit, 0)
	var from := _left()
	for b in list.rows: b.focus_neighbor_left = b.get_path_to(from)
	for id in steps:
		steps[id].sub = _sum(id)
		steps[id].on = id == page
		steps[id].focus_neighbor_right = steps[id].get_path_to(list.rows[lit]) if id == page else NodePath()
		steps[id].queue_redraw()
	if test:
		var nx := Checklist.next()
		test.title = "NEXT TEST" if not nx.is_empty() else "NOTHING LEFT TO FLY"
		test.sub = nx.get("name", "All tests are answered.")
		test.on = page == "tests"
		test.focus_neighbor_right = test.get_path_to(list.rows[lit]) if test.on else NodePath()
		test.queue_redraw()
	fly.sub = _sum("mission")
	var def := Dev.mission()
	match_ = LabFit.of(def) if not def.is_empty() else {}
	fair.dull = match_.is_empty() or (match_.fair and Dev.fair())
	fair.right = "ALWAYS" if match_.is_empty() else ("FOLLOWS THE WAR" if fair.dull else "")
	fair.queue_redraw()
	fit.edge = Ui.DIM if match_.is_empty() else (Ui.GREEN if match_.fair else (Ui.RED if match_.thin else Ui.ORANGE))
	fit.queue_redraw()
	fly.focus_neighbor_right = fly.get_path_to(list.rows[lit])
	fly.queue_redraw()
	head.queue_redraw()
	if at >= 0: list.grab(key, at)

## One line about what is chosen on a page.
func _sum(id: String) -> String:
	match id:
		"pilot": return "%s, %s" % [Dev.who(), str(Game.diff().name).to_lower()]
		"ship": return "%s: %s" % [DB.item("ships", Game.p.ship).name, _parts(["front", "front2", "shield"])]
		"mission":
			var m := Dev.mission()
			return "Nothing" if m.is_empty() else str(m.name) + (", from the boss" if Dev.rules.now.late and Takeoff.boss_time(m) > 0.0 else "")
		"rules":
			var a := Dev.rules.bent()
			return ", ".join(a).capitalize() if not a.is_empty() else "As in a career"
	return ""

func _parts(slots_: Array) -> String:
	return ", ".join(slots_.filter(func(sl): return Game.p.loadout[sl] != null).map(func(sl): return "%s %d" % [Arms.title(Game.p.loadout[sl]), int(Game.p.loadout[sl].lvl)]))

func _draw_fit(c: Control) -> void:
	Ui.text(c, Vector2(24, 10), _parts(["front", "front2", "shield"]), 25, Ui.TEXT, {"w": LEFT - 60.0})
	var y := 42.0
	for l in LabFit.words(match_):
		Ui.text(c, Vector2(24, y), l[0], 28, l[1], {"title": true, "w": LEFT - 60.0})
		y += 34.0

func _fair() -> void:
	LabFit.make_fair(Dev.mission())
	Dev.remember()
	_say("Now you fly what a typical pilot has there. Another war brings its own, until you change a part.")

## Another pilot brings another ship. Asks before one that was put together by hand is gone.
func _hire(id: String, says: String) -> void:
	var go := func(keep: bool):
		Dev.hire(id, keep)
		Dev.remember()
		_say(says + (" Your ship stays." if keep else ""))
	if not Dev.changed(): go.call(false)
	else: UiModal.ask(stage, "WHICH SHIP?", "Your ship is not the one your pilot came with: %s." % _parts(["front", "front2", "shield"]), [["KEEP MY SHIP", go.bind(true), {"accent": Ui.GREEN}], ["TAKE THE NEW PILOT'S SHIP", go.bind(false)]], Ui.GOLD)

func _row(text: String, cb: Callable, o := {}, key := "") -> void:
	o = {"h": 78.0 if o.has("sub") and o.sub != "" else 60.0}.merged(o, true)
	list.row(key if key != "" else text, UiBtn.make(text, cb, o))

## One of several: what is chosen stays lit.
func _pick(text: String, chosen: bool, cb: Callable, says: String, o := {}) -> void:
	if chosen:
		if lit < 0: lit = list.rows.size()
		o = o.merged({"on": true, "accent": Ui.GOLD, "icon": "check", "right": "CHOSEN"}, true)
	_row(text, func():
		cb.call()
		Dev.remember()
		_say(says), o)

func _switch(text: String, on: bool, cb: Callable, sub := "") -> void:
	_row(text, func():
		cb.call()
		Dev.remember()
		_say("%s is %s." % [text.capitalize(), "off" if on else "on"]), {"sub": sub, "right": "ON" if on else "OFF", "right_col": Ui.GREEN if on else Ui.DIM, "on": on, "accent": Ui.GREEN if on else Ui.CYAN})

## A switch of core/lab_rules.gd: on and off in one row, or one of several.
func _rule(k: String) -> void:
	var q: Dictionary = LabRules.TABLE[k]
	if q.start is bool: _switch(q.name, Dev.rules.now[k], Dev.rules.turn.bind(k), q.sub)
	else:
		list.heading(q.name, Ui.GOLD, q.sub)
		for v in q.values: _pick(q.values[v], Dev.rules.now[k] == v, func(): Dev.rules.now[k] = v, "%s: %s." % [str(q.name).capitalize(), str(q.values[v]).to_lower()])

# ---------- pages ----------
func _fly_test() -> void:
	var nx := Checklist.next()
	if nx.is_empty(): _enter()
	else: leave_by(Checklist.begin.bind(nx))

func _page_tests() -> void:
	var nx := Checklist.next()
	if nx.is_empty(): list.heading("NOTHING LEFT TO FLY", Ui.GREEN, "New tests come from the server or with a new version. Any of these can be flown again.")
	else:
		list.heading(nx.name, Ui.GREEN, "%d of %d to fly" % [Checklist.waiting().size(), DB.all("tests").size()])
		list.heading("WATCH FOR", Ui.CYAN, nx.watch)
		for i in Checklist.count(nx):
			if i == 0: _row("FLY IT", _fly_test, {"sub": Checklist.words(nx, 0), "accent": Ui.GREEN, "h": 84.0})
			else: list.heading("", Ui.DIM, Checklist.words(nx, i))
		_row("SKIP FOR NOW", func():
			Checklist.skip(nx.id)
			_say("Skipped. It comes back after the others."), {"sub": "", "accent": Ui.GOLD})
	list.heading("ALL TESTS", Ui.GOLD, Checklist.about())
	for t in DB.all("tests"):
		var st := Checklist.state(t.id)
		_row(t.name, func(): leave_by(Checklist.begin.bind(t)), {"sub": "%d flight%s" % [Checklist.count(t), "" if Checklist.count(t) == 1 else "s"], "right": st, "right_col": Ui.GREEN if st in ["KEEP IT", "OLD WAS BETTER", "NEW WAS BETTER", "NO DIFFERENCE"] else (Ui.ORANGE if st == "CHANGE IT" else Ui.DIM)}, t.id)
	lit = 0

func _page_pilot() -> void:
	list.heading("WHO FLIES?", Ui.GOLD, "Brings a typical ship, parts and money.")
	for i in Dev.STARTS.size(): _pilot(Dev.STARTS[i].to_upper(), str(i), "New pilot: %s." % Dev.STARTS[i])
	for i in 3:
		var d := Game.peek_slot(i)
		if not d.is_empty(): _pilot("COPY OF FILE %d" % (i + 1), "file%d" % i, "A copy of file %d. The file itself stays as it is." % (i + 1), "%s, day %d. Choose it again for a new copy." % [Ui.cr(int(d.credits)), int(d.day)])
	list.heading("DIFFICULTY", Ui.GOLD)
	for k in Game.DIFF: _pick(str(Game.DIFF[k].name).to_upper(), Game.p.difficulty == k, func(): Game.p.difficulty = k, "%s it is." % Game.DIFF[k].name)

func _pilot(text: String, id: String, says: String, sub := "") -> void:
	var on: bool = Dev.setup.pilot == id
	if on and lit < 0: lit = list.rows.size()
	_row(text, _hire.bind(id, says), {"sub": sub}.merged({"on": true, "accent": Ui.GOLD, "icon": "check", "right": "CHOSEN"} if on else {}))

func _page_ship() -> void:
	list.heading("QUICK", Ui.GREEN)
	_row("READY-MADE SETS", _go.bind("sets"), {"sub": "The whole ship in one style.", "right": ">", "accent": Ui.GREEN}, "sets")
	_do("SURPRISE ME", LabSets.surprise, "Something else in every place. Good luck.", {"sub": "Other parts in every place. Again and again, if you like.", "accent": Ui.GREEN})
	_row("LEVEL OF ALL PARTS", _all_levels.bind(1), {"sub": "Left and right.", "right": "< %d >" % Dev.level(), "accent": Ui.GREEN, "on_side": func(d): _all_levels.call_deferred(d)})
	list.heading("PARTS", Ui.GOLD, "Free modifications: in the workshop of THE PORT.")
	for sl in Loadout.SLOTS:
		if not Loadout.has_slot(sl): continue
		var it = Game.p.loadout[sl]
		_row(UiSlots.NAMES[sl], _go.bind(sl), {"sub": "%s: %s" % [Arms.title(it), UiGist.words(it)] if it != null else "Empty", "right": UiGist.number(it) if it != null else "", "right_sub": "level %d" % int(it.lvl) if it != null else "", "icon": sl, "h": 84.0}, sl)
	list.heading("SHIP", Ui.GOLD, "Parts that do not fit go to the stash.")
	for s in DB.all("ships"): _pick(str(s.name).to_upper(), Game.p.ship == s.id, Dev.board.bind(s.id), "You are flying %s." % s.name)
	lit = 0

## All parts to one level: one up or down from where the main gun is; from the last one a press goes on to the first.
func _all_levels(d: int) -> void:
	var to := wrapi(Dev.level() + d, 1, 8)
	Dev.rules.now.level = to
	for sl in Loadout.SLOTS: Dev.set_level(sl, to)
	Dev.remember()
	_say("Every part is at level %d, or as far as it goes." % to)

func _page_sets() -> void:
	list.heading("READY-MADE SETS", Ui.GOLD, "At level %d. The ship stays." % Dev.level())
	for q in LabSets.SETS: _pick(q.name, LabSets.worn(q.parts), LabSets.wear.bind(q.parts), "%s: fitted. FLY is on the left." % str(q.name).capitalize(), {"sub": q.sub})

func _page_mission() -> void:
	var now: Dictionary = Dev.setup.mission
	_rule("late")
	for r in Region.ORDER:
		list.heading("WARS: %s" % str(DB.item("regions", r).name).to_upper(), Ui.col_of(DB.item("regions", r)))
		for q in Game.story(r): _mission(str(q.name).to_upper(), "story_mission", q.id, "BOSS" if Takeoff.boss_time(q) > 0.0 else "")
	list.heading("JOBS: %s" % str(DB.item("regions", DB.item("stations", Game.p.station).region).name).to_upper(), Ui.GOLD, "Where the pilot is. The same job until you roll another.")
	for k in Jobs.KINDS:
		if k == "ambush": continue
		_mission(k.to_upper(), "job", k)
		if now.kind == "job" and now.id == k: _row("ANOTHER %s" % k.to_upper(), func():
			Dev.roll()
			_say("Now it is %s." % Dev.mission().name), {"sub": "This one: %s" % Dev.mission().name, "accent": Ui.GREEN})
	_mission("THE ENDLESS SHIFT", "shift", "")
	list.heading("RIFTS", Ui.PURPLE)
	for i in range(1, 6): _mission(str(DB.item("missions", "rift_%d" % i).name).to_upper(), "hole", "rift_%d" % i)

func _mission(text: String, kind: String, id: String, note := "", sub := "") -> void:
	var now: Dictionary = Dev.setup.mission
	_pick(text, now.kind == kind and now.id == id, _sign_up.bind(kind, id), "Chosen: %s. %s" % [text.capitalize(), "The fair ship for it, too." if Dev.fair() else "FLY is on the left."], {"right": note, "sub": sub})

func _sign_up(kind: String, id: String) -> void:
	Dev.sign_up(kind, id)
	LabFit.follow(Dev.mission())

func _page_rules() -> void:
	list.heading("RULES", Ui.GREEN, "Also in the pause menu of a flight.")
	for k in LabRules.IN_FLIGHT: _rule(k)
	lit = 0

func _page_port() -> void:
	list.heading("THE PORT", Ui.GREEN, "What you buy there stays on the ship of the lab.")
	_row("GO THERE", _port, {"sub": "%s, day %d. Shops, workshop and jobs. Its menu leads back here." % [DB.item("stations", Game.p.station).name, int(Game.p.day)], "accent": Ui.GREEN})
	_do("MORE MONEY", func(): Game.pay(100000), "Printed. Do not hold it against the light.", {"right": "+100 000", "sub": "Now: %s" % Ui.cr(int(Game.p.credits))})
	_do("NEXT DAY", func(): Game.p.day = int(Game.p.day) + 1, "It is tomorrow. New jobs, new headlines.", {"right": "Day %d" % int(Game.p.day)})
	_do("ALL SHIPS, PLACES AND PAINT JOBS", Dev.open_all, "Everything is open. The paint is under SHIP in the port.")
	_switch("SHORT SHELF", Shelf.short(), func():
		Game.settings.short_shelf = not Shelf.short()
		Game.save_settings(), "The shop shows %d things a slot, others every day. Stays on in your own files too." % Shelf.SIZE)

func _do(text: String, cb: Callable, says: String, o := {}) -> void:
	_row(text, func():
		cb.call()
		Dev.remember()
		_say(says), o)

func _page_more() -> void:
	list.heading("MORE", Ui.PURPLE)
	_switch("TEST LIST", bool(Game.settings.get("test_list", false)), func():
		Game.settings.test_list = not Game.settings.get("test_list", false)
		Game.save_settings()
		_rebuild.call_deferred(), "For the maker of this game: flights that are set up already, and a question after each.")
	_row("BALANCE WALK", _go.bind("walk"), {"sub": "Fly, answer two questions, fly again. %d of 20 wars are right. Brings its own pilots." % Tuning.settled(), "right": ">", "accent": Ui.GOLD}, "walk")
	_row("CRAZY MISSIONS", _go.bind("yours"), {"sub": "Written by your own language model, by you, or by chance.", "right": ">"}, "yours")
	_switch("ASK ME AFTER EVERY FLIGHT", bool(Game.settings.get("rate", false)), func():
		Game.settings.rate = not Game.settings.get("rate", false)
		Game.save_settings(), "Was it fun, was it too hard? In your own files too. The lab always asks.")

func _page_walk() -> void:
	list.heading("BALANCE WALK", Ui.GOLD, "Your answers count in your own files too.")
	var nx := Tuning.next()
	if not nx.is_empty(): _row("FLY THE NEXT ONE: %s" % str(nx.name).to_upper(), _walk.bind(nx), {"sub": "With a typical ship for that point of the story. Too easy or too hard changes it by a step.", "accent": Ui.GREEN})
	for q in Tuning.story_missions(): _row(str(q.name).to_upper(), _walk.bind(q), {"right": Tuning.state(q.id), "accent": Ui.col_of(DB.item("regions", q.region))})

func _walk(q: Dictionary) -> void: leave_by(Dev.walk.bind(q))

## Without the banner of a landing: nobody has come from anywhere.
func _port() -> void:
	Game.p.flags.landed = Game.p.station
	leave("base")

# ---------- missions from outside ----------
func _page_yours() -> void:
	list.heading("YOUR MISSIONS", Ui.GOLD, "Strength follows your ship.")
	for q in Recipe.mine():
		if q.bad.is_empty(): _mission(str(q.recipe.name).to_upper(), "recipe", q.file, "", str(q.recipe.get("pitch", "")))
		else: _row(q.file.to_upper(), _say.bind(q.bad[0]), {"sub": q.bad[0], "right": "BROKEN", "accent": Ui.RED})
	list.heading("NEW ONES", Ui.GREEN)
	if Muse.now: _row("YOUR MODEL IS THINKING...", _fill, {"sub": "Up to a few minutes. You can fly something meanwhile.", "accent": Ui.GOLD})
	else: _row("ASK YOUR MODEL", _wish, {"sub": "Say what you want. Or nothing, and be surprised.", "right": ">", "accent": Ui.GREEN})
	_do("ROLL THE DICE", func():
		var rng := RandomNumberGenerator.new()
		rng.randomize()
		Recipe.keep(Recipe.surprise(rng)), "Something came out. It is in the list.", {"sub": "A random mission from the same building blocks. No model needed."})
	_do("COPY THE INSTRUCTIONS", func(): DisplayServer.clipboard_set(Muse.kit()), "In the clipboard. Paste them into any chat, add your wish.", {"sub": "All building blocks, for ChatGPT, Claude or whoever you like."})
	_row("PASTE A MISSION", _paste, {"sub": "Takes the answer of the chat from the clipboard and checks it."})
	_row("ADDRESS OF YOUR MODEL", _address, {"sub": Muse.settings().url if Muse.settings().url != "" else "Not set. Nothing is contacted."})

func _wish() -> void:
	if Muse.settings().url == "":
		word = "First tell me where your model lives."
		_address()
		return
	UiAsk.open(stage, "WHAT SHALL IT BE?", "For example: a wedding of black holes, and everybody brings a gift", "", func(s: String):
		Muse.ask(s).done.connect(_heard)
		_say("Asked. It thinks."))

func _heard(ok: bool, text: String) -> void:
	Sfx.play("ui_stamp" if ok else "ui_deny")
	_say(("Here it is: %s" % text) if ok else text)

func _address() -> void: UiAsk.open(stage, "ADDRESS OF YOUR MODEL", "http://computer:port, anything that speaks the OpenAI format", Muse.settings().url, func(s: String):
	Muse.set_url(s)
	_say("Noted."))

func _paste() -> void:
	var r = Recipe.read(DisplayServer.clipboard_get())
	var bad := Recipe.check(r) if r != null else ["There is no mission in the clipboard."]
	if bad.is_empty(): Recipe.keep(r)
	_say("%s is in the list." % r.name if bad.is_empty() else bad[0])
