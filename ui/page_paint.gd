extends UiPage
## Paint shop: what can be had on the left, your ship in it on the right.
var list: UiList
var view: UiModel
var mid: UiPanel
var job := {}              ## under the cursor

func open() -> void:
	list = UiList.make(self, Rect2(0, 0, 700, size.y))
	mid = UiPanel.make(self, Rect2(722, 10, size.x - 722, size.y - 16), Ui.CYAN, _draw_mid, {"fill": Color(Ui.PANEL, 0.82)})
	view = UiModel.make(mid, Rect2(14, 80, mid.size.x - 28, size.y - 200))
	_fill()
	base.prompts([["move", "Try on"], ["ui_accept", "Buy or wear"], ["tabs", "Switch page"], ["ui_cancel", "Dock"]])

func _fill() -> void:
	list.clear()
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
		list.row(str(d.id), b)
	list.done()

func grab() -> void: list.grab(Paint.current())

func refresh() -> void:
	var i := list.focused()
	var k: String = list.keys[i] if i >= 0 else ""
	_fill()
	if i >= 0: list.grab(k, i)

static func _rank(d: Dictionary) -> int: return int(d.price) + int({"found": 1000000, "goals": 1500000, "finale": 2000000}.get(d.get("how", ""), 0)) + absi(hash(d.id)) % 100

func _try_on(d: Dictionary) -> void:
	job = d
	view.show_model(DB.item("ships", Game.p.ship).model, Game.p.loadout, d.id)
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

func _draw_mid(c: Control) -> void:
	if job.is_empty(): return
	Ui.text(c, Vector2(20, 16), str(job.name).to_upper(), 58, c.edge, {"title": true, "w": c.size.x - 40.0, "al": 1})
	Ui.para(c, Vector2(120, c.size.y - 104), job.desc, c.size.x - 240.0, 28, Ui.TEXT, {"al": 1})
