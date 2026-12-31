class_name Hud
extends HudPart
## In-flight display. Shield = the whole left edge, hull = the whole right edge, so both can be read without looking away from the ship.
## Combo on the left, pay and progress on the right, boss bar on top, comic words in the world. The ship panel and the radio are parts of their own.
const GLOW := 170.0            ## how far the light of an alarm reaches into the picture
const ALARM := Color("ff2f45")
const SAFE := 0.25             ## a broken shield counts as gone until this much is back
var ship := HudShip.new()
var radio := HudRadio.new()
var scan := HudScan.new()
var keys := HudPad.new()
var hints := []         ## what to press, at the bottom
var hint_t := 0.0
var overtime_hint := false
var mode_hint := false
var lock_hint := false
var words := []         # {text, p, size, col, t, rot}
var ban := {}
var warn_t := 0.0
var warn_text := ""
var fl := 0.0
var fl_col := Color.WHITE
var hurt := 0.0
var shown_money := 0.0
var combo_pop := 0.0
var last_combo := 0
var lag := {"shield": 1.0, "hull": 1.0}      ## the white part of a bar: what was just lost
var loss := {"shield": 0.0, "hull": 0.0}      ## 1..0 after a loss
var was := {"shield": -1.0, "hull": -1.0}
var broke := false                           ## the shield was empty and is not full yet
var boss_lag := 1.0
var bill := {}                              ## the boss presents itself: {name, title, pay, t}

func _ready() -> void:
	super()
	for c: HudPart in [ship, radio, scan, keys]:
		c.m = m
		add_child(c)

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
	if size >= 1.5: words = words.filter(func(w): return w.size < 1.5)          # one big word at a time
	words.append({"text": text, "p": p, "size": size, "col": col, "t": 0.0, "rot": randf_range(-0.22, 0.22)})
## The ship panel and the radio fade when the ship is under them.
func _fade(dt: float) -> void:
	var s := at(m.player.pos)
	var areas := {ship: Rect2(size.x - EDGE - 282, size.y - 390, 272, 380), radio: Rect2(EDGE, size.y - 380, 450, 380), keys: HudPad.area(size.x, size.y)}
	for c in areas:
		c.modulate.a = move_toward(c.modulate.a, 0.22 if areas[c].grow(50).has_point(s) and not m.player.dead else 1.0, dt * 6.0)
		c.queue_redraw()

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
	fit()
	_fade(dt)
	_watch(dt)
	if not hints.is_empty() and m.state == "play" and radio.talk.is_empty():
		hint_t += dt
		if hint_t > 8.0:
			hint_t = 0.0
			hints.pop_front()
	if m.school: overtime_hint = true          # it says itself what to press
	if m.player.overtime >= 100.0 and not overtime_hint and not m.manual and not Game.p.flags.get("used_overtime", false):
		overtime_hint = true
		hints = ["OVERTIME IS FULL: PRESS %s" % Pad.glyph("overtime")]
		hint_t = 0.0
	if m.school == null and not mode_hint and m.clock > 12.0 and hints.is_empty() and not m.manual and m.bosses.is_empty() and m.player.guns.stance.offered() and not Game.p.flags.get("used_mode", false):
		mode_hint = true
		hints = ["PRESS %s TO TURN SIDE AND REAR GUNS" % Pad.glyph("mode")]
		hint_t = 0.0
	if m.school == null and not lock_hint and hints.is_empty() and not m.manual and m.player.rack != null and m.player.rack.lock != null and not Game.p.flags.get("used_lock", false):
		lock_hint = true
		hints = ["WAIT UNTIL THE RED BRACKETS CLOSE, THEN PRESS %s" % Pad.glyph("missile")]
		hint_t = 0.0
	if m.player.overtime_t > 0.0 and overtime_hint and not hints.is_empty(): hints = []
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
	radio.step(dt)
	scan.queue_redraw()
	shown_money = lerpf(shown_money, m.tally.money, minf(1.0, dt * 8.0))
	if m.tally.combo != last_combo:
		if m.tally.combo > last_combo: combo_pop = 1.0
		last_combo = m.tally.combo
	combo_pop = maxf(0.0, combo_pop - dt * 5.0)

func paint(p: Player, W: float, H: float, blink: bool) -> void:
	_words(W)
	_hurt(p, W, H)
	if m.preview: return
	_elites(W)
	_draw_edges(p, W, H, blink)
	_money(W)
	_progress(W, H)
	_combo()
	_streak()
	_hint(W, H)
	_boss(W, blink)
	if not bill.is_empty() and bill.t >= 0.0: _draw_bill(W, H)
	_draw_alerts(W, H)
	if warn_t > 0.0: _warning(W, H, blink)
	elif not ban.is_empty(): _banner(W, H)

## Comic words in the world.
func _words(W: float) -> void:
	for w in words:
		var s := at(w.p, 1.0) if m.stage.cam.is_inside_tree() else Vector2.ZERO
		var pop: float = 1.0 + 0.7 * exp(-w.t * 16.0) if w.t > 0.03 else 0.4
		var al: float = clampf((0.85 - w.t) * 5.0, 0.0, 1.0)
		var fs := 46.0 * float(w.size)
		var tw := F.get_string_size(w.text, HORIZONTAL_ALIGNMENT_LEFT, -1, int(fs)).x
		s.x = clampf(s.x, tw / 2 + 20, W - tw / 2 - 20)
		draw_set_transform(s - Vector2(0, w.t * 40.0), w.rot, Vector2.ONE * pop)
		draw_string_outline(F, Vector2(-tw / 2, fs * 0.35), w.text, HORIZONTAL_ALIGNMENT_LEFT, -1, int(fs), int(fs * 0.32), Color(INK, al))
		draw_string(F, Vector2(-tw / 2, fs * 0.35), w.text, HORIZONTAL_ALIGNMENT_LEFT, -1, int(fs), Color(w.col, al))
	draw_set_transform(Vector2.ZERO)

## Red edges after a hit or with little hull left, and white flashes.
func _hurt(p: Player, W: float, H: float) -> void:
	if hurt > 0.0 or p.hull < p.hull_max * 0.3:
		var a := maxf(hurt * 0.55, 0.16 + 0.1 * sin(m.clock * 7.0) if p.hull < p.hull_max * 0.3 and not p.dead else 0.0)
		for i in 8: draw_rect(Rect2(i * 14, i * 14, W - i * 28, H - i * 28), Color(1, 0.1, 0.15, a * (1.0 - i / 8.0)), false, 15.0)
	if fl > 0.0: draw_rect(Rect2(0, 0, W, H), Color(fl_col, fl * 0.65))

func _money(W: float) -> void:
	panel(Rect2(W - EDGE - 282, 20, 272, 74), Color("ffd23a"))
	txt(Vector2(W - EDGE - 282, 74), "%d cr" % int(round(shown_money)), 48, Color("ffd23a"), F, HORIZONTAL_ALIGNMENT_CENTER, 272)
	if m.tally.multiplier() > 1.05: txt(Vector2(W - EDGE - 282, 126), "PAY x%.1f" % m.tally.multiplier(), 30, Color.WHITE, F, HORIZONTAL_ALIGNMENT_CENTER, 272)

## The way to the end of the mission, bosses marked.
func _progress(W: float, H: float) -> void:
	var ev: Array = m.def.get("events", [])
	if ev.is_empty(): return
	var u := clampf(m.t / maxf(1.0, float(ev[-1].t)), 0.0, 1.0)
	var top := 170.0
	var hh := H - 600.0
	draw_line(Vector2(W - EDGE - 14, top), Vector2(W - EDGE - 14, top + hh), INK, 9.0)
	draw_line(Vector2(W - EDGE - 14, top), Vector2(W - EDGE - 14, top + hh), Color(CY, 0.35), 3.0)
	for e in ev:
		if e.has("boss"): draw_circle(Vector2(W - EDGE - 14, top + hh * (1.0 - float(e.t) / maxf(1.0, float(ev[-1].t)))), 9.0, Color("ff3b6a"))
	draw_circle(Vector2(W - EDGE - 14, top + hh * (1.0 - u)), 9.0, INK)
	draw_circle(Vector2(W - EDGE - 14, top + hh * (1.0 - u)), 6.0, CY)

func _combo() -> void:
	if m.tally.combo < 3: return
	var s := 1.0 + combo_pop * 0.25 + minf(0.5, m.tally.combo / 200.0)
	var hot := Color("ffd23a").lerp(Color("ff3b3b"), minf(1.0, m.tally.combo / 120.0))
	draw_set_transform(Vector2(EDGE + 30, 150), -0.08, Vector2.ONE * s)
	txt(Vector2.ZERO, str(m.tally.combo), 100, hot, F, HORIZONTAL_ALIGNMENT_LEFT, -1, 22)
	txt(Vector2(4, 40), "WRECKS", 38, Color.WHITE, F, HORIZONTAL_ALIGNMENT_LEFT, -1, 14)
	draw_set_transform(Vector2.ZERO)
	bar(Rect2(EDGE + 34, 236, 170, 8), m.tally.combo_t / 3.6, hot)

## The bonuses of the streak levels reached.
func _streak() -> void:
	var lv := m.streak.level
	if lv <= 0: return
	for i in 5:
		var pc := PackedVector2Array([Vector2(100 + i * 36, 256), Vector2(130 + i * 36, 256), Vector2(124 + i * 36, 272), Vector2(94 + i * 36, 272)])
		draw_colored_polygon(pc, Streak.color(i + 1) if i < lv else Color(INK, 0.7))
	var gap := 32.0 if m.duty else 44.0          # a job needs the room below
	for i in lv:
		var o: Dictionary = m.streak.picks[i]
		var nm: String = o.name
		var does: String = o.short          # they all work by themselves: say what they do, not that they are "ready"
		if o.fx.has("guard") and not m.streak.guard: does = "USED UP. BACK IN %d WRECKS" % maxi(1, int(o.fx.guard) - m.streak.since)
		txt(Vector2(EDGE + 34, 306 + i * gap), nm, 28, Streak.color(i + 1), F, HORIZONTAL_ALIGNMENT_LEFT, -1, 8)
		if m.duty: continue
		txt(Vector2(EDGE + 34, 326 + i * gap), does, 19, Color(1, 1, 1, 0.85), F, HORIZONTAL_ALIGNMENT_LEFT, -1, 6)

func _hint(W: float, H: float) -> void:
	if hints.is_empty() or m.state != "play" or (not radio.talk.is_empty() and m.school == null): return          # one text at a time: the radio first
	var ha := clampf(minf(hint_t * 4.0, (8.0 - hint_t) * 3.0), 0.0, 1.0)
	var x0 := EDGE + (468.0 if m.school else 40.0)         # beside the radio, which only the school leaves open
	var room := (HudPad.area(W, H).position.x - 50.0 if HudPad.on() else W - EDGE - 302.0) - x0
	var fs := 32
	while fs > 20 and T.get_string_size(hints[0], HORIZONTAL_ALIGNMENT_LEFT, -1, fs).x > room - 60.0: fs -= 1
	var hw := T.get_string_size(hints[0], HORIZONTAL_ALIGNMENT_LEFT, -1, fs).x
	draw_rect(Rect2(x0 + (room - hw) / 2 - 30, H - 96, hw + 60, 58), Color(INK, 0.8 * ha))
	draw_rect(Rect2(x0 + (room - hw) / 2 - 30, H - 96, hw + 60, 58), Color(CY, ha), false, 3.0)
	draw_string(T, Vector2(x0 + (room - hw) / 2, H - 67 + fs * 0.35), hints[0], HORIZONTAL_ALIGNMENT_LEFT, -1, fs, Color(1, 1, 1, ha))

func _boss(W: float, blink: bool) -> void:
	if m.bosses.is_empty() or m.bosses[0] == null: return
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
		var s := at(e.pos, 1.0)
		if id in b.def.get("shielded_by", []) and b.shielded():
			var rr: float = 26.0 + e.r * 22.0 + 4.0 * sin(m.clock * 8.0)
			for k in 4: draw_arc(s, rr, k * TAU / 4 + m.clock, k * TAU / 4 + m.clock + 0.9, 10, Color("ffd23a"), 5.0, true)
		if e.hp < e.hp_max: bar(Rect2(s.x - 34, s.y - e.r * 24 - 26, 68, 7), e.hp / e.hp_max, Color("ffb35a"))

## Name, trait and health of the special ones, above them.
func _elites(W: float) -> void:
	for e: Enemy in m.enemies:
		if e.elite == null or e.dead or e.off: continue
		var s := at(e.pos + Vector2(0, -e.r * 1.3), 1.0)
		s = Vector2(clampf(s.x, EDGE + 150, W - EDGE - 150), maxf(s.y, 92.0))
		txt(s + Vector2(-200, -34), e.elite.name, 26, Color.WHITE, F, HORIZONTAL_ALIGNMENT_CENTER, 400, 9)
		txt(s + Vector2(-200, -12), e.elite.kind.name, 20, e.elite.col, F, HORIZONTAL_ALIGNMENT_CENTER, 400, 8)
		bar(Rect2(s.x - 60, s.y - 4, 120, 8), e.hp / e.hp_max, e.elite.col)
		if e.armour.ward > 0.0: bar(Rect2(s.x - 60, s.y - 4, 120, 4), e.armour.ward / e.armour.ward_max, Color("9accff"))

## A striped band across the screen.
func _warning(W: float, H: float, blink: bool) -> void:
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

func _banner(W: float, H: float) -> void:
	var a: float = clampf(minf(ban.t * 6.0, (ban.d - ban.t) * 4.0), 0.0, 1.0)
	draw_set_transform(Vector2(W / 2, H * 0.34), -0.04, Vector2.ONE * (1.0 + 0.5 * exp(-ban.t * 12.0)))
	txt(Vector2(-W / 2, 0), ban.text, 88, Color(ban.col, a), F, HORIZONTAL_ALIGNMENT_CENTER, W, int(22 * a))
	draw_set_transform(Vector2.ZERO)

## The two edge bars, and small copies under the ship for a moment after a hit.
func _draw_edges(p: Player, W: float, H: float, blink: bool) -> void:
	var cap := float(p.sh.get("cap", 0))
	var low := p.hull < p.hull_max * 0.3
	var gone := cap > 0.0 and (p.shield <= 0.0 or broke and p.shield < cap * SAFE) and not p.dead      # at 0 alone it is over in a second or two
	if gone: _edge_glow(H, _pulse())
	var hc := Color("ff3b4a") if low else Color("ff9a3a")
	_column(EDGE * 0.5, H, "shield", p.shield / cap if cap > 0.0 else 0.0, p.shield, CY, gone, blink)
	_column(W - EDGE * 0.5, H, "hull", p.hull / p.hull_max, p.hull, hc, low, blink)
	var a := clampf(maxf(loss.shield, loss.hull) * 2.0, 0.0, 1.0)
	if low: a = 1.0
	if a <= 0.0 or p.dead or not m.stage.cam.is_inside_tree(): return
	var s := at(p.pos + Vector2(0, 2.4))
	s.y = minf(s.y, H - 34.0)
	var rows := [[p.hull / p.hull_max, hc]]
	if cap > 0.0: rows.push_front([p.shield / cap, CY])
	for i in rows.size():
		var r := Rect2(s.x - 48, s.y + i * 13, 96, 8)
		draw_rect(r.grow(3), Color(INK, a))
		draw_rect(Rect2(r.position, Vector2(r.size.x * clampf(rows[i][0], 0.0, 1.0), r.size.y)), Color(rows[i][1], a))

func _pulse() -> float: return 0.55 + 0.45 * sin(m.clock * 6.0)

## A soft red light from the left edge while the shield is gone: seen without looking away from the ship. (Low hull has its own, see _hurt.)
func _edge_glow(H: float, k: float) -> void:
	var on := Color(ALARM, 0.5 * k)
	var off := Color(ALARM, 0.0)
	draw_polygon(PackedVector2Array([Vector2.ZERO, Vector2(GLOW, 0), Vector2(GLOW, H), Vector2(0, H)]), PackedColorArray([on, off, off, on]))

## danger = the shield is gone, or the hull is low: the whole bar pulses.
func _column(x: float, H: float, k: String, u: float, n: float, col: Color, danger: bool, blink: bool) -> void:
	var alarm := danger and blink
	var pulse := _pulse() if danger else 0.0
	u = clampf(u, 0.0, 1.0)
	var r := Rect2(x - 15, 22, 30, H - 128)
	var f := maxf(0.0, loss[k] * 3.0 - 2.0)                  # a short white flash
	draw_rect(r.grow(5 + f * 5.0), ALARM if alarm else (Color.WHITE if f > 0.0 else INK))
	draw_rect(r, Color(0.05, 0.05, 0.1).lerp(ALARM, pulse * 0.8))
	var top := func(v: float) -> float: return r.end.y - r.size.y * v
	if lag[k] > u + 0.002: draw_rect(Rect2(r.position.x, top.call(lag[k]), r.size.x, r.size.y * (lag[k] - u)), Color(1, 1, 1, 0.75))
	draw_rect(Rect2(r.position.x, top.call(u), r.size.x, r.size.y * u), col.lerp(Color.WHITE, f * 0.55))
	draw_rect(Rect2(r.position.x, top.call(u), r.size.x * 0.3, r.size.y * u), Color(1, 1, 1, 0.28))
	for i in range(1, 10): draw_line(Vector2(r.position.x, top.call(i / 10.0)), Vector2(r.end.x, top.call(i / 10.0)), INK, 6.0 if i == 5 else 2.0)
	var c := Color("ff4a5a") if alarm else col
	Ui.icon(self, "shield" if k == "shield" else "ship", Vector2(x, H - 74), 21, c)
	txt(Vector2(x - 40, H - 16), str(maxi(0, int(ceil(n)))), 34, c if n > 0.0 else Color("ff4a5a"), F, HORIZONTAL_ALIGNMENT_CENTER, 80)

## Arrows at the edge where somebody is about to come in.
func _draw_alerts(W: float, H: float) -> void:
	for q in m.alerts:
		if fmod(q.t, 0.26) > 0.17: continue
		var w := Vector2(q.at, 7.5) if q.side == "back" else Vector2(-13.0 if q.side == "left" else 13.0, q.at)
		var s: Vector2 = at(w)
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
