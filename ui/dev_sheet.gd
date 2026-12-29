class_name UiDev
extends Control
## The menu of the test lab (core/dev.gd). In a port: starts, money, parts, flights. In flight (from the pause menu): switches and shortcuts.
var back: Control
var box: UiPanel
var list: UiList
var m: Mission              ## null in a port
var page := "main"
var word := "Your own three files are safe. Nothing here touches them."

static func open(parent: Control, mission: Mission = null) -> UiDev:
	var o := UiDev.new()
	o.m = mission
	o.back = parent.get_viewport().gui_get_focus_owner()
	o.size = parent.size
	o.z_index = 42
	o.process_mode = Node.PROCESS_MODE_ALWAYS
	parent.add_child(o)
	return o

func _ready() -> void:
	var w := 1240.0
	var h := minf(980.0, size.y - 80.0)
	box = UiPanel.make(self, Rect2((size.x - w) * 0.5, (size.y - h) * 0.5, w, h), Ui.GREEN, func(c):
		Ui.text(c, Vector2(50, 22), "TEST LAB", 60, Ui.GREEN, {"title": true})
		Ui.text(c, Vector2(330, 46), word, 26, Ui.TEXT, {"w": w - 370.0}))
	list = UiList.make(box, Rect2(36, 104, w - 72, h - 130))
	_fill()
	Ui.pop(box)

func _row(text: String, cb: Callable, sub := "", right := "", col := Ui.CYAN) -> void:
	var o := {"accent": col, "h": 84.0 if sub != "" else 62.0}
	if sub != "": o.sub = sub
	if right != "": o.right = right
	list.row(text, UiBtn.make(text, cb, o))

## Does something, says so, and the menu stays open.
func _do(text: String, cb: Callable, says: String, sub := "", right := "") -> void:
	_row(text, func():
		cb.call()
		word = says
		_fill(), sub, right)

func _switch(text: String, on: bool, cb: Callable, sub: String) -> void:
	_do(text, cb, "%s is %s." % [text.capitalize(), "off" if on else "on"], sub, "ON" if on else "OFF")

func _to(where: String) -> void:
	page = where
	_fill(true)

func _fill(top := false) -> void:
	var was := list.focused()
	list.clear()
	if page.begins_with("parts_"): _parts(page.trim_prefix("parts_"))
	else: call("_" + page)
	list.done()
	list.grab("", 0 if top else maxi(was, 0))
	box.queue_redraw()

# ---------- pages ----------
func _main() -> void:
	if m: _flight()
	else: _port()

func _port() -> void:
	list.heading("TRY THINGS", Ui.GREEN)
	_row("FLY ANYTHING", _to.bind("flights"), "All wars, every kind of job, black holes.", ">")
	_row("BALANCE WALK", _to.bind("walk"), "Fly, answer two questions, fly again. %d of 20 wars are right." % Tuning.settled(), ">", Ui.GOLD)
	_row("CRAZY MISSIONS", _to.bind("yours"), "Written by your own language model, by you, or by chance.", ">")
	_parts_rows()
	_do("ALL SHIPS, PLACES AND PAINT JOBS", Dev.open_all, "Everything is open. The paint is under SHIP.")
	_do("MORE MONEY", func(): Game.pay(100000), "Printed. Do not hold it against the light.", "", "+100 000")
	_do("NEXT DAY", func():
		Game.p.day = int(Game.p.day) + 1
		Game.changed.emit(), "It is tomorrow. New jobs, new prices.")
	_switch("ASK ME AFTER EVERY FLIGHT", bool(Game.settings.get("rate", false)), func():
		Game.settings.rate = not Game.settings.get("rate", false)
		Game.save_settings(), "Was it fun, was it too hard? In your own files too. The lab always asks.")
	_switch("SHORT SHELF", Shelf.short(), func():
		Game.settings.short_shelf = not Shelf.short()
		Game.save_settings()
		Game.changed.emit(), "The shop shows %d things a slot, others every day. Stays on in your own files too." % Shelf.SIZE)
	list.heading("START FROM", Ui.GOLD, "Replaces the pilot in the lab, not yours.")
	for i in Dev.STARTS.size(): _row(Dev.STARTS[i].to_upper(), func():
		Dev.start(i)
		_home())
	for i in 3:
		var d := Game.peek_slot(i)
		if not d.is_empty(): _row("COPY OF FILE %d" % (i + 1), func():
			if Dev.borrow(i): _home(), "%s, day %d. The file itself stays as it is." % [Ui.cr(int(d.credits)), int(d.day)])
	_row("DONE", close, "", "", Ui.GOLD)

func _flight() -> void:
	list.heading("SWITCHES", Ui.GREEN, "They stay on for the next flights.")
	_switch("IMMORTAL", Dev.god, func(): Dev.god = not Dev.god, "Nothing hurts.")
	_switch("FULL TANK", Dev.fuel, func(): Dev.fuel = not Dev.fuel, "Energy, overtime, missiles and the special never run out.")
	_switch("DAMAGE METER", Dev.meter, func(): Dev.meter = not Dev.meter, "Real damage per second, next to what the shop promises.")
	_do("SPEED OF TIME", func(): Dev.pace = {1.0: 0.5, 0.5: 2.0}.get(Dev.pace, 1.0), "Time is a suggestion.", "", "x%s" % Ui.dec(Dev.pace))
	list.heading("NOW", Ui.GOLD)
	_do("REPAIR AND REFILL", func():
		m.player.heal(9999)
		m.player.shield = float(m.player.sh.get("cap", 0.0))
		m.lab.refill(), "As good as new, which was not very good.")
	_do("ORANGE BRIEFCASE", func(): m.pickups.drop(Vector2(0, -6), 0.0, true), "It comes down in front of you.")
	_do("CLEAR THE SCREEN", func(): m.lab.clear(), "Done. You may feel something about it later.")
	_row("WIN THIS", _out.bind(func(): m.finish(true)))
	list.heading("START THIS FLIGHT AGAIN", Ui.CYAN)
	_row("FROM THE BEGINNING", _again.bind(false))
	if Dev.boss_time(_whole()) > 0.0: _row("JUST BEFORE THE BOSS", _again.bind(true))
	_parts_rows()
	_row("DONE", close, "", "", Ui.GOLD)

func _parts_rows() -> void:
	_row("GET A PART", _to.bind("kinds"), "Any gun, shield or generator, straight onto the ship." + (" Start the flight again to use it." if m else ""), ">")

func _kinds() -> void:
	_do("LEVEL OF THE PART", func(): Dev.level = Dev.level % 7 + 1, "Modifications are at levels 3, 5 and 7, at any outfitter.", "", str(Dev.level))
	for q in [["front", "MAIN GUNS"], ["side", "SIDEKICKS"], ["rear", "REAR GUNS"], ["missile", "MISSILES"], ["special", "SPECIALS"], ["shield", "SHIELDS"], ["generator", "GENERATORS"]]: _row(q[1], _to.bind("parts_" + q[0]), "", ">")
	_back()

func _parts(kind: String) -> void:
	var all := (DB.all("weapons") + DB.all("gear")).filter(func(w): return w.slot == kind)
	all.sort_custom(func(a, b): return [_rank(a), int(a.get("tier", 1)), int(a.get("price", 0))] < [_rank(b), int(b.get("tier", 1)), int(b.get("price", 0))])
	for w in all:
		var note: String = w.get("odd", w.get("quirk", w.get("desc", "")))
		_row(str(w.name).to_upper(), func():
			word = "%s is on your ship." % w.name if Dev.fit(w.id) else "This ship has no slot for that."
			_fill(), note, ["", "ODD", "FOUND", "LEGEND"][_rank(w)], [Ui.CYAN, Ui.GREEN, Ui.PURPLE, Ui.ORANGE][_rank(w)])
	_back()

func _rank(w: Dictionary) -> int: return 3 if w.get("legend", false) else (2 if w.get("unique", false) or w.has("only_at") else (1 if w.has("odd") else 0))


func _flights() -> void:
	_switch("START JUST BEFORE THE BOSS", Dev.late, func(): Dev.late = not Dev.late, "Only where there is one.")
	for r in Dev.REGIONS:
		list.heading("WARS: %s" % str(DB.item("regions", r).name).to_upper(), Ui.col_of(DB.item("regions", r)))
		for q in Game.story(r): _fly(str(q.name).to_upper(), q)
	list.heading("JOBS", Ui.GOLD, "Where you are, as strong as you are.")
	var here: String = DB.item("locations", Game.p.loc).region
	for k in Contracts.KINDS:
		if k != "ambush": _fly(k.to_upper(), Contracts.make(k, here, randi() % 9999, Game.power(), 3))
	_fly("THE ENDLESS SHIFT", Contracts.overtime())
	list.heading("BLACK HOLES", Ui.PURPLE)
	for i in range(1, 6): _fly(str(DB.item("missions", "rift_%d" % i).name).to_upper(), Rifts.build("rift_%d" % i, here))
	_back()

func _walk() -> void:
	var nx := Tuning.next()
	if not nx.is_empty(): _row("FLY THE NEXT ONE: %s" % str(nx.name).to_upper(), _out.bind(func(): Dev.walk(nx)), "With a typical ship for that point of the story. Too easy or too hard changes it by a step.", "", Ui.GREEN)
	list.heading("ALL WARS", Ui.GOLD, "Your changes count in your own files too.")
	for q in Tuning.wars(): _row(str(q.name).to_upper(), _out.bind(func(): Dev.walk(q)), "", Tuning.state(q.id), Ui.col_of(DB.item("regions", q.region)))
	_back()

# ---------- missions from outside ----------
func _yours() -> void:
	if Muse.now: _row("YOUR MODEL IS THINKING...", _fill, "Up to a few minutes. You can close this and fly something.", "", Ui.GOLD)
	else: _row("ASK YOUR MODEL", _wish, "Say what you want. Or nothing, and be surprised.", ">", Ui.GREEN)
	_row("ROLL THE DICE", func():
		var rng := RandomNumberGenerator.new()
		rng.randomize()
		Recipe.keep(Recipe.surprise(rng))
		word = "Something came out. It is in the list."
		_fill(), "A random mission from the same building blocks. No model needed.")
	_do("COPY THE INSTRUCTIONS", func(): DisplayServer.clipboard_set(Muse.kit()), "In the clipboard. Paste them into any chat, add your wish.", "All building blocks, for ChatGPT, Claude or whoever you like.")
	_row("PASTE A MISSION", _paste, "Takes the answer of the chat from the clipboard and checks it.")
	_row("ADDRESS OF YOUR MODEL", _address, Muse.settings().url if Muse.settings().url != "" else "Not set. Nothing is contacted.")
	list.heading("YOUR MISSIONS", Ui.GOLD, "Strength follows your ship.")
	for q in Recipe.mine():
		if q.bad.is_empty(): _fly(str(q.recipe.name).to_upper(), Recipe.build(q.recipe), str(q.recipe.get("pitch", "")))
		else: _row(q.file.to_upper(), func():
			word = q.bad[0]
			_fill(), q.bad[0], "BROKEN", Ui.RED)
	_back()

func _wish() -> void:
	if Muse.settings().url == "":
		word = "First tell me where your model lives."
		_address()
		return
	UiAsk.open(self, "WHAT SHALL IT BE?", "For example: a wedding of black holes, and everybody brings a gift", "", func(s: String):
		Muse.ask(s).done.connect(_heard)
		word = "Asked. It thinks."
		_fill())

func _heard(ok: bool, text: String) -> void:
	word = ("Here it is: %s" % text) if ok else text
	Sfx.play("ui_stamp" if ok else "ui_deny")
	if page == "yours": _fill()
	else: box.queue_redraw()

func _address() -> void: UiAsk.open(self, "ADDRESS OF YOUR MODEL", "http://computer:port, anything that speaks the OpenAI format", Muse.settings().url, func(s: String):
	Muse.set_url(s)
	word = "Noted."
	_fill())

func _paste() -> void:
	var r = Recipe.read(DisplayServer.clipboard_get())
	var bad := Recipe.check(r) if r != null else ["There is no mission in the clipboard."]
	if bad.is_empty(): Recipe.keep(r)
	word = "%s is in the list." % r.name if bad.is_empty() else bad[0]
	_fill()

func _fly(text: String, def: Dictionary, sub := "") -> void:
	var boss := Dev.boss_time(def) > 0.0
	_row(text, _out.bind(func(): Dev.fly(def)), sub, "BOSS" if boss else "")

func _back() -> void: _row("BACK", _to.bind("main"), "", "", Ui.GOLD)

# ---------- ways out ----------
func _out(cb: Callable) -> void:
	get_tree().paused = false
	cb.call()

## The mission as it was signed: m.def has been worked on since.
func _whole() -> Dictionary:
	var def: Dictionary = Game.args.get("mission", m.def)
	return def.get("whole", def)

func _again(boss: bool) -> void:
	var def := _whole()
	_out(func(): Game.goto("mission", {"mission": Dev.cut(def) if boss else def}))

func _home() -> void:
	Game.p.flags.landed = Game.p.loc
	Game.goto("base")

func close() -> void:
	if is_queued_for_deletion(): return
	queue_free()
	if back and is_instance_valid(back): Ui.grab(back)

func _draw() -> void: draw_rect(Rect2(Vector2(-900, 0), size + Vector2(1800, 0)), Color(Ui.INK, 0.8))

func _unhandled_input(e: InputEvent) -> void:
	for a in Pad.MENU:
		if e.is_action_pressed(a):
			get_viewport().set_input_as_handled()
			if a in ["ui_cancel", "pause"]:
				Sfx.play("ui_back")
				if page == "main": close()
				else: _to("kinds" if page.begins_with("parts_") else "main")
			return

## F12: into the lab from the title, the menu of the lab everywhere else.
static func key() -> void:
	var s := Game.screen
	if s is Mission:
		if Dev.on() and s.pause_ui == null and s.state in ["play", "intro"]:
			s.pause()
			open(s.pause_ui.root, s)
	elif s is UiScreen and not s.leaving:
		if s.stage.get_children().any(func(c): return c is UiModal or c is UiOptions or c is UiHandbook or c is UiCredits or c is UiNotes or c is UiDev): return
		if s.scene_file_path == "" and s.get_script().resource_path == Game.SCREENS.title: enter(s)
		elif Dev.on() and s.get_script().resource_path == Game.SCREENS.base: open(s.stage)

static func enter(s: UiScreen) -> void: s.leave_by(func():
	Dev.enter()
	Game.goto("base", {"lab": true}))
