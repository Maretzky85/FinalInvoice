extends UiScreen
## A station: header with tabs, one page (dock, jobs, outfitter, hangar, market, bar), keeper strip with the next temptation.
## args: {"tab": index}
const TABS := [["DOCK", "res://ui/page_dock.gd"], ["JOBS", "res://ui/page_jobs.gd"], ["OUTFITTER", "res://ui/page_outfitter.gd"], ["HANGAR", "res://ui/page_hangar.gd"], ["MARKET", "res://ui/page_market.gd"], ["BAR", "res://ui/page_bar.gd"]]
var loc := {}
var tab := 0
var page: UiPage
var header: UiPanel
var strip: UiPanel
var face: UiPortrait
var line := ""
var line_t := 0.0
var shown_credits := 0.0
var tab_btns := []
var tempt := {}
var arriving := false
var fresh := []            ## jump lanes that opened just now
var scene: UiBackdrop
var coach: UiCoach

func _init() -> void:
	music = "base"
	loc = DB.item("locations", Game.p.loc)
	tab = int(Game.args.get("tab", 0))
	shown_credits = float(Game.p.credits)
	line = loc.keeper.lines.pick_random()
	fresh = Systems.update()
	arriving = Game.p.flags.get("landed", "") != Game.p.loc
	Game.p.flags.landed = Game.p.loc
	UiEcon.remember_here()
	Bounties.board()                              # saved now, so that the rewards on show stay the same
	Game.save()

func _ready() -> void:
	super()
	Game.changed.connect(_changed)
	if arriving: _welcome()
	if Game.args.get("lab", false):
		Game.args.erase("lab")
		UiDev.open.call_deferred(stage)
	if not fresh.is_empty(): toast("NEW LANE: %s TO %s" % [Systems.info(fresh[0].a).name, Systems.info(fresh[0].b).name], Ui.GREEN)

func backdrop() -> void: scene = UiBackdrop.make(self, loc.get("look", "port"), 0.0)

func build() -> void:
	tempt = UiEcon.temptation()
	header = UiPanel.make(stage, Rect2(0, 0, W, 104), Ui.CYAN, _draw_header, {"frame": false})
	tab_btns.clear()
	var x := 566.0
	for i in TABS.size():
		var w := Ui.title_font().get_string_size(TABS[i][0], 0, -1, 34).x + 44.0
		var c := UiTab.new()
		c.text = TABS[i][0]
		c.position = Vector2(x, 20)
		c.size = Vector2(w, 66)
		c.pick.connect(show_tab.bind(i))
		c.shut = not UiCoach.open_now(UiCoach.PLACES[i])
		stage.add_child(c)
		tab_btns.append(c)
		x += w + 4.0
	strip = UiPanel.make(stage, Rect2(40, H - 60 - 146, W - 80, 134), Ui.color_loc(loc), _draw_strip, {"skew": 8.0})
	face = UiPortrait.make(strip, Rect2(18, 8, 118, 118), loc.keeper.id)
	face.talk(line.length() * 0.05)
	coach = UiCoach.new()
	coach.size = Vector2(W, H)
	stage.add_child(coach)
	show_tab(tab, true)

func show_tab(i: int, first := false) -> void:
	if i == tab and not first: return
	if not first and not UiCoach.open_now(UiCoach.PLACES[i]):
		Sfx.play("ui_deny")
		say("Closed. It opens %s." % UiCoach.opens(UiCoach.PLACES[i]))
		toast("%s OPENS %s" % [TABS[i][0], UiCoach.opens(UiCoach.PLACES[i]).to_upper()], Ui.GOLD)
		return
	if not first: Sfx.play("ui_page")
	if not first: UiCoach.done(coach.id)              # the page was seen, the tip was read
	tab = posmod(i, TABS.size())
	if page:                     # never free() here: one of its buttons may be the one being pressed
		page.hide()
		page.queue_free()
	page = load(TABS[tab][1]).new()
	page.base = self
	page.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var dock := tab in [0, 5]                 # full height, no keeper strip
	strip.visible = not dock
	scene.dim = 0.0 if tab == 0 else 0.45
	scene.queue_redraw()
	page.position = Vector2(40, 112)
	page.size = Vector2(W - 80, H - 112 - 60 - (12.0 if dock else 160.0))
	stage.add_child(page)
	stage.move_child(page, 1)
	page.open()
	page.grab()
	for j in tab_btns.size():
		tab_btns[j].on = j == tab
		tab_btns[j].queue_redraw()
	if not first: Ui.pop(page, 0.0, Vector2(36, 0))
	coach.at_top = dock
	coach.side = tab == 5
	coach.show_tip(UiCoach.for_tab(tab, page))

func say(s: String) -> void:
	line = s
	line_t = 0.0
	face.talk(s.length() * 0.05)
	strip.queue_redraw()

func _process(dt: float) -> void:
	var want := float(Game.p.credits)
	if absf(shown_credits - want) > 0.5:
		shown_credits = lerpf(shown_credits, want, 1.0 - exp(-dt * 9.0))
		if absf(shown_credits - want) < 1.0: shown_credits = want
		header.queue_redraw()
	if line_t < 9.0:
		line_t += dt
		strip.queue_redraw()

func _changed() -> void:
	if leaving or not is_inside_tree(): return
	Game.save.call_deferred()
	tempt = UiEcon.temptation()
	for i in tab_btns.size():
		tab_btns[i].shut = not UiCoach.open_now(UiCoach.PLACES[i])
		tab_btns[i].queue_redraw()
	header.queue_redraw()
	strip.queue_redraw()
	page.refresh()
	var tip := UiCoach.for_tab(tab, page)              # an upgrade done: on to the next tip
	if tip.is_empty() or tip[0] != coach.id: coach.show_tip(tip)

func _draw_header(c: Control) -> void:
	c.draw_rect(Rect2(-600, 0, W + 1200, 98), Color(Ui.INK, 0.88))
	Ui.neon(c, PackedVector2Array([Vector2(-600, 98), Vector2(W + 600, 98)]), Ui.color_loc(loc), 3.0, 0.8)
	Ui.text(c, Vector2(44, 6), loc.name, 48, Ui.TEXT, {"title": true, "w": 450.0})
	Ui.text(c, Vector2(46, 62), "%s, day %d" % [str(Systems.info(Systems.of()).name).capitalize(), int(Game.p.day)], 24, Ui.DIM)
	Ui.icon(c, "coin", Vector2(W - 60, 50), 24, Ui.GOLD)
	var diff := float(Game.p.credits) - shown_credits
	var col := Ui.GOLD if absf(diff) < 1.0 else (Ui.GREEN if diff > 0 else Ui.RED)
	Ui.text(c, Vector2(W - 400, 18), Ui.num(int(round(shown_credits))), 56, col, {"title": true, "w": 300.0, "al": 2})
	if not Pad.device_changed.is_connected(c.queue_redraw): Pad.device_changed.connect(c.queue_redraw)
	Ui.key(c, Vector2(tab_btns[0].position.x - 50, 32), Pad.glyph("tab_prev"))
	Ui.key(c, Vector2(tab_btns[-1].position.x + tab_btns[-1].size.x + 12, 32), Pad.glyph("tab_next"))

func _draw_strip(c: Control) -> void:
	Ui.text(c, Vector2(156, 10), loc.keeper.name, 26, Ui.color_loc(loc), {"title": true})
	Ui.para(c, Vector2(156, 44), line, 860.0, 28, Ui.TEXT, {"chars": int(line_t * 55.0)})
	draw_temptation(c, Vector2(1080, 12), 720.0)

func draw_temptation(c: Control, at: Vector2, w: float) -> void:
	var n: Dictionary = tempt.next
	if tempt.can > 0:
		Ui.icon(c, "up", at + Vector2(14, 17), 14, Ui.GREEN)
		Ui.text(c, at + Vector2(38, 2), "%d upgrade%s you can afford right now" % [tempt.can, "" if tempt.can == 1 else "s"], 25, Ui.GREEN, {"w": w - 40.0})
	else: Ui.text(c, at + Vector2(0, 2), "Nearly yours:", 25, Ui.DIM)
	if n.is_empty(): return
	Ui.text(c, at + Vector2(0, 38), str(n.name).to_upper(), 32, Ui.GOLD, {"title": true, "w": w - 280.0})
	Ui.text(c, at + Vector2(w - 270, 42), "only %s short" % Ui.cr(n.short), 26, Ui.TEXT, {"w": 260.0, "al": 2})
	Ui.bar(c, Rect2(at + Vector2(2, 84), Vector2(w - 14, 18)), float(Game.p.credits) / float(n.cost), Ui.GOLD)

func _welcome() -> void:
	var p := UiPanel.make(stage, Rect2(0, H * 0.5 - 130, W, 250), Ui.color_loc(loc), func(c):
		c.draw_colored_polygon(PackedVector2Array([Vector2(-700, 20), Vector2(W + 700, 0), Vector2(W + 700, 220), Vector2(-700, 250)]), Color(Ui.INK, 0.94))
		Ui.neon(c, PackedVector2Array([Vector2(-700, 20), Vector2(W + 700, 0)]), Ui.color_loc(loc), 5.0)
		Ui.neon(c, PackedVector2Array([Vector2(-700, 250), Vector2(W + 700, 220)]), Ui.color_loc(loc), 5.0)
		Ui.text(c, Vector2(0, 32), loc.name, 120, Ui.color_loc(loc), {"title": true, "w": W, "al": 1, "ink": 16})
		Ui.text(c, Vector2(0, 178), loc.desc, 32, Ui.TEXT, {"w": W, "al": 1}), {"frame": false})
	p.z_index = 30
	var tw := p.create_tween()
	p.position.x = -W * 1.2
	tw.tween_property(p, "position:x", 0.0, 0.3).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	tw.tween_interval(1.5)
	tw.tween_property(p, "position:x", W * 1.4, 0.25).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
	tw.tween_callback(p.queue_free)
	Sfx.play("ui_stamp")

func on_action(a: String) -> void:
	match a:
		"tab_prev": _step_tab(-1)
		"tab_next": _step_tab(1)
		"alt": page.alt()
		"pause": menu()

## The next tab that is open.
func _step_tab(d: int) -> void:
	var i := posmod(tab + d, TABS.size())
	while not UiCoach.open_now(UiCoach.PLACES[i]): i = posmod(i + d, TABS.size())
	show_tab(i)

func refocus() -> void: page.grab()

func on_cancel() -> void:
	if page.back(): return
	Sfx.play("ui_back")
	if tab != 0: show_tab(0)
	else: menu()

func menu() -> void:
	var o := [["BACK TO WORK", Callable()], ["WHAT SHOULD I DO NOW?", advise.bind(), {"accent": Ui.GREEN}], ["HANDBOOK", func(): UiHandbook.open.call_deferred(stage), {"accent": Ui.GOLD}], ["OPTIONS", func(): UiOptions.open.call_deferred(stage)]]
	if Dev.on(): o.append(["TEST LAB", func(): UiDev.open.call_deferred(stage), {"accent": Ui.GREEN}])
	o.append(["LEAVE TO TITLE", func():
		Game.save()
		leave("title"), {"accent": Ui.RED}])
	UiModal.ask(stage, "COFFEE BREAK", "Progress is saved. It always is. We keep records.", o)

## The next sensible steps, each one press away (core/advice.gd).
func advise() -> void:
	var o := Advice.steps().map(func(q): return [q.title, _take.bind(q.go), {"sub": q.text, "h": 96.0, "accent": Ui.GOLD if q.go == "story" else Ui.CYAN}])
	o.append(["I WILL THINK ABOUT IT", Callable()])
	UiModal.ask.call_deferred(stage, "DOLORES, WHAT NOW?", "%d of 20 wars done. First things first, dear:" % Advice.done(), o, Ui.GOLD, 0, 1300.0)

func _take(go: String) -> void:
	match go:
		"story":
			show_tab(0)
			page.grab.call_deferred()
		"jobs": show_tab(1)
		"outfit": show_tab(2)

class UiTab extends Control:
	signal pick
	var text := ""
	var on := false
	var shut := false
	var hover := false
	func _init() -> void:
		mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
		mouse_entered.connect(func(): hover = true; queue_redraw())
		mouse_exited.connect(func(): hover = false; queue_redraw())
	func _gui_input(e: InputEvent) -> void:
		if e is InputEventMouseButton and e.pressed and e.button_index == MOUSE_BUTTON_LEFT: pick.emit()
	func _draw() -> void:
		var r := Rect2(Vector2(4, 4), size - Vector2(8, 10))
		if on:
			var q := Ui.quad(r, 12.0, 0.0)
			draw_colored_polygon(q, Ui.GOLD)
			Ui.halftone(self, q, Color(1, 1, 1, 0.35), 0.8)
			draw_polyline(Ui.closed(q), Ui.INK, 6.0, true)
			Ui.neon(self, Ui.closed(q), Color.WHITE, 2.0, 0.8)
		Ui.text(self, Vector2(0, 9), text, 34, Ui.INK if on else (Ui.TEXT if hover else (Ui.DIM if not shut else Color(Ui.DIM, 0.28))), {"title": true, "w": size.x, "al": 1})
