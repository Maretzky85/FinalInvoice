extends UiScreen
## Title: logo, three save slots, options, quit.
static var first_slot := 0       ## tests use other files than the player's
static var can_quit := true
const DIFF_TEXT := {"easy": "Fewer bullets, thinner walls, slightly less pay. Coffee is your job.", "normal": "The intended amount of being shot at.", "hard": "They have more of everything. So does your tombstone."}
var cards := []
var ship: UiModel
var t := 0.0
var logo: UiPanel

func _init() -> void: music = "title"

func backdrop() -> void: UiBackdrop.make(self, "title")

func build() -> void:
	Ui.apply_window()
	cards.clear()
	logo = UiPanel.make(stage, Rect2(0, H * 0.04, W, 480), Ui.CYAN, _logo, {"frame": false, "live": true})
	ship = UiModel.make(stage, Rect2(1180, H * 0.02, 760, 620))
	ship.fly = true
	ship.show_model(_best_ship())
	var y := H - 60.0 - 118.0 - 300.0
	for i in 3:
		var b := UiBtn.at(stage, Rect2(70 + i * 600, y, 580, 270), "", _pick.bind(i), {"on_alt": _ask_delete.bind(i), "accent": [Ui.CYAN, Ui.PINK, Ui.GOLD][i], "on_focus": func(): _prompt(i)})
		var d := Game.peek_slot(first_slot + i)
		b.painter = _card.bind(i, d)
		cards.append(b)
		Ui.pop(b, 0.1 + i * 0.07)
	var low := [UiBtn.at(stage, Rect2(470, y + 292, 480, 84), "OPTIONS", show_options, {"center": true, "font_size": 40, "on_focus": func(): _prompt(-1)}),
		UiBtn.at(stage, Rect2(970, y + 292, 480, 84), "RESIGN", _quit, {"center": true, "font_size": 40, "accent": Ui.RED, "on_focus": func(): _prompt(-1)})]
	for i in 3:
		cards[i].focus_neighbor_left = cards[i].get_path_to(cards[(i + 2) % 3])
		cards[i].focus_neighbor_right = cards[i].get_path_to(cards[(i + 1) % 3])
		var dn: Control = low[0] if i < 2 else low[1]
		cards[i].focus_neighbor_bottom = cards[i].get_path_to(dn)
		cards[i].focus_neighbor_top = cards[i].get_path_to(dn)
	for i in 2:
		low[i].focus_neighbor_left = low[i].get_path_to(low[1 - i])
		low[i].focus_neighbor_right = low[i].get_path_to(low[1 - i])
		var up: Control = cards[0] if i == 0 else cards[2]
		low[i].focus_neighbor_top = low[i].get_path_to(up)
		low[i].focus_neighbor_bottom = low[i].get_path_to(up)
	var newest := 0
	var when := -1
	for i in 3:
		var f := Game.save_path(first_slot + i)
		if FileAccess.file_exists(f) and FileAccess.get_modified_time(f) > when:
			when = FileAccess.get_modified_time(f)
			newest = i
	Ui.grab.call_deferred(cards[newest])

func _best_ship() -> String:
	var id := "sparrow"
	for i in 3:
		var d := Game.peek_slot(first_slot + i)
		if d.has("ship") and DB.has("ships", d.ship): id = d.ship
	return DB.item("ships", id).get("model", "") if DB.has("ships", id) else ""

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
	Game.start_new(first_slot + i, k)
	leave("base")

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
