class_name UiCompanyList
extends UiSheet
## The four companies: what each thinks of you and what its friendship brings. Only to read; jobs move the numbers.
const SAYS := "You can ignore this whole page, dear. Fly jobs and the numbers move by themselves."

func build() -> void:
	mouse_filter = Control.MOUSE_FILTER_STOP
	var w := 1500.0
	var h := 912.0
	var box := UiPanel.make(self, Rect2((size.x - w) * 0.5, (size.y - 60.0 - h) * 0.5, w, h), Ui.PURPLE, func(c):
		Ui.text(c, Vector2(44, 18), "THE COMPANIES", 60, Ui.PURPLE, {"title": true})
		Ui.text(c, Vector2(470, 18), "They own the ports and hand out the extra jobs. Do a job for one: it likes you more,", 26, Ui.TEXT, {"w": w - 500.0})
		Ui.text(c, Vector2(470, 52), "its rival a little less. Friends get cheaper parts. Nothing here is needed for the story.", 26, Ui.TEXT, {"w": w - 500.0}), {"skew": 8.0})
	var y := 104.0
	for e in DB.all("companies"):
		UiPanel.make(box, Rect2(30, y, w - 64, 158), Color(e.color), _row.bind(e))
		y += 164.0
	UiPortrait.make(box, Rect2(44, h - 142, 116, 116), "handler")
	UiPanel.make(box, Rect2(180, h - 142, w - 560, 116), Ui.GOLD, func(c): Ui.para(c, Vector2(0, 22), SAYS, w - 580.0, 30), {"frame": false})
	var ok := UiBtn.at(box, Rect2(w - 354, h - 122, 320, 76), "CLOSE", leave, {"center": true})
	Ui.pop(box)
	Ui.grab.call_deferred(ok)

func _row(c: UiPanel, e: Dictionary) -> void:
	var v := Companies.rep(e.id)
	UiCompany.logo(c, e.id, Vector2(76, 76), 38, Color.TRANSPARENT)
	Ui.text(c, Vector2(146, 14), e.name, 40, Color(e.color), {"title": true})
	Ui.text(c, Vector2(146, 62), e.desc, 25, Ui.DIM, {"w": 420.0})
	Ui.text(c, Vector2(146, 98), "Rival: %s" % str(DB.item("companies", e.rival).name).capitalize(), 25, Ui.DIM, {"w": 420.0})
	Ui.text(c, Vector2(590, 12), "%s  %s" % [Companies.standing(e.id), UiCompany.signed(v)], 32, UiCompany.tone(v), {"title": true, "w": 330.0})
	UiCompany.bar(c, Rect2(592, 62, 330, 18), e.id)
	Ui.text(c, Vector2(590, 98), "Its stations: %s" % ", ".join(PackedStringArray(DB.all("stations").filter(func(l): return l.get("company", "") == e.id and Game.station_open(l.id)).map(func(l): return str(l.name).capitalize()))) if DB.all("stations").any(func(l): return l.get("company", "") == e.id and Game.station_open(l.id)) else "No stations you may visit yet", 24, Ui.DIM, {"w": 350.0})
	var on := Companies.perk(e.id)
	Ui.icon(c, "star" if on else "lock", Vector2(976, 32), 14, Ui.GOLD if on else Ui.DIM)
	Ui.text(c, Vector2(1002, 14), e.perk, 28, Ui.GOLD if on else Ui.DIM, {"title": true, "w": 390.0})
	Ui.para(c, Vector2(964, 50), e.perk_desc, 440.0, 24, Ui.TEXT if on else Ui.DIM)
	Ui.text(c, Vector2(964, 111), "You have it now" if on else ("%d more and it is yours" % (Companies.PERK_AT - v)), 27, Ui.GOLD if on else Ui.CYAN, {"title": true, "w": 440.0})
