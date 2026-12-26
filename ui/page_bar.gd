extends UiPage
## The bar: the bartender (a drink, a comment, charts) and today's guests (core/people.gd). Pick somebody, then answer on the right.
const PANEL := 600.0
var S := {}
var who := 0                     ## index in seats; 0 = the bartender
var seats := []                  ## Seat buttons
var acts := []                   ## answer buttons of the person selected
var out := {}                    ## last result {text, chips, fight}
var age := 9.0
var panel: UiPanel
var t := 0.0
var talk := 0.0

func open() -> void:
	S = StationArt.style(base.loc.get("look", "port"))
	var w := size.x - PANEL - 24.0
	UiPanel.make(self, Rect2(0, 0, w, size.y), S.trim, _room, {"fill": S.wall.darkened(0.72)})
	UiPanel.make(self, Rect2(0, 0, w, size.y), S.trim, _room_live, {"frame": false, "live": true})
	var gs := People.guests()
	var n := gs.size()
	_seat(People.tender(), Rect2(16, desk() - 375, 330, 380), {})
	var sw := minf(290.0, (w - 370.0) / maxi(n, 1))
	for i in n: _seat(gs[i].p.who, Rect2(364 + (w - 380.0 - sw * n) * 0.5 + sw * i, 0, sw, 340), gs[i])
	for s in seats.slice(1): s.position.y = desk() - 312.0 + 46.0 * (s.position.x + s.size.x * 0.5) / w
	UiPanel.make(self, Rect2(0, 0, w, size.y), S.trim, _counter, {"frame": false})
	for s in seats: UiPanel.make(self, Rect2(s.position, s.size), s.col, s.tag, {"frame": false, "live": true})
	panel = UiPanel.make(self, Rect2(size.x - PANEL, 0, PANEL, size.y), Ui.CYAN, _draw_panel, {"live": true, "fill": Color(Ui.INK, 0.92)})
	for i in seats.size():
		var b: Control = seats[i]
		b.focus_neighbor_left = b.get_path_to(seats[maxi(i - 1, 0)])
		b.focus_neighbor_top = b.get_path_to(b)
		b.focus_neighbor_bottom = b.get_path_to(b)
		b.focus_neighbor_right = b.get_path_to(seats[mini(i + 1, seats.size() - 1)])
	who = 1 if seats.size() > 1 else 0
	_choose(who)

func desk() -> float: return size.y * 0.5 + 225.0          ## height of the counter top at its left end

func _seat(id: String, r: Rect2, g: Dictionary) -> void:
	var b := Seat.new()
	b.id = id
	b.g = g
	b.col = Ui.col_of(DB.item("characters", id))
	b.position = r.position
	b.size = r.size
	b.page = self
	b.i = seats.size()
	for c in b.mouse_entered.get_connections(): b.mouse_entered.disconnect(c.callable)      # the mouse picks people with a click: on the way to the answers it crosses the others
	b.focus_entered.connect(_choose.bind(b.i))
	b.go.connect(func(): if not acts.is_empty(): Ui.grab(_first()))
	add_child(b)
	seats.append(b)

func _first() -> Control:
	for a in acts: if not a.dull: return a
	return acts[0]

## Shows a person on the right.
func _choose(i: int) -> void:
	if i != who: out = {}
	who = i
	age = 9.0 if not out.is_empty() else 0.0
	talk = 0.0
	_fill()

func line() -> String:
	if not out.is_empty(): return out.text
	if who == 0: return People.comment()
	var g: Dictionary = seats[who].g
	return "We have said what there was to say. Come back another day, when I have new problems." if g.used else People.say(g.p)

func _fill() -> void:
	for a in acts:
		a.hide()
		a.queue_free()
	acts.clear()
	var rows := []                                                       # [title, options, callback]
	if not out.is_empty() and not out.get("fight", {}).is_empty():
		rows.append(["STEP OUTSIDE", {"sub": "Pays %s plus wrecks" % Ui.cr(int(out.fight.reward * float(Game.diff().pay))), "accent": Ui.RED, "snd": "go"}, _start.bind(out.fight)])
	elif who == 0:
		var d := People.drink()
		var why := People.drink_blocked()
		var fx: String = "Next mission: %s" % DB.item("buffs", d.buff).name if d.has("buff") else "Does nothing. Honest about it."
		rows.append([d.name, {"sub": fx if why == "" else why, "price": -Encounters.money(d.cr), "dull": why != "", "icon": "special"}, _drink])
		for l in People.charts():
			var far := Systems.info(Systems.other(l, Systems.of()) if Systems.of() in [l.a, l.b] else l.b)
			var poor: bool = int(Game.p.credits) < int(l.open.chart)
			rows.append(["Chart of a hidden lane", {"sub": ("To: %s" % str(far.name).capitalize()) if not poor else "Not enough credits", "price": -int(l.open.chart), "dull": poor, "icon": "arrow", "accent": Ui.PURPLE}, _chart.bind(l)])
	elif not seats[who].g.used:
		var g: Dictionary = seats[who].g
		var list := People.acts(g)
		for i in list.size():
			var a: Dictionary = list[i]
			var why := People.blocked(a)
			var cost: String = Ui.cr(int(a.price)) if a.has("price") else Encounters.cost_text(a)
			rows.append([a.t, {"sub": why if why != "" else str(a.get("hint", "")), "right": cost, "right_col": Ui.RED, "money": cost != "", "dull": why != "", "accent": Ui.GOLD if a.has("job") else Ui.CYAN, "snd": "go" if a.has("job") else "ui_stamp", "icon": "ship" if a.has("job") else ""}, _act.bind(i)])
	var y := size.y - 22.0 - rows.size() * 98.0
	for r in rows:
		r[1].font_size = 32
		acts.append(UiBtn.at(self, Rect2(size.x - PANEL + 20, y, PANEL - 36, 92), r[0], r[2], r[1]))
		y += 98.0
	Ui.chain(acts)
	for a in acts:
		a.focus_neighbor_left = a.get_path_to(seats[who])
		a.focus_neighbor_right = a.get_path_to(a)
	var last: Control = seats[-1]
	last.focus_neighbor_right = last.get_path_to(acts[0] if not acts.is_empty() else last)
	base.prompts([["move", "Who?"], ["ui_accept", "Answer"], ["tabs", "Switch tab"], ["ui_cancel", "Back to the dock"]])

# ---------- what happens ----------
func _act(i: int) -> void:
	var g: Dictionary = seats[who].g
	var r := People.act(g, i)
	if not r.job.is_empty():
		_start(r.job)
		return
	_result(r)

func _drink() -> void:
	var d := People.drink()
	_result({"text": d.line, "chips": People.buy_drink(), "fight": {}})

func _chart(l: Dictionary) -> void:
	if not People.buy_chart(l): return
	_result({"text": "He draws it on a napkin, then charges for the napkin. The lane from %s to %s is on your map." % [str(Systems.info(l.a).name).capitalize(), str(Systems.info(l.b).name).capitalize()], "chips": [[Ui.cr(-int(l.open.chart)), -1], ["New lane", 1]], "fight": {}})

func _result(r: Dictionary) -> void:
	out = r
	age = 0.0
	var good := 0
	for k in r.chips: good += int(k[1])
	Sfx.play("ui_buy" if good > 0 else "text_blip")
	_fill()
	Ui.grab.call_deferred(acts[0] if not r.fight.is_empty() else seats[who])

func _start(m: Dictionary) -> void:
	Game.save()
	base.leave_by(func(): Game.start_mission(m))

func grab() -> void: Ui.grab(seats[who])

func refresh() -> void: pass                 # every change here goes through _result

func back() -> bool:
	if get_viewport().gui_get_focus_owner() in acts:
		Ui.grab(seats[who])
		return true
	return false

func _process(dt: float) -> void:
	t += dt
	age += dt
	talk += dt

# ---------- drawing ----------
func _room(c: Control) -> void:
	var w := c.size.x
	var h := c.size.y
	var q := PackedVector2Array([Vector2(14, 14), Vector2(w - 14, 14), Vector2(w - 14, desk()), Vector2(14, desk())])
	c.draw_colored_polygon(q, S.wall.darkened(0.45))
	Ui.halftone(c, q, Color(S.glow, 0.13), 0.9)
	for i in 12: c.draw_line(Vector2(14 + (i + 1) * (w - 28) / 13.0, 14), Vector2(14 + (i + 1) * (w - 28) / 13.0, desk()), Color(Ui.INK, 0.25), 4.0)
	var win := Rect2(w * 0.62, 118, w * 0.33, h * 0.30)                      # a window with the local view
	StationArt.box(c, win.position.x, win.position.y, win.size.x, win.size.y, Color("05040e"), 9.0)
	for y in 2:                                                              # shelves
		var sy := 210.0 + y * 104.0
		StationArt.box(c, 40, sy, w * 0.52, 13, Color("6a4a30"), 4.0)
		var rng := RandomNumberGenerator.new()
		rng.seed = hash(str(base.loc.id) + str(y))
		var x := 54.0
		while x < w * 0.52:
			var bw := rng.randf_range(15, 27)
			var bh := rng.randf_range(38, 70)
			var col: Color = [S.trim, S.glow, Ui.PINK, Ui.GREEN, Ui.PURPLE, Color("c8d0e8")][rng.randi() % 6].darkened(0.25)
			Ui.ink_poly(c, StationArt.pv(Vector2(x, sy), [[0, 0], [0, -bh * 0.62], [bw * 0.3, -bh * 0.78], [bw * 0.3, -bh], [bw * 0.7, -bh], [bw * 0.7, -bh * 0.78], [bw, -bh * 0.62], [bw, 0]]), col, 2.5)
			c.draw_rect(Rect2(x + 2, sy - bh * 0.42, bw - 4, bh * 0.22), Color(Ui.PAPER, 0.8))
			x += bw + rng.randf_range(5, 15)
	for i in 3: StationArt.prop(c, S.prop, Vector2(w * (0.60 + 0.15 * i), desk() + 6), 1.1, i * 7 + hash(base.loc.id) % 9)

func _room_live(c: UiPanel) -> void:
	var w := c.size.x
	var h := c.size.y
	var win := Rect2(w * 0.62, 118, w * 0.33, h * 0.30)
	var sy := Systems.info(Systems.of())
	var m := win.get_center() + Vector2(win.size.x * 0.14, 8)
	Celestial.body(c, sy.star, m, win.size.y * 0.30, Ui.col_of(sy), t)
	for i in 3:
		var u := fposmod(t * (0.05 + 0.02 * i) + i * 0.4, 1.0)
		var p := win.position + Vector2(win.size.x * (0.04 + 0.92 * u), win.size.y * (0.2 + 0.28 * i))
		c.draw_line(p - Vector2(minf(30, win.size.x * 0.92 * u), 0), p, Color(Ui.ORANGE, 0.7), 3.0, true)
		c.draw_circle(p, 3.5, Color.WHITE, true, -1.0, true)
	c.draw_line(win.position + Vector2(win.size.x * 0.5, 0), win.position + Vector2(win.size.x * 0.5, win.size.y), Ui.INK, 11.0)
	Ui.neon(c, Ui.closed(Ui.quad(win, 0, 0)), Color(S.trim, 0.8), 3.0, 0.6)
	var on := 0.35 if fmod(t, 4.7) < 0.1 else 0.85 + 0.15 * sin(t * 6.0)       # the name in neon
	Ui.text(c, Vector2(44, 28), base.loc.bar.name, 62, Color(Ui.PINK.lerp(Color.WHITE, 0.35), on), {"title": true, "w": w * 0.72, "ink": 18, "ink_col": Color(Ui.PINK.darkened(0.55), on)})
	for i in 3:                                                              # lamps on a wire
		var x := w * (0.2 + 0.3 * i)
		var a := sin(t * 0.8 + i) * 0.05
		var p := Vector2(x + a * 180.0, h * 0.40 - 150.0)
		var fl := 0.10 + 0.012 * sin(t * 9.0 + i * 3)
		c.draw_colored_polygon(PackedVector2Array([p + Vector2(-26, 0), p + Vector2(26, 0), p + Vector2(190, h * 0.40), p + Vector2(-190, h * 0.40)]), Color(S.glow, fl))
	for i in 7:                                                              # smoke
		var u := fposmod(t * 0.06 + i * 0.143, 1.0)
		c.draw_circle(Vector2(w * 0.55 + i * 70 + sin(t * 0.5 + i) * 30, h * 0.62 - u * h * 0.4), 22 + 40 * u, Color(Ui.TEXT, 0.035 * sin(u * PI)), true, -1.0, true)

func _counter(c: Control) -> void:
	var w := c.size.x
	var h := c.size.y
	var y := desk()
	var q := PackedVector2Array([Vector2(12, y), Vector2(w - 12, y + 46), Vector2(w - 12, y + 76), Vector2(12, y + 34)])
	var f := PackedVector2Array([Vector2(12, y + 34), Vector2(w - 12, y + 76), Vector2(w - 12, h - 12), Vector2(12, h - 12)])
	Ui.ink_poly(c, f, S.wall.lightened(0.04), 4.0)
	Ui.halftone(c, f, Color(Ui.INK, 0.45), 0.9)
	for i in 9: c.draw_line(f[0].lerp(f[1], (i + 1) / 10.0), f[3].lerp(f[2], (i + 1) / 10.0), Color(Ui.INK, 0.45), 6.0)
	Ui.ink_poly(c, q, Color("8a5a34").lerp(S.trim, 0.12), 5.0)
	c.draw_line(q[0] + Vector2(20, 9), q[1] + Vector2(-20, 9), Color(1, 1, 1, 0.25), 4.0, true)
	Ui.neon(c, PackedVector2Array([f[0] + Vector2(4, 12), f[1] + Vector2(-4, 12)]), S.trim, 4.0, 1.2)
	for i in seats.size():                                                   # everybody has something to hold
		var s: Seat = seats[i]
		var x: float = s.position.x + s.size.x * 0.82
		var o := Vector2(x, y + 16 + 46.0 * x / w)
		Ui.ink_poly(c, StationArt.pv(o, [[-15, 0], [-19, -44], [19, -44], [15, 0]]), Color(0.85, 0.95, 1.0, 1.0).darkened(0.25), 3.0)
		c.draw_colored_polygon(StationArt.pv(o, [[-13, -3], [-15, -28], [15, -28], [13, -3]]), [Ui.ORANGE, Ui.GREEN, Ui.PINK, Ui.CYAN][(i + hash(s.id)) % 4])

func _draw_panel(c: UiPanel) -> void:
	var s: Seat = seats[who]
	c.edge = s.col
	var w := c.size.x
	var ch: Dictionary = DB.item("characters", s.id)
	Ui.text(c, Vector2(30, 18), ch.name, 46, s.col, {"title": true, "w": w - 60.0})
	var role: String = "Bartender" if who == 0 else {"rumour": "Knows something", "fixer": "Has work", "dealer": "Has goods", "story": "Has a story", "chat": "Has time"}[seats[who].g.p.kind]
	Ui.text(c, Vector2(32, 74), role, 25, Ui.DIM)
	c.draw_line(Vector2(30, 114), Vector2(w - 36, 114), Color(s.col, 0.35), 2.0)
	var room := c.size.y - 150.0 - 40.0 - acts.size() * 98.0 - (100.0 if not out.is_empty() else 0.0)
	var job := {}
	if who > 0 and out.is_empty() and not s.g.used and s.g.p.kind == "fixer": job = People.acts(s.g)[0].job
	if not job.is_empty(): room -= 170.0
	var fs := 33
	var tx := line()
	while fs > 24 and Ui.para_h(tx, w - 72.0, fs) > room: fs -= 1
	var y := 134.0 + Ui.para(c, Vector2(34, 134), tx, w - 72.0, fs, Ui.TEXT, {"chars": int(talk * 70.0)})
	if not job.is_empty():
		y = c.size.y - 40.0 - acts.size() * 98.0 - 158.0
		Ui.text(c, Vector2(34, y), str(job.name).to_upper(), 34, Ui.GOLD, {"title": true, "w": w - 80.0})
		for i in 5:
			if i < int(job.get("danger", 1)): Ui.icon(c, "skull", Vector2(50 + i * 36, y + 66), 13, Ui.RED)
			else: c.draw_circle(Vector2(50 + i * 36, y + 66), 4, Color(Ui.DIM, 0.6))
		Ui.text(c, Vector2(240, y + 48), "Pays %s" % Ui.cr(int(job.reward * float(Game.diff().pay))), 30, Ui.GREEN, {"title": true})
		var more := ""
		if job.has("part"): more = "And a part: %s" % Arms.title(job.part)
		elif job.has("deliver"): more = "To: %s" % str(DB.item("locations", job.deliver).name).capitalize()
		if more != "": Ui.text(c, Vector2(34, y + 92), more, 25, Ui.GREEN, {"w": w - 80.0})
	if not out.is_empty():
		var x := 34.0
		var yy := y + 18.0
		for i in out.chips.size():
			var a := clampf((age - 0.35 - 0.16 * i) * 6.0, 0.0, 1.0)
			var kc: Color = [Ui.RED, Ui.GOLD, Ui.GREEN][int(out.chips[i][1]) + 1]
			var tw := Ui.title_font().get_string_size(str(out.chips[i][0]), 0, -1, 26).x + 32.0
			var f := 26 if tw < w - 70.0 else 24
			if x + tw > w - 30.0 and x > 34.0:
				x = 34.0
				yy += 52.0
			if a > 0.0: Ui.caption(c, Vector2(x, yy - 8.0 * (1.0 - a)), str(out.chips[i][0]), f, Color(kc, a), Color(Ui.INK, a))
			x += tw + 14.0

class Seat extends UiBtn:
	var id := ""
	var g := {}
	var col := Ui.CYAN
	var page
	var i := 0
	var hover := 0.0
	func _process(dt: float) -> void:
		super(dt)
		set_process(true)
		scale = Vector2.ONE
		hover = move_toward(hover, 1.0 if is_hovered() else 0.0, dt * 8.0)
	func _draw() -> void:
		var on: bool = page.who == i
		var k := 1.0 if on else 0.0
		if on: Ui.rays(self, Vector2(size.x * 0.5, size.y * 0.52), size.x * 0.62, 14, Color(col, 0.16 + 0.08 * heat), t * 0.2)
		var talking: bool = on and page.talk * 70.0 < page.line().length()
		var pad := 10.0 - 10.0 * k
		Portraits.draw(self, id, Rect2(pad, size.y - size.x - 8 + pad, size.x - pad * 2.0, size.x + 8 - pad), t + i * 1.7, talking, true)
	## Name tag on the counter's front; drawn above it.
	func tag(c: Control) -> void:
		var on: bool = page.who == i
		var h := maxf(heat, hover * 0.4)
		var label: String = DB.item("characters", id).name
		var tw := minf(size.x - 20.0, Ui.title_font().get_string_size(label, 0, -1, 28).x)
		var q := Ui.quad(Rect2(size.x * 0.5 - tw * 0.5 - 16, size.y + 66, tw + 32, 44), 7.0, 1.5, 3)
		c.draw_colored_polygon(q, Ui.INK.lerp(Ui.CYAN, h))
		Ui.neon(c, Ui.closed(q), Color(col, 0.9).lerp(Color.WHITE, h), 2.5, 0.6 + h)
		Ui.text(c, Vector2(size.x * 0.5 - tw * 0.5, size.y + 70), label, 28, Ui.TEXT.lerp(Ui.INK, 1.0 if h > 0.5 else 0.0), {"title": true, "w": tw + 2.0})
		var used: bool = g.get("used", false)
		if i > 0 and not used:                                                 # there is something in it for you
			var ic: String = {"rumour": "special", "fixer": "ship", "dealer": "crate", "story": "star", "chat": "star"}[g.p.kind]
			var p := Vector2(size.x * 0.84, size.y - size.x * 0.92 + 5.0 * sin(t * 2.4 + i))
			c.draw_circle(p, 27, Ui.INK, true, -1.0, true)
			c.draw_circle(p, 23, Ui.TEXT, true, -1.0, true)
			Ui.icon(c, ic, p, 13, {"fixer": Ui.ORANGE, "rumour": Ui.PURPLE, "dealer": Ui.GREEN}.get(g.p.kind, Ui.GOLD))
		elif used: Ui.icon(c, "check", Vector2(size.x * 0.84, size.y - size.x * 0.9), 13, Ui.GREEN)
		if on: Ui.icon(c, "up", Vector2(size.x * 0.5, size.y + 126 + 4.0 * absf(sin(t * 4.0))), 13, Ui.GOLD)
