class_name Hud
extends Control
## In-flight display. Shield = the whole left edge, hull = the whole right edge, so both can be read without looking away from the ship.
## Energy and weapons bottom right, combo and radio on the left, boss bar on top, comic words in the world.
var m: Mission
var hints := []         # first mission only
var hint_t := 0.0
var fury_hint := false
var words := []         # {text, p, size, col, t, rot}
var ban := {}
var warn_t := 0.0
var warn_text := ""
var fl := 0.0
var fl_col := Color.WHITE
var hurt := 0.0
var radio := []         # {who, name, text, t}
var shown_money := 0.0
var combo_pop := 0.0
var last_combo := 0
var portraits = null
var mode := "main"      ## the ship panel and the radio are child copies, so that they can fade when the ship is under them
var root: Hud = self
var kids := {}
var lag := {"shield": 1.0, "hull": 1.0}      ## the white part of a bar: what was just lost
var loss := {"shield": 0.0, "hull": 0.0}      ## 1..0 after a loss
var was := {"shield": -1.0, "hull": -1.0}
var broke := false                           ## the shield was empty and is not full yet
const EDGE := 60.0                           ## room for the two edge bars
var boss_lag := 1.0
var bill := {}                              ## the boss presents itself: {name, title, pay, t}
const F := preload("res://fonts/Bangers-Regular.ttf")
const T := preload("res://fonts/ComicNeue-Bold.ttf")
const CY := Color("28e6ff")
const INK := Color("07060e")

func _ready() -> void:
	set_anchors_and_offsets_preset(PRESET_FULL_RECT)
	mouse_filter = MOUSE_FILTER_IGNORE
	if ResourceLoader.exists("res://ui/portraits.gd"): portraits = load("res://ui/portraits.gd")
	if mode != "main" or m.preview: return
	for k in ["ship", "radio"]:
		var c := Hud.new()
		c.mode = k
		c.m = m
		c.root = self
		add_child(c)
		kids[k] = c

func banner(text: String, secs: float, col: Color) -> void: ban = {"text": text, "t": 0.0, "d": secs, "col": col}
func warning(text: String) -> void:
	warn_text = text
	warn_t = 2.6
## The name of a boss, slammed on the screen like a stamped invoice. t < 0 = waits.
func present(nm: String, title: String, pay: int, wait: float) -> void: bill = {"name": nm, "title": title, "pay": pay, "t": -wait}
func _draw_bill(W: float, H: float) -> void:
	var u: float = bill.t
	var a := clampf(u / 0.08, 0.0, 1.0) * clampf((2.1 - u) * 4.0, 0.0, 1.0)
	var k := lerpf(2.7, 1.0, clampf(u / 0.13, 0.0, 1.0)) + 0.05 * sin(u * 60.0) * exp(-u * 9.0)
	draw_set_transform(Vector2(W * 0.5, H * 0.52) + Vector2(0, maxf(0.0, u - 1.85) * 900.0), -0.035, Vector2(k, k))
	var r := Rect2(-520, -120, 1040, 240)
	draw_rect(Rect2(r.position + Vector2(12, 14), r.size), Color(INK, 0.6 * a))
	draw_rect(r, Color("f4ead0", a))
	draw_rect(r, Color(INK, a), false, 8.0)
	var ink := Color("2a2140", a)
	txt(Vector2(-490, -78), "FINAL INVOICE", 34, ink, F, HORIZONTAL_ALIGNMENT_LEFT, -1.0, 0)
	txt(Vector2(-490, -78), "No. %06d" % (absi(hash(bill.name)) % 1000000), 26, ink, T, HORIZONTAL_ALIGNMENT_RIGHT, 980, 0)
	draw_line(Vector2(-490, -62), Vector2(490, -62), ink, 4.0)
	var fs := 96
	while fs > 40 and F.get_string_size(bill.name, 0, -1, fs).x > 960.0: fs -= 4
	txt(Vector2(-490, 38), bill.name, fs, Color("c4122e", a), F, HORIZONTAL_ALIGNMENT_CENTER, 980, 0)
	txt(Vector2(-490, 94), bill.title, 30, ink, T, HORIZONTAL_ALIGNMENT_LEFT, 700, 0)
	txt(Vector2(-490, 96), "DUE: %d CR" % bill.pay, 36, ink, F, HORIZONTAL_ALIGNMENT_RIGHT, 980, 0)
	draw_set_transform(Vector2.ZERO)

func flash(a: float, c: Color) -> void:
	fl = maxf(fl, a)
	fl_col = c
func comic(text: String, p: Vector2, size: float, col: Color) -> void:
	if words.size() > 9: words.pop_front()
	words.append({"text": text, "p": p, "size": size, "col": col, "t": 0.0, "rot": randf_range(-0.22, 0.22)})
func say(text: String, who: String, nm := "") -> void:
	if nm == "": nm = DB.item("characters", who).get("name", who) if DB.has("characters", who) else who
	radio.append({"who": who, "name": nm, "text": text, "t": 0.0})

func _fade(dt: float) -> void:
	var s := m.cam.unproject_position(m.v3(m.player.pos)) * size / Vector2(get_viewport().get_visible_rect().size)
	for k in kids:
		var r := Rect2(size.x - EDGE - 282, size.y - 390, 272, 380) if k == "ship" else Rect2(EDGE, size.y - 380, 450, 380)
		var u := 0.22 if r.grow(50).has_point(s) and not m.player.dead else 1.0
		kids[k].modulate.a = move_toward(kids[k].modulate.a, u, dt * 6.0)
		kids[k].queue_redraw()

## Notices losses, so that bars, words and sounds agree.
func _watch(dt: float) -> void:
	var p := m.player
	var now := {"shield": p.shield, "hull": p.hull}
	var cap := {"shield": maxf(1.0, float(p.sh.get("cap", 0))), "hull": p.hull_max}
	for k in now:
		if was[k] >= 0.0 and now[k] < was[k] - 0.01: loss[k] = 1.0
		else: loss[k] = maxf(0.0, loss[k] - dt * 0.8)
		var u: float = now[k] / cap[k]
		lag[k] = maxf(u, lerpf(lag[k], u, minf(1.0, dt * 3.0)))
	if not p.sh.is_empty() and not p.dead:
		if p.shield <= 0.0 and was.shield > 0.0:
			broke = true
			comic("SHIELD DOWN!", p.pos + Vector2(0, -3), 1.0, CY)
		elif broke and p.shield >= cap.shield - 0.01:
			broke = false
			Sfx.alert("shield_up", 0.0, false)
	was = now

func step(dt: float) -> void:
	_fade(dt)
	_watch(dt)
	if not hints.is_empty() and m.state == "play":
		hint_t += dt
		if hint_t > 8.0:
			hint_t = 0.0
			hints.pop_front()
	if m.player.fury >= 100.0 and not fury_hint and not m.manual and int(Game.p.stats.missions) < 3:
		fury_hint = true
		hints = ["OVERTIME READY! PRESS %s: DOUBLE FIRE, FREE ENERGY, NO MERCY" % Pad.glyph("fury")]
		hint_t = 0.0
	for w in words: w.t += dt
	words = words.filter(func(w): return w.t < 0.85)
	fl = maxf(0.0, fl - dt * 2.8)
	hurt = maxf(0.0, hurt - dt * 2.2)
	warn_t -= dt
	if not bill.is_empty():
		var bt: float = bill.t
		bill.t += dt
		if bt < 0.0 and bill.t >= 0.0:
			Sfx.play("stamp_big", -3.0)
			m.shake(0.45)
		if bill.t > 2.1: bill = {}
	if not ban.is_empty():
		ban.t += dt
		if ban.t > ban.d: ban = {}
	if not radio.is_empty():
		var q: Dictionary = radio[0]
		var c := int(q.t * 38.0)
		q.t += dt
		if c < q.text.length(): Sfx.talk(q.who, q.text, c, int(q.t * 38.0))
		if q.t > q.text.length() / (38.0 if radio.size() > 2 else 22.0) + 2.8: radio.pop_front()
	shown_money = lerpf(shown_money, m.money, minf(1.0, dt * 8.0))
	if m.combo != last_combo:
		if m.combo > last_combo: combo_pop = 1.0
		last_combo = m.combo
	combo_pop = maxf(0.0, combo_pop - dt * 5.0)

func txt(p: Vector2, s: String, size: int, col: Color, font: Font = F, align := HORIZONTAL_ALIGNMENT_LEFT, w := -1.0, ink := 10) -> void:
	if ink > 0: draw_string_outline(font, p, s, align, w, size, ink, INK)
	draw_string(font, p, s, align, w, size, col)

func panel(r: Rect2, col := CY, skew := 10.0) -> void:
	var a := r.position
	var b := r.end
	var pts := PackedVector2Array([Vector2(a.x + skew, a.y), Vector2(b.x, a.y), Vector2(b.x - skew, b.y), Vector2(a.x, b.y)])
	draw_colored_polygon(pts, Color(0.03, 0.03, 0.08, 0.72))
	pts.append(pts[0])
	draw_polyline(pts, INK, 7.0, true)
	draw_polyline(pts, Color(col, 0.25), 9.0, true)
	draw_polyline(pts, col, 2.5, true)

func bar(r: Rect2, u: float, col: Color, segs := 0, lag := -1.0) -> void:
	draw_rect(r.grow(4), INK)
	draw_rect(r, Color(col, 0.13))
	u = clampf(u, 0.0, 1.0)
	if lag > u: draw_rect(Rect2(r.position, Vector2(r.size.x * minf(1.0, lag), r.size.y)), Color(1, 1, 1, 0.6))
	draw_rect(Rect2(r.position, Vector2(r.size.x * u, r.size.y)), col)
	draw_rect(Rect2(r.position, Vector2(r.size.x * u, r.size.y * 0.35)), Color(1, 1, 1, 0.3))
	for i in range(1, segs): draw_line(r.position + Vector2(r.size.x * i / segs, 0), r.position + Vector2(r.size.x * i / segs, r.size.y), INK, 2.0)

func _draw() -> void:
	if m == null or m.player == null: return
	var p := m.player
	var W := size.x
	var H := size.y
	var blink := fmod(m.clock, 0.4) < 0.2
	if mode != "main":
		call("_draw_" + mode, m.player, W, H, blink)
		return
	# comic words
	for w in words:
		var s := m.cam.unproject_position(m.v3(w.p, 1.0)) if m.cam.is_inside_tree() else Vector2.ZERO
		s *= size / Vector2(get_viewport().get_visible_rect().size)
		var pop: float = 1.0 + 0.7 * exp(-w.t * 16.0) if w.t > 0.03 else 0.4
		var al: float = clampf((0.85 - w.t) * 5.0, 0.0, 1.0)
		var fs := 46.0 * float(w.size)
		var tw := F.get_string_size(w.text, HORIZONTAL_ALIGNMENT_LEFT, -1, int(fs)).x
		s.x = clampf(s.x, tw / 2 + 20, W - tw / 2 - 20)
		draw_set_transform(s - Vector2(0, w.t * 40.0), w.rot, Vector2.ONE * pop)
		draw_string_outline(F, Vector2(-tw / 2, fs * 0.35), w.text, HORIZONTAL_ALIGNMENT_LEFT, -1, int(fs), int(fs * 0.32), Color(INK, al))
		draw_string(F, Vector2(-tw / 2, fs * 0.35), w.text, HORIZONTAL_ALIGNMENT_LEFT, -1, int(fs), Color(w.col, al))
	draw_set_transform(Vector2.ZERO)
	# hurt vignette, flash
	if hurt > 0.0 or p.hull < p.hull_max * 0.3:
		var a := maxf(hurt * 0.55, 0.16 + 0.1 * sin(m.clock * 7.0) if p.hull < p.hull_max * 0.3 and not p.dead else 0.0)
		for i in 8: draw_rect(Rect2(i * 14, i * 14, W - i * 28, H - i * 28), Color(1, 0.1, 0.15, a * (1.0 - i / 8.0)), false, 15.0)
	if fl > 0.0: draw_rect(Rect2(0, 0, W, H), Color(fl_col, fl * 0.65))
	if m.preview: return
	_draw_edges(p, W, H, blink)
	# money
	panel(Rect2(W - EDGE - 282, 20, 272, 74), Color("ffd23a"))
	txt(Vector2(W - EDGE - 282, 74), "%d cr" % int(round(shown_money)), 48, Color("ffd23a"), F, HORIZONTAL_ALIGNMENT_CENTER, 272)
	if m.multiplier() > 1.05: txt(Vector2(W - EDGE - 282, 126), "PAY x%.1f" % m.multiplier(), 30, Color.WHITE, F, HORIZONTAL_ALIGNMENT_CENTER, 272)
	# progress
	var ev: Array = m.def.get("events", [])
	if not ev.is_empty():
		var u := clampf(m.t / maxf(1.0, float(ev[-1].t)), 0.0, 1.0)
		var top := 170.0
		var hh := H - 600.0
		draw_line(Vector2(W - EDGE - 14, top), Vector2(W - EDGE - 14, top + hh), INK, 9.0)
		draw_line(Vector2(W - EDGE - 14, top), Vector2(W - EDGE - 14, top + hh), Color(CY, 0.35), 3.0)
		for e in ev:
			if e.has("boss"): draw_circle(Vector2(W - EDGE - 14, top + hh * (1.0 - float(e.t) / maxf(1.0, float(ev[-1].t)))), 9.0, Color("ff3b6a"))
		draw_circle(Vector2(W - EDGE - 14, top + hh * (1.0 - u)), 9.0, INK)
		draw_circle(Vector2(W - EDGE - 14, top + hh * (1.0 - u)), 6.0, CY)
	# combo
	if m.combo >= 3:
		var s := 1.0 + combo_pop * 0.25 + minf(0.5, m.combo / 200.0)
		var hot := Color("ffd23a").lerp(Color("ff3b3b"), minf(1.0, m.combo / 120.0))
		draw_set_transform(Vector2(EDGE + 30, 150), -0.08, Vector2.ONE * s)
		txt(Vector2.ZERO, str(m.combo), 100, hot, F, HORIZONTAL_ALIGNMENT_LEFT, -1, 22)
		txt(Vector2(4, 40), "WRECKS", 38, Color.WHITE, F, HORIZONTAL_ALIGNMENT_LEFT, -1, 14)
		draw_set_transform(Vector2.ZERO)
		bar(Rect2(EDGE + 34, 236, 170, 8), m.combo_t / 3.6, hot)
	var lv := m.streak.level
	if lv > 0:
		for i in 5:
			var pc := PackedVector2Array([Vector2(100 + i * 36, 256), Vector2(130 + i * 36, 256), Vector2(124 + i * 36, 272), Vector2(94 + i * 36, 272)])
			draw_colored_polygon(pc, Streak.color(i + 1) if i < lv else Color(INK, 0.7))
		for i in lv:
			var o := Streak.chosen(i + 1)
			var nm: String = o.name
			if o.fx.has("guard"): nm += ": READY" if m.streak.guard else ": %d TO GO" % maxi(1, int(o.fx.guard) - m.streak.since)
			txt(Vector2(EDGE + 34, 308 + i * 34), nm, 28, Streak.color(i + 1), F, HORIZONTAL_ALIGNMENT_LEFT, -1, 8)
	if not hints.is_empty() and m.state == "play":
		var ha := clampf(minf(hint_t * 4.0, (8.0 - hint_t) * 3.0), 0.0, 1.0)
		var x0 := EDGE + 468.0                                  # between the radio and the ship panel
		var room := W - EDGE - 302.0 - x0
		var fs := 32
		while fs > 20 and T.get_string_size(hints[0], HORIZONTAL_ALIGNMENT_LEFT, -1, fs).x > room - 60.0: fs -= 1
		var hw := T.get_string_size(hints[0], HORIZONTAL_ALIGNMENT_LEFT, -1, fs).x
		modulate.a = 1.0
		draw_rect(Rect2(x0 + (room - hw) / 2 - 30, H - 96, hw + 60, 58), Color(INK, 0.8 * ha))
		draw_rect(Rect2(x0 + (room - hw) / 2 - 30, H - 96, hw + 60, 58), Color(CY, ha), false, 3.0)
		draw_string(T, Vector2(x0 + (room - hw) / 2, H - 67 + fs * 0.35), hints[0], HORIZONTAL_ALIGNMENT_LEFT, -1, fs, Color(1, 1, 1, ha))
	# boss
	if not m.bosses.is_empty() and m.bosses[0] != null:
		var b: Boss = m.bosses[0]
		var bbw := minf(980.0, W - 720.0)
		var r := Rect2((W - bbw) / 2, 56, bbw, 26)
		var u := maxf(0.0, b.hp / b.hp_max)
		boss_lag = lerpf(boss_lag, u, 0.05)
		txt(Vector2(r.position.x, 44), str(b.def.name).to_upper(), 40, Color("ff4f7b"))
		bar(r, u, Color("8a8a9a") if b.shielded() else Color("ff3b6a"), 0, boss_lag)
		for ph in b.def.phases:
			var f := float(ph.get("until", 0.0))
			if f > 0.0: draw_line(r.position + Vector2(bbw * f, -4), r.position + Vector2(bbw * f, 30), Color.WHITE, 4.0)
		if b.shielded() and blink: txt(Vector2(r.position.x, 116), "CORE SHIELDED: DESTROY THE MARKED PARTS", 28, Color("ffd23a"), F, HORIZONTAL_ALIGNMENT_CENTER, bbw)
		for id in b.parts:
			var e: Enemy = b.parts[id]
			if e.dead: continue
			var s := m.cam.unproject_position(m.v3(e.pos, 1.0)) * size / Vector2(get_viewport().get_visible_rect().size)
			if id in b.def.get("shielded_by", []) and b.shielded():
				var rr: float = 26.0 + e.r * 22.0 + 4.0 * sin(m.clock * 8.0)
				for k in 4: draw_arc(s, rr, k * TAU / 4 + m.clock, k * TAU / 4 + m.clock + 0.9, 10, Color("ffd23a"), 5.0, true)
			if e.hp < e.hp_max: bar(Rect2(s.x - 34, s.y - e.r * 24 - 26, 68, 7), e.hp / e.hp_max, Color("ffb35a"))
	# banners
	if not bill.is_empty() and bill.t >= 0.0: _draw_bill(W, H)
	_draw_alerts(W, H)
	if warn_t > 0.0:
		var a := minf(1.0, minf(warn_t * 3.0, 1.0 if warn_t < 2.4 else (2.6 - warn_t) * 6.0))
		var hh := 190.0 * a
		var cy := H * 0.36
		draw_rect(Rect2(0, cy - hh / 2, W, hh), Color(0.05, 0.0, 0.03, 0.82))
		for s: float in [-1.0, 1.0]:
			var ly := cy + s * hh / 2
			for i in range(-1, int(W / 60) + 1):
				var o := fmod(m.clock * 90.0, 60.0)
				draw_colored_polygon(PackedVector2Array([Vector2(i * 60 + o, ly - 9), Vector2(i * 60 + 30 + o, ly - 9), Vector2(i * 60 + 18 + o, ly + 9), Vector2(i * 60 - 12 + o, ly + 9)]), Color("ff2f5a") if blink else Color("ffb03a"))
		var ls := warn_text.split("\n")
		txt(Vector2(0, cy + (4 if ls.size() > 1 else 26)), ls[0], 84, Color.WHITE if blink else Color("ff4f7b"), F, HORIZONTAL_ALIGNMENT_CENTER, W, 18)
		if ls.size() > 1: txt(Vector2(0, cy + 58), ls[1], 36, Color("ffd23a"), T, HORIZONTAL_ALIGNMENT_CENTER, W)
	elif not ban.is_empty():
		var a: float = clampf(minf(ban.t * 6.0, (ban.d - ban.t) * 4.0), 0.0, 1.0)
		draw_set_transform(Vector2(W / 2, H * 0.34), -0.04, Vector2.ONE * (1.0 + 0.5 * exp(-ban.t * 12.0)))
		txt(Vector2(-W / 2, 0), ban.text, 88, Color(ban.col, a), F, HORIZONTAL_ALIGNMENT_CENTER, W, int(22 * a))
		draw_set_transform(Vector2.ZERO)

## The two edge bars, and small copies under the ship for a moment after a hit.
func _draw_edges(p: Player, W: float, H: float, blink: bool) -> void:
	var cap := float(p.sh.get("cap", 0))
	var low := p.hull < p.hull_max * 0.3
	var hc := Color("ff3b4a") if low else Color("ff9a3a")
	_column(EDGE * 0.5, H, "shield", p.shield / cap if cap > 0.0 else 0.0, p.shield, CY, cap > 0.0 and p.shield <= 0.0 and blink)
	_column(W - EDGE * 0.5, H, "hull", p.hull / p.hull_max, p.hull, hc, low and blink)
	var a := clampf(maxf(loss.shield, loss.hull) * 2.0, 0.0, 1.0)
	if low: a = 1.0
	if a <= 0.0 or p.dead or not m.cam.is_inside_tree(): return
	var s := m.cam.unproject_position(m.v3(p.pos + Vector2(0, 2.4))) * size / Vector2(get_viewport().get_visible_rect().size)
	s.y = minf(s.y, H - 34.0)
	var rows := [[p.hull / p.hull_max, hc]]
	if cap > 0.0: rows.push_front([p.shield / cap, CY])
	for i in rows.size():
		var r := Rect2(s.x - 48, s.y + i * 13, 96, 8)
		draw_rect(r.grow(3), Color(INK, a))
		draw_rect(Rect2(r.position, Vector2(r.size.x * clampf(rows[i][0], 0.0, 1.0), r.size.y)), Color(rows[i][1], a))

func _column(x: float, H: float, k: String, u: float, n: float, col: Color, alarm: bool) -> void:
	u = clampf(u, 0.0, 1.0)
	var r := Rect2(x - 15, 22, 30, H - 128)
	var f := maxf(0.0, loss[k] * 3.0 - 2.0)                  # a short white flash
	draw_rect(r.grow(5 + f * 5.0), Color("ff2f45") if alarm else (Color.WHITE if f > 0.0 else INK))
	draw_rect(r, Color(0.05, 0.05, 0.1))
	var top := func(v: float) -> float: return r.end.y - r.size.y * v
	if lag[k] > u + 0.002: draw_rect(Rect2(r.position.x, top.call(lag[k]), r.size.x, r.size.y * (lag[k] - u)), Color(1, 1, 1, 0.75))
	draw_rect(Rect2(r.position.x, top.call(u), r.size.x, r.size.y * u), col.lerp(Color.WHITE, f * 0.55))
	draw_rect(Rect2(r.position.x, top.call(u), r.size.x * 0.3, r.size.y * u), Color(1, 1, 1, 0.28))
	for i in range(1, 10): draw_line(Vector2(r.position.x, top.call(i / 10.0)), Vector2(r.end.x, top.call(i / 10.0)), INK, 6.0 if i == 5 else 2.0)
	var c := Color("ff4a5a") if alarm else col
	Ui.icon(self, "shield" if k == "shield" else "ship", Vector2(x, H - 74), 21, c)
	txt(Vector2(x - 40, H - 16), str(maxi(0, int(ceil(n)))), 34, c if n > 0.0 else Color("ff4a5a"), F, HORIZONTAL_ALIGNMENT_CENTER, 80)

func _draw_ship(p: Player, W: float, H: float, blink: bool) -> void:
	# bottom right: energy, overtime, special
	var x := W - EDGE - 282.0
	var y := H - 270.0
	panel(Rect2(x, y, 272, 250), Color("ffd23a") if p.fury_t > 0.0 else CY)
	var bx := x + 26.0
	var bw := 218.0
	_draw_arms(p, x, y - 122.0)
	var low := p.starved < 0.4
	txt(Vector2(bx, y + 36), "NO POWER!" if low and blink else "ENERGY", 28, Color("ff4a4a") if low else Color("b98aff"))
	bar(Rect2(bx, y + 46, bw, 22), p.energy / p.store, Color("b98aff"))
	var mags := p.guns.filter(func(q): return q.w.has("mag") and (not q.sl.begins_with("front") or q.sl == p.active))
	for i in mags.size():      # magazines: brass while loaded, blinking while reloading
		var q: Dictionary = mags[i]
		var mw := bw / mags.size()
		var re: bool = q.rl > 0.0
		bar(Rect2(bx + mw * i, y + 74, mw - (5.0 if i < mags.size() - 1 else 0.0), 9), 1.0 - q.rl / float(q.w.reload) if re else float(q.mag) / float(q.w.mag), Color(1, 1, 1, 0.5 if blink else 0.25) if re else Color("ffcf70"))
	var full := p.fury >= 100.0
	txt(Vector2(bx, y + 118), ("OVERTIME! %.0f" % ceil(p.fury_t)) if p.fury_t > 0.0 else ("OVERTIME: " + Pad.glyph("fury") if full else "OVERTIME"), 28, Color.WHITE if full and blink else Color("ffd23a"))
	bar(Rect2(bx, y + 128, bw, 22), p.fury_t / p.fury_max if p.fury_t > 0.0 else p.fury / 100.0, Color.WHITE if full and blink else Color("ffd23a"))
	if p.special.is_empty(): return
	var rdy := p.sp_cd <= 0.0 and p.ammo > 0
	txt(Vector2(bx, y + 190), str(p.special.name).to_upper(), 28, Color.WHITE if rdy else Color(1, 1, 1, 0.45), F, HORIZONTAL_ALIGNMENT_LEFT, bw)
	var n := int(p.special.get("ammo", 1))
	for i in maxi(n, p.ammo): draw_rect(Rect2(bx + i * 24, y + 202, 17, 26), Color(p.special.color) if i < p.ammo else Color(1, 1, 1, 0.12))
	if p.sp_cd > 0.0: draw_rect(Rect2(bx, y + 234, bw * (1.0 - clampf(p.sp_cd / float(p.special.cooldown), 0, 1)), 5), Color(p.special.color))
	txt(Vector2(bx, y + 226), "[%s]" % Pad.glyph("special"), 24, Color(1, 1, 1, 0.7), F, HORIZONTAL_ALIGNMENT_RIGHT, bw)

## Arrows at the edge where somebody is about to come in.
func _draw_alerts(W: float, H: float) -> void:
	for q in m.alerts:
		if fmod(q.t, 0.26) > 0.17: continue
		var w := Vector2(q.at, 7.5) if q.side == "back" else Vector2(-13.0 if q.side == "left" else 13.0, q.at)
		var s: Vector2 = m.cam.unproject_position(m.v3(w)) * size / Vector2(get_viewport().get_visible_rect().size)
		var d := Vector2.UP if q.side == "back" else (Vector2.RIGHT if q.side == "left" else Vector2.LEFT)
		s = Vector2(clampf(s.x, EDGE + 50, W - EDGE - 50), clampf(s.y, 80, H - 70))
		if q.side == "back": s.y = H - 70.0
		elif q.side == "left": s.x = EDGE + 50.0
		else: s.x = W - EDGE - 50.0
		var o := d.orthogonal()
		for k in 2:
			var c := s + d * (k * 30.0 + 14.0 * fmod(q.t * 2.0, 1.0))
			var pts := PackedVector2Array([c + d * 24.0, c + o * 30.0 - d * 8.0, c + o * 30.0 - d * 24.0, c + d * 6.0, c - o * 30.0 - d * 24.0, c - o * 30.0 - d * 8.0])
			var back := PackedVector2Array()
			for v in pts: back.append(c + (v - c) * 1.22)
			draw_colored_polygon(back, Color(0.06, 0.0, 0.04))
			draw_colored_polygon(pts, Color("ff4a5a"))

## Main guns (the one in use is lit) and the missile rack.
func _draw_arms(p: Player, x: float, y: float) -> void:
	var two: bool = not p.gun("front2").is_empty() and not p.gun("front").is_empty()
	if not two and p.ms.is_empty(): return
	panel(Rect2(x, y, 272, 112), CY)
	var ly := y + 32.0
	if two:
		for sl in ["front", "front2"]:
			var on: bool = p.active == sl
			var g: Dictionary = p.gun(sl)
			var c := Color(g.w.color)
			draw_rect(Rect2(x + 16, ly - 17, 8, 20), c if on else Color(c, 0.3))
			txt(Vector2(x + 32, ly), str(g.w.name).to_upper(), 22 if on else 19, Color.WHITE if on else Color(1, 1, 1, 0.4), F, HORIZONTAL_ALIGNMENT_LEFT, 180)
			if not on: txt(Vector2(x + 26, ly), "[%s]" % Pad.glyph("swap"), 19, Color(1, 1, 1, 0.6), F, HORIZONTAL_ALIGNMENT_RIGHT, 226)
			ly += 27.0
	if not p.ms.is_empty():
		ly = y + (94.0 if two else 66.0)
		var n := int(p.ms.rack)
		var c := Color(p.ms.color)
		if not two: txt(Vector2(x + 16, y + 34), str(p.ms.name).to_upper(), 22, Color.WHITE, F, HORIZONTAL_ALIGNMENT_LEFT, 230)
		for i in n:
			var r := Rect2(x + 16 + i * 21, ly - 17, 13, 22)
			draw_rect(r, Color(1, 1, 1, 0.14))
			var f := 1.0 if i < p.tubes else (clampf(p.tube_t / float(p.ms.reload), 0.0, 1.0) if i == p.tubes else 0.0)
			draw_rect(Rect2(r.position + Vector2(0, r.size.y * (1.0 - f)), Vector2(r.size.x, r.size.y * f)), c if i < p.tubes else Color(c, 0.4))
		txt(Vector2(x + 26, ly), "[%s]" % Pad.glyph("missile"), 19, Color(1, 1, 1, 0.6), F, HORIZONTAL_ALIGNMENT_RIGHT, 226)

func _draw_radio(_p: Player, _W: float, H: float, _blink: bool) -> void:
	# radio
	if not root.radio.is_empty():
		var q: Dictionary = root.radio[0]
		var slide := ease(minf(1.0, q.t * 4.0), 0.3)
		var rx := -460.0 + (470.0 + EDGE) * slide
		var lines := T.get_multiline_string_size(q.text, HORIZONTAL_ALIGNMENT_LEFT, 380, 26).y
		var rh := 74.0 + lines
		var ry := H - 30.0 - rh
		var col := Color("ff4f7b") if not DB.has("characters", q.who) else Color(DB.item("characters", q.who).get("color", "28e6ff"))
		panel(Rect2(rx, ry, 440, rh), col)
		if portraits and DB.has("characters", q.who):
			var pr := Rect2(rx + 8, ry - 176, 170, 170)
			draw_rect(pr.grow(6), INK)
			draw_rect(pr, col.darkened(0.75))
			portraits.draw(self, q.who, pr, m.clock, q.t * 38.0 < q.text.length())
			draw_rect(pr, col, false, 4.0)
		txt(Vector2(rx + 26, ry + 38), str(q.name).to_upper(), 30, col)
		draw_multiline_string(T, Vector2(rx + 26, ry + 70), q.text.substr(0, int(q.t * 38.0)), HORIZONTAL_ALIGNMENT_LEFT, 390, 26, -1, Color.WHITE)
