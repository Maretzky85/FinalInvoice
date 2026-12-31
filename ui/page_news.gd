extends UiPage
## The news of the day and the company that owns this port. Everything here can be ignored.
var company: UiBtn

func open() -> void:
	var news := Trade.news()
	UiPanel.make(self, Rect2(0, 10, 1090, size.y - 16), Ui.GOLD, func(c):
		var w: float = c.size.x
		Ui.text(c, Vector2(36, 18), "TODAY'S NEWS", 52, Ui.GOLD, {"title": true})
		Ui.text(c, Vector2(38, 82), "News moves the prices on the market.", 26, Ui.DIM)
		if news.is_empty(): Ui.text(c, Vector2(38, 150), "None today. Prices are only normally unfair.", 30, Ui.TEXT)
		var y := 146.0
		for i in mini(5, news.size()):
			var e: Dictionary = news[-1 - i]
			UiCompany.headline(c, Vector2(38, y), w - 90.0, e, UiCompany.goods_of(e))
			Ui.text(c, Vector2(76, y + 38), e.text, 25, Ui.DIM, {"w": w - 130.0})
			c.draw_line(Vector2(38, y + 84), Vector2(w - 44, y + 84), Color(Ui.GOLD, 0.25), 2.0)
			y += 104.0)
	var own := Companies.owner()
	company = UiBtn.at(self, Rect2(1112, 6, size.x - 1116, 330), "", func(): UiCompany.open(base, func(): if is_instance_valid(company): company.queue_redraw()), {"accent": UiCompany.col(own)})
	company.painter = func(c: UiBtn, heat: float, ink: Color):
		var hot := heat > 0.5
		var rv := Companies.rep(own)
		var w := c.size.x
		UiCompany.logo(c, own, Vector2(90, 92), 46, Ui.TEXT if hot else Color.TRANSPARENT)
		Ui.text(c, Vector2(164, 30), "THIS PORT BELONGS TO", 26, ink if hot else Ui.DIM, {"title": true})
		Ui.text(c, Vector2(164, 62), DB.item("companies", own).name, 46, ink if hot else UiCompany.col(own), {"title": true, "w": w - 200.0})
		Ui.text(c, Vector2(44, 156), "%s  %s" % [Companies.standing(own), UiCompany.signed(rv)], 30, ink if hot else UiCompany.tone(rv), {"title": true, "w": 240.0})
		UiCompany.bar(c, Rect2(300, 170, w - 350.0, 16), own)
		Ui.text(c, Vector2(44, 206), "It " + UiCompany.terms(own) + ".", 27, ink, {"w": w - 90.0})
		Ui.text(c, Vector2(44, 262), "SEE ALL FOUR COMPANIES", 32, ink if hot else Ui.GOLD, {"title": true})
	UiPanel.make(self, Rect2(1112, 350, size.x - 1112, size.y - 356), Ui.PURPLE, func(c):
		Ui.para(c, Vector2(36, 26), "Companies own the ports and hand out side jobs. Fly for one and it likes you more, its rival a little less. Friends get cheaper parts. The story needs none of this.", c.size.x - 72.0, 27, Ui.DIM))
	base.prompts([["ui_accept", "All companies"], ["tabs", "Switch page"], ["ui_cancel", "Dock"]])

func grab() -> void: Ui.grab(company)
func refresh() -> void: company.queue_redraw()
