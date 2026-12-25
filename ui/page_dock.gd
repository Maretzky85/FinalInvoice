extends UiPage
## The station as a place: five buildings, your ship on its pad, the keeper, the next story job (focused on arrival, so a mission is one press away).
## A hot spot opens the tab with the same content.
const PARTS := {                 ## building: tab, left edge and width (of 1840), height share, how far in front, visible flank
	"jobs": [1, 372, 288, 0.80, 14, 1], "hangar": [3, 706, 428, 0.84, 0, 0], "market": [4, 1180, 288, 0.80, 14, -1],
	"bar": [5, 8, 312, 0.92, 28, 1], "outfit": [2, 1520, 312, 0.92, 28, -1]}
const NAMES := {"bar": "BAR", "jobs": "JOBS", "hangar": "SHIP DEALER", "market": "EXCHANGE", "outfit": "OUTFITTER"}
var S := {}
var ground := 0.0                ## baseline of the back row
var spots := {}
var corp: UiBtn
var pad: UiBtn
var plate: UiBtn
var life: UiPanel
var folk := []                   ## walkers: [x, y, speed, n, phase, pause]
var t := 0.0
var said := 0.0
var dark := []                   ## buildings that are still closed for a new pilot, see _open_now()

func open() -> void:
	var h := size.y
	S = StationArt.style(base.loc.get("look", "port"))
	ground = h - 356.0
	UiPanel.make(self, Rect2(Vector2.ZERO, size), Ui.CYAN, _plaza, {"frame": false})
	for k in ["jobs", "hangar", "market", "bar", "outfit"]:
		var a: Array = PARTS[k]
		var b := Building.new()
		b.role = k
		b.S = S
		b.sign = str(base.loc.bar.name) if k == "bar" else str(S.signs[k])
		b.note = _note(k)
		var bh := minf((ground - 215.0) * float(a[3]), 330.0)
		var mx := 10.0 if k == "bar" else 56.0          # a layer left of the window edge would not be drawn at all
		b.house = Rect2(mx, 150, a[2], bh)
		b.side = a[5]
		b.position = Vector2(float(a[1]) - mx, ground + float(a[4]) - bh - 150.0)
		b.size = Vector2(float(a[2]) + 112.0, bh + 150.0 + 84.0)
		b.go.connect(func(): base.show_tab(int(a[0])))
		add_child(b)
		spots[k] = b
	dark = PARTS.keys().filter(func(k): return not _open_now(k))
	var lit: Array = Game.p.flags.get("dock_lit", [])
	for k in spots:
		var b: Building = spots[k]
		if k in dark:
			b.off = 1.0
			b.note = "Lights out. You may still knock."
		elif not k in lit and k != "outfit":
			if not (UiCoach.rookie() and int(Game.p.stats.missions) > 0): b.fresh = -1.0
			else:
				b.off = 1.0
				b.fresh = 0.7 + 0.8 * spots.keys().find(k) * 0.3
			lit.append(k)
	Game.p.flags["dock_lit"] = lit
	life = UiPanel.make(self, Rect2(Vector2.ZERO, size), Ui.CYAN, _life, {"frame": false, "live": true})
	for k in spots: UiPanel.make(self, Rect2(spots[k].position, spots[k].size), Ui.CYAN, spots[k].plate, {"frame": false, "live": true})
	_pad(h)
	_keeper(h)
	_story(h)
	_top()
	var row := ["bar", "jobs", "hangar", "market", "outfit"].map(func(k): return spots[k])
	for i in row.size():
		var b: Control = row[i]
		b.focus_neighbor_left = b.get_path_to(row[posmod(i - 1, row.size())])
		b.focus_neighbor_right = b.get_path_to(row[(i + 1) % row.size()])
		b.focus_neighbor_top = b.get_path_to(corp)
		b.focus_neighbor_bottom = b.get_path_to(pad if i < 3 else plate)
	_nb(pad, plate, plate, spots.hangar, corp)
	_nb(plate, pad, pad, spots.outfit, corp)
	_nb(corp, corp, corp, plate, spots.market)
	base.prompts([["move", "Choose"], ["ui_accept", "OK"], ["tabs", "Switch tab"], ["ui_cancel", "Menu"]])
	var rng := RandomNumberGenerator.new()
	rng.seed = hash(base.loc.id)
	for i in 9: folk.append([rng.randf_range(0, size.x), ground + rng.randf_range(30, 48) + (i % 2) * 14.0, rng.randf_range(38, 80) * (1.0 if i % 2 else -1.0), i + rng.randi() % 40, rng.randf() * 9.0, rng.randf() * 20.0])
	folk.sort_custom(func(a, b): return a[1] < b[1])

## A new pilot sees the outfitter and the job on the board. The rest of the port switches its lights on when it becomes useful.
func _open_now(k: String) -> bool:
	var n := int(Game.p.stats.missions)
	if n >= 5: return true
	match k:
		"jobs": return n >= 1
		"market": return n >= 2 or Game.cargo_used() > 0
		"hangar": return n >= 3 or Game.ship_stock().any(func(s): return not s.id in Game.p.ships and int(s.price) <= int(Game.p.credits))
		"bar": return n >= 4
	return true

func _nb(c: Control, l: Control, r: Control, u: Control, d: Control) -> void:
	c.focus_neighbor_left = c.get_path_to(l)
	c.focus_neighbor_right = c.get_path_to(r)
	c.focus_neighbor_top = c.get_path_to(u)
	c.focus_neighbor_bottom = c.get_path_to(d)

func _note(k: String) -> String:
	match k:
		"bar":
			var n := People.guests().filter(func(g): return not g.used).size()
			return "%d stranger%s talking" % [n, "" if n == 1 else "s"] if n > 0 else "Everybody is talked out"
		"jobs":
			var n := Game.contracts().size()
			return "%d contract%s" % [n, "" if n == 1 else "s"]
		"outfit":
			var n: int = base.tempt.can
			return "%d upgrade%s in reach" % [n, "" if n == 1 else "s"] if n > 0 else "100% refund"
		"hangar": return "%d ship%s in stock" % [Game.ship_stock().size(), "" if Game.ship_stock().size() == 1 else "s"]
	return "Hold %d / %d" % [Game.cargo_used(), Game.cargo_max()]

# ---------- the place ----------
func _plaza(c: Control) -> void:
	var w := size.x
	var g := ground - 6.0
	var q := PackedVector2Array([Vector2(-700, g), Vector2(w + 700, g), Vector2(w + 700, size.y + 90), Vector2(-700, size.y + 90)])
	c.draw_colored_polygon(q, S.wall.darkened(0.62))
	Ui.halftone(c, PackedVector2Array([Vector2(-60, g), Vector2(w + 60, g), Vector2(w + 60, size.y + 80), Vector2(-60, size.y + 80)]), Color(S.trim, 0.07), 0.9)
	Ui.neon(c, PackedVector2Array([Vector2(-700, g), Vector2(w + 700, g)]), Color(S.trim, 0.8), 3.0, 0.7)
	var m := w * 0.5
	for i in range(-11, 12): c.draw_line(Vector2(m + i * 92.0, g), Vector2(m + i * 250.0, size.y + 90), Color(S.trim, 0.13), 2.0, true)
	for y in [40.0, 100.0, 190.0, 310.0]: c.draw_line(Vector2(-700, g + y), Vector2(w + 700, g + y), Color(S.trim, 0.13), 2.0, true)
	var rng := RandomNumberGenerator.new()
	rng.seed = hash(str(base.loc.id) + "props")
	for x in [346, 684, 1150, 1492]: StationArt.prop(c, S.prop, Vector2(x + rng.randf_range(-6, 6), g + rng.randf_range(16, 26)), rng.randf_range(0.9, 1.15), rng.randi() % 60)
	var p := Vector2(m, size.y - 66)                                    # the landing pad
	for r in [[320.0, 100.0, 0.5], [296.0, 90.0, 0.0]]: c.draw_colored_polygon(StationArt.fan(p, r[0], r[1], 0, TAU, 44), Ui.INK if r[2] > 0.0 else S.wall.darkened(0.35))
	Ui.neon(c, StationArt.fan(p, 296, 90, 0, TAU, 44), S.trim, 4.0, 1.0)
	c.draw_polyline(StationArt.fan(p, 214, 64, 0, TAU, 44), Color(Ui.GOLD, 0.7), 7.0, true)
	for a in [0.0, PI / 2, PI, -PI / 2]: c.draw_line(p + Vector2(cos(a) * 214, sin(a) * 64), p + Vector2(cos(a) * 270, sin(a) * 82), Color(Ui.GOLD, 0.7), 9.0, true)

func _life(c: UiPanel) -> void:
	for i in 3:                                                        # traffic
		var sp := 90.0 + 40.0 * i
		var x := fposmod(t * sp + i * 830.0, size.x + 900.0) - 450.0
		if i == 1: x = size.x - x
		var y := 140.0 + 40.0 * i + sin(t * 0.7 + i) * 8.0
		var d := -1.0 if i == 1 else 1.0
		Ui.neon(c, PackedVector2Array([Vector2(x - 130 * d, y + 4), Vector2(x - 22 * d, y)]), Color([Ui.ORANGE, Ui.CYAN, Ui.PINK][i], 0.6), 2.5)
		c.draw_set_transform(Vector2(x, y), PI / 2 * d, Vector2.ONE)
		Ui.icon(c, "ship", Vector2.ZERO, 17.0 + 3.0 * i, Color("c8d0e8"))
		c.draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
	for f in folk: StationArt.person(c, Vector2(f[0], f[1]), 0.98 + (f[1] - ground - 30.0) * 0.006, S.folk, f[3], f[4], 0.0 if S.folk == "tpose" or f[5] < 0.0 else signf(f[2]))
	var p := Vector2(size.x * 0.5, size.y - 66)
	for i in 16:                                                       # landing lights run around the pad
		var a := TAU * i / 16.0
		var k := pow(maxf(0.0, cos(a - t * 2.2)), 6.0)
		c.draw_circle(p + Vector2(cos(a) * 308, sin(a) * 95), 5.0 + 3.0 * k, Color(Ui.GOLD, 0.35).lerp(Color.WHITE, k), true, -1.0, true)

func _process(dt: float) -> void:
	t += dt
	for f in folk:
		f[5] -= dt                                                     # walks a while, stands a while
		if f[5] < -3.0: f[5] = randf_range(5.0, 22.0)
		if f[5] < 0.0 and S.folk != "tpose": continue
		f[0] += f[2] * dt * (0.4 if S.folk in ["queue", "old"] else 1.0)
		f[4] += dt * 7.0 * (0.4 if S.folk in ["queue", "old"] else 1.0)
		if f[0] < -60.0: f[0] = size.x + 50.0
		if f[0] > size.x + 60.0: f[0] = -50.0

# ---------- the bottom row ----------
func _pad(h: float) -> void:
	var s: Dictionary = DB.item("ships", Game.p.ship)
	var m := size.x * 0.5
	pad = UiBtn.at(self, Rect2(m - 270, h - 76, 540, 76), "", func(): base.leave("map"), {"accent": Ui.PURPLE, "snd": "ui_travel"})
	var v := UiModel.make(self, Rect2(m - 330, h - 346, 660, 320))
	v.tilt = 24.0
	v.show_model(s.model, Game.p.loadout)
	move_child(pad, -1)
	pad.painter = func(c: UiBtn, _heat: float, ink: Color):
		Ui.icon(c, "arrow", Vector2(46, 37), 17, Ui.TEXT)
		Ui.text(c, Vector2(80, 3), "TAKE OFF", 38, ink, {"title": true})
		Ui.text(c, Vector2(82, 42), "Star map. Leave before they invoice the parking.", 24, ink, {"w": 430.0})
		Ui.text(c, Vector2(250, 10), "%s, hold %d / %d" % [str(s.name).capitalize(), Game.cargo_used(), Game.cargo_max()], 24, ink, {"w": 260.0, "al": 2})

func _keeper(h: float) -> void:
	var face := UiPortrait.make(self, Rect2(4, h - 220, 200, 220), base.loc.keeper.id)
	face.talk(base.line.length() * 0.05)
	UiPanel.make(self, Rect2(196, h - 236, 410, 236), face.col, func(c):
		var fs := 27
		while Ui.para_h(base.line, 320.0, fs) > 140.0 and fs > 24: fs -= 1
		Ui.balloon(c, Rect2(26, 6, 376, 182), Vector2(2, 112))
		Ui.para(c, Vector2(54, 97 - Ui.para_h(base.line, 320.0, fs) * 0.5), base.line, 320.0, fs, Ui.INK, {"al": 1, "chars": int(c.t * 50.0)})
		if c.t * 50.0 > base.line.length() + 30.0: c.live = false
		Ui.caption(c, Vector2(20, 192), base.loc.keeper.name, 26, face.col), {"frame": false, "live": true})

func _story(h: float) -> void:
	var r := Rect2(size.x - 616, h - 230, 612, 118)
	var o := {"accent": Ui.GOLD, "icon": "star", "font_size": 44, "badge": "NEXT JOB", "snd": "go"}
	var stop := Systems.story_stop()
	if stop == "":
		o.erase("badge")
		o.sub = "You have shot everything with a budget. Contracts still pay."
		plate = UiBtn.at(self, r, "NO MORE WARS", func(): base.show_tab(1), o)
	elif stop == Game.p.loc:
		var m := Game.next_story(base.loc.region)
		o.sub = "Fly it now. Pays %s." % Ui.cr(int(m.reward))
		plate = UiBtn.at(self, r, str(m.name).to_upper(), func():
			Game.save()
			base.leave_by(func(): Game.start_mission(m)), o)
	else:
		var m := Game.next_story(DB.item("locations", stop).region)
		var d := Systems.days_total(Game.p.loc, stop)
		o.icon = "arrow"
		o.sub = "Fly there: %s, %s" % [str(DB.item("locations", stop).name).capitalize(), "no time at all" if d == 0 else "%d day%s" % [d, "" if d == 1 else "s"]]
		plate = UiBtn.at(self, r, str(m.name).to_upper(), func(): base.leave("map", {"fly": stop}), o)
	UiPanel.make(self, Rect2(size.x - 616, h - 108, 612, 106), Ui.GOLD, func(c): base.draw_temptation(c, Vector2(22, 0), 572.0), {"fill": Color(Ui.INK, 0.9)})

func _top() -> void:
	var news := Trade.news()
	UiPanel.make(self, Rect2(4, 4, 1150, 100), Ui.GOLD, func(c):
		if news.is_empty(): Ui.text(c, Vector2(34, 32), "No news today. Prices are only normally unfair.", 28, Ui.DIM, {"w": 1070.0})
		UiCorp.news_box(c, 1076.0, news), {"skew": 8.0, "fill": Color(Ui.INK, 0.88)})
	var own := Corps.owner()
	corp = UiBtn.at(self, Rect2(1170, 0, size.x - 1174, 112), "", func(): UiCorp.open(base, func(): if is_instance_valid(corp): corp.queue_redraw()), {"accent": UiCorp.col(own)})
	corp.painter = func(c: UiBtn, heat: float, ink: Color):
		var hot := heat > 0.5
		var rv := Corps.rep(own)
		var w := c.size.x
		UiCorp.logo(c, own, Vector2(56, 52), 28, Ui.TEXT if hot else Color.TRANSPARENT)
		Ui.text(c, Vector2(104, 4), "%s RUNS THIS PLACE" % DB.item("corps", own).name, 29, ink if hot else UiCorp.col(own), {"title": true, "w": w - 140.0})
		Ui.text(c, Vector2(104, 38), "%s  %s" % [Corps.standing(own), UiCorp.signed(rv)], 26, ink if hot else UiCorp.tone(rv), {"title": true, "w": 210.0})
		UiCorp.bar(c, Rect2(330, 50, w - 370.0, 13), own)
		Ui.text(c, Vector2(104, 70), UiCorp.terms(own).left(1).to_upper() + UiCorp.terms(own).substr(1), 24, ink if hot else Ui.DIM, {"w": w - 140.0})
	var tags := Encounters.buffs().map(func(b): return [DB.item("buffs", b).name, Ui.GREEN if DB.item("buffs", b).good else Ui.RED])
	if Encounters.passenger() != "": tags.append([DB.item("passengers", Encounters.passenger()).name, Ui.GOLD])
	for r in Systems.rifts(Systems.of()): tags.append(["Black hole here: %s" % str(r.name).capitalize(), Ui.PURPLE])
	if not tags.is_empty(): UiPanel.make(self, Rect2(20, 112, 1600, 44), Ui.CYAN, func(c):      # what waits for the next mission, and who
		var x := 0.0
		for g in tags: x += Ui.caption(c, Vector2(x, 0), g[0], 25, g[1]) + 14.0, {"frame": false})

func grab() -> void: Ui.grab(plate)

func refresh() -> void:
	for k in spots:
		spots[k].note = _note(k)
		spots[k].queue_redraw()

class Building extends UiBtn:
	var role := ""
	var S := {}
	var sign := ""
	var note := ""
	var house := Rect2()
	var side := 0
	var off := 0.0                   ## 1 = dark
	var fresh := -1.0                ## counts down, then the lights come on for the first time
	var isnew := false
	func _ready() -> void:
		var f := Control.new()
		f.show_behind_parent = true
		f.size = size
		f.mouse_filter = Control.MOUSE_FILTER_IGNORE
		f.draw.connect(func(): StationArt.facade(f, role, house, side, S))
		add_child(f)
	func _has_point(p: Vector2) -> bool: return house.grow_individual(8, 60, 8, 84).has_point(p)      # the empty corners belong to the neighbours
	func _process(dt: float) -> void:
		super(dt)
		if fresh > 0.0:
			fresh -= dt
			if fresh <= 0.0:
				isnew = true
				Sfx.play("lights_on", -4.0)
		elif isnew:                  # the tubes flicker, then hold
			fresh -= dt
			off = 0.0 if fresh < -0.75 else (1.0 if fmod(-fresh, 0.21) < 0.11 else 0.15)
		modulate = Color.WHITE.lerp(Color(0.20, 0.19, 0.30), off * (1.0 - 0.6 * heat))
		set_process(true)
	func _draw() -> void:
		StationArt.alive(self, role, house, S, t, heat, sign)
		if heat > 0.0:
			var q := Ui.closed(Ui.quad(house.grow(5), 0.0, 0.0))
			Ui.neon(self, q, Color(Color.WHITE, heat), 4.0, 1.6)
			Ui.icon(self, "down", Vector2(house.get_center().x, house.position.y - 96 - 8.0 * absf(sin(t * 4.0))), 20, Color(Ui.GOLD, heat))
	func plate(c: Control) -> void:                                        # on a layer of its own: people walk between it and the house
		var w := house.size.x - 20.0
		var r := Rect2(house.get_center().x - w * 0.5, house.end.y + 6, w, 72)
		var q := Ui.quad(r, 9.0, 2.0, role.length())
		c.draw_colored_polygon(Ui.shift(q, Vector2(5, 6)), Color(Ui.INK, 0.8))
		c.draw_colored_polygon(q, Ui.INK.lerp(Ui.CYAN, heat))
		c.modulate = Color(1, 1, 1, 1.0 - 0.6 * off * (1.0 - heat))
		if isnew: Ui.caption(c, r.position + Vector2(w - 86.0, -26.0), "NEW", 26, Ui.GOLD)
		Ui.neon(c, Ui.closed(q), Color(S.trim, 0.9).lerp(Color.WHITE, heat), 2.5, 0.7 + heat)
		var ink := Ui.TEXT.lerp(Ui.INK, 1.0 if heat > 0.5 else 0.0)
		Ui.text(c, r.position + Vector2(10, 0), NAMES[role], 34, ink, {"title": true, "w": w - 20.0, "al": 1})
		Ui.text(c, r.position + Vector2(10, 38), note, 24, ink if heat > 0.5 else Ui.DIM, {"w": w - 20.0, "al": 1})
