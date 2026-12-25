extends UiScreen
## Star map: four regions as comic panels, eight stations, flights with possible ambushes.
var zone := Rect2()
var nodes := {}
var info: UiPanel
var chart: UiPanel
var sel := ""
var flying := false
var ship_pos := Vector2.ZERO
var ship_ang := -PI / 2
var trail := []
var news := []
var marks := {}            ## station id -> [1 dearer / -1 cheaper] from the news
const PW := 520.0

func _init() -> void:
	music = "map"
	sel = Game.p.loc
	news = Trade.news()
	for l in DB.all("locations"):
		var ev := Trade.events_at(l.id) if Game.loc_open(l.id) else []
		if not ev.is_empty(): marks[l.id] = 1 if float(ev[0].mul) > 1.0 else -1

func backdrop() -> void: UiBackdrop.make(self, "map")

func build() -> void:
	nodes.clear()
	zone = Rect2(40, 118, W - PW - 110, H - 118 - 84 - 108)
	UiPanel.make(stage, Rect2(0, 0, W, 104), Ui.PURPLE, func(c):
		c.draw_rect(Rect2(-600, 0, W + 1200, 98), Color(Ui.INK, 0.88))
		Ui.neon(c, PackedVector2Array([Vector2(-600, 98), Vector2(W + 600, 98)]), Ui.PURPLE, 3.0, 0.8)
		Ui.text(c, Vector2(44, 14), "STAR MAP", 62, Ui.TEXT, {"title": true})
		Ui.text(c, Vector2(320, 38), "Day %d. Every hop takes one more." % int(Game.p.day), 28, Ui.DIM)
		var x := 830.0
		for q in DB.all("corps"):
			UiCorp.logo(c, q.id, Vector2(x, 49), 20)
			Ui.text(c, Vector2(x + 32, 30), UiCorp.signed(Corps.rep(q.id)), 34, UiCorp.tone(Corps.rep(q.id)), {"title": true})
			x += 146.0
		Ui.icon(c, "coin", Vector2(W - 60, 50), 24, Ui.GOLD)
		Ui.text(c, Vector2(W - 400, 18), Ui.num(int(Game.p.credits)), 56, Ui.GOLD, {"title": true, "w": 300.0, "al": 2}), {"frame": false})
	chart = UiPanel.make(stage, Rect2(Vector2.ZERO, Vector2(W, H)), Ui.CYAN, _draw_chart, {"frame": false, "live": true})
	UiPanel.make(stage, Rect2(40, zone.end.y + 12, zone.size.x, 96), Ui.GOLD, _draw_news, {"skew": 8.0})
	info = UiPanel.make(stage, Rect2(W - PW - 44, 118, PW, H - 118 - 84), Ui.CYAN, _draw_info)
	for l in DB.all("locations"):
		if not Game.loc_open(l.id): continue
		var b := MapNode.new()
		b.loc = l
		b.mark = marks.get(l.id, 0)
		b.size = Vector2(290, 130)
		b.position = at(l.id) - Vector2(145, 46)
		b.go.connect(_go.bind(str(l.id)))
		b.focus_entered.connect(_select.bind(str(l.id)))
		stage.add_child(b)
		nodes[l.id] = b
	for a in nodes:
		for d in [[Vector2.LEFT, "left"], [Vector2.RIGHT, "right"], [Vector2.UP, "top"], [Vector2.DOWN, "bottom"]]:
			var best: String = a
			var bs := 1e9
			for b in nodes:
				if a == b: continue
				var v: Vector2 = at(b) - at(a)
				var along: float = v.dot(d[0])
				if along < 30.0: continue
				var sc := along + 2.2 * absf(v.cross(d[0]))
				if sc < bs:
					bs = sc
					best = b
			nodes[a].set("focus_neighbor_" + d[1], nodes[a].get_path_to(nodes[best]))
	ship_pos = at(Game.p.loc)
	Ui.grab.call_deferred(nodes.get(sel, nodes.get(Game.p.loc)))
	var on: String = Game.args.get("fly", "")                       # an encounter interrupted a longer flight
	Game.args.erase("fly")
	if on != "" and nodes.has(on):
		_select(on)
		_go.call_deferred(on)

func _draw_news(c: Control) -> void:
	var w := c.size.x
	if news.is_empty():
		Ui.text(c, Vector2(34, 12), "NEWS", 30, Ui.GOLD, {"title": true})
		Ui.text(c, Vector2(34, 50), _quiet(), 25, Ui.DIM, {"w": w - 80.0})
		return
	UiCorp.news_box(c, w - 74.0, news)

func _quiet() -> String:
	var a := ["No news today. Prices are only normally unfair.", "Nothing happened. Three agencies are investigating.", "Quiet day. The newsreader has been let go."]
	return a[int(Game.p.day) % a.size()]

func at(id: String) -> Vector2:
	var l := DB.item("locations", id)
	var u: float = l.pos[0]
	var i := ["earth", "moon", "mars", "ledger"].find(l.region)
	var r := region_rect(i)
	# keep the authored order inside each region panel
	var same := DB.all("locations").filter(func(x): return x.region == l.region)
	var k := 0.31 if same.size() > 1 and u <= minf(same[0].pos[0], same[-1].pos[0]) + 0.001 else 0.69
	return Vector2(r.position.x + r.size.x * (0.5 + (k - 0.5) * 0.35), r.position.y + 90 + (r.size.y - 210) * float(l.pos[1]) + 0.0)

func region_rect(i: int) -> Rect2:
	var w := (zone.size.x - 3 * 14.0) / 4.0
	return Rect2(zone.position.x + i * (w + 14.0), zone.position.y, w, zone.size.y)

func _draw_chart(c: UiPanel) -> void:
	var regs := DB.all("regions")
	for i in regs.size():
		var g: Dictionary = regs[i]
		var r := region_rect(i)
		var open: bool = g.id in Game.p.regions
		var col := Ui.col_of(g)
		Ui.panel(c, r, col if open else Color("4a4668"), {"fill": Color(Ui.PANEL.lerp(col, 0.10), 0.88) if open else Color("0b0a14"), "skew": 14.0, "seed": i + 3, "glow": 1.0 if open else 0.0, "dots": Color(col, 0.16) if open else Color(1, 1, 1, 0.03)})
		if open:
			_planet(c, g.id, Vector2(r.get_center().x, r.position.y + r.size.y * 0.52), minf(r.size.x * 0.40, 150.0), col, c.t)
			Ui.text(c, r.position + Vector2(20, 16), g.name, 50, col, {"title": true, "w": r.size.x - 40.0, "al": 1, "ink": 10})
			var m := Game.next_story(g.id)
			var n := 0
			var all := Game.story(g.id)
			for x in all: n += 1 if x.id in Game.p.done else 0
			if m.is_empty(): Ui.text(c, Vector2(r.position.x + 10, r.end.y - 50), "PACIFIED, MOSTLY", 26, Color(col, 0.9), {"title": true, "w": r.size.x - 30.0, "al": 1})
			else:
				Ui.text(c, Vector2(r.position.x + 10, r.end.y - 84), "NEXT JOB, %d OF %d" % [n + 1, all.size()], 24, Ui.DIM, {"w": r.size.x - 30.0, "al": 1})
				Ui.text(c, Vector2(r.position.x + 10, r.end.y - 54), str(m.name).to_upper(), 28, Ui.GOLD, {"title": true, "w": r.size.x - 36.0, "al": 1})
		else:
			var h := hash(g.id)
			for k in 9:
				var w := r.size.x * (0.35 + 0.45 * float((h >> k) % 10) / 10.0)
				c.draw_rect(Rect2(r.position.x + 36, r.position.y + 110 + k * (r.size.y - 200) / 9.0, w, 26), Color("26233c"))
			Ui.text(c, r.position + Vector2(20, 16), "????????", 50, Color("5a5678"), {"title": true, "w": r.size.x - 40.0, "al": 1})
			var cc := r.get_center()
			c.draw_set_transform(cc, -0.3, Vector2.ONE)
			var q := Ui.quad(Rect2(-138, -40, 276, 80), 0.0, 3.0, i)
			c.draw_colored_polygon(q, Color(Ui.INK, 0.85))
			c.draw_polyline(Ui.closed(q), Ui.RED, 5.0, true)
			Ui.text(c, Vector2(-138, -33), "REDACTED", 54, Ui.RED, {"title": true, "w": 276.0, "al": 1})
			c.draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
	var path := _path(Game.p.loc, sel)
	for l in DB.all("locations"):
		for o in l.links:
			if str(o) < str(l.id): continue
			if not (Game.loc_open(l.id) and Game.loc_open(o)): continue
			var a := at(l.id)
			var b := at(o)
			var on := false
			for i in path.size() - 1: on = on or (path[i] == l.id and path[i + 1] == o) or (path[i] == o and path[i + 1] == l.id)
			var len := a.distance_to(b)
			var dir := (b - a) / len
			var x := 0.0
			var off := fmod(c.t * 40.0, 26.0) if on else 0.0
			while x < len:
				var s := x + off
				if s < len: c.draw_line(a + dir * s, a + dir * minf(len, s + 14.0), Ui.GOLD if on else Color(Ui.TEXT, 0.35), 5.0 if on else 3.0, true)
				x += 26.0
	for i in trail.size() - 1: c.draw_line(trail[i], trail[i + 1], Color(Ui.CYAN, float(i) / trail.size()), 2.0 + 6.0 * i / trail.size(), true)
	if flying:
		var pts := PackedVector2Array()
		for q in [[0, -30], [7, -4], [28, 14], [28, 22], [9, 17], [0, 24], [-9, 17], [-28, 22], [-28, 14], [-7, -4]]: pts.append(ship_pos + Vector2(q[0], q[1]).rotated(ship_ang + PI / 2))
		Ui.ink_poly(c, pts, Ui.TEXT, 5.0)
		Ui.neon(c, Ui.closed(pts), Ui.CYAN, 2.0)

func _planet(c: CanvasItem, id: String, p: Vector2, r: float, col: Color, t: float) -> void:
	c.draw_circle(p, r + 26, Color(col, 0.06), true, -1.0, true)
	c.draw_circle(p, r + 7, Ui.INK, true, -1.0, true)
	c.draw_circle(p, r, Color("0e1430").lerp(col, 0.22), true, -1.0, true)
	var rng := RandomNumberGenerator.new()
	rng.seed = hash(id)
	if id == "ledger":
		for i in range(-4, 5):
			var h := sqrt(maxf(0.0, r * r - pow(i * r / 4.5, 2)))
			c.draw_line(p + Vector2(i * r / 4.5, -h), p + Vector2(i * r / 4.5, h), Color(col, 0.35), 2.0, true)
			c.draw_line(p + Vector2(-h, i * r / 4.5), p + Vector2(h, i * r / 4.5), Color(col, 0.35), 2.0, true)
	else:
		for i in 7:
			var a := rng.randf() * TAU
			var q := p + Vector2.from_angle(a) * r * rng.randf_range(0.1, 0.62)
			var s := r * rng.randf_range(0.10, 0.30)
			if id == "earth": c.draw_colored_polygon(Ui.burst(q, s * 1.3, s, 7, 0.75, i), Color(Color("4dff9a"), 0.28))
			else:
				c.draw_circle(q, s, Color(Ui.INK, 0.35), true, -1.0, true)
				c.draw_arc(q, s, 0.6, 3.6, 14, Color(col, 0.5), 3.0, true)
	c.draw_arc(p, r, 0, TAU, 60, Color(col, 0.9), 3.0, true)
	c.draw_arc(p, r + 15, t * 0.3, t * 0.3 + 4.0, 40, Color(col, 0.35), 2.0, true)

func _select(id: String) -> void:
	sel = id
	info.edge = Ui.color_loc(DB.item("locations", id))
	info.queue_redraw()
	var here: bool = id == Game.p.loc
	var hops := _path(Game.p.loc, id).size() - 1
	prompts([["move", "Choose"], ["ui_accept", "Land" if here else "Fly there, %d day%s" % [hops, "" if hops == 1 else "s"]], ["ui_cancel", "Back to the station"]])

## Shortest route over open stations.
func _path(a: String, b: String) -> Array:
	var from := {a: ""}
	var q := [a]
	while not q.is_empty():
		var x: String = q.pop_front()
		if x == b: break
		for n in Game.neighbours(x):
			if not from.has(n):
				from[n] = x
				q.append(n)
	if not from.has(b): return [a]
	var out := [b]
	while from[out[0]] != "": out.push_front(from[out[0]])
	return out

func _go(id: String) -> void:
	if flying: return
	if id == Game.p.loc:
		leave("base")
		return
	var p := _path(Game.p.loc, id)
	if p.size() < 2: return
	flying = true
	for n in nodes.values(): n.focus_mode = Control.FOCUS_NONE
	prompts([])
	var amb := {}
	var met := ""
	for i in range(1, p.size()):
		var a := at(p[i - 1])
		var b := at(p[i])
		Sfx.play("ui_travel")
		ship_ang = (b - a).angle()
		trail.clear()
		var tw := create_tween()
		tw.tween_method(func(u: float):
			ship_pos = a.lerp(b, u)
			trail.append(ship_pos)
			if trail.size() > 24: trail.pop_front(), 0.0, 1.0, clampf(a.distance_to(b) / 620.0, 0.45, 1.0)).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
		await tw.finished
		amb = Game.travel(p[i])
		if not amb.is_empty(): break
		met = Encounters.pick()
		if met != "": break
	if met != "": _meet(met, id)
	elif amb.is_empty(): leave("base")
	else: _ambush(amb)

func _meet(id: String, dest: String) -> void:
	Sfx.play("text_blip")
	Sfx.play("combo_up", -4.0)
	var s := UiPanel.make(stage, Rect2(ship_pos - Vector2(170, 210), Vector2(340, 160)), Ui.GOLD, func(c):
		Ui.balloon(c, Rect2(6, 6, 328, 110), Vector2(170, 156))
		Ui.text(c, Vector2(0, 22), "NOW WHAT?", 58, Ui.INK, {"title": true, "w": 340.0, "al": 1}), {"frame": false})
	s.position.x = clampf(s.position.x, 0.0, W - 340.0)
	s.z_index = 40
	Ui.pop(s)
	await get_tree().create_timer(0.75).timeout
	leave("encounter", {"id": id, "to": dest})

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

func refocus() -> void:
	if not flying: Ui.grab(nodes.get(sel))

func on_cancel() -> void:
	if not flying: leave("base")

func _draw_info(c: Control) -> void:
	var l := DB.item("locations", sel)
	var w := c.size.x
	var here: bool = sel == Game.p.loc
	Ui.text(c, Vector2(34, 20), l.name, 46, c.edge, {"title": true, "w": w - 76.0})
	var y := 84.0
	y += Ui.para(c, Vector2(36, y), l.desc, w - 80.0, 26) + 12.0
	Ui.text(c, Vector2(36, y), "KEEPER", 25, Ui.DIM, {"title": true}); Ui.text(c, Vector2(170, y), str(l.keeper.name).capitalize(), 26); y += 36.0
	Ui.text(c, Vector2(36, y), "TECH", 25, Ui.DIM, {"title": true})
	for i in 4: Ui.icon(c, "special", Vector2(182 + i * 34, y + 16), 12, Ui.CYAN if i < int(l.tech) else Color("3a3464"))
	y += 38.0
	var own := Corps.owner(sel)
	Ui.text(c, Vector2(36, y), "OWNER", 25, Ui.DIM, {"title": true})
	UiCorp.logo(c, own, Vector2(182, y + 16), 14)
	Ui.text(c, Vector2(206, y), str(DB.item("corps", own).name).capitalize(), 26, Ui.TEXT, {"w": w - 330.0})
	Ui.text(c, Vector2(w - 124, y - 2), UiCorp.signed(Corps.rep(own)), 30, UiCorp.tone(Corps.rep(own)), {"title": true, "w": 80.0, "al": 2})
	y += 34.0
	Ui.text(c, Vector2(170, y), UiCorp.terms(own), 24, Ui.RED if Corps.rep(own) <= Corps.ANGRY else Ui.DIM, {"w": w - 214.0})
	y += 42.0
	c.draw_line(Vector2(36, y), Vector2(w - 44, y), Color(c.edge, 0.3), 2.0)
	y += 12.0
	var mem: Dictionary = UiEcon.memory().get(sel, {})
	Ui.text(c, Vector2(36, y), "PRICES", 27, Ui.GOLD, {"title": true})
	if mem.is_empty():
		y += 42.0
		Ui.para(c, Vector2(36, y), "Never been there. " + UiEcon.rumour(sel), w - 80.0, 25, Ui.DIM)
	else:
		var age := 0
		for g in mem: age = int(Game.p.day) - int(mem[g][1])
		Ui.text(c, Vector2(140, y + 3), "today" if age <= 0 else "%d day%s old" % [age, "" if age == 1 else "s"], 24, Ui.DIM)
		if not here: Ui.text(c, Vector2(w - 190, y + 3), "vs here", 24, Ui.DIM, {"w": 146.0, "al": 2})
		y += 42.0
		for g in Game.goods_here(sel):
			if y > c.size.y - 140.0: break
			if not mem.has(g.id): continue
			var pr := int(mem[g.id][0])
			var n := int(Game.p.cargo.get(g.id, 0))
			var gw := Ui.text(c, Vector2(36, y), ("%d x " % n if n > 0 else "") + g.name, 24, Ui.GOLD if n > 0 else Ui.TEXT, {"w": 250.0})
			var ev := Trade.event(g.id, sel)
			if not ev.is_empty(): Ui.icon(c, "up" if float(ev.mul) > 1.0 else "down", Vector2(54 + gw, y + 15), 10, Ui.ORANGE if float(ev.mul) > 1.0 else Ui.GREEN)
			Ui.text(c, Vector2(w - 206, y - 3), str(pr), 28, Ui.TEXT, {"title": true, "w": 80.0, "al": 2})
			if not here and g.prices.has(Game.p.loc):
				var d := 100.0 * (float(pr) / Game.price(g.id) - 1.0)
				Ui.text(c, Vector2(w - 124, y), "%s%d%%" % ["+" if d >= 0.0 else "", int(d)], 24, Ui.GREEN if d >= 0.0 else Ui.RED, {"w": 80.0, "al": 2})
			y += 34.0
	var bad := false
	for g in Game.p.cargo: bad = bad or DB.item("goods", g).get("illegal", false)
	var yy := c.size.y - 92.0
	var pas := Encounters.passenger()
	if pas != "": Ui.text(c, Vector2(36, yy - 36), "Aboard: %s" % str(DB.item("passengers", pas).name).capitalize(), 25, Ui.GOLD, {"w": w - 80.0})
	var risk := "Hold is empty: pirates will yawn." if Game.cargo_used() == 0 else ("Contraband aboard. Expect company." if bad else "Cargo aboard: some risk of ambush.")
	Ui.icon(c, "skull", Vector2(54, yy + 18), 15, Ui.RED if bad else Ui.DIM)
	Ui.text(c, Vector2(80, yy + 1), risk if not here else "You are parked here.", 25, Ui.RED if bad and not here else Ui.DIM, {"w": w - 124.0})
	if not here:
		var route := _path(Game.p.loc, sel)
		Ui.text(c, Vector2(36, yy + 38), "%d hop%s" % [route.size() - 1, "" if route.size() == 2 else "s"] if route.size() > 1 else "No open route", 25, Ui.TEXT)

class MapNode extends UiBtn:
	var loc := {}
	var mark := 0          ## news: prices up or down here
	func _draw() -> void:
		var c := Vector2(size.x * 0.5, 46)
		var here: bool = Game.p.loc == loc.id
		var col := Ui.color_loc(loc)
		var r := 19.0 + 9.0 * heat
		if heat > 0.0:
			draw_circle(c, r + 14 + 3 * sin(t * 6.0), Color(Ui.CYAN, 0.25 * heat), true, -1.0, true)
			draw_arc(c, r + 12, t * 2.0, t * 2.0 + 4.6, 30, Color(Color.WHITE, heat), 4.0, true)
		draw_circle(c, r + 5, Ui.INK, true, -1.0, true)
		draw_circle(c, r, Color.WHITE.lerp(Ui.CYAN, heat) if here else col.lerp(Color.WHITE, heat * 0.4), true, -1.0, true)
		if here: Ui.icon(self, "ship", c, r * 0.62, Ui.INK)
		else: draw_circle(c, r * 0.45, Ui.INK, true, -1.0, true)
		if mark != 0: Ui.icon(self, "up" if mark > 0 else "down", c + Vector2(r + 18, -r - 2), 13, Ui.ORANGE if mark > 0 else Ui.GREEN)
		if Corps.rep(Corps.owner(loc.id)) <= Corps.ANGRY and not here: Ui.icon(self, "skull", c + Vector2(-r - 18, -r - 2), 13, Ui.RED)
		var s: String = loc.name
		var fs := 27
		var tw := minf(size.x - 40.0, Ui.title_font().get_string_size(s, 0, -1, fs).x)
		var q := Ui.quad(Rect2(size.x * 0.5 - tw * 0.5 - 14, 80, tw + 28, 42), 7.0, 1.5, 3)
		draw_colored_polygon(q, Ui.INK.lerp(Ui.CYAN, heat))
		Ui.neon(self, Ui.closed(q), Color(col, 0.8).lerp(Color.WHITE, heat), 2.0, 0.6)
		Ui.text(self, Vector2(size.x * 0.5 - tw * 0.5, 84), s, fs, Ui.TEXT.lerp(Ui.INK, 1.0 if heat > 0.5 else 0.0), {"title": true, "w": tw + 2.0})
