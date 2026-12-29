extends UiScreen
## Title: logo, three save slots, options, quit.
static var first_slot := 0       ## tests use other files than the player's
static var can_quit := true
const DIFF_TEXT := {"easy": "Fewer bullets, thinner walls, slightly less pay. Coffee is your job.", "normal": "The intended amount of being shot at.", "hard": "They have more of everything. So does your tombstone."}
var cards := []
var ship: UiModel
var t := 0.0
var logo: UiPanel
var update: UiBtn           ## "UPDATE 0.49", only while there is one

func _init() -> void: music = "title"

func backdrop() -> void: UiBackdrop.make(self, "title")

func build() -> void:
	Ui.apply_window()
	cards.clear()
	update = null
	logo = UiPanel.make(stage, Rect2(0, H * 0.04, W, 480), Ui.CYAN, _logo, {"frame": false, "live": true})
	ship = UiModel.make(stage, Rect2(1180, H * 0.02, 760, 620))
	ship.fly = true
	var last := _last_pilot()
	ship.show_model(DB.item("ships", last[0]).model, {}, last[1])
	var y := H - 60.0 - 118.0 - 300.0
	for i in 3:
		var b := UiBtn.at(stage, Rect2(70 + i * 600, y, 580, 270), "", _pick.bind(i), {"on_alt": _ask_delete.bind(i), "accent": [Ui.CYAN, Ui.PINK, Ui.GOLD][i], "on_focus": func(): _prompt(i)})
		var d := Game.peek_slot(first_slot + i)
		b.painter = _card.bind(i, d)
		cards.append(b)
		Ui.pop(b, 0.1 + i * 0.07)
	UiPanel.make(stage, Rect2(W - 330, 14, 300, 40), Ui.DIM, func(c): Ui.text(c, Vector2(0, 4), "VERSION %s%s" % [ProjectSettings.get_setting("application/config/version", "?"), ", DEV" if UiFeedback.ON else ""], 26, Ui.DIM, {"title": true, "w": 300.0, "al": 2}), {"frame": false})
	var low := []
	for q in [["OPTIONS", show_options, Ui.CYAN], ["STORY", _story, Ui.GOLD], ["RESIGN", _quit, Ui.RED]]:
		low.append(UiBtn.at(stage, Rect2(150 + low.size() * 600, y + 292, 420, 84), q[0], q[1], {"center": true, "font_size": 40, "accent": q[2], "on_focus": func(): _prompt(-1)}))
	for i in 3:
		cards[i].focus_neighbor_left = cards[i].get_path_to(cards[(i + 2) % 3])
		cards[i].focus_neighbor_right = cards[i].get_path_to(cards[(i + 1) % 3])
		var dn: Control = low[i]
		cards[i].focus_neighbor_bottom = cards[i].get_path_to(dn)
		cards[i].focus_neighbor_top = cards[i].get_path_to(dn)
	for i in 3:
		low[i].focus_neighbor_left = low[i].get_path_to(low[(i + 2) % 3])
		low[i].focus_neighbor_right = low[i].get_path_to(low[(i + 1) % 3])
		var up: Control = cards[i]
		low[i].focus_neighbor_top = low[i].get_path_to(up)
		low[i].focus_neighbor_bottom = low[i].get_path_to(up)
	var lab := UiBtn.at(stage, Rect2(W - 330, 60, 286, 58), "TEST LAB", func(): UiDev.enter(self), {"center": true, "accent": Ui.GREEN, "font_size": 28, "on_focus": func(): _prompt(-1)})
	var who := UiBtn.at(stage, Rect2(W - 330, 126, 286, 58), "CREDITS", func(): UiCredits.open(stage), {"center": true, "accent": Ui.GOLD, "font_size": 28, "on_focus": func(): _prompt(-1)})
	var low_one := UiBtn.at(stage, Rect2(W - 330, 192, 286, 58), "ORIENTATION", func(): leave("mission", {"mission": School.def(), "back": ["title", {}]}), {"center": true, "accent": Ui.CYAN, "font_size": 28, "on_focus": func(): _prompt(-1)})
	var side := [lab, who, low_one]
	if UiFeedback.ON:
		var n := Notebook.count()
		low_one = UiBtn.at(stage, Rect2(W - 330, 258, 286, 58), "MY NOTES (%d)" % n if n > 0 else "MY NOTES", func(): UiNotes.open(stage), {"center": true, "accent": Ui.PINK, "font_size": 28, "on_focus": func(): _prompt(-1)})
		side.append(low_one)
	if Updater.me:          # last in the row: while it is hidden the focus steps over it
		low_one = UiBtn.at(stage, Rect2(W - 330, 60 + side.size() * 66, 286, 58), "", _update, {"center": true, "accent": Ui.GREEN, "font_size": 24, "on_focus": func(): _prompt(-1)})
		update = low_one
		update.hide()
		side.append(low_one)
	for b in side: for d in ["left", "right", "top", "bottom"]: b.set("focus_neighbor_" + d, b.get_path_to(cards[2]))
	for i in side.size() - 1:
		side[i].focus_neighbor_bottom = side[i].get_path_to(side[i + 1])
		side[i + 1].focus_neighbor_top = side[i + 1].get_path_to(side[i])
	cards[2].focus_neighbor_top = cards[2].get_path_to(low_one)
	var newest := 0
	var when := -1
	for i in 3:
		var f := Game.save_path(first_slot + i)
		if FileAccess.file_exists(f) and FileAccess.get_modified_time(f) > when:
			when = FileAccess.get_modified_time(f)
			newest = i
	Ui.grab.call_deferred(cards[newest])

## Scenes seen in any of the files; the intro always.
func _story() -> void:
	var ids := ["intro"]
	for i in 3:
		for id in load("res://ui/tale.gd").seen(Game.peek_slot(first_slot + i)):
			if not id in ids: ids.append(id)
	if ids.size() == 1: leave("tale", {"tale": "intro", "to": "title"})
	else: UiModal.ask(stage, "WATCH AGAIN", "Memories are free. Copies are not.", DB.all("tales").filter(func(q): return q.id in ids).map(func(q): return [q.name, func(): leave("tale", {"tale": q.id, "to": "title"})]), Ui.GOLD)

## Nobody at the controls: the intro runs by itself, like a demo in a shop window.
func _process(dt: float) -> void:
	t += dt
	_show_update()
	if t > 45.0 and not leaving and stage.get_children().all(func(c): return not c is UiModal and not c is UiOptions and not c is UiCredits and not c is UiNotes): leave("tale", {"tale": "intro", "to": "title"})

## The button follows core/updater.gd; the question comes by itself once, when nothing else is open.
func _show_update() -> void:
	var u := Updater.me
	if update == null or u == null: return
	var s: String = {"offer": "UPDATE %s" % u.news.get("version", ""), "loading": "UPDATE: %d%%" % u.percent(), "ready": "RESTART TO UPDATE", "failed": "UPDATE FAILED"}.get(u.state, "")
	if s != update.title:
		update.title = s
		update.accent = Ui.RED if u.state == "failed" else Ui.GREEN
		update.visible = s != ""
		update.queue_redraw()
	if u.asks() and not leaving and stage.get_children().all(func(c): return not c is UiModal and not c is UiOptions and not c is UiCredits and not c is UiNotes and not c.has_meta("hold")): _update()

func _update() -> void:
	var u := Updater.me
	u.asked = true
	var since := Time.get_ticks_msec()
	var sure := func(f: Callable) -> Callable: return func():          # a key meant for the menu is no answer
		if Time.get_ticks_msec() - since > 600: f.call()
		else: _update.call_deferred()
	var page := ["OPEN THE DOWNLOAD PAGE", sure.call(func(): OS.shell_open(Updater.site)), {"accent": Ui.GREEN}]
	var no := ["NOT NOW", sure.call(u.not_now)]
	var facts := "You have %s. Your files and settings stay." % Updater.mine()
	match u.state:
		"offer":
			var go := ["UPDATE (%d MB)" % u.megabytes(), sure.call(u.start), {"accent": Ui.GREEN}]
			UiModal.ask(stage, "VERSION %s IS OUT" % u.news.version, "What we broke last time is fixed. Probably.\n\n%s %s" % [facts, "It is fetched while you play." if u.can_swap() else "This copy cannot replace itself: fetch the new one from the download page."], [go if u.can_swap() else page, no], Ui.GREEN).on_cancel = u.not_now
		"ready": UiModal.ask(stage, "RESTART TO UPDATE?", "Version %s is here. The game closes and comes back as the new one. %s" % [u.news.version, facts], [["RESTART NOW", u.restart, {"accent": Ui.GREEN}], ["LATER", Callable()]], Ui.GREEN)
		"failed": UiModal.ask(stage, "THE UPDATE FAILED", "This version still works, as far as it ever did.\n\nNo internet, or no room on the disk? Try again, or fetch it from the download page.", [["TRY AGAIN", u.start, {"accent": Ui.GREEN}], page, ["NOT NOW", Callable()]], Ui.RED)

func _input(e: InputEvent) -> void:
	super(e)
	if not e is InputEventJoypadMotion or absf(e.axis_value) > 0.4: t = 0.0

## Ship and paint of the last file in use.
func _last_pilot() -> Array:
	var id := "sparrow"
	var paint := "factory"
	for i in 3:
		var d := Game.peek_slot(first_slot + i)
		if d.has("ship") and DB.has("ships", d.ship):
			id = d.ship
			paint = str(d.get("flags", {}).get("paint", "factory"))
	return [id, paint if DB.has("paints", paint) else "factory"]

func _prompt(i: int) -> void:
	var a := [["move", "Choose"], ["ui_accept", "OK"]]
	if i >= 0:
		var has := not Game.peek_slot(first_slot + i).is_empty()
		a[1][1] = "Continue" if has else "Sign up"
		if has: a.append(["alt", "Shred this file"])
	prompts(a)

func _logo(c: UiPanel) -> void:
	var f := Ui.title_font()
	var rows := [["FINAL", 210, Vector2(330, -10), Ui.TEXT, Ui.CYAN], ["INVOICE", 270, Vector2(250, 165), Ui.GOLD, Ui.PINK]]
	for r in rows:
		var p: Vector2 = r[2] + Vector2(0, f.get_ascent(r[1]) + sin(c.t * 1.4) * 4.0)
		c.draw_string_outline(f, p, r[0], 0, -1, r[1], 74, Color(r[4], 0.10))
		c.draw_string_outline(f, p, r[0], 0, -1, r[1], 58, Color(r[4], 0.18))
		for k in 7: c.draw_string_outline(f, p + Vector2(2.4, 3.0) * k, r[0], 0, -1, r[1], 34, Ui.INK)
		c.draw_string_outline(f, p, r[0], 0, -1, r[1], 40, r[4])
		c.draw_string_outline(f, p, r[0], 0, -1, r[1], 28, Ui.INK)
		c.draw_string(f, p, r[0], 0, -1, r[1], r[3])
	c.draw_set_transform(Vector2(1080, 90), -0.13, Vector2.ONE)
	var q := Ui.quad(Rect2(-150, -44, 330, 92), 0.0, 3.0, 5)
	c.draw_colored_polygon(q, Color(Ui.INK, 0.7))
	c.draw_polyline(Ui.closed(q), Ui.RED, 7.0, true)
	Ui.text(c, Vector2(-150, -40), "OVERDUE", 68, Ui.RED, {"title": true, "w": 330.0, "al": 1})
	c.draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
	Ui.text(c, Vector2(262, 452), "Payment is due on impact.", 34, Ui.TEXT, {"ink": 10})

func _card(b: UiBtn, _heat: float, ink: Color, i: int, d: Dictionary) -> void:
	var hot := b.heat > 0.5
	Ui.text(b, Vector2(36, 18), "FILE %d" % (i + 1), 28, ink if hot else b.accent, {"title": true})
	if d.is_empty():
		Ui.text(b, Vector2(0, 78), "NEW HIRE", 72, ink, {"title": true, "w": b.size.x - 10, "al": 1})
		Ui.text(b, Vector2(0, 172), "No experience. No survivors. No problem.", 25, ink if hot else Ui.DIM, {"w": b.size.x - 10, "al": 1})
		return
	var st: Dictionary = d.get("stats", {})
	var loc: Dictionary = DB.item("locations", d.loc) if DB.has("locations", d.loc) else {"name": "?"}
	var sh: Dictionary = DB.item("ships", d.ship) if DB.has("ships", d.ship) else {"name": "?"}
	Ui.text(b, Vector2(b.size.x - 316, 20), Game.DIFF.get(d.get("difficulty", "normal"), Game.DIFF.normal).name, 24, ink if hot else Ui.DIM, {"w": 270.0, "al": 2})
	Ui.text(b, Vector2(32, 54), Ui.cr(int(d.credits)), 66, ink if hot else Ui.GOLD, {"title": true})
	Ui.text(b, Vector2(32, 138), "%s, day %d" % [loc.name, int(d.day)], 28, ink, {"title": true, "w": 510.0})
	Ui.text(b, Vector2(32, 176), "Flying: %s" % sh.name, 25, ink if hot else Ui.DIM)
	Ui.text(b, Vector2(32, 208), "%s wrecks, %d deaths" % [Ui.num(int(st.get("kills", 0))), int(st.get("deaths", 0))], 25, ink if hot else Ui.DIM)
	for r in 4:
		var id: String = ["earth", "moon", "mars", "ledger"][r]
		var open: bool = id in d.get("regions", [])
		b.draw_circle(Vector2(410 + r * 36, 222), 14, Ui.INK, true, -1.0, true)
		b.draw_circle(Vector2(410 + r * 36, 222), 10, Ui.col_of(DB.item("regions", id)) if open else Color("3a3464"), true, -1.0, true)

func _pick(i: int) -> void:
	if Game.peek_slot(first_slot + i).is_empty():
		var opts := []
		for k in ["easy", "normal", "hard"]:
			opts.append([Game.DIFF[k].name, _begin.bind(i, k), {"sub": DIFF_TEXT[k], "h": 104.0, "font_size": 40, "accent": {"easy": Ui.GREEN, "normal": Ui.CYAN, "hard": Ui.RED}[k]}])
		UiModal.ask(stage, "CHOOSE YOUR POSITION", "All positions report to the same grave.", opts, Ui.CYAN, 1, 1040.0)
	elif Game.load_slot(first_slot + i): leave("base")

func _begin(i: int, k: String) -> void:
	UiModal.ask(stage, "ORIENTATION?", "A short flying lesson. Nobody dies, nothing is paid, and Dolores talks.", [["SHOW ME HOW", _hire.bind(i, k, true), {"accent": Ui.GREEN}], ["I KNOW WHERE THE TRIGGER IS", _hire.bind(i, k, false)]], Ui.GOLD, 1 if Game.settings.get("trained", false) else 0)

func _hire(i: int, k: String, lesson: bool) -> void:
	Game.start_new(first_slot + i, k)
	leave("tale", {"tale": "intro", "to": "mission", "args": {"mission": School.def(), "back": ["base", {}]}} if lesson else {"tale": "intro", "to": "base"})

func _ask_delete(i: int) -> void:
	if Game.peek_slot(first_slot + i).is_empty(): return
	UiModal.ask(stage, "SHRED FILE %d?" % (i + 1), "Every ship, gun and unpaid debt in it will be gone. The debts will find you anyway.", [["KEEP IT", Callable()], ["SHRED IT", func():
		DirAccess.remove_absolute(ProjectSettings.globalize_path(Game.save_path(first_slot + i)))
		Sfx.play("glitch")
		_rebuild(), {"accent": Ui.RED}]], Ui.RED)

func show_options() -> void: UiOptions.open(stage)

func _quit() -> void:
	UiModal.ask(stage, "RESIGN?", "Your two weeks' notice has been declined.", [["STAY EMPLOYED", Callable()], ["QUIT TO DESKTOP", func(): if can_quit: get_tree().quit(), {"accent": Ui.RED}]], Ui.RED)

func on_cancel() -> void: _quit()

func refocus() -> void: Ui.grab(cards[0])
