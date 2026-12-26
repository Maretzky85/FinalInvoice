extends UiPage
## Story mission, contracts of the day with their riders, and the special jobs (the Endless Shift, the gold envelope).
var list: UiList
var info: UiPanel
var jobs := []
var sel := {}
const KIND := {"patrol": ["ship", "PATROL"], "hunt": ["skull", "REPO JOB"], "bounty": ["star", "BOUNTY"], "newyear": ["star", "NEW GAME +"], "raze": ["special", "DEMOLITION"], "courier": ["crate", "DELIVERY"], "story": ["star", "STORY"],
	"escort": ["shield", "ESCORT"], "salvage": ["crate", "SALVAGE"], "duel": ["front", "DUEL"], "chase": ["arrow", "TRAIN ROBBERY"], "overtime": ["energy", "ENDLESS"], "founder": ["coin", "INVITATION"], "sealed": ["lock", "SEALED ENVELOPE"]}
const WHO := {"patrol": "handler", "hunt": "accounts", "raze": "accounts", "courier": "handler", "escort": "skipper", "salvage": "handler", "chase": "accounts", "overtime": "accounts", "founder": "founder", "sealed": "variance"}

func open() -> void:
	list = UiList.make(self, Rect2(0, 0, 860, size.y))
	info = UiPanel.make(self, Rect2(890, 10, size.x - 890, size.y - 16), Ui.CYAN, _draw_info)
	var story := Game.next_story(base.loc.region)
	if not story.is_empty():
		list.heading("THE MAIN BILL" + ("" if Game.year() == 0 else ", YEAR %d" % (Game.year() + 1)), Ui.GOLD, "This one moves the story. Try to look surprised.")
		_row(story, true)
	else:
		var far := UiEcon.story_target()
		if not far.is_empty():
			list.heading("THE MAIN BILL", Ui.GOLD)
			var b := UiBtn.make(str(far.name).to_upper(), func(): base.leave("map", {"fly": Systems.story_stop()}), {"h": 104.0, "sub": "Waiting at: %s. Fly there." % str(DB.item("regions", far.region).name).capitalize(), "icon": "arrow", "accent": Ui.GOLD, "font_size": 38})
			b.focus_entered.connect(func(): _select(far))
			list.row("far", b)
	var envelope := Contracts.founder_state() if base.loc.id == Contracts.FOUNDER_AT else ""
	var extra := Contracts.specials(base.loc)
	if not extra.is_empty() and extra[0].kind == "founder":
		list.heading("BY INVITATION ONLY", Ui.GOLD, "Dress code: armour.")
		_row(extra.pop_front(), false)
	list.heading("TODAY'S CONTRACTS", Ui.PINK, "New ones after every flight or job.")
	for m in (Game.contracts() if DB.has("pools", base.loc.region) else []): _row(m, false)
	list.heading("BOUNTY BOARD", Ui.GOLD, "They count in every job. Paid in parts.")
	for b in Bounties.board(): _row(Bounties.as_job(b), false)
	if not extra.is_empty():
		list.heading("NO END IN SIGHT", Ui.CYAN, "Keep everything you earn. Except the time.")
		for m in extra: _row(m, false)
	if envelope == "hint":
		list.heading("LOST PROPERTY", Ui.DIM, "Lady Variance is holding something for somebody.")
		_row({"id": "sealed", "kind": "sealed", "region": "moon", "name": "A Gold Envelope", "reward": 0, "danger": 0,
			"text": "Heavy paper, real gold edge. On the front, in ink that costs more than you: \"For the one who signs often and never stops for breath.\" The wax seal has two little dials."}, false)
	for m in Game.story(base.loc.region):
		if m.id in Game.p.done and list.rows.size() < 14:
			if list.keys.find("again") < 0: list.heading("ALREADY PAID", Ui.DIM, "Do it again for 40% of the fee.")
			_row(m, false, "again" if list.keys.find("again") < 0 else str(m.id))
	list.done()
	_prompts("")

func _prompts(kind: String) -> void:
	var what: String = {"bounty": "Swap for another one", "newyear": "Read the contract", "sealed": "Look at it"}.get(kind, "Take the job")
	base.prompts([["move", "Choose"], ["ui_accept", what], ["tabs", "Switch tab"], ["ui_cancel", "Dock"]])

static func special(m: Dictionary) -> bool: return m.get("kind", "") in ["overtime", "founder", "sealed", "bounty", "newyear"]

func _row(m: Dictionary, story: bool, key := "") -> void:
	var kind: String = "story" if m.get("story", false) else str(m.get("kind", "patrol"))
	var look: Array = KIND.get(kind, ["ship", kind.to_upper()])
	var acc := Ui.GOLD if story or kind in ["founder", "bounty", "newyear"] else (Ui.CYAN if kind == "overtime" else (Ui.DIM if m.id in Game.p.done or kind == "sealed" else Ui.PINK))
	var b := UiBtn.make("", func(): _go(m), {"h": 118.0 if story else 98.0, "accent": acc, "snd": "go", "dull": kind == "sealed"})
	var riders: Array = m.get("riders", []).map(func(id): return DB.item("riders", id))
	b.painter = func(c: UiBtn, heat: float, ink: Color):
		var hot := heat > 0.5
		var mid := c.size.y * 0.5
		Ui.icon(c, look[0], Vector2(52, mid - 2), 25, c.accent if not hot else Ui.TEXT)
		Ui.text(c, Vector2(98, mid - 42), str(m.name).to_upper(), 38 if story else 34, ink, {"title": true, "w": 470.0})
		var x := maxf(262.0, 124.0 + Ui.text(c, Vector2(98, mid + 4), look[1], 24, ink if hot else Ui.DIM))
		for i in (5 if danger(m) > 0 else 0):
			if i < danger(m): Ui.icon(c, "skull", Vector2(x + 12 + i * 28, mid + 18), 11, Ui.RED if not hot else Ui.TEXT)
			else: c.draw_circle(Vector2(x + 12 + i * 28, mid + 18), 4, Color(ink, 0.35))
		var small := not riders.is_empty() or m.has("part")
		if kind == "overtime":
			var t := int(m.records.get("time", 0))
			Ui.text(c, Vector2(c.size.x - 270, mid - 27), "BEST %d:%02d" % [t / 60, t % 60] if t > 0 else "NO RECORD", 32, ink if hot else Ui.CYAN, {"title": true, "w": 235.0, "al": 2})
		elif kind == "bounty":
			var n := int(DB.item("bounties", m.bounty.id).n)
			Ui.text(c, Vector2(c.size.x - 270, mid - 42), "%d / %d" % [mini(int(m.bounty.have), n), n], 36, ink if hot else Ui.GOLD, {"title": true, "w": 235.0, "al": 2})
		elif not kind in ["sealed", "newyear"]: Ui.text(c, Vector2(c.size.x - 270, mid - (42 if small else 27)), Ui.cr(fee(m)), 38, ink if hot else Ui.GREEN, {"title": true, "w": 235.0, "al": 2})
		if small:       # fine print: one tag per rider, one for a part
			var y := mid + 10.0
			var rx := c.size.x - 36.0
			if m.has("part"):
				Ui.icon(c, DB.part(m.part.id).slot, Vector2(rx - 14, y + 10), 13, ink if hot else UiEcon.part_color(m.part))
				rx -= 34.0
			for r in riders:
				var s := "+%d%%" % int(round(float(r.pay) * 100.0))
				var w := Ui.title_font().get_string_size(s, 0, -1, 22).x + 16.0
				rx -= w
				c.draw_rect(Rect2(rx, y - 2, w, 26), Ui.INK)
				c.draw_rect(Rect2(rx + 2, y, w - 4, 22), Color(r.color))
				Ui.text(c, Vector2(rx + 8, y - 4), s, 22, Ui.INK, {"title": true})
				rx -= 6.0
	b.focus_entered.connect(func(): _select(m))
	list.row(key if key != "" else str(m.id), b)

## What the job pays if everything goes well, riders included.
static func fee(m: Dictionary) -> int:
	return int(float(m.get("reward", 0)) * Contracts.year_pay(m) * float(Game.diff().pay) * (0.4 if m.id in Game.p.done else 1.0) * (1.0 + Contracts.rider_pay(m)))

static func danger(m: Dictionary) -> int:
	if m.has("danger"): return int(m.danger)
	return 5 if m.has("unlocks") else clampi(1 + int(m.get("order", 1)) % 10 / 2, 1, 4)

func _select(m: Dictionary) -> void:
	sel = m
	var kind: String = m.get("kind", "")
	info.edge = Ui.GOLD if m.get("story", false) or kind in ["founder", "bounty", "newyear"] else (Ui.CYAN if kind in ["overtime", "sealed"] else Ui.PINK)
	info.queue_redraw()
	_prompts(kind)
	var who: String = WHO.get(kind, "accounts")
	if kind == "duel": who = DB.item("bosses", Contracts.RIVALS[m.region]).who
	if m.has("brief") and m.brief.size() > 0: who = m.brief[0].get("who", "accounts")
	if info.get_child_count() == 0: UiPortrait.make(info, Rect2(32, 30, 230, 230), who)
	elif info.get_child(0).who != who: info.get_child(0).set_who(who)
	info.get_child(0).talk(1.6)

func _draw_info(c: Control) -> void:
	if sel.is_empty(): return
	var w := c.size.x
	var story: bool = sel.get("story", false)
	var kind: String = sel.get("kind", "")
	Ui.text(c, Vector2(290, 24), str(sel.name).to_upper(), 52, c.edge, {"title": true, "w": w - 330.0})
	var text: String = sel.get("text", "")
	if text == "" and sel.has("brief") and sel.brief.size() > 0: text = sel.brief[0].text
	var fs := 30
	while fs > 22 and Ui.para_h(text, w - 340.0, fs) > 176.0: fs -= 2
	Ui.para(c, Vector2(290, 92), text, w - 340.0, fs)
	var y := 282.0
	var rows := []
	if story or kind == "": rows = [["CLIENT", "Accounts" if story else "Someone with a grudge", Ui.TEXT], ["WHERE", str(DB.item("regions", sel.region).name).capitalize(), Ui.TEXT]]
	elif not special(sel):
		var st := Corps.stakes(sel)
		if st.is_empty(): rows.append(["CLIENT", "Someone with a grudge", Ui.TEXT])
		else: rows.append(["CLIENT", "%s  (+%d, %s -%d)" % [str(DB.item("corps", st.client).name).capitalize(), st.gain, str(DB.item("corps", st.rival).short).capitalize(), st.loss], Color(DB.item("corps", st.client).color)])
	if sel.has("goal"): rows.append(["GOAL", sel.goal, Ui.TEXT])
	if sel.has("deliver"): rows.append(["YOU END UP AT", str(DB.item("locations", sel.deliver).name).capitalize(), Ui.TEXT])
	if danger(sel) > 0: rows.append(["DANGER", ["", "A formality", "Some shouting", "Bring a will", "Closed casket", "Accounts apologises in advance"][clampi(danger(sel), 1, 5)], Ui.TEXT])
	match kind:
		"overtime":
			var q: Dictionary = sel.records
			var t := int(q.get("time", 0))
			rows.append(["LONGEST SHIFT", "%d:%02d" % [t / 60, t % 60] if t > 0 else "Not yet recorded", Ui.CYAN])
			if t > 0:
				rows.append(["MOST WRECKS", Ui.num(int(q.kills)), Ui.CYAN])
				rows.append(["MOST MONEY", Ui.cr(int(q.money)), Ui.GREEN])
				rows.append(["SHIFTS WORKED", "%d, all of them your last" % int(q.runs), Ui.TEXT])
			rows.append(["FEE", "None. You keep the wreckage.", Ui.GOLD])
		"bounty":
			var d: Dictionary = DB.item("bounties", sel.bounty.id)
			rows.append(["SO FAR", "%d of %d%s" % [mini(int(sel.bounty.have), int(d.n)), int(d.n), ", best try" if d.get("once", false) else ""], Ui.GOLD])
			rows.append(["COUNTS IN", "Every job you come home from", Ui.TEXT])
			rows.append(["NOT YOURS?", "Enter swaps it for another one, once a day" if Bounties.can_swap() else "Already swapped one today", Ui.TEXT if Bounties.can_swap() else Ui.DIM])
			rows.append(["PAID WITH", "This part:", Ui.GREEN])
		"newyear":
			rows.append(["YOU KEEP", "Ships, guns, money, cargo, friends", Ui.GREEN])
			rows.append(["YOU LOSE", "The way to the other systems: you unlock them again", Ui.RED])
			rows.append(["ENEMIES", "As strong as you are, and they pay like at the Ledger", Ui.TEXT])
			rows.append(["LOOT", "Rare finds are likelier every year", Ui.GOLD])
		"sealed":
			var names := ["SIGNATURES", "ONE BREATH"]
			for n in Contracts.founder_needs(): rows.append([names.pop_front(), "%d of %d" % [mini(n[1], n[2]), n[2]], Ui.GREEN if n[1] >= n[2] else Ui.GOLD])
		_: rows.append(["FEE", Ui.cr(fee(sel)) + (", wreckage, and a part:" if sel.has("part") else ", plus wreckage"), Ui.GREEN])
	if story and sel.id in Game.p.done: rows.append(["NOTE", "Done before. Pays 40%.", Ui.TEXT])
	for r in rows:
		Ui.text(c, Vector2(40, y), r[0], 28, Ui.DIM, {"title": true})
		var h := 34.0
		if r[0] == "GOAL": h = maxf(h, Ui.para(c, Vector2(290, y + 1), r[1], w - 330.0, 27, r[2]))
		else: Ui.text(c, Vector2(290, y), r[1], 30, r[2], {"w": w - 330.0})
		c.draw_line(Vector2(40, y + h + 8), Vector2(w - 44, y + h + 8), Color(c.edge, 0.25), 2.0)
		y += h + 16.0
	if sel.has("part") and y < c.size.y - 60.0:
		var k := UiEcon.part_color(sel.part)
		Ui.icon(c, DB.part(sel.part.id).slot, Vector2(312, y + 17), 16, k)
		Ui.text(c, Vector2(340, y - 2), "%s, level %d" % [Arms.title(sel.part).to_upper(), int(sel.part.lvl)], 32, k, {"title": true, "w": w - 380.0})
		Ui.text(c, Vector2(340, y + 34), UiEcon.extras_text(sel.part), 24, Ui.TEXT, {"w": w - 380.0})
		y += 74.0
	var riders: Array = sel.get("riders", [])
	if not riders.is_empty() and y < c.size.y - 90.0:
		Ui.caption(c, Vector2(40, y + 2), "SMALL PRINT", 26, Ui.PINK, Color.WHITE)
		y += 48.0
		for id in riders:
			var r: Dictionary = DB.item("riders", id)
			var k := Color(r.color)
			c.draw_rect(Rect2(40, y + 2, 7, 60), k)
			Ui.text(c, Vector2(62, y - 4), str(r.name).to_upper(), 30, k, {"title": true, "w": w - 260.0})
			Ui.text(c, Vector2(w - 184, y - 4), "+%d%%" % int(round(float(r.pay) * 100.0)), 30, Ui.GOLD, {"title": true, "w": 140.0, "al": 2})
			Ui.text(c, Vector2(62, y + 32), r.desc, 25, Ui.TEXT, {"w": w - 110.0})
			y += 74.0
	var b := UiEcon.budget()
	var sh = Game.p.loadout.shield
	if y < c.size.y - 110.0 and kind != "sealed":
		Ui.text(c, Vector2(40, y), "YOU BRING", 28, Ui.DIM, {"title": true})
		var mine := "%s, %s DPS" % [DB.item("ships", Game.p.ship).name, Ui.num(int(b.dps))]
		if sh != null: mine += ", %s shield" % Ui.dec(float(Arms.of(sh).cap))
		Ui.text(c, Vector2(290, y), mine, 30, Ui.CYAN, {"w": w - 330.0})
		y += 54.0
	if b.draw > b.power * 1.02 and y < c.size.y - 60.0:
		Ui.icon(c, "energy", Vector2(56, c.size.y - 44), 18, Ui.ORANGE)
		Ui.text(c, Vector2(86, c.size.y - 60), "Your guns want more power than you make. See the outfitter.", 26, Ui.ORANGE, {"w": w - 130.0})

func _swap(m: Dictionary) -> void:
	var nr := Bounties.board().find(m.bounty)
	if not Bounties.swap(m.bounty.id): return
	Game.save()
	Sfx.play("ui_equip")
	base.show_tab(base.tab, true)
	base.page.list.grab("b_" + str(Bounties.board()[nr].id))

func _go(m: Dictionary) -> void:
	match m.get("kind", ""):
		"sealed": return
		"bounty":
			if not Bounties.can_swap():
				Sfx.play("ui_deny")
				base.say("One swap a day. Fly something, then ask again.")
				return
			UiModal.ask(base.stage, "SWAP THIS BOUNTY?", "%s goes, and so does its reward: %s. You get another one. One swap a day." % [m.name, Arms.title(m.part)],
				[["KEEP IT", Callable()], ["SWAP IT", _swap.bind(m)]], Ui.GOLD)
			return
		"newyear":
			UiModal.ask(base.stage, "SIGN FOR ANOTHER YEAR?", "The story starts again at Baggage Claim. You keep ships, guns and money. The other systems close until you open them again.",
				[["NOT TODAY", Callable()], ["SIGN IT", func(): base.leave_by(func(): Game.new_year(); Game.goto("base"))]], Ui.GOLD)
			return
	Game.save()
	base.leave_by(func(): Game.start_mission(m))

func grab() -> void: list.grab()
