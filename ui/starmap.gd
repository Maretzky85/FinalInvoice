extends UiScreen
## Star map on two levels: the galaxy (systems joined by jump lanes) and one system (its stations, gates and black holes). Rules: core/systems.gd.
## args: {"fly": station to go on to, "rift": rift id to enter there}. A node is a key: "station:id", "gate:system", "sys:system", "rift:id".
const PW := 520.0
var zone := Rect2()
var nodes := {}
var info: UiPanel
var chart: UiPanel
var sel := ""
var sys := ""              ## system shown; the galaxy shows all
var galaxy := false
var flying := false
const TAKEOFF := 0.45      ## seconds before the ship moves: the page turn is over, one sees where it stands
const ARRIVAL := 0.4       ## seconds at the destination before the page turns
const HASTE := 3.0         ## how much faster after a button press
const GRACE := 0.7         ## seconds in which a press does not hurry: it is the second half of a double press
var hurry := 1.0           ## > 1 after a button press in flight
var aloft := 0.0           ## seconds since the flight began
var jump: UiJump
var ship_pos := Vector2.ZERO
var ship_ang := -PI / 2
var trail := []
var news := []
var marks := {}            ## station id -> [1 dearer / -1 cheaper] from the news
var rifts := []
var story := ""            ## station with the next story job
var fresh := []            ## lanes that opened just now

func _init() -> void:
	music = "map"
	sys = Systems.of()
	sel = "station:" + str(Game.p.station)
	fresh = Systems.update()
	news = Trade.news()
	rifts = Systems.rifts()
	story = Systems.story_stop()
	for l in DB.all("stations"):
		var ev := Trade.events_at(l.id) if Game.station_open(l.id) else []
		if not ev.is_empty(): marks[l.id] = 1 if float(ev[0].mul) > 1.0 else -1

func backdrop() -> void: UiBackdrop.make(self, "map")

func build() -> void:
	nodes.clear()
	zone = Rect2(40, 118, W - PW - 110, H - 118 - 84 - 108)
	UiPanel.make(stage, Rect2(0, 0, W, 104), Ui.PURPLE, _draw_top, {"frame": false})
	chart = UiPanel.make(stage, Rect2(Vector2.ZERO, Vector2(W, H)), Ui.CYAN, _draw_chart, {"frame": false, "live": true})
	UiPanel.make(stage, Rect2(40, zone.end.y + 12, zone.size.x, 96), Ui.GOLD, _draw_news, {"skew": 8.0})
	info = UiPanel.make(stage, Rect2(W - PW - 44, 118, PW, H - 118 - 84), Ui.CYAN, _draw_info)
	_fill()
	if UiCoach.rookie() and not UiCoach.seen("map"):
		var coach := UiCoach.new()
		coach.size = Vector2(W, H)
		coach.at_top = false
		stage.add_child(coach)
		coach.show_tip(["map", "Pick a place and press %s to fly there. %s flies to the next story job. Every jump takes a day." % [Pad.glyph("ui_accept"), Pad.glyph("alt")], null])
		UiCoach.done("map")
	var on: String = Game.args.get("fly", "")                       # an encounter interrupted a longer flight
	var hole: String = Game.args.get("rift", "")
	Game.args.erase("fly")
	Game.args.erase("rift")
	if on != "" and on != Game.p.station and Game.station_open(on): fly.call_deferred(on, hole)
	elif not fresh.is_empty():
		var l: Dictionary = fresh.pop_front()
		toast.call_deferred("NEW LANE: %s TO %s" % [Systems.info(l.a).name, Systems.info(l.b).name], Ui.GREEN)

func _draw_top(c: Control) -> void:
	c.draw_rect(Rect2(-600, 0, W + 1200, 98), Color(Ui.INK, 0.88))
	Ui.neon(c, PackedVector2Array([Vector2(-600, 98), Vector2(W + 600, 98)]), Ui.PURPLE, 3.0, 0.8)
	Ui.text(c, Vector2(44, 14), "STAR MAP", 62, Ui.TEXT, {"title": true})
	Ui.text(c, Vector2(320, 16), "Day %d" % int(Game.p.day), 32, Ui.TEXT, {"title": true})
	Ui.text(c, Vector2(320, 56), "A jump takes a day. So does customs, if you carry cargo.", 24, Ui.DIM, {"w": 520.0})
	var x := 890.0
	for q in DB.all("companies"):
		UiCompany.logo(c, q.id, Vector2(x, 49), 20)
		Ui.text(c, Vector2(x + 32, 30), UiCompany.signed(Companies.rep(q.id)), 34, UiCompany.tone(Companies.rep(q.id)), {"title": true})
		x += 142.0
	Ui.icon(c, "coin", Vector2(W - 60, 50), 24, Ui.GOLD)
	Ui.text(c, Vector2(W - 400, 18), Ui.num(int(Game.p.credits)), 56, Ui.GOLD, {"title": true, "w": 300.0, "al": 2})

func _draw_news(c: Control) -> void:
	var w := c.size.x
	if news.is_empty():
		Ui.text(c, Vector2(34, 12), "NEWS", 30, Ui.GOLD, {"title": true})
		Ui.text(c, Vector2(34, 50), _quiet(), 25, Ui.DIM, {"w": w - 80.0})
		return
	UiCompany.news_box(c, w - 74.0, news)

func _quiet() -> String:
	var a := ["No news today. Prices are only normally unfair.", "Nothing happened. Three agencies are investigating.", "Quiet day. The newsreader has been let go."]
	return a[int(Game.p.day) % a.size()]

# ---------- nodes ----------
## Makes the buttons of the level shown.
func _fill() -> void:
	for n in nodes.values():
		n.hide()
		n.queue_free()
	nodes.clear()
	if galaxy:
		var r := Systems.reach()
		for s in DB.all("systems"):
			if not Systems.region_open(s.id): continue
			if r.has(s.id): _node("sys:" + s.id, s.name, Ui.col_of(s))
			else: _node("sys:" + s.id, "UNCHARTED", Ui.DIM)
		for h in rifts: if r.has(h.system): _node("rift:" + str(h.id), "", Ui.PURPLE)
	else:
		for l in Systems.stations(sys): _node("station:" + l.id, l.name, Ui.color_station(l))
		for s in Systems.next_to(sys): _node("gate:" + s, "GATE TO " + str(Systems.info(s).name), Ui.col_of(Systems.info(s)))
		for h in rifts: if h.system == sys: _node("rift:" + str(h.id), str(h.name).to_upper(), Ui.PURPLE)
	for a in nodes:
		for d in [[Vector2.LEFT, "left"], [Vector2.RIGHT, "right"], [Vector2.UP, "top"], [Vector2.DOWN, "bottom"]]:
			var best: String = a
			var bs := 1e9
			for b in nodes:
				if a == b: continue
				var v: Vector2 = at(b) - at(a)
				var along: float = v.dot(d[0])
				if along < 30.0: continue
				var sc := along + 1.6 * absf(v.cross(d[0]))
				if sc < bs:
					bs = sc
					best = b
			nodes[a].set("focus_neighbor_" + d[1], nodes[a].get_path_to(nodes[best]))
	ship_pos = at("sys:" + Systems.of()) if galaxy else at("station:" + str(Game.p.station))
	if not nodes.has(sel): sel = ("sys:" + sys) if galaxy else ("station:" + (str(Game.p.station) if Systems.of() == sys else str(Systems.stations(sys)[0].id)))
	if not flying: Ui.grab.call_deferred(nodes.get(sel))

func _node(key: String, label: String, col: Color) -> void:
	var b := MapNode.new()
	b.key = key
	b.label = label
	b.col = col
	b.map = self
	b.size = Vector2(110, 110) if galaxy and key.begins_with("rift:") else Vector2(290, 130)
	b.position = at(key) - Vector2(b.size.x * 0.5, 46)
	b.go.connect(_go.bind(key))
	b.focus_entered.connect(_select.bind(key))
	stage.add_child(b)
	nodes[key] = b

func spot(p: Array) -> Vector2: return zone.position + Vector2(70, 100) + (zone.size - Vector2(140, 190)) * Vector2(p[0], p[1])

func at(key: String) -> Vector2:
	var id := key.get_slice(":", 1)
	match key.get_slice(":", 0):
		"station": return spot(DB.item("stations", id).pos)
		"sys": return spot(Systems.info(id).pos)
		"gate": return gate_at(sys, id)
		"rift":
			for h in rifts:
				if str(h.id) != id: continue
				if galaxy: return at("sys:" + str(h.system)) + Vector2(112, -62)
				var p := spot(h.pos)
				for i in 12:                                             # keep clear of the stations and gates
					for k in Systems.stations(sys).map(func(l): return "station:" + l.id) + Systems.next_to(sys).map(func(s): return "gate:" + s):
						var d: Vector2 = p - at(k)
						if absf(d.x) < 250.0 and absf(d.y) < 140.0: p += Vector2(40.0 * (1.0 if d.x >= 0.0 else -1.0), 24.0 * (1.0 if d.y >= 0.0 else -1.0))
					p = p.clamp(zone.position + Vector2(170, 150), zone.end - Vector2(170, 180))
				return p
	return zone.get_center()

## Gates stand at the rim, in the direction of the system behind them; near ones move apart.
func gate_at(from: String, to: String) -> Vector2:
	var a := []
	var me := Vector2(Systems.info(from).pos[0], Systems.info(from).pos[1])
	for s in Systems.next_to(from): a.append([(Vector2(Systems.info(s).pos[0], Systems.info(s).pos[1]) - me).angle(), s])
	a.sort_custom(func(x, y): return x[0] < y[0])
	for k in 20:
		for i in a.size():
			for j in range(i + 1, a.size()):
				var d := angle_difference(a[i][0], a[j][0])
				if absf(d) < 0.75:
					a[i][0] -= 0.04 * (1.0 if d >= 0.0 else -1.0)
					a[j][0] += 0.04 * (1.0 if d >= 0.0 else -1.0)
	for x in a:
		var d := Vector2.from_angle(x[0])
		if x[1] == to: return zone.get_center() + Vector2(0, 4) + d * Vector2(zone.size.x * 0.5 - 150.0, zone.size.y * 0.5 - (188.0 if d.y > 0.0 else 125.0))
	return zone.get_center()

func _select(key: String) -> void:
	sel = key
	var id := key.get_slice(":", 1)
	info.edge = nodes[key].col if nodes.has(key) else Ui.CYAN
	info.live = false
	info.queue_redraw()
	var act := "Fly there"
	match key.get_slice(":", 0):
		"station":
			var d := Systems.days_total(Game.p.station, id)
			act = "Land" if id == Game.p.station else ("Fly there, %s" % ("no time at all" if d == 0 else "%d day%s" % [d, "" if d == 1 else "s"]))
		"gate":
			var n := Systems.path(Systems.of(), id).size() - 1
			act = "Look through, %d day%s away" % [n, "" if n == 1 else "s"] if n > 0 else "Back to where you are"
		"sys": act = "Look closer"
		"rift": act = "Look into it"
	var a := [["move", "Choose"], ["ui_accept", act]]
	if story != "": a.append(["alt", "Next story job: %s" % ("right here" if story == Game.p.station else str(Systems.info(Systems.of(story)).name).capitalize())])
	a.append(["ui_cancel", "Back to the station" if galaxy else "Galaxy"])
	prompts(a)

func _go(key: String) -> void:
	if flying: return
	var id := key.get_slice(":", 1)
	match key.get_slice(":", 0):
		"sys":
			if Systems.reach().has(id): look(false, id)
			else: Sfx.play("ui_deny")
		"gate": look(false, id)      # shows the system behind it; choosing a station there is the jump
		"station":
			if id == Game.p.station: leave("base")
			else: fly(id)
		"rift": _ask_rift(id)

## Switches the level.
func look(all: bool, s: String) -> void:
	if all: sel = "sys:" + sys
	elif Systems.of() == s: sel = "station:" + str(Game.p.station)
	else: sel = "station:" + str(Systems.stations(s)[0].id)
	galaxy = all
	sys = s
	Sfx.play("ui_page")
	_fill()

func _ask_rift(id: String) -> void:
	var h := Systems.rift(id)
	if h.is_empty(): return
	var way := Systems.path(Systems.of(), h.system).size() - 1
	var part := ""
	if str(h.reward_part) != "": part = "\nInside: %s. It has never been in a shop." % DB.part(h.reward_part).name
	UiModal.ask(stage, str(h.name).to_upper(), "%s\nDanger %d of 5. It closes in %d day%s.%s" % [h.hint, int(h.danger), int(h.days_left), "" if int(h.days_left) == 1 else "s", part],
		[["FLY INTO THE HOLE", _enter.bind(id), {"accent": Ui.PURPLE, "icon": "special", "h": 96.0, "font_size": 40, "snd": "go", "sub": "Straight in" if way == 0 else "%d jump%s first" % [way, "" if way == 1 else "s"]}], ["STAY WHERE TIME WORKS", Callable()]], Ui.PURPLE, 0, 1000.0)

func _enter(id: String) -> void:
	var h := Systems.rift(id)
	if not h.is_empty() and h.system != Systems.of():
		fly(Systems.stations(h.system)[0].id, id)
		return
	var m := {} if h.is_empty() else Systems.enter_rift(id)
	if m.is_empty(): toast("IT CLOSED", Ui.RED)
	else: leave_by(func(): Game.start_mission(m))

# ---------- flying ----------
## Runs fn(0..1) for some seconds; a button press hurries it.
func _glide(secs: float, fn: Callable) -> void:
	var u := 0.0
	while u < 1.0:
		await get_tree().process_frame
		var dt := minf(get_process_delta_time(), 0.05)
		aloft += dt
		u = minf(1.0, u + dt / secs * hurry)
		fn.call(smoothstep(0.0, 1.0, u))

func _leg(a: Vector2, b: Vector2) -> void:
	ship_ang = (b - a).angle()
	trail.clear()
	await _glide(clampf(a.distance_to(b) / 700.0, 0.7, 1.1), func(u: float):
		ship_pos = a.lerp(b, u)
		trail.append(ship_pos)
		if trail.size() > 24: trail.pop_front())

## A window change during a flight would remove the picture that the flight is waiting for: it waits for the landing.
func _rebuild() -> void:
	if not flying: super()

## Only the last jump is shown in full. A system on the way is passed from gate to gate; its day, ambush and encounter are as real as ever.
func fly(dest: String, hole := "") -> void:
	if flying or leaving: return
	var stops := Systems.route(Game.p.station, dest)
	if stops.is_empty(): return
	var way := Systems.path(Systems.of(), Systems.of(dest))
	flying = true
	hurry = 1.0
	aloft = 0.0
	if galaxy or sys != Systems.of():
		galaxy = false
		sys = Systems.of()
		_fill()
	sel = "station:" + dest
	info.queue_redraw()
	prompts([["ui_accept", "Hurry"]])
	ship_pos = at("station:" + str(Game.p.station))
	await _glide(TAKEOFF, func(_u): pass)
	var amb := {}
	var met := ""
	for s in stops:
		for n in nodes.values(): n.focus_mode = Control.FOCUS_NONE
		var next := Systems.of(s)
		var day := int(Game.p.day)
		Sfx.play("ui_travel")
		if next == sys: await _leg(ship_pos, at("station:" + s))
		else:
			var from := sys
			await _leg(ship_pos, at("gate:" + next))
			Sfx.play("glitch", -6.0)
			jump = UiJump.make(self, way, way.find(from))
			var passing := jump.passing
			if hurry > 1.0: jump.skip()
			jump.middle.connect(func():
				sys = next
				_fill()
				ship_pos = at("gate:" + from)
				trail.clear())
			await jump.done
			jump = null
			if not passing: await _leg(ship_pos, at("station:" + s))
		amb = Game.travel(s)
		if not amb.is_empty(): break
		if int(Game.p.day) > day: met = Encounters.pick()
		if met != "": break
	if met == "" and amb.is_empty(): await _glide(ARRIVAL, func(_u): pass)
	if met != "": _meet(met, dest, hole)
	elif not amb.is_empty(): _ambush(amb)
	elif hole != "" and not Systems.rift(hole).is_empty(): _enter(hole)
	else: leave("base")

func _meet(id: String, dest: String, hole := "") -> void:
	Sfx.play("text_blip")
	Sfx.play("combo_up", -4.0)
	var s := UiPanel.make(stage, Rect2(ship_pos - Vector2(170, 210), Vector2(340, 160)), Ui.GOLD, func(c):
		Ui.balloon(c, Rect2(6, 6, 328, 110), Vector2(170, 156))
		Ui.text(c, Vector2(0, 22), "NOW WHAT?", 58, Ui.INK, {"title": true, "w": 340.0, "al": 1}), {"frame": false})
	s.position = s.position.clamp(Vector2(0, 104), Vector2(W - 340.0, H))
	s.z_index = 40
	Ui.pop(s)
	await get_tree().create_timer(0.75).timeout
	leave("encounter", {"id": id, "to": dest, "rift": hole})

func _ambush(m: Dictionary) -> void:
	leaving = true
	Sfx.play("boss_warn")
	Pad.rumble(0.6, 1.0, 0.5)
	var s := UiPanel.make(stage, Rect2(-600, 0, W + 1200, H), Ui.RED, func(c):
		var mid: Vector2 = c.size * 0.5
		c.draw_rect(Rect2(Vector2.ZERO, c.size), Color("2a0612"))
		Ui.rays(c, mid, 1900.0, 22, Color("ff2e4d"), c.t * 0.25)
		Ui.halftone(c, PackedVector2Array([Vector2.ZERO, Vector2(c.size.x, 0), c.size, Vector2(0, c.size.y)]), Color(Ui.INK, 0.5), 0.8)
		var b := Ui.burst(mid, 860, 400, 18, 0.74, 4)
		Ui.ink_poly(c, Ui.shift(b, Vector2(16, 20)), Ui.INK, 10.0)
		Ui.ink_poly(c, b, Ui.GOLD, 12.0)
		Ui.ink_poly(c, Ui.burst(mid, 760, 340, 18, 0.76, 4), Color("fff6d0"), 3.0, Ui.ORANGE)
		Ui.text(c, Vector2(0, mid.y - 170), "AMBUSH!", 260, Ui.RED, {"title": true, "w": c.size.x, "al": 1, "ink": 36})
		Ui.text(c, Vector2(0, mid.y + 126), m.get("text", "Pirates."), 32, Ui.INK, {"w": c.size.x, "al": 1}), {"frame": false, "live": true})
	s.z_index = 60
	s.pivot_offset = s.size * 0.5
	s.scale = Vector2(1.5, 1.5)
	s.modulate.a = 0.0
	var tw := create_tween()
	tw.tween_property(s, "modulate:a", 1.0, 0.08)
	tw.parallel().tween_property(s, "scale", Vector2.ONE, 0.25).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	tw.tween_callback(func(): if is_instance_valid(s): Ui.shake(s, 26.0, 0.5))
	tw.tween_interval(1.7)
	tw.tween_callback(func(): Game.start_mission(m))

func _hurry() -> void:
	if aloft < GRACE: return
	hurry = HASTE
	if jump: jump.skip()

func refocus() -> void:
	if not flying: Ui.grab(nodes.get(sel))

func on_action(a: String) -> void:
	if flying: _hurry()
	elif a in ["tab_prev", "tab_next"]: look(not galaxy, sys)
	elif a == "alt" and story != "":
		if story == Game.p.station: leave("base")
		else: fly(story)

func on_cancel() -> void:
	if flying: _hurry()
	elif galaxy: leave("base")
	else: look(true, sys)

# ---------- the chart ----------
func _draw_chart(c: UiPanel) -> void:
	var col := Color("6a7cff") if galaxy else Ui.col_of(Systems.info(sys))
	Ui.panel(c, zone, col, {"fill": Color(Color("0a0918").lerp(col, 0.07), 0.94), "skew": 12.0, "seed": 4, "dots": Color(col, 0.13)})
	var rng := RandomNumberGenerator.new()
	rng.seed = 11 if galaxy else hash(sys)
	for i in 90:
		var p := zone.position + Vector2(24, 20) + Vector2(rng.randf(), rng.randf()) * (zone.size - Vector2(48, 40))
		c.draw_circle(p, rng.randf_range(0.8, 2.2), Color(1, 1, 1, 0.25 + 0.4 * absf(sin(c.t * rng.randf_range(0.4, 1.6) + i))))
	if galaxy: _draw_galaxy(c)
	else: _draw_system(c)
	for i in trail.size() - 1: c.draw_line(trail[i], trail[i + 1], Color(Ui.CYAN, float(i) / trail.size()), 2.0 + 6.0 * i / trail.size(), true)
	if flying:
		var pts := PackedVector2Array()
		for q in [[0, -30], [7, -4], [28, 14], [28, 22], [9, 17], [0, 24], [-9, 17], [-28, 22], [-28, 14], [-7, -4]]: pts.append(ship_pos + Vector2(q[0], q[1]).rotated(ship_ang + PI / 2))
		Ui.ink_poly(c, pts, Ui.TEXT, 5.0)
		Ui.neon(c, Ui.closed(pts), Ui.CYAN, 2.0)

## A lane as moving light pulses between two points.
func _lane(c: CanvasItem, a: Vector2, b: Vector2, ca: Color, cb: Color, on: bool, t: float) -> void:
	for i in 14: c.draw_line(a.lerp(b, i / 14.0), a.lerp(b, (i + 1) / 14.0), Color(ca.lerp(cb, i / 14.0), 1.0 if on else 0.55), 6.0 if on else 3.0, true)
	var len := a.distance_to(b)
	var n := int(len / 120.0) + 1
	for i in n:
		var u := fposmod(t * 90.0 / len + float(i) / n, 1.0)
		c.draw_line(a.lerp(b, u), a.lerp(b, minf(1.0, u + 16.0 / len)), Ui.GOLD if on else Color.WHITE, 8.0 if on else 4.0, true)

func _draw_galaxy(c: UiPanel) -> void:
	Ui.text(c, zone.position + Vector2(40, 18), "THE GALAXY", 44, Ui.TEXT, {"title": true})
	Ui.text(c, zone.position + Vector2(330, 32), "The parts that anybody is willing to insure.", 25, Ui.DIM)
	var reach := Systems.reach()
	var way := Systems.path(Systems.of(), sel.get_slice(":", 1)) if sel.begins_with("sys:") else []
	for l in Systems.lanes():
		var a := at("sys:" + l.a)
		var b := at("sys:" + l.b)
		if Systems.lane_open(l):
			var i := way.find(l.a)
			var on: bool = i >= 0 and ((i > 0 and way[i - 1] == l.b) or (i + 1 < way.size() and way[i + 1] == l.b))
			_lane(c, a, b, Ui.col_of(Systems.info(l.a)), Ui.col_of(Systems.info(l.b)), on, c.t)
		elif Systems.region_open(l.a) and Systems.region_open(l.b) and (reach.has(l.a) or reach.has(l.b)):      # there is something, ask around
			var u := 0.0
			while u < 1.0:
				c.draw_circle(a.lerp(b, u), 2.6, Color(Ui.DIM, 0.55))
				u += 17.0 / a.distance_to(b)
			var m := a.lerp(b, 0.5)
			c.draw_circle(m, 18, Ui.INK, true, -1.0, true)
			Ui.text(c, m - Vector2(16, 20), "?", 32, Ui.DIM, {"title": true, "w": 32.0, "al": 1})
	for s in DB.all("systems"):
		var p := at("sys:" + s.id)
		if Systems.region_open(s.id):
			c.draw_circle(p, 52.0 if s.get("main", false) else 34.0, Color("0a0918"), true, -1.0, true)
			if reach.has(s.id): Celestial.body(c, s.star, p, 46.0 if s.get("main", false) else 32.0, Ui.col_of(s), c.t)
			else:
				c.draw_arc(p, 26, 0, TAU, 30, Color(Ui.DIM, 0.7), 2.0, true)
				Ui.text(c, p - Vector2(20, 28), "?", 44, Ui.DIM, {"title": true, "w": 40.0, "al": 1})
		elif s.get("main", false):
			c.draw_circle(p, 46, Color("14121f"), true, -1.0, true)
			c.draw_arc(p, 46, 0, TAU, 40, Color("4a4668"), 3.0, true)
			c.draw_set_transform(p, -0.25, Vector2.ONE)
			var q := Ui.quad(Rect2(-88, -25, 176, 50), 0.0, 3.0, int(s.order))
			c.draw_colored_polygon(q, Color(Ui.INK, 0.9))
			c.draw_polyline(Ui.closed(q), Ui.RED, 4.0, true)
			Ui.text(c, Vector2(-88, -22), "REDACTED", 35, Ui.RED, {"title": true, "w": 176.0, "al": 1})
			c.draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)

func _draw_system(c: UiPanel) -> void:
	var s := Systems.info(sys)
	var col := Ui.col_of(s)
	var mid := zone.get_center() + Vector2(0, 4)
	for i in 3: c.draw_polyline(_ring(mid, zone.size * Vector2(0.17 + 0.10 * i, 0.16 + 0.10 * i)), Color(col, 0.16), 2.0, true)
	var rng := RandomNumberGenerator.new()
	rng.seed = hash(sys + "belt")
	for i in 46:                                                                # a belt of junk
		var d := zone.size * Vector2(0.32, 0.30) * rng.randf_range(0.94, 1.06)
		c.draw_circle(mid + Vector2.from_angle(rng.randf() * TAU + c.t * 0.02) * d, rng.randf_range(1.5, 5.0), Color(col.lerp(Color("8a86a8"), 0.6), 0.5))
	Celestial.body(c, s.star, mid, minf(zone.size.y * 0.17, 140.0), col, c.t)
	for l in Systems.stations(sys):                                             # small ships on errands
		for g in Systems.next_to(sys):
			var a := at("station:" + l.id)
			var b := at("gate:" + g)
			for i in 2:
				var u := fposmod(c.t * 0.055 + float(absi(hash(l.id + g)) % 100) / 100.0 + i * 0.5, 1.0)
				if i == 1: u = 1.0 - u
				c.draw_circle(a.lerp(b, u) + (b - a).orthogonal().normalized() * sin(u * PI) * 46.0, 2.6, Color(Ui.ORANGE if i else Ui.CYAN, 0.9 * sin(u * PI)))
	var here := "station:" + str(Game.p.station)
	if not flying and nodes.has(sel) and sel != here and Systems.of() == sys and not sel.begins_with("rift:"):
		var a := at(here)
		var b := at(sel)
		var u := fmod(c.t * 40.0, 26.0)
		while u < a.distance_to(b):
			c.draw_line(a.move_toward(b, u), a.move_toward(b, minf(a.distance_to(b), u + 14.0)), Ui.GOLD, 5.0, true)
			u += 26.0
	Ui.text(c, zone.position + Vector2(40, 16), "%s SYSTEM" % s.name, 54, col, {"title": true, "ink": 10})
	Ui.text(c, zone.position + Vector2(42, 78), s.tagline, 26, Ui.TEXT)
	var m := Game.next_story(sys) if s.get("main", false) else {}
	var x := zone.position.x + 40.0
	var y := zone.end.y - 64.0
	if s.has("only"):
		Ui.caption(c, Vector2(x, y), "ONLY HERE", 24, col)
		Ui.text(c, Vector2(x + 158, y + 3), s.only + ".", 25, Ui.TEXT, {"w": zone.size.x - 240.0})
	elif m.is_empty(): Ui.text(c, Vector2(x, y), "PACIFIED, MOSTLY", 30, Color(col, 0.9), {"title": true})
	else:
		var all := Game.story(sys)
		var n := 1
		for q in all: n += 1 if q.id in Game.p.done else 0
		Ui.icon(c, "star", Vector2(x + 14, y + 19), 15, Ui.GOLD)
		var tw := Ui.text(c, Vector2(x + 40, y), str(m.name).to_upper(), 32, Ui.GOLD, {"title": true})
		Ui.text(c, Vector2(x + 60 + tw, y + 7), "story job %d of %d" % [n, all.size()], 24, Ui.DIM)
	if not Systems.hidden(sys).is_empty(): Ui.text(c, Vector2(zone.end.x - 600, zone.position.y + 28), "Bars whisper about a lane that is not on this map.", 24, Ui.DIM, {"w": 560.0, "al": 2})

static func _ring(m: Vector2, r: Vector2) -> PackedVector2Array:
	var q := PackedVector2Array()
	for i in 65: q.append(m + Vector2.from_angle(TAU * i / 64.0) * r)
	return q

# ---------- the panel on the right ----------
func _draw_info(c: UiPanel) -> void:
	var id := sel.get_slice(":", 1)
	match sel.get_slice(":", 0):
		"station": _info_station(c, DB.item("stations", id))
		"rift": _info_rift(c, Systems.rift(id))
		_:
			if Systems.reach().has(id): _info_system(c, Systems.info(id), sel.begins_with("gate:"))
			else: _info_hidden(c, id)

func _info_hidden(c: UiPanel, id: String) -> void:
	var w := c.size.x
	Ui.text(c, Vector2(34, 20), "UNCHARTED", 46, Ui.DIM, {"title": true})
	var y := 90.0
	y += Ui.para(c, Vector2(36, y), "There is a system here. Nobody will say so in writing.", w - 80.0, 26) + 20.0
	Ui.text(c, Vector2(36, y), "HOW TO GET IN", 28, Ui.GOLD, {"title": true})
	y += 42.0
	for l in Systems.lanes_of(id):
		if not (Systems.region_open(l.a) and Systems.region_open(l.b)) or l.hint == "": continue
		var o := Systems.info(Systems.other(l, id))
		Ui.text(c, Vector2(36, y), "FROM %s" % o.name, 25, Ui.col_of(o), {"title": true})
		y += 34.0
		y += Ui.para(c, Vector2(36, y), l.hint, w - 80.0, 25) + 4.0
		if l.open.has("chart"): y += Ui.para(c, Vector2(36, y), "Bars at either end sell a chart for %s." % Ui.cr(int(l.open.chart)), w - 80.0, 25, Ui.DIM)
		y += 18.0

func _info_rift(c: UiPanel, h: Dictionary) -> void:
	if h.is_empty(): return
	var w := c.size.x
	c.live = true
	Celestial.hole(c, Vector2(w * 0.5, 135), 58.0, c.t)
	Ui.text(c, Vector2(34, 262), str(h.name).to_upper(), 46, Ui.PURPLE, {"title": true, "w": w - 76.0})
	var y := 326.0
	y += Ui.para(c, Vector2(36, y), h.hint, w - 80.0, 27) + 18.0
	Ui.text(c, Vector2(36, y), "DANGER", 26, Ui.DIM, {"title": true})
	for i in 5:
		if i < int(h.danger): Ui.icon(c, "skull", Vector2(196 + i * 36, y + 17), 13, Ui.RED)
		else: c.draw_circle(Vector2(196 + i * 36, y + 17), 4, Color(Ui.DIM, 0.6))
	y += 42.0
	Ui.text(c, Vector2(36, y), "CLOSES IN", 26, Ui.DIM, {"title": true})
	Ui.text(c, Vector2(180, y), "%d day%s" % [int(h.days_left), "" if int(h.days_left) == 1 else "s"], 27, Ui.ORANGE if int(h.days_left) < 2 else Ui.TEXT)
	y += 42.0
	Ui.text(c, Vector2(36, y), "WHERE", 26, Ui.DIM, {"title": true})
	Ui.text(c, Vector2(180, y), str(Systems.info(h.system).name).capitalize(), 27)
	y += 52.0
	if str(h.reward_part) != "":
		Ui.text(c, Vector2(36, y), "SOMETHING SHINES INSIDE", 28, Ui.GOLD, {"title": true})
		Ui.para(c, Vector2(36, y + 36), "%s. Not sold anywhere, because nobody came back to sell it." % DB.part(h.reward_part).name, w - 80.0, 25)

func _info_system(c: UiPanel, s: Dictionary, gate: bool) -> void:
	var w := c.size.x
	var y := 20.0
	if gate:
		Ui.text(c, Vector2(36, 18), "JUMP GATE TO", 26, Ui.DIM, {"title": true})
		y = 46.0
	Ui.text(c, Vector2(34, y), s.name, 50, Ui.col_of(s), {"title": true, "w": w - 76.0})
	y += 62.0
	y += Ui.para(c, Vector2(36, y), s.desc, w - 80.0, 26) + 14.0
	if s.has("only"):
		Ui.text(c, Vector2(36, y), "ONLY HERE", 27, Ui.GOLD, {"title": true})
		y += 36.0
		y += Ui.para(c, Vector2(36, y), s.only + ".", w - 80.0, 25) + 12.0
	c.draw_line(Vector2(36, y), Vector2(w - 44, y), Color(c.edge, 0.3), 2.0)
	y += 12.0
	var st := Systems.stations(s.id)
	for l in st:
		UiCompany.logo(c, Companies.owner(l.id), Vector2(54, y + 20), 14)
		Ui.text(c, Vector2(84, y), l.name, 30, Ui.TEXT, {"title": true, "w": w - 260.0})
		for i in 4: Ui.icon(c, "special", Vector2(w - 158 + i * 32, y + 19), 11, Ui.CYAN if i < int(l.tech) else Color("3a3464"))
		y += 38.0
		var note: String = "You are here" if l.id == Game.p.station else UiCompany.terms(Companies.owner(l.id))
		Ui.text(c, Vector2(84, y), note, 24, Ui.CYAN if l.id == Game.p.station else Ui.DIM, {"w": w - 130.0})
		y += 42.0
	for h in rifts:
		if h.system != s.id: continue
		Celestial.hole(c, Vector2(54, y + 20), 9.0, 0.0)
		Ui.text(c, Vector2(84, y + 2), "Black hole, %d day%s left" % [int(h.days_left), "" if int(h.days_left) == 1 else "s"], 26, Ui.PURPLE)
	_foot(c, Systems.path(Systems.of(), s.id).size() - 1)

func _info_station(c: UiPanel, l: Dictionary) -> void:
	var w := c.size.x
	var here: bool = l.id == Game.p.station
	Ui.text(c, Vector2(34, 20), l.name, 46, c.edge, {"title": true, "w": w - 76.0})
	var y := 84.0
	y += Ui.para(c, Vector2(36, y), l.desc, w - 80.0, 26) + 12.0
	Ui.text(c, Vector2(36, y), "KEEPER", 25, Ui.DIM, {"title": true}); Ui.text(c, Vector2(170, y), str(l.keeper.name).capitalize(), 26, Ui.TEXT, {"w": w - 210.0}); y += 36.0
	Ui.text(c, Vector2(36, y), "TECH", 25, Ui.DIM, {"title": true})
	for i in 4: Ui.icon(c, "special", Vector2(182 + i * 34, y + 16), 12, Ui.CYAN if i < int(l.tech) else Color("3a3464"))
	y += 38.0
	var own := Companies.owner(l.id)
	Ui.text(c, Vector2(36, y), "OWNER", 25, Ui.DIM, {"title": true})
	UiCompany.logo(c, own, Vector2(182, y + 16), 14)
	Ui.text(c, Vector2(206, y), str(DB.item("companies", own).name).capitalize(), 26, Ui.TEXT, {"w": w - 330.0})
	Ui.text(c, Vector2(w - 124, y - 2), UiCompany.signed(Companies.rep(own)), 30, UiCompany.tone(Companies.rep(own)), {"title": true, "w": 80.0, "al": 2})
	y += 34.0
	y += Ui.para(c, Vector2(170, y), UiCompany.terms(own), w - 214.0, 24, Ui.RED if Companies.rep(own) <= Companies.ANGRY else Ui.DIM) + 8.0
	var s := UiEcon.specialty(l)
	if s != "":
		Ui.icon(c, "star", Vector2(50, y + 16), 12, Ui.GOLD)
		y += Ui.para(c, Vector2(74, y), s, w - 120.0, 25, Ui.GOLD) + 6.0
	c.draw_line(Vector2(36, y), Vector2(w - 44, y), Color(c.edge, 0.3), 2.0)
	y += 12.0
	var mem: Dictionary = Trade.memory().get(l.id, {})
	Ui.text(c, Vector2(36, y), "PRICES", 27, Ui.GOLD, {"title": true})
	var low := c.size.y - (176.0 if Encounters.passenger() != "" else 140.0)
	if mem.is_empty():
		y += 42.0
		Ui.para(c, Vector2(36, y), "Never been there. " + UiEcon.rumour(l.id), w - 80.0, 25, Ui.DIM)
	else:
		var age := 0
		for g in mem: age = int(Game.p.day) - int(mem[g][1])
		Ui.text(c, Vector2(140, y + 3), "today" if age <= 0 else "%d day%s old" % [age, "" if age == 1 else "s"], 24, Ui.DIM)
		if not here: Ui.text(c, Vector2(w - 190, y + 3), "vs here", 24, Ui.DIM, {"w": 146.0, "al": 2})
		y += 42.0
		var gs := Game.goods_here(l.id)                                      # what you carry first
		for g in gs.filter(func(q): return Game.p.cargo.has(q.id)) + gs.filter(func(q): return not Game.p.cargo.has(q.id)):
			if y > low: break
			if not mem.has(g.id): continue
			var pr := int(mem[g.id][0])
			var n := Cargo.have(g.id)
			var gw := Ui.text(c, Vector2(36, y), ("%d x " % n if n > 0 else "") + g.name, 24, Ui.GOLD if n > 0 else Ui.TEXT, {"w": 250.0})
			var ev := Trade.event(g.id, l.id)
			if not ev.is_empty(): Ui.icon(c, "up" if float(ev.mul) > 1.0 else "down", Vector2(54 + gw, y + 15), 10, Ui.ORANGE if float(ev.mul) > 1.0 else Ui.GREEN)
			Ui.text(c, Vector2(w - 206, y - 3), str(pr), 28, Ui.TEXT, {"title": true, "w": 80.0, "al": 2})
			if not here and g.prices.has(Game.p.station):
				var d := 100.0 * (float(pr) / Game.price(g.id) - 1.0)
				Ui.text(c, Vector2(w - 124, y), "%s%d%%" % ["+" if d >= 0.0 else "", int(d)], 24, Ui.GREEN if d >= 0.0 else Ui.RED, {"w": 80.0, "al": 2})
			y += 34.0
	_foot(c, Systems.path(Systems.of(), Systems.of(l.id)).size() - 1, l.id)

## Bottom lines: who is aboard, what the flight risks and costs.
func _foot(c: Control, jumps: int, station := "") -> void:
	var w := c.size.x
	var yy := c.size.y - 92.0
	var bad := Encounters.illegal()
	var pas := Encounters.passenger()
	if pas != "": Ui.text(c, Vector2(36, yy - 36), "Aboard: %s" % str(DB.item("passengers", pas).name).capitalize(), 25, Ui.GOLD, {"w": w - 80.0})
	if station == Game.p.station or (station == "" and jumps == 0):
		Ui.icon(c, "check", Vector2(54, yy + 18), 13, Ui.CYAN)
		Ui.text(c, Vector2(80, yy + 1), "You are parked here.", 25, Ui.DIM)
		return
	var empty := Game.cargo_used() == 0
	var free := jumps == 0 and empty
	Ui.icon(c, "skull", Vector2(54, yy + 18), 15, Ui.RED if bad else Ui.DIM)
	Ui.text(c, Vector2(80, yy + 1), "Local flight. Nobody bothers to rob you." if free else ("Hold is empty: pirates will yawn." if empty else ("Contraband aboard. Expect company." if bad else "Cargo aboard: some risk of ambush.")), 25, Ui.RED if bad else Ui.DIM, {"w": w - 124.0})
	Ui.text(c, Vector2(36, yy + 38), "Free, and no time lost" if free else ("Customs takes a day" if jumps == 0 else "%d jump%s, %d day%s" % [jumps, "" if jumps == 1 else "s", jumps, "" if jumps == 1 else "s"]), 25, Ui.TEXT)

class MapNode extends UiBtn:
	var key := ""
	var label := ""
	var col := Ui.CYAN
	var map
	func _process(dt: float) -> void:
		super(dt)
		if key.begins_with("rift:") or key.begins_with("gate:"):       # these always move
			set_process(true)
			queue_redraw()
	func _draw() -> void:
		var c := Vector2(size.x * 0.5, 46)
		var id := key.get_slice(":", 1)
		var kind := key.get_slice(":", 0)
		var here: bool = Game.p.station == id if kind == "station" else (kind == "sys" and Systems.of() == id)
		var big: bool = kind == "sys" and Systems.info(id).get("main", false)
		var r := 19.0 + 9.0 * heat
		match kind:
			"sys": r = (50.0 if big else 36.0) + 5.0 * heat
			"gate": r = 27.0 + 6.0 * heat
			"rift": r = (20.0 if map.galaxy else 30.0) + 5.0 * heat
		if heat > 0.0:
			if kind != "sys": draw_circle(c, r + 14 + 3 * sin(t * 6.0), Color(Ui.CYAN, 0.25 * heat), true, -1.0, true)
			else: draw_arc(c, r + 10 + 3 * sin(t * 6.0), 0, TAU, 40, Color(Ui.CYAN, 0.3 * heat), 12.0, true)
			draw_arc(c, r + 12, t * 2.0, t * 2.0 + 4.6, 30, Color(Color.WHITE, heat), 4.0, true)
		match kind:
			"station":
				draw_circle(c, r + 5, Ui.INK, true, -1.0, true)
				draw_circle(c, r, Color.WHITE.lerp(Ui.CYAN, heat) if here else col.lerp(Color.WHITE, heat * 0.4), true, -1.0, true)
				if here: Ui.icon(self, "ship", c, r * 0.62, Ui.INK)
				else: draw_circle(c, r * 0.45, Ui.INK, true, -1.0, true)
				var mark: int = map.marks.get(id, 0)
				if mark != 0: Ui.icon(self, "up" if mark > 0 else "down", c + Vector2(r + 18, -r - 2), 13, Ui.ORANGE if mark > 0 else Ui.GREEN)
				if Companies.rep(Companies.owner(id)) <= Companies.ANGRY and not here: Ui.icon(self, "skull", c + Vector2(-r - 18, -r - 2), 13, Ui.RED)
			"gate":                                                          # a hexagonal ring with a shimmering skin
				var q := PackedVector2Array()
				for i in 6: q.append(c + Vector2.from_angle(TAU * i / 6.0 + 0.2 * sin(t * 0.7)) * r)
				draw_colored_polygon(q, Color(col, 0.18 + 0.10 * sin(t * 5.0)))
				draw_polyline(Ui.closed(q), Ui.INK, 13.0, true)
				Ui.neon(self, Ui.closed(q), col.lerp(Color.WHITE, heat * 0.6), 4.0, 1.2)
				for i in 3:
					var k := fposmod(t * 0.9 + i / 3.0, 1.0)
					var h := PackedVector2Array()
					for p in q: h.append(c + (p - c) * (1.0 - k))
					draw_polyline(Ui.closed(h), Color(col.lerp(Color.WHITE, 0.5), 0.7 * k), 2.0, true)
			"rift": Celestial.hole(self, c, r * 0.72, t)
			"sys":
				if here:
					var p := c + Vector2(-r * 0.8, -r * 0.8)
					draw_circle(p, 19, Ui.INK, true, -1.0, true)
					draw_circle(p, 16, Color.WHITE, true, -1.0, true)
					Ui.icon(self, "ship", p, 10, Ui.INK)
		if map.story != "" and _leads(id, kind): Ui.icon(self, "star", c + (Vector2(-r - 28 - 4.0 * absf(sin(t * 3.0)), 0) if kind == "gate" else Vector2(0, -r - 24 - 4.0 * absf(sin(t * 3.0)))), 16, Ui.GOLD)
		if label == "": return
		var fs := 27
		var tw := minf(size.x - (0.0 if key.begins_with("gate:") else 40.0), Ui.title_font().get_string_size(label, 0, -1, fs).x)
		var y := 100.0 if big else 84.0
		var q := Ui.quad(Rect2(size.x * 0.5 - tw * 0.5 - 14, y, tw + 28, 42), 7.0, 1.5, 3)
		draw_colored_polygon(q, Ui.INK.lerp(Ui.CYAN, heat))
		Ui.neon(self, Ui.closed(q), Color(col, 0.8).lerp(Color.WHITE, heat), 2.0, 0.6)
		Ui.text(self, Vector2(size.x * 0.5 - tw * 0.5, y + 4), label, fs, Ui.TEXT.lerp(Ui.INK, 1.0 if heat > 0.5 else 0.0), {"title": true, "w": tw + 2.0})
	## Is this the way to the next story job?
	func _leads(id: String, kind: String) -> bool:
		if kind == "station": return map.story == id
		var goal := Systems.of(map.story)
		if kind == "sys": return goal == id
		var p := Systems.path(map.sys, goal)
		return kind == "gate" and p.size() > 1 and p[1] == id
