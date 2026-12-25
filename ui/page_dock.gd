extends UiPage
## Arrival view: the scene, the keeper, your parked ship and shortcuts.
var btns := []
var face: UiPortrait
var balloon: UiPanel
var corp: UiBtn
var t := 0.0
const LAYOUT_X := 1160.0

func open() -> void:
	var h := size.y
	var bh := minf(520.0, h - 330.0)
	face = UiPortrait.make(self, Rect2(10, h - bh - 70, 470, bh), base.loc.keeper.id)
	face.talk(base.line.length() * 0.05)
	UiPanel.make(self, Rect2(0, h - 62, 490, 60), face.col, func(c):
		Ui.text(c, Vector2(0, 4), base.loc.keeper.name, 38, face.col, {"title": true, "w": 490.0, "al": 1}), {"fill": Ui.INK})
	var bt := h - bh - 250.0
	balloon = UiPanel.make(self, Rect2(180, maxf(6.0, bt), 860, 170), Ui.CYAN, func(c):
		Ui.balloon(c, Rect2(6, 6, 848, 150), Vector2(230, 206))
		var ph := Ui.para_h(base.line, 730.0, 34)
		Ui.para(c, Vector2(65, 81 - ph * 0.5), base.line, 730.0, 34, Ui.INK, {"al": 1, "chars": int(t * 50.0)}), {"frame": false, "live": true})
	var v := UiModel.make(self, Rect2(500, h - bh - 60, 640, bh + 40))
	v.show_model(DB.item("ships", Game.p.ship).model)
	UiPanel.make(self, Rect2(560, h - 62, 520, 60), Ui.CYAN, func(c):
		var s: Dictionary = DB.item("ships", Game.p.ship)
		Ui.text(c, Vector2(0, 8), "%s, hold %d / %d" % [str(s.name).to_upper(), Game.cargo_used(), Game.cargo_max()], 32, Ui.TEXT, {"title": true, "w": 520.0, "al": 1}), {"fill": Ui.INK})
	var extras := Encounters.buffs().map(func(b): return [DB.item("buffs", b).name, Ui.GREEN if DB.item("buffs", b).good else Ui.RED])
	if Encounters.passenger() != "": extras.append([DB.item("passengers", Encounters.passenger()).name, Ui.GOLD])
	if not extras.is_empty():                                       # what waits for the next mission, and who
		UiPanel.make(self, Rect2(560, h - 66 - 38 * extras.size(), 520, 38 * extras.size()), Ui.CYAN, func(c):
			for i in extras.size(): Ui.caption(c, Vector2(0, i * 38 - 6), extras[i][0], 24, extras[i][1]), {"frame": false})
	var news := Trade.news()
	UiPanel.make(self, Rect2(10, 8, 1110, 104), Ui.GOLD, func(c):
		if news.is_empty(): Ui.text(c, Vector2(34, 34), "No news today. Prices are only normally unfair.", 28, Ui.DIM, {"w": 1030.0})
		UiCorp.news_box(c, 1036.0, news), {"skew": 8.0})
	var story := UiEcon.story_target()
	var here: bool = not story.is_empty() and story.region == base.loc.region
	var w := size.x - LAYOUT_X
	var bb := 100.0
	var y := h - 4 * (bb + 8.0) - 134.0 - 168.0 - 8.0
	var o := {"font_size": 40}
	var own := Corps.owner()
	var cb := UiBtn.at(self, Rect2(LAYOUT_X, maxf(8.0, y - 140.0), w, 126), "", func(): UiCorp.open(base, func(): cb_draw()), {"accent": UiCorp.col(own)})
	corp = cb
	cb.painter = func(c: UiBtn, heat: float, ink: Color):
		var hot := heat > 0.5
		var rv := Corps.rep(own)
		UiCorp.logo(c, own, Vector2(62, 60), 30, Ui.TEXT if hot else Color.TRANSPARENT)
		Ui.text(c, Vector2(116, 8), "%s RUNS THIS PLACE" % DB.item("corps", own).name, 32, ink if hot else UiCorp.col(own), {"title": true, "w": w - 160.0})
		Ui.text(c, Vector2(116, 46), "%s  %s" % [Corps.standing(own), UiCorp.signed(rv)], 28, ink if hot else UiCorp.tone(rv), {"title": true, "w": 230.0})
		UiCorp.bar(c, Rect2(360, 58, w - 410.0, 14), own)
		Ui.text(c, Vector2(116, 80), UiCorp.terms(own).capitalize().left(1) + UiCorp.terms(own).substr(1), 24, ink if hot else Ui.DIM, {"w": w - 160.0})
	if story.is_empty():
		_btn(Rect2(LAYOUT_X, y, w, 130), "NO MORE WARS", "You have shot everything with a budget. Contracts still pay.", func(): base.show_tab(1), {"accent": Ui.GOLD, "icon": "star", "font_size": 46})
	elif here:
		_btn(Rect2(LAYOUT_X, y, w, 130), str(story.name).to_upper(), "Next story job. Pays %s." % Ui.cr(int(story.reward)), func(): base.show_tab(1), {"accent": Ui.GOLD, "icon": "star", "font_size": 46, "badge": "NEXT JOB"})
	else:
		_btn(Rect2(LAYOUT_X, y, w, 130), str(story.name).to_upper(), "Next story job is at: %s. Fly there." % str(DB.item("regions", story.region).name).capitalize(), func(): base.leave("map"), {"accent": Ui.GOLD, "icon": "star", "font_size": 46, "badge": "NEXT JOB"})
	y += 138.0
	_btn(Rect2(LAYOUT_X, y, w, bb), "CONTRACTS", "Honest work for dishonest people", func(): base.show_tab(1), {"icon": "skull", "accent": Ui.PINK, "font_size": 40}); y += bb + 8
	var n: int = base.tempt.can
	_btn(Rect2(LAYOUT_X, y, w, bb), "OUTFITTER", ("%d upgrade%s within reach" % [n, "" if n == 1 else "s"]) if n > 0 else "100% refund. Our lawyer quit.", func(): base.show_tab(2), {"icon": "special", "font_size": 40}); y += bb + 8
	var cut := (w - 8.0) * 0.5
	_btn(Rect2(LAYOUT_X, y, cut, bb), "HANGAR", "%d ship%s here" % [Game.ship_stock().size(), "" if Game.ship_stock().size() == 1 else "s"], func(): base.show_tab(3), {"icon": "ship", "font_size": 40})
	_btn(Rect2(LAYOUT_X + cut + 8, y, cut, bb), "MARKET", "Hold %d / %d" % [Game.cargo_used(), Game.cargo_max()], func(): base.show_tab(4), {"icon": "crate", "accent": Ui.GREEN, "font_size": 40}); y += bb + 8
	_btn(Rect2(LAYOUT_X, y, w, bb), "STAR MAP", "Leave before they invoice the parking", func(): base.leave("map"), {"icon": "arrow", "accent": Ui.PURPLE, "font_size": 40}); y += bb + 12
	UiPanel.make(self, Rect2(LAYOUT_X, y + 6, w, 146), Ui.GOLD, func(c): base.draw_temptation(c, Vector2(28, 18), w - 60.0))
	btns.append(cb)
	var nav := [[6, 6], [0, 0], [1, 1], [2, 2], [3, 4], [5, 5]]
	var rows := nav.size()
	for i in nav.size():
		for s in 2:
			var b: Control = btns[nav[i][s]]
			b.focus_neighbor_top = b.get_path_to(btns[nav[posmod(i - 1, rows)][s]])
			b.focus_neighbor_bottom = b.get_path_to(btns[nav[(i + 1) % rows][s]])
			var side: Control = btns[nav[i][1 - s]]
			b.focus_neighbor_left = b.get_path_to(side)
			b.focus_neighbor_right = b.get_path_to(side)
	base.prompts([["move", "Choose"], ["ui_accept", "OK"], ["tabs", "Switch tab"], ["ui_cancel", "Menu"]])

func _btn(r: Rect2, title: String, sub: String, cb: Callable, o: Dictionary) -> void:
	o.sub = sub
	btns.append(UiBtn.at(self, r, title, cb, o))

func cb_draw() -> void:
	if is_instance_valid(corp): corp.queue_redraw()

func grab() -> void: Ui.grab(btns[0])

func _process(dt: float) -> void:
	t += dt
	if t * 50.0 > base.line.length() + 60.0 and balloon: balloon.live = false
