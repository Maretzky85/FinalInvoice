extends UiPage
## Things that are neither guns nor ships: the module in the bay, who sits next to you, and how a combo pays. One choice each.
var list: UiList
var info: UiPanel
var face: UiPortrait
var tell := {}             ## what the sheet on the right is about: {title, text, small, col}

func open() -> void:
	list = UiList.make(self, Rect2(0, 0, 860, size.y))
	info = UiPanel.make(self, Rect2(890, 10, size.x - 890, size.y - 16), Ui.CYAN, _draw_info)
	face = UiPortrait.make(info, Rect2(info.size.x - 290, info.size.y - 300, 250, 270), "goose")
	face.hide()
	_fill()
	base.prompts([["move", "Choose"], ["ui_accept", "OK"], ["tabs", "Switch page"], ["ui_cancel", "Dock"]])

func _fill() -> void:
	list.clear()
	_modules()
	_crew()
	_scheme()
	list.done()

func _add(key: String, b: UiBtn, about: Dictionary) -> void:
	b.focus_entered.connect(func():
		tell = about
		face.visible = about.has("who")
		if about.has("who"): face.set_who(about.who)
		info.edge = about.col
		info.queue_redraw())
	list.row(key, b)

func _modules() -> void:
	list.heading("MODULE BAY", Ui.CYAN, "One slot. A talent of another ship, for yours." if Module.is_open() else "Locked. The previous owner kept the key, and the ship.")
	if not Module.is_open(): return
	var talent: String = DB.item("ships", Game.p.ship).get("talent", "")
	for d in DB.all("modules"):
		var mine := Module.owned(d.id)
		var on: bool = Module.fitted() == d.id
		var dear: bool = not mine and int(d.price) > int(Game.p.credits)
		var o := {"icon": "special", "h": 78.0, "font_size": 32, "snd": "", "accent": Ui.GREEN if on else (Ui.CYAN if mine else Ui.GOLD), "sub": d.desc, "right": "FITTED" if on else ("FIT" if mine else ""), "right_col": Ui.GREEN, "dull": dear}
		if not mine: o.price = -int(d.price)
		var small := "Fitted. Choose it again to take it out." if on else ("Yours. Changing costs nothing." if mine else "Bought once, yours for good, fits every ship.")
		if talent == d.id: small = "Your %s can do this by itself. Twice changes nothing." % str(DB.item("ships", Game.p.ship).name)
		_add(d.id, UiBtn.make(d.name, _fit.bind(d), o), {"title": str(d.name).to_upper(), "text": d.desc, "joke": d.text, "small": small, "col": Ui.ORANGE if talent == d.id else (Ui.GREEN if on else Ui.CYAN)})

func _fit(d: Dictionary) -> void:
	var had := Module.owned(d.id)
	if not Module.fit(d.id):
		Sfx.play("ui_deny")
		base.say("That module costs more than you have.")
		return
	Sfx.play("ui_equip" if had else "ui_buy")
	Game.save()
	base.say("Out it comes. The hole stays." if Module.fitted() == "" else "Fitted. Ignore the smell, it is new.")

func _crew() -> void:
	list.heading("CO-PILOT", Ui.PINK, "One seat. Works alone, takes a cut of your pay." if Crew.is_open() else "Nobody wants to sit next to you. Yet.")
	if not Crew.is_open(): return
	for d in DB.all("crew"):
		var on: bool = Crew.aboard() == d.id
		_add(d.id, UiBtn.make(d.name, _hire.bind(d), {"icon": "star", "h": 78.0, "font_size": 32, "snd": "", "accent": Ui.GREEN if on else Ui.PINK, "sub": d.desc, "right": "ABOARD" if on else "HIRE", "right_col": Ui.GREEN if on else Ui.GOLD, "right_sub": "%d%% of your pay" % int(round(float(d.cut) * 100.0))}),
			{"title": str(d.name).to_upper(), "text": d.desc, "joke": d.text, "small": ("Aboard. Choose again to send them home." if on else "Costs nothing now. Takes %d%% of what each flight earns." % int(round(float(d.cut) * 100.0))), "col": Ui.GREEN if on else Ui.PINK, "who": d.who})

func _hire(d: Dictionary) -> void:
	Crew.hire(d.id)
	Sfx.play("ui_equip")
	Game.save()
	base.say("The seat is empty again. It is quieter now." if Crew.aboard() == "" else "%s is aboard. No refunds, no returns." % d.name)

func _scheme() -> void:
	list.heading("BONUS SCHEME", Ui.GOLD, "Rewards for wrecks in a row.")
	_add("scheme", UiBtn.make("CHOOSE YOUR BONUSES", func(): UiScheme.open(base.stage), {"icon": "star", "h": 92.0, "accent": Ui.GOLD, "font_size": 36, "sub": "What a combo gives you, level by level"}),
		{"title": "BONUS SCHEME", "text": "Shoot things down quickly, one after another, and the combo climbs. At every streak level it gives you a bonus until you are hit.", "joke": "Here you decide which bonus comes at which level.", "small": "Free. Change it whenever you like.", "col": Ui.GOLD})

func grab() -> void: list.grab(Module.fitted())

func refresh() -> void:
	var i := list.focused()
	var k: String = list.keys[i] if i >= 0 else ""
	_fill()
	if i >= 0: list.grab(k, i)

func _draw_info(c: Control) -> void:
	if tell.is_empty(): return
	var w := c.size.x - 84.0
	Ui.text(c, Vector2(40, 24), tell.title, 56, tell.col, {"title": true, "w": w})
	var y := 112.0 + Ui.para(c, Vector2(42, 112), tell.text, w, 34) + 20.0
	y += Ui.para(c, Vector2(42, y), tell.joke, w, 28, Ui.DIM) + 34.0
	Ui.para(c, Vector2(42, y), tell.small, w, 28, tell.col)
