extends UiScreen
## A station: header with four sections and their pages (UiPort), one page, the keeper below.
## args: {"tab": page id}
const MID := 990.0            ## middle of the header tabs
var came := ""               ## the page before this one
var loc := {}
var tab := "dock"
var page: UiPage
var header: UiPanel
var strip: UiPanel
var face: UiPortrait
var line := ""
var line_t := 0.0
var shown_credits := 0.0
var sec_btns := []
var tab_btns := []
var said := 99.0             ## since the keeper answered something
var tempt := {}
var arriving := false
var fresh := []            ## jump lanes that opened just now
var scene: UiBackdrop
var coach: UiCoach

func _init() -> void:
	music = "base"
	loc = DB.item("locations", Game.p.loc)
	tab = str(Game.args.get("tab", "dock"))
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
	sec_btns.clear()
	var x := MID - UiPort.SECTIONS.size() * 95.0
	for i in UiPort.SECTIONS.size():
		var c := UiTab.new()
		c.text = UiPort.SECTIONS[i]
		c.fs = 27
		c.position = Vector2(x + i * 190.0, 5)
		c.size = Vector2(186, 42)
		c.pick.connect(func(): if not UiPort.open_in(i).is_empty(): show_tab(UiPort.open_in(i)[0]))
		stage.add_child(c)
		sec_btns.append(c)
	strip = UiPanel.make(stage, Rect2(40, H - 60 - 146, W - 80, 134), Ui.color_loc(loc), _draw_strip, {"skew": 8.0})
	face = UiPortrait.make(strip, Rect2(18, 8, 118, 118), loc.keeper.id)
	face.talk(line.length() * 0.05)
	coach = UiCoach.new()
	coach.size = Vector2(W, H)
	stage.add_child(coach)
	show_tab(tab, true)

## The pages of this section, in the middle of the header.
func _page_tabs() -> void:
	for b in tab_btns: b.queue_free()
	tab_btns.clear()
	var ids := UiPort.in_section(UiPort.section(tab))
	var wide := func(k): return Ui.title_font().get_string_size(UiPort.title(k), 0, -1, 34).x + 44.0
	var x: float = MID - ids.reduce(func(a, k): return a + wide.call(k) + 4.0, 0.0) * 0.5
	for k in ids:
		var c := UiTab.new()
		c.text = UiPort.title(k)
		c.on = k == tab
		c.shut = not UiCoach.open_now(k)
		c.position = Vector2(x, 43)
		c.size = Vector2(wide.call(k), 58)
		c.pick.connect(show_tab.bind(k))
		c.set_meta("id", k)
		stage.add_child(c)
		stage.move_child(c, header.get_index() + 1)
		tab_btns.append(c)
		x += c.size.x + 4.0
	for i in sec_btns.size():
		sec_btns[i].on = i == UiPort.section(tab)
		sec_btns[i].shut = UiPort.open_in(i).is_empty()
		sec_btns[i].mark = i == 2 and tempt.can > 0
		sec_btns[i].queue_redraw()
	header.queue_redraw()

func show_tab(id: String, first := false) -> void:
	if id == tab and not first: return
	if not first and not UiCoach.open_now(id):
		Sfx.play("ui_deny")
		say("Closed. It opens %s." % UiCoach.opens(id))
		toast("%s OPENS %s" % [UiPort.title(id), UiCoach.opens(id).to_upper()], Ui.GOLD)
		return
	if not first:
		Sfx.play("ui_page")
		UiCoach.done(coach.id)              # the page was seen, the tip was read
	came = "" if first else tab
	tab = id
	said = 99.0
	if page:                     # never free() here: one of its buttons may be the one being pressed
		page.hide()
		page.queue_free()
	page = load(UiPort.PAGES[id][2]).new()
	page.base = self
	page.id = id
	page.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var tall := _tall()
	scene.dim = 0.0 if id == "dock" else 0.45
	scene.queue_redraw()
	page.position = Vector2(40, 112)
	page.size = Vector2(W - 80, H - 112 - 60 - (12.0 if tall else 160.0))
	stage.add_child(page)
	stage.move_child(page, 1)
	page.open()
	page.grab()
	_page_tabs()
	if not first: Ui.pop(page, 0.0, Vector2(36, 0))
	coach.at_top = id == "dock"
	coach.side = id == "bar"
	coach.show_tip(UiCoach.for_page(page))
	_below()
	strip.queue_redraw()

func _tall() -> bool: return tab in ["dock", "bar"]                 # full height, no keeper below

## Below a page there is one thing: Dolores with a tip, or the keeper (for a while when he answers, always without a tip).
func _below() -> void:
	var answer := said < 5.0 and not _tall()
	coach.visible = coach.id != "" and not answer
	strip.visible = not _tall() and not coach.visible

func say(s: String) -> void:
	line = s
	line_t = 0.0
	said = 0.0
	_below()
	face.talk(s.length() * 0.05)
	strip.queue_redraw()

func _process(dt: float) -> void:
	if said < 5.0:
		said += dt
		if said >= 5.0: _below()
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
	for b in tab_btns: b.shut = not UiCoach.open_now(b.get_meta("id"))
	for b in tab_btns: b.queue_redraw()
	sec_btns[2].mark = tempt.can > 0
	for i in sec_btns.size(): sec_btns[i].shut = UiPort.open_in(i).is_empty()
	for b in sec_btns: b.queue_redraw()
	header.queue_redraw()
	strip.queue_redraw()
	page.refresh()
	var tip := UiCoach.for_page(page)              # an upgrade done: on to the next tip
	if tip.is_empty() or tip[0] != coach.id: coach.show_tip(tip)
	_below()

func _draw_header(c: Control) -> void:
	c.draw_rect(Rect2(-600, 0, W + 1200, 98), Color(Ui.INK, 0.88))
	Ui.neon(c, PackedVector2Array([Vector2(-600, 98), Vector2(W + 600, 98)]), Ui.color_loc(loc), 3.0, 0.8)
	Ui.text(c, Vector2(44, 6), loc.name, 48, Ui.TEXT, {"title": true, "w": 450.0})
	Ui.text(c, Vector2(46, 62), "%s, day %d" % [str(Systems.info(Systems.of()).name).capitalize(), int(Game.p.day)], 24, Ui.DIM)
	Ui.icon(c, "coin", Vector2(W - 60, 50), 24, Ui.GOLD)
	var diff := float(Game.p.credits) - shown_credits
	var col := Ui.GOLD if absf(diff) < 1.0 else (Ui.GREEN if diff > 0 else Ui.RED)
	Ui.text(c, Vector2(W - 400, 18), Ui.num(int(round(shown_credits))), 56, col, {"title": true, "w": 300.0, "al": 2})
	if tab_btns.is_empty(): return
	if not Pad.device_changed.is_connected(c.queue_redraw): Pad.device_changed.connect(c.queue_redraw)
	Ui.key(c, Vector2(tab_btns[0].position.x - 50, 52), Pad.glyph("tab_prev"))
	Ui.key(c, Vector2(tab_btns[-1].position.x + tab_btns[-1].size.x + 12, 52), Pad.glyph("tab_next"))

func _draw_strip(c: Control) -> void:
	Ui.text(c, Vector2(156, 10), loc.keeper.name, 26, Ui.color_loc(loc), {"title": true})
	Ui.para(c, Vector2(156, 44), line, 860.0 if UiPort.section(tab) == 2 else 1600.0, 28, Ui.TEXT, {"chars": int(line_t * 55.0)})
	if UiPort.section(tab) == 2: draw_temptation(c, Vector2(1080, 12), 720.0)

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
		"sell": page.sell()

func _step_tab(d: int) -> void: show_tab(UiPort.step(tab, d))

func refocus() -> void: page.grab()

func on_cancel() -> void:
	if page.back(): return
	Sfx.play("ui_back")
	if tab != "dock": show_tab("dock")
	else: menu()

## Before a mission: what it is, and its small print in plain sight. One press more, but nobody flies by accident.
func sign_on(plain: Dictionary) -> void:
	var m := Pact.sign_job(plain)
	var s := "" if not m.has("goal") else "Goal: %s\n" % m.goal
	s += "You keep what you find." if m.get("kind", "") == "overtime" else "Pays %s." % Ui.cr(load("res://ui/page_jobs.gd").fee(m))
	var print_ := Array(m.get("riders", [])).map(func(id): return DB.item("riders", id))
	if not print_.is_empty(): s += "\n\nSMALL PRINT"
	for r in print_: s += "\n%s: %s" % [str(r.name).to_upper(), r.desc]
	UiModal.ask(stage, str(m.get("name", "A job")).to_upper(), s, [["FLY IT", func():
		Game.save()
		leave_by(func(): Game.start_mission(plain)), {"accent": Ui.GREEN, "snd": "go"}], ["NOT NOW", Callable()]], Ui.GOLD, 0, 1150.0)

func menu() -> void:
	var o := [["BACK TO WORK", Callable()], ["WHAT SHOULD I DO NOW?", advise.bind(), {"accent": Ui.GREEN}], ["HANDBOOK", func(): UiHandbook.open.call_deferred(stage), {"accent": Ui.GOLD}], ["OPTIONS", func(): UiOptions.open.call_deferred(stage)]]
	if UiFeedback.me: o.append(["FEEDBACK", func(): UiFeedback.me.open.call_deferred(), {"accent": Ui.GOLD}])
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
			show_tab("dock")
			page.grab.call_deferred()
		"jobs", "outfit": show_tab(go)

class UiTab extends Control:
	signal pick
	var text := ""
	var on := false
	var shut := false
	var hover := false
	var fs := 34
	var mark := false                ## something can be bought in there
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
		Ui.text(self, Vector2(0, (size.y - fs * 1.45) * 0.5 + 4.0), text, fs, Ui.INK if on else (Ui.TEXT if hover else (Ui.DIM if not shut else Color(Ui.DIM, 0.28))), {"title": true, "w": size.x, "al": 1})
		if mark: Ui.icon(self, "up", Vector2(size.x - 24, size.y * 0.5), 9, Ui.INK if on else Ui.GREEN)
