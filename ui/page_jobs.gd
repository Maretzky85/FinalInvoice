extends UiPage
## Story mission + contracts of the day.
var list: UiList
var info: UiPanel
var jobs := []
var sel := {}
const KIND := {"patrol": ["ship", "PATROL"], "hunt": ["skull", "BOUNTY"], "raze": ["special", "DEMOLITION"], "courier": ["crate", "DELIVERY"], "story": ["star", "STORY"]}
const WHO := {"patrol": "handler", "hunt": "accounts", "raze": "accounts", "courier": "handler"}

func open() -> void:
	list = UiList.make(self, Rect2(0, 0, 860, size.y))
	info = UiPanel.make(self, Rect2(890, 10, size.x - 890, size.y - 16), Ui.CYAN, _draw_info)
	var story := Game.next_story(base.loc.region)
	if not story.is_empty():
		list.heading("THE MAIN BILL", Ui.GOLD, "This one moves the story. Try to look surprised.")
		_row(story, true)
	else:
		var far := UiEcon.story_target()
		if not far.is_empty():
			list.heading("THE MAIN BILL", Ui.GOLD)
			var b := UiBtn.make(str(far.name).to_upper(), func(): base.leave("map"), {"h": 104.0, "sub": "Waiting at: %s. Open the star map." % str(DB.item("regions", far.region).name).capitalize(), "icon": "arrow", "accent": Ui.GOLD, "font_size": 38})
			b.focus_entered.connect(func(): _select(far))
			list.row("far", b)
	list.heading("TODAY'S CONTRACTS", Ui.PINK, "New ones after every flight or job.")
	for m in (Game.contracts() if DB.has("pools", base.loc.region) else []): _row(m, false)
	for m in Game.story(base.loc.region):
		if m.id in Game.p.done and list.rows.size() < 12:
			if list.keys.find("again") < 0: list.heading("ALREADY PAID", Ui.DIM, "Do it again for 40% of the fee.")
			_row(m, false, "again" if list.keys.find("again") < 0 else str(m.id))
	list.done()
	base.prompts([["move", "Choose"], ["ui_accept", "Take the job"], ["tabs", "Switch tab"], ["ui_cancel", "Dock"]])

func _row(m: Dictionary, story: bool, key := "") -> void:
	var kind: String = "story" if m.get("story", false) else str(m.get("kind", "patrol"))
	var b := UiBtn.make("", func(): _go(m), {"h": 118.0 if story else 98.0, "accent": Ui.GOLD if story else (Ui.DIM if m.id in Game.p.done else Ui.PINK), "snd": "go"})
	b.painter = func(c: UiBtn, heat: float, ink: Color):
		var hot := heat > 0.5
		Ui.icon(c, KIND[kind][0], Vector2(52, c.size.y * 0.5 - 2), 25, c.accent if not hot else Ui.TEXT)
		Ui.text(c, Vector2(98, c.size.y * 0.5 - 42), str(m.name).to_upper(), 38 if story else 34, ink, {"title": true, "w": 470.0})
		Ui.text(c, Vector2(98, c.size.y * 0.5 + 4), KIND[kind][1], 24, ink if hot else Ui.DIM)
		for i in 5:
			if i < danger(m): Ui.icon(c, "skull", Vector2(290 + i * 32, c.size.y * 0.5 + 18), 12, Ui.RED if not hot else Ui.TEXT)
			else: c.draw_circle(Vector2(290 + i * 32, c.size.y * 0.5 + 18), 4, Color(ink, 0.35))
		Ui.text(c, Vector2(c.size.x - 270, c.size.y * 0.5 - 27), Ui.cr(fee(m)), 38, ink if hot else Ui.GOLD, {"title": true, "w": 235.0, "al": 2})
	b.focus_entered.connect(func(): _select(m))
	list.row(key if key != "" else str(m.id), b)

static func fee(m: Dictionary) -> int:
	return int(float(m.get("reward", 0)) * float(Game.diff().pay) * (0.4 if m.id in Game.p.done else 1.0))

static func danger(m: Dictionary) -> int:
	if m.has("danger"): return int(m.danger)
	return 5 if m.has("unlocks") else clampi(1 + int(m.get("order", 1)) % 10 / 2, 1, 4)

func _select(m: Dictionary) -> void:
	sel = m
	info.edge = Ui.GOLD if m.get("story", false) else Ui.PINK
	info.queue_redraw()
	var who: String = WHO.get(m.get("kind", ""), "accounts")
	if m.has("brief") and m.brief.size() > 0: who = m.brief[0].get("who", "accounts")
	if info.get_child_count() == 0: UiPortrait.make(info, Rect2(32, 30, 230, 230), who)
	elif info.get_child(0).who != who: info.get_child(0).set_who(who)
	info.get_child(0).talk(1.6)

func _draw_info(c: Control) -> void:
	if sel.is_empty(): return
	var w := c.size.x
	var story: bool = sel.get("story", false)
	Ui.text(c, Vector2(290, 30), str(sel.name).to_upper(), 56, c.edge, {"title": true, "w": w - 330.0})
	var text: String = sel.get("text", "")
	if text == "" and sel.has("brief") and sel.brief.size() > 0: text = sel.brief[0].text
	Ui.para(c, Vector2(290, 104), text, w - 340.0, 30)
	var y := 300.0
	var rows := [["CLIENT", "Accounts" if story else "Someone with a grudge"], ["WHERE", str(DB.item("regions", sel.region).name).capitalize()]]
	if sel.has("deliver"): rows.append(["YOU END UP AT", str(DB.item("locations", sel.deliver).name).capitalize()])
	rows.append(["DANGER", ["", "A formality", "Some shouting", "Bring a will", "Closed casket", "Accounts apologises in advance"][clampi(danger(sel), 1, 5)]])
	rows.append(["FEE", Ui.cr(fee(sel)) + ", plus wreckage"])
	if story and sel.id in Game.p.done: rows.append(["NOTE", "Done before. Pays 40%."])
	for r in rows:
		Ui.text(c, Vector2(40, y), r[0], 28, Ui.DIM, {"title": true})
		Ui.text(c, Vector2(290, y), r[1], 30, Ui.GOLD if r[0] == "FEE" else Ui.TEXT, {"w": w - 330.0})
		c.draw_line(Vector2(40, y + 44), Vector2(w - 44, y + 44), Color(c.edge, 0.25), 2.0)
		y += 54.0
	var b := UiEcon.budget()
	var sh = Game.p.loadout.shield
	if y < c.size.y - 120.0:
		Ui.text(c, Vector2(40, y), "YOU BRING", 28, Ui.DIM, {"title": true})
		var mine := "%s, %s DPS" % [DB.item("ships", Game.p.ship).name, Ui.num(int(b.dps))]
		if sh != null: mine += ", %s shield" % Ui.dec(float(Arms.stats(sh.id, int(sh.lvl)).cap))
		Ui.text(c, Vector2(290, y), mine, 30, Ui.CYAN, {"w": w - 330.0})
		y += 54.0
	if b.draw > b.power * 1.02 and y < c.size.y - 60.0:
		Ui.icon(c, "energy", Vector2(56, c.size.y - 44), 18, Ui.ORANGE)
		Ui.text(c, Vector2(86, c.size.y - 60), "Your guns want more power than you make. See the outfitter.", 26, Ui.ORANGE, {"w": w - 130.0})

func _go(m: Dictionary) -> void:
	Game.save()
	base.leave_by(func(): Game.start_mission(m))

func grab() -> void: list.grab()
