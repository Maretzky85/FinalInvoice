class_name UiCorpList
extends Control
## Overlay with the four corporations. Accept = send a gift, cancel = close. Traps the focus and gives it back.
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
		Ui.text(c, Vector2(44, 18), "WHO PAYS YOU", 60, Ui.PURPLE, {"title": true})
		Ui.text(c, Vector2(430, 42), "Work for one and its rival takes it personally. Perks start at %d." % Corps.PERK_AT, 27, Ui.DIM, {"w": w - 480.0}), {"skew": 8.0})
	says = "Four clients, two feuds, one of you. I would say pick a side. I also said to wear a helmet."
	var y := 104.0
	for e in DB.all("corps"):
		var b := UiBtn.at(box, Rect2(30, y, w - 64, 158), "", _gift.bind(str(e.id)), {"snd": "", "accent": Color(e.color)})
		b.painter = _row.bind(e)
		btns.append(b)
		y += 164.0
	Ui.chain(btns)
	face = UiPortrait.make(box, Rect2(44, h - 142, 116, 116), who)
	note = UiPanel.make(box, Rect2(180, h - 142, w - 220, 116), Ui.GOLD, func(c): Ui.para(c, Vector2(0, 38 if says.length() < 90 else 22), says, w - 240.0, 30), {"frame": false})
	Ui.pop(box)
	for b in btns: b.dull = not _can(DB.all("corps")[btns.find(b)].id)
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
	var s := "Send a gift: %s, +8" % Ui.cr(Corps.gift_cost(e.id))
	if v >= 40: s = "Above gifts. Fly for them."
	elif int(Game.p.credits) < Corps.gift_cost(e.id): s = "A gift costs %s" % Ui.cr(Corps.gift_cost(e.id))
	Ui.text(c, Vector2(964, 111), s, 27, ink if hot else (Ui.CYAN if _can(e.id) else Ui.DIM), {"title": true, "w": 440.0})

func _gift(id: String) -> void:
	if Corps.gift(id) == 0: return
	Sfx.play("ui_buy")
	Game.save()
	says = DB.item("corps", id).gift.pick_random()
	face.set_who(DB.item("corps", id).who)
	face.talk(says.length() * 0.05)
	note.queue_redraw()
	for i in btns.size():
		btns[i].dull = not _can(DB.all("corps")[i].id)
		btns[i].queue_redraw()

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
