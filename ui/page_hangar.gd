extends UiPage
## Ships: list, turntable, comparison with the ship you fly.
var list: UiList
var view: UiModel
var info: UiPanel
var mid: UiPanel
var sel := {}
var paint := {}            ## paint job under the cursor

func open() -> void:
	list = UiList.make(self, Rect2(0, 0, 600, size.y))
	mid = UiPanel.make(self, Rect2(612, 10, 560, size.y - 16), Ui.CYAN, _draw_mid, {"fill": Color(Ui.PANEL, 0.82)})
	view = UiModel.make(mid, Rect2(14, 80, 532, size.y - 250))
	info = UiPanel.make(self, Rect2(1196, 10, size.x - 1196, size.y - 16), Ui.CYAN, _draw_info)
	_fill()
	base.prompts([["move", "Choose"], ["ui_accept", "Buy, board or paint"], ["tabs", "Switch tab"], ["ui_cancel", "Dock"]])

func _fill() -> void:
	list.clear()
	list.heading("SHIPS", Ui.GOLD, "You keep every ship you buy.")
	for s in Game.ship_stock():
		var mine: bool = s.id in Game.p.ships
		var flying: bool = s.id == Game.p.ship
		var dear: bool = not mine and int(s.price) > int(Game.p.credits)
		var o := {"icon": "ship", "h": 92.0, "snd": "", "accent": Ui.GREEN if flying else (Ui.CYAN if mine else Ui.GOLD), "font_size": 36,
			"right": "FLYING" if flying else ("BOARD" if mine else ""), "right_col": Ui.GREEN if mine else (Ui.GOLD if not dear else Ui.DIM),
			"sub": "Owned" if mine else ("Tier %d" % int(s.tier)), "dull": dear}
		if not mine: o.price = -int(s.price)
		if dear: o.right_sub = "%s short" % Ui.num(int(s.price) - int(Game.p.credits))
		var b := UiBtn.make(s.name, _go.bind(s), o)
		b.focus_entered.connect(_select.bind(s))
		list.row(s.id, b)
	var hidden := DB.all("ships").size() - Game.ship_stock().size()
	if hidden > 0: list.heading("+%d MORE" % hidden, Ui.DIM, "in places with better technology")
	list.heading("PILOT", Ui.GOLD, "Rewards for wrecks in a row.")
	var sb := UiBtn.make("BONUS SCHEME", func(): UiScheme.open(base.stage), {"icon": "star", "h": 92.0, "accent": Ui.GOLD, "font_size": 36, "sub": "Choose what a combo gives you"})
	list.row("scheme", sb)
	list.heading("PAINT SHOP", Ui.PINK, "Changes nothing. Matters most.")
	var cans := DB.all("paints")
	cans.sort_custom(func(a, b): return _rank(a) < _rank(b))
	for d in cans:
		var mine := Paint.owned(d.id)
		var on: bool = Paint.current() == d.id
		var how: String = d.get("how", "")
		var o := {"icon": "star", "h": 78.0, "snd": "", "accent": Ui.GREEN if on else (Color(d.main) if d.has("main") and Color(d.main).v > 0.4 else Paint.glow(d.id)), "font_size": 32,
			"right": "WORN" if on else ("PUT ON" if mine else ({"found": "ON ELITES", "goals": "EVERY GOAL", "finale": "THE ENDING"}.get(how, ""))), "right_col": Ui.GREEN if mine else Ui.DIM,
			"sub": "Yours" if mine else {"found": "Some elites have it", "goals": "Reach every extra goal: %d of %d" % [Goals.total(), Goals.most()], "finale": "Finish the story"}.get(how, "For every ship you own"), "dull": not mine and (how != "" or int(d.price) > int(Game.p.credits))}
		if not mine and how == "": o.price = -int(d.price)
		var b := UiBtn.make(d.name, _spray.bind(d), o)
		b.focus_entered.connect(_try_on.bind(d))
		list.row("paint_" + str(d.id), b)
	list.done()

func grab() -> void: list.grab(Game.p.ship)

func refresh() -> void:
	var i := list.focused()
	var k: String = list.keys[i] if i >= 0 else Game.p.ship
	_fill()
	if i >= 0: list.grab(k, i)

static func _rank(d: Dictionary) -> int: return int(d.price) + int({"found": 1000000, "goals": 1500000, "finale": 2000000}.get(d.get("how", ""), 0)) + absi(hash(d.id)) % 100

## Your ship on the turntable in that paint.
func _try_on(d: Dictionary) -> void:
	_select(DB.item("ships", Game.p.ship))
	paint = d
	view.show_model(sel.model, Game.p.loadout, d.id)
	mid.edge = Paint.glow(d.id)
	mid.queue_redraw()

func _spray(d: Dictionary) -> void:
	var had := Paint.owned(d.id)
	if not Paint.wear(d.id):
		Sfx.play("ui_deny")
		base.say({"found": "Not for sale. Somebody with a name and a glow is wearing it.", "goals": "Three goals in every story mission. All of them. Then we talk.", "finale": "That one is for people who finish things."}.get(d.get("how", ""), "The paint costs more than you have. Look at it a while, that is free."))
		return
	Sfx.play("ui_equip" if had else "ui_buy")
	Game.save()
	base.say("Do not touch it for an hour." if d.id != "factory" else "Back to beige. Brave.")

func _select(s: Dictionary) -> void:
	sel = s
	paint = {}
	view.show_model(s.model, Game.p.loadout if s.id == Game.p.ship else {}, Paint.current())
	var c := Ui.GREEN if s.id == Game.p.ship else (Ui.CYAN if s.id in Game.p.ships else Ui.GOLD)
	mid.edge = c
	info.edge = c
	mid.queue_redraw()
	info.queue_redraw()

func _go(s: Dictionary) -> void:
	if s.id == Game.p.ship:
		Sfx.play("ui_ok")
		base.say("You are already sitting in it.")
		return
	if Game.cargo_used() > int(s.cargo):
		Sfx.play("ui_deny")
		base.say("Your cargo does not fit in that. Sell some, or eat it.")
		if s.id in Game.p.ships: return
	var owned: bool = s.id in Game.p.ships
	var ask := func():
		if Game.buy_ship(s.id):
			var flying: bool = Game.p.ship == s.id
			Sfx.play("ui_equip" if owned else "ui_buy")
			Game.save()
			base.say(("Mind the step. There is no step." if owned else "Congratulations. It is your problem now.") if flying else "It's yours, but your cargo does not fit. Sell some first.")
			base.toast(str(s.name).to_upper() + (" READY" if owned else " IS YOURS"), Ui.GREEN if owned else Ui.GOLD)
	if owned: ask.call()
	else: UiModal.ask(base.stage, "BUY %s?" % str(s.name).to_upper(), "%s. Your guns move over. Your old ship waits in every hangar, sulking." % Ui.cr(int(s.price)), [["BUY IT", ask, {"accent": Ui.GOLD}], ["NOT TODAY", Callable()]], Ui.GOLD)

func _draw_mid(c: Control) -> void:
	if sel.is_empty(): return
	var d: Dictionary = sel if paint.is_empty() else paint
	Ui.text(c, Vector2(20, 16), str(d.name).to_upper(), 58 if paint.is_empty() else 48, c.edge, {"title": true, "w": c.size.x - 40.0, "al": 1})
	Ui.para(c, Vector2(44, c.size.y - 166), d.desc, c.size.x - 88.0, 26, Ui.TEXT, {"al": 1})

func _draw_info(c: Control) -> void:
	if sel.is_empty(): return
	var cur := DB.item("ships", Game.p.ship)
	var w := c.size.x
	var y := 30.0
	for r in [["HULL", "hull", 1.0, 300.0], ["SPEED", "speed", 1.0, 24.0], ["CARGO HOLD", "cargo", 1.0, 60.0], ["FIRE RATE", "fire", 100.0, 150.0], ["ENERGY", "energy", 100.0, 200.0]]:
		var v: float = float(sel.get(r[1], 1.0)) * r[2]
		var o: float = float(cur.get(r[1], 1.0)) * r[2]
		Ui.text(c, Vector2(40, y), r[0], 28, Ui.DIM, {"title": true})
		var tw := 0.0
		if absf(v - o) > 0.04: tw = Ui.text(c, Vector2(w - 210, y), "%s%s" % ["+" if v > o else "", Ui.dec(v - o)], 28, Ui.GREEN if v > o else Ui.RED, {"w": 160.0, "al": 2}) + 16.0
		Ui.text(c, Vector2(w - 250 - tw, y - 4), Ui.dec(v) + ("%" if r[2] > 1.0 else ""), 36, Ui.TEXT, {"title": true, "w": 200.0, "al": 2})
		Ui.bar(c, Rect2(42, y + 42, w - 96.0, 18), v / r[3], c.edge, o / r[3])
		y += 78.0
	y += 8.0
	Ui.icon(c, "star", Vector2(58, y + 18), 17, Ui.GOLD)
	y += Ui.para(c, Vector2(90, y), sel.get("trait", ""), w - 130.0, 26, Ui.GOLD) + 10.0
	if not sel.get("no_slots", []).is_empty():
		var n := PackedStringArray()
		for sl in sel.no_slots: n.append({"front": "front gun", "rear": "rear gun", "left": "left sidekick", "right": "right sidekick"}.get(sl, sl))
		Ui.icon(c, "cross", Vector2(58, y + 16), 14, Ui.RED)
		Ui.text(c, Vector2(90, y), "No slot for: " + ", ".join(n), 26, Ui.RED, {"w": w - 130.0})
		y += 40.0
	var a := UiEcon.budget()
	var b := UiEcon.budget({}, sel.id)
	if c.size.y - y > 60.0:
		Ui.text(c, Vector2(40, c.size.y - 58), "With your guns: %s DPS, energy %s of %s" % [Ui.num(int(b.dps)), Ui.dec(b.draw), Ui.dec(b.power)], 26, Ui.GREEN if b.dps > a.dps + 0.5 else Ui.DIM, {"w": w - 84.0})
