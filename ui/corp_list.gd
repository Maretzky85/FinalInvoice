class_name UiCorpList
extends Control
## Overlay with the four companies. Accept = what this one is and what a gift does (asks before it takes money), cancel = close. Traps the focus and gives it back.
var back: Control
var done := Callable()
var btns := []
var says := ""
var who := "handler"
var face: UiPortrait
var note: UiPanel

func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_STOP
	var w := 1500.0
	var h := 912.0
	var box := UiPanel.make(self, Rect2((size.x - w) * 0.5, (size.y - 60.0 - h) * 0.5, w, h), Ui.PURPLE, func(c):
		Ui.text(c, Vector2(44, 18), "THE COMPANIES", 60, Ui.PURPLE, {"title": true})
		Ui.text(c, Vector2(470, 18), "They own the ports and hand out the extra jobs. Do a job for one: it likes you more,", 26, Ui.TEXT, {"w": w - 500.0})
		Ui.text(c, Vector2(470, 52), "its rival a little less. Friends get cheaper parts. Nothing here is needed for the story.", 26, Ui.TEXT, {"w": w - 500.0}), {"skew": 8.0})
	says = "You can ignore this whole page, dear. Fly jobs and the numbers move by themselves. Pick a company to see what it wants."
	var y := 104.0
	for e in DB.all("corps"):
		var b := UiBtn.at(box, Rect2(30, y, w - 64, 158), "", _ask.bind(e), {"snd": "ui_ok", "accent": Color(e.color)})
		b.painter = _row.bind(e)
		btns.append(b)
		y += 164.0
	Ui.chain(btns)
	face = UiPortrait.make(box, Rect2(44, h - 142, 116, 116), who)
	note = UiPanel.make(box, Rect2(180, h - 142, w - 220, 116), Ui.GOLD, func(c): Ui.para(c, Vector2(0, 38 if says.length() < 90 else 22), says, w - 240.0, 30), {"frame": false})
	Ui.pop(box)
	Ui.grab.call_deferred(btns[0])

func _can(id: String) -> bool: return Corps.rep(id) < 40 and int(Game.p.credits) >= Corps.gift_cost(id)

func _row(c: UiBtn, heat: float, ink: Color, e: Dictionary) -> void:
	var hot := heat > 0.5
	var dim := ink if hot else Ui.DIM
	var v := Corps.rep(e.id)
	UiCorp.logo(c, e.id, Vector2(76, 76), 38, Ui.TEXT if hot else Color.TRANSPARENT)
	Ui.text(c, Vector2(146, 14), e.name, 40, ink if hot else Color(e.color), {"title": true})
	Ui.text(c, Vector2(146, 62), e.desc, 25, dim, {"w": 420.0})
	Ui.text(c, Vector2(146, 98), "Rival: %s" % str(DB.item("corps", e.rival).name).capitalize(), 25, dim, {"w": 420.0})
	Ui.text(c, Vector2(590, 12), "%s  %s" % [Corps.standing(e.id), UiCorp.signed(v)], 32, ink if hot else UiCorp.tone(v), {"title": true, "w": 330.0})
	UiCorp.bar(c, Rect2(592, 62, 330, 18), e.id)
	Ui.text(c, Vector2(590, 98), "Its stations: %s" % ", ".join(PackedStringArray(DB.all("locations").filter(func(l): return l.get("corp", "") == e.id and Game.loc_open(l.id)).map(func(l): return str(l.name).capitalize()))) if DB.all("locations").any(func(l): return l.get("corp", "") == e.id and Game.loc_open(l.id)) else "No stations you may visit yet", 24, dim, {"w": 350.0})
	var on := Corps.perk(e.id)
	Ui.icon(c, "star" if on else "lock", Vector2(976, 32), 14, Ui.GOLD if on and not hot else (ink if hot else Ui.DIM))
	Ui.text(c, Vector2(1002, 14), e.perk, 28, ink if hot else (Ui.GOLD if on else Ui.DIM), {"title": true, "w": 390.0})
	Ui.para(c, Vector2(964, 50), e.perk_desc, 440.0, 24, ink if hot or on else Ui.DIM)
	Ui.text(c, Vector2(964, 111), "You have it now" if on else ("%d more and it is yours" % (Corps.PERK_AT - v)), 27, ink if hot else (Ui.GOLD if on else Ui.CYAN), {"title": true, "w": 440.0})

## Explains the company; money only moves after a second, deliberate yes.
func _ask(e: Dictionary) -> void:
	var v := Corps.rep(e.id)
	var price := Corps.gift_cost(e.id)
	var why := "Send flowers, cash or both. Its opinion of you goes from %s to %s. That is all it does." % [UiCorp.signed(v), UiCorp.signed(mini(100, v + Corps.GIFT))]
	if v >= 40: why = "It likes you too much for gifts. From here on only jobs help."
	elif int(Game.p.credits) < price: why = "You cannot afford a gift."
	var o := [["CLOSE", Callable(), {"sub": "Costs nothing"}]]
	if _can(e.id): o.append(["SEND A GIFT", _gift.bind(str(e.id)), {"right": Ui.cr(-price), "sub": why, "accent": Ui.GOLD, "h": 96.0, "snd": ""}])
	UiModal.ask(self, str(e.name), "%s Its opinion of you: %s, %s. At %s and above you have %s: %s%s" % [e.desc, UiCorp.signed(v), Corps.standing(e.id).to_lower(), UiCorp.signed(Corps.PERK_AT), str(e.perk).capitalize(), e.perk_desc,
		"" if _can(e.id) else "\n" + why], o, Color(e.color), 0, 1100.0)

func _gift(id: String) -> void:
	if Corps.gift(id) == 0: return
	Sfx.play("ui_buy")
	Game.save()
	says = DB.item("corps", id).gift.pick_random()
	face.set_who(DB.item("corps", id).who)
	face.talk(says.length() * 0.05)
	note.queue_redraw()
	for b in btns: b.queue_redraw()

func _unhandled_input(e: InputEvent) -> void:
	for a in ["ui_cancel", "tab_prev", "tab_next", "alt", "pause", "ui_accept"]:
		if e.is_action_pressed(a):
			get_viewport().set_input_as_handled()
			if a in ["ui_cancel", "pause"]: close()
			return

func close() -> void:
	Sfx.play("ui_back")
	set_process_unhandled_input(false)
	hide()
	queue_free()
	Ui.grab(back)
	if done.is_valid(): done.call()

func _draw() -> void: draw_rect(Rect2(Vector2.ZERO, size), Color(Ui.INK, 0.78))
