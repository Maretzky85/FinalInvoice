extends UiPage
## Two pages with the same rows and the same sheet on the right. "story": the next war, how far you are, wars to fly again.
## "jobs": contracts of the day with their riders, bounties and the special jobs (the Endless Shift, the gold envelope).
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
	if id == "story": _story()
	else: _side()
	list.done()
	_prompts("")

func _story() -> void:
	var next := Game.next_story(base.loc.region)
	list.heading("THE MAIN BILL" + ("" if Game.year() == 0 else ", YEAR %d" % (Game.year() + 1)), Ui.GOLD, "This one moves the story. Try to look surprised.")
	if not next.is_empty(): _row(next, true)
	else:
		var far := UiEcon.story_target()
		if not far.is_empty():
			var b := UiBtn.make(str(far.name).to_upper(), func(): base.leave("map", {"fly": Systems.story_stop()}), {"h": 104.0, "sub": "Waiting at: %s. Fly there." % str(DB.item("regions", far.region).name).capitalize(), "icon": "arrow", "accent": Ui.GOLD, "font_size": 38})
			b.focus_entered.connect(func(): _select(far))
			list.row("far", b)
		else: list.row("side", UiBtn.make("NO MORE WARS", func(): base.show_tab("jobs"), {"h": 104.0, "sub": "Side jobs still pay.", "icon": "star", "accent": Ui.GOLD, "font_size": 38}))
	for m in Contracts.specials(base.loc): if m.kind == "newyear": _row(m, false)
	list.heading("HOW FAR YOU ARE", Ui.CYAN, "   ".join(DB.all("regions").map(func(r): return "%s %d/%d" % [str(r.name).capitalize(), Game.story(r.id).filter(func(m): return m.id in Game.p.done).size(), Game.story(r.id).size()])))
	var again := Game.story(base.loc.region).filter(func(m): return m.id in Game.p.done)
	if not again.is_empty(): list.heading("ALREADY PAID", Ui.DIM, "Do it again for 40% of the fee.")
	for m in again: _row(m, false)

func _side() -> void:
	var envelope := Contracts.founder_state() if base.loc.id == Contracts.FOUNDER_AT else ""
	var extra := Contracts.specials(base.loc).filter(func(m): return m.kind != "newyear")
	if not extra.is_empty() and extra[0].kind == "founder":
		list.heading("BY INVITATION ONLY", Ui.GOLD, "Dress code: armour.")
		_row(extra.pop_front(), false)
	list.heading("TODAY'S CONTRACTS", Ui.PINK, "New ones after every flight or job.")
	for m in (Game.contracts() if DB.has("pools", base.loc.region) else []): _row(m, false)
	list.heading("BOUNTY BOARD", Ui.GOLD, "Nothing to do here: fly, they count by themselves.")
	for b in Bounties.board(): _row(Bounties.as_job(b), false)
	if not extra.is_empty():
		list.heading("NO END IN SIGHT", Ui.CYAN, "Keep everything you earn. Except the time.")
		for m in extra: _row(m, false)
	if envelope == "hint":
		list.heading("LOST PROPERTY", Ui.DIM, "Lady Variance is holding something for somebody.")
		_row({"id": "sealed", "kind": "sealed", "region": "moon", "name": "A Gold Envelope", "reward": 0, "danger": 0,
			"text": "Heavy paper, real gold edge. On the front, in ink that costs more than you: \"For the one who signs often and never stops for breath.\" The wax seal has two little dials."}, false)

func _prompts(kind: String, m := {}) -> void:
	var what: String = {"bounty": "Not this one? Swap it", "newyear": "Read the contract", "sealed": "Look at it"}.get(kind, "Take the job")
	var a := [["move", "Choose"], ["ui_accept", what]]
	if not m.is_empty() and Pact.offered(m): a.append(["alt", "Make it harder"])
	base.prompts(a + [["tabs", "Switch page"], ["ui_cancel", "Dock"]])

## The pilot's own small print for this job.
func _harder(m: Dictionary, key: String) -> void:
	if not Pact.offered(m): return
	Sfx.play("ui_page")
	UiPactSheet.open(base.stage, m).closed.connect(func():
		Game.save()
		base.show_tab(base.tab, true)
		base.page.list.grab(key))

static func special(m: Dictionary) -> bool: return m.get("kind", "") in ["overtime", "founder", "sealed", "bounty", "newyear"]

func _row(plain: Dictionary, story: bool, key := "") -> void:
	if key == "": key = str(plain.id)
	var m := Pact.sign_job(plain)
	var kind: String = "story" if m.get("story", false) else str(m.get("kind", "patrol"))
	var look: Array = KIND.get(kind, ["ship", kind.to_upper()])
	var acc := Ui.GOLD if story or kind in ["founder", "bounty", "newyear"] else (Ui.CYAN if kind == "overtime" else (Ui.DIM if m.id in Game.p.done or kind == "sealed" else Ui.PINK))
	var b := UiBtn.make("", func(): _go(plain), {"on_alt": _harder.bind(plain, key), "h": 118.0 if story else 98.0, "accent": acc, "dull": kind == "sealed"})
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
		if m.get("story", false): _pips(c, m, Vector2(c.size.x - 52.0, mid + 24.0), ink if hot else Ui.GOLD, not small)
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
	b.focus_entered.connect(func(): _select(plain))
	list.row(key, b)

## Three small boxes: the extra goals of a story mission.
func _pips(c: Control, m: Dictionary, p: Vector2, col: Color, right: bool) -> void:
	var have := Goals.have(m.id)
	if not right: p.x = 560.0
	for i in Goals.of(m.id).size():
		var q := Rect2(p.x - (2 - i) * 28.0 - 9.0, p.y - 9.0, 18, 18)
		c.draw_rect(q, col, i in have, -1.0 if i in have else 3.0)

## What the job pays if everything goes well, riders included.
static func fee(m: Dictionary) -> int:
	return int(float(m.get("reward", 0)) * Contracts.year_pay(m) * float(Game.diff().pay) * (0.4 if m.id in Game.p.done else 1.0) * (1.0 + Contracts.rider_pay(m)))

static func danger(m: Dictionary) -> int:
	if m.has("danger"): return int(m.danger)
	return 5 if m.has("unlocks") else clampi(1 + int(m.get("order", 1)) % 10 / 2, 1, 4)

func _select(m: Dictionary) -> void:
	sel = Pact.sign_job(m)
	var kind: String = m.get("kind", "")
	info.edge = Ui.GOLD if m.get("story", false) or kind in ["founder", "bounty", "newyear"] else (Ui.CYAN if kind in ["overtime", "sealed"] else Ui.PINK)
	info.queue_redraw()
	_prompts(kind, m)
	var who: String = WHO.get(kind, "accounts")
	if kind == "duel": who = DB.item("bosses", Region.of(m.region).rival).who
	if m.has("brief") and m.brief.size() > 0: who = m.brief[0].get("who", "accounts")
	if info.get_child_count() == 0: UiPortrait.make(info, Rect2(32, 30, 230, 230), who)
	elif info.get_child(0).who != who: info.get_child(0).set_who(who)
	info.get_child(0).talk(1.6)

func _draw_info(c: Control) -> void:
	if sel.is_empty(): return
	var w := c.size.x
	Ui.text(c, Vector2(290, 24), str(sel.name).to_upper(), 52, c.edge, {"title": true, "w": w - 330.0})
	var text: String = sel.get("text", "")
	if text == "" and sel.has("brief") and sel.brief.size() > 0: text = sel.brief[0].text
	var fs := 30
	while fs > 22 and Ui.para_h(text, w - 340.0, fs) > 176.0: fs -= 2
	Ui.para(c, Vector2(290, 92), text, w - 340.0, fs)
	var y := _draw_facts(c, w, 282.0)
	for part: Callable in [_draw_part, _draw_goals, _draw_small_print, _draw_gear]: y = part.call(c, w, y)
	_draw_power(c, w, y)

## What there is to know about the chosen job: [title, text, colour].
func _facts() -> Array:
	var story: bool = sel.get("story", false)
	var kind: String = sel.get("kind", "")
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
			rows.append(["TO DO", "Nothing here. Fly any job and win: it counts by itself", Ui.TEXT])
			rows.append(["NO FUN?", "Swap it: this goal and its count are gone, you get another" if Bounties.can_swap() else "Already swapped one today", Ui.TEXT if Bounties.can_swap() else Ui.DIM])
			rows.append(["THEN YOU GET", "This part, by itself, into your stash:", Ui.GREEN])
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
	return rows

# Each of these draws one block at y and returns where the next one starts.
func _draw_facts(c: Control, w: float, y: float) -> float:
	for r in _facts():
		Ui.text(c, Vector2(40, y), r[0], 28, Ui.DIM, {"title": true})
		var h := 34.0
		if r[0] == "GOAL": h = maxf(h, Ui.para(c, Vector2(290, y + 1), r[1], w - 330.0, 27, r[2]))
		else: Ui.text(c, Vector2(290, y), r[1], 30, r[2], {"w": w - 330.0})
		c.draw_line(Vector2(40, y + h + 8), Vector2(w - 44, y + h + 8), Color(c.edge, 0.25), 2.0)
		y += h + 16.0
	return y

func _draw_part(c: Control, w: float, y: float) -> float:
	if not sel.has("part") or y >= c.size.y - 60.0: return y
	var k := UiEcon.part_color(sel.part)
	Ui.icon(c, DB.part(sel.part.id).slot, Vector2(312, y + 17), 16, k)
	Ui.text(c, Vector2(340, y - 2), "%s, level %d" % [Arms.title(sel.part).to_upper(), int(sel.part.lvl)], 32, k, {"title": true, "w": w - 380.0})
	Ui.text(c, Vector2(340, y + 34), UiEcon.extras_text(sel.part), 24, Ui.TEXT, {"w": w - 380.0})
	return y + 74.0

## Optional goals of a story mission.
func _draw_goals(c: Control, w: float, y: float) -> float:
	var all := Goals.of(sel.id) if sel.get("story", false) and int(Game.p.stats.missions) > 0 else []
	if all.is_empty() or y >= c.size.y - 150.0: return y
	var have := Goals.have(sel.id)
	Ui.text(c, Vector2(40, y), "IF YOU LIKE", 28, Ui.DIM, {"title": true})
	for i in all.size():
		var got := i in have
		c.draw_rect(Rect2(292, y + 7, 22, 22), Ui.GREEN if got else Ui.GOLD, false, 3.0)
		if got: Ui.icon(c, "check", Vector2(303, y + 18), 12, Ui.GREEN)
		Ui.text(c, Vector2(328, y), Goals.text(all[i]), 27, Ui.DIM if got else Ui.TEXT, {"w": w - 370.0})
		y += 34.0
	var pay := int(Goals.PAY * float(sel.get("reward", 0)) * float(Game.diff().pay) * Contracts.year_pay(sel))
	Ui.text(c, Vector2(328, y), "All three done. Well, well." if have.size() >= all.size() else "%s each, once. All three: a good part." % Ui.cr(pay), 24, Ui.GOLD, {"w": w - 370.0})
	return y + 42.0

func _draw_small_print(c: Control, w: float, y: float) -> float:
	var riders: Array = sel.get("riders", [])
	if riders.is_empty() or y >= c.size.y - 90.0: return y
	var own: Array = sel.get("own", [])
	Ui.caption(c, Vector2(40, y + 2), "SMALL PRINT", 26, Ui.PINK, Color.WHITE)
	if not own.is_empty(): Ui.text(c, Vector2(290, y + 2), "Yours adds a part, at least %s" % ["", "green", "blue", "purple"][Pact.grade(own)], 28, Rarity.LEVELS[Pact.grade(own)].col, {"w": w - 330.0})
	y += 48.0
	var full: bool = y + riders.size() * 74.0 < c.size.y - 20.0        # no room: names only
	for id in riders:
		var r: Dictionary = DB.item("riders", id)
		var k := Color(r.color)
		c.draw_rect(Rect2(40, y + 2, 7, 60 if full else 26), k)
		Ui.text(c, Vector2(62, y - 4), str(r.name).to_upper(), 30 if full else 27, k, {"title": true, "w": w - 260.0})
		Ui.text(c, Vector2(w - 184, y - 4), "+%d%%" % int(round(float(r.pay) * 100.0)), 30 if full else 27, Ui.GOLD, {"title": true, "w": 140.0, "al": 2})
		if full: Ui.text(c, Vector2(62, y + 32), r.desc, 25, Ui.TEXT, {"w": w - 110.0})
		y += 74.0 if full else 36.0
	return y

func _draw_gear(c: Control, w: float, y: float) -> float:
	if y >= c.size.y - 110.0 or sel.get("kind", "") == "sealed": return y
	var sh = Game.p.loadout.shield
	Ui.text(c, Vector2(40, y), "YOU BRING", 28, Ui.DIM, {"title": true})
	var mine := "%s, %s DPS" % [DB.item("ships", Game.p.ship).name, Ui.num(int(UiEcon.budget().dps))]
	if sh != null: mine += ", %s shield" % Ui.dec(float(Arms.of(sh).cap))
	Ui.text(c, Vector2(290, y), mine, 30, Ui.CYAN, {"w": w - 330.0})
	return y + 54.0

func _draw_power(c: Control, w: float, y: float) -> void:
	var b := UiEcon.budget()
	if b.draw <= b.power * 1.02 or y >= c.size.y - 60.0: return
	Ui.icon(c, "energy", Vector2(56, c.size.y - 44), 18, Ui.ORANGE)
	Ui.text(c, Vector2(86, c.size.y - 60), "Your guns want more power than you make. See the WORKSHOP.", 26, Ui.ORANGE, {"w": w - 130.0})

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
			UiModal.ask(base.stage, "SWAP THIS BOUNTY?", "You do not need this to earn it: just fly.\n\nSwapping is for a goal you do not like. You lose: %s, the %d you have so far, and its reward, %s.\nYou get: another goal from zero, with another reward. Once a day." % [m.name, int(m.bounty.have), Arms.title(m.part)],
				[["KEEP IT", Callable()], ["SWAP IT", _swap.bind(m)]], Ui.GOLD)
			return
		"newyear":
			UiModal.ask(base.stage, "SIGN FOR ANOTHER YEAR?", "The story starts again at Baggage Claim. You keep ships, guns and money. The other systems close until you open them again.",
				[["NOT TODAY", Callable()], ["SIGN IT", func(): base.leave_by(func(): Game.new_year(); Game.goto("base"))]], Ui.GOLD)
			return
	base.sign_on(m)

func grab() -> void: list.grab()
