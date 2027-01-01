extends UiScreen
## The invoice after a mission. args: {"mission": m, "result": what Game.finish_mission returned}
const COMMENT := {
	"S": ["Flawless. We have raised your insurance premium out of respect.", "Not a scratch. Finance suspects fraud."],
	"A": ["Very thorough. The landscape has filed a complaint.", "Excellent work. The widows' newsletter mentions you by name."],
	"B": ["Satisfactory. A few survivors have left reviews.", "Good enough for government work. It was government work."],
	"C": ["Contract fulfilled, technically. Like a tax return.", "Some of them got away. They seemed nice."],
	"D": ["We are not angry. We are itemising.", "The client uses the word \"arrangement\". We use the word \"refund\"."],
	"O": ["Your shift is over. So are you. Same time tomorrow?", "Human Resources has marked you as \"used\".", "You worked until you dropped. Literally, from the sky. Well done."],
	"F": ["You have been scraped, billed and reassembled. Not necessarily in that order.", "We regret your loss. We regret ours more."]}
const PX := 700.0
var m := {}
var r := {}
var paper: UiPanel
var exhibit: Control       ## the photo
var side: Control
var lines := []            ## [text, amount or string, kind]
var pos := 0.0             ## how far the typing got (characters)
var total_chars := 0
var stamped := false
var stamp_t := 0.0
var count := 0.0
var phase := 0             ## 0 typing, 1 done, 2 outro page
var comment := ""
var last_line := -1
var keeps := true          ## loot was kept (always, unless it ended in a crash)

var rated := false

func _init() -> void:
	m = Game.args.mission
	r = Game.args.result
	keeps = r.win or r.get("grade", "") == "O"
	phase = int(Game.args.get("phase", 0))       # 2 = back from the story scene
	music = "win" if keeps else "lose"
	comment = UiEcon.outro(m)[0].text if r.win and r.get("first", false) and r.get("unlocked", "") == "" and not m.get("finale", false) and not UiEcon.outro(m).is_empty() else COMMENT[r.get("grade", "C")].pick_random()
	if r.has("told"): comment = ["I told you so. A bigger gun: %s. It is still in the WORKSHOP, dear.", "Did I say WORKSHOP before you fly? I did. %s, dear. I have it in writing."].pick_random() % Ui.cr(int(r.told))
	lines.append(["For: %s" % str(m.get("name", "Services rendered")), "", "h"])
	lines.append(["Wrecks delivered", "%d of %d" % [int(r.get("kills", 0)), int(r.get("total", 0))], "s"])
	if r.has("job"): lines.append([r.job[0], str(r.job[1]), "s"])
	lines.append(["Best combo", "x%d" % int(r.get("best_combo", 0)), "s"])
	if int(r.get("close", 0)) > 0: lines.append(["Close calls", str(int(r.close)), "s"])
	if int(r.get("razed", 0)) > 0: lines.append(["Buildings you flattened", "%d, NOT INSURED" % int(r.razed), "s"])
	lines.append(["Time billed", "%d:%02d" % [int(r.get("time", 0)) / 60, int(r.get("time", 0)) % 60], "s"])
	for l in r.lines: lines.append([l[0], int(l[1]), "m"])
	if r.has("mercy"): lines.append(["Sympathy discount, next try", "-%d%% DAMAGE" % (12 * int(r.mercy)), "s"])
	for c in r.get("rep", {}):
		if int(r.rep[c]) != 0: lines.append(["Opinion of you at %s" % str(DB.item("companies", c).get("name", c)).capitalize(), "%+d" % int(r.rep[c]), "s"])
	total_chars = 0
	for l in lines: total_chars += str(l[0]).length() + 6

func backdrop() -> void: UiBackdrop.make(self, "paper", 0.35)

func build() -> void:
	if phase == 2:
		_build_outro()
		return
	var ph := minf(H - 130.0, 940.0)
	paper = UiPanel.make(stage, Rect2(110, 34 + (H - 130.0 - ph) * 0.5, 920, ph), Ui.TEXT, _draw_paper, {"frame": false})
	paper.pivot_offset = paper.size * 0.5
	paper.rotation = -0.022
	side = Control.new()
	side.mouse_filter = Control.MOUSE_FILTER_IGNORE
	side.position = Vector2(1110, 60)
	side.size = Vector2(750, H - 150)
	stage.add_child(side)
	side.visible = phase == 1
	_build_side()
	prompts([["ui_accept", "Sign" if phase == 1 else "Hurry up"]])
	if phase == 0: Ui.pop(paper, 0.0, Vector2(0, -300))

func _build_side() -> void:
	var f := UiPortrait.make(side, Rect2(0, 0, 250, 250), "handler" if r.has("told") else "accounts")
	f.talk(comment.length() * 0.05)
	var ch := maxf(150.0, Ui.para_h(comment, 380.0, 28) + 70.0)
	UiPanel.make(side, Rect2(280, 10, 470, ch), Ui.GOLD, func(c):
		Ui.balloon(c, Rect2(6, 6, 458, ch - 12), Vector2(-46, 130))
		Ui.para(c, Vector2(45, (ch - Ui.para_h(comment, 380.0, 28)) * 0.5), comment, 380.0, 28, Ui.INK, {"al": 1}), {"frame": false})
	var y := maxf(290.0, ch + 40.0)
	var cards := []
	if r.get("grade", "") == "O":
		_records(y)
		y += 372.0
	y = _small_print(y)
	for q in r.get("bounties", []): cards.append([DB.part(q[1].id).slot, Arms.title(q[1]).to_upper(), "Bounty paid: %s." % q[0], UiEcon.part_color(q[1]), q[1]])
	if r.has("paint"): cards.append(["star", str(r.paint).to_upper(), "A paint job, found on a wreck. It waits under SHIP, PAINT.", Ui.PINK])
	for g in r.get("goals", []): cards.append(["check", "GOAL REACHED", g + ".", Ui.GOLD])
	if r.has("note"): cards.append(["star", "ONE MORE THING", r.note, Ui.GOLD])
	for q in (r.get("loot", []) if keeps else []):
		if not (DB.has("weapons", q.id) or DB.has("gear", q.id)): continue
		var line2 := UiEcon.extras_text(q)
		if line2 == "": line2 = "One of a kind. Pried from something large." if DB.part(q.id).get("unique", false) else "Salvaged part."
		cards.append([DB.part(q.id).slot, Arms.title(q).to_upper(), line2, UiEcon.part_color(q), q])
	for g in (r.get("crates", {}) if keeps else {}):
		if int(r.crates[g]) > 0 and DB.has("goods", g): cards.append(["crate", "%d x %s" % [int(r.crates[g]), str(DB.item("goods", g).name).to_upper()], "Sold on landing, as far as the hold went.", Color(DB.item("goods", g).color)])
	if not keeps and int(r.get("total_pay", 0)) < 0: cards.append(["skull", "LESSON LEARNED", "Better guns are cheaper than funerals.", Ui.RED])
	if not cards.is_empty() and keeps: UiPanel.make(side, Rect2(0, y, 500, 50), Ui.GOLD, func(c): Ui.caption(c, Vector2(0, 0), "FELL OFF THE BACK OF A WRECK" if cards.any(func(k): return k.size() > 4 or k[0] == "crate") else "ALSO", 28), {"frame": false})
	if not cards.is_empty(): y += 64.0
	for i in cards.size():
		var k: Array = cards[i]
		var ch2 := 148.0 if k.size() > 4 else 104.0
		if y + ch2 > side.size.y: break
		var q := UiPanel.make(side, Rect2(0, y, 750, ch2 - 10), k[3], func(c):
			if k.size() > 4:
				Ui.ink_poly(c, Ui.burst(Vector2(72, 68), 56, 52, 12, 0.72, i), Ui.INK.lerp(k[3], 0.35), 3.0, k[3])
				Ui.icon(c, k[0], Vector2(72, 66), 28, k[3])
				Ui.text(c, Vector2(148, 8), k[1], 46, k[3], {"title": true, "w": 570.0})
				Ui.text(c, Vector2(148, 62), k[2], 26, Ui.TEXT, {"w": 570.0})
				Ui.level_pips(c, Vector2(150, 102), int(k[4].lvl), Loadout.max_level(k[4].id), k[3])
				Ui.text(c, Vector2(300, 97), Rarity.info(k[4]).name, 26, k[3], {"title": true})
				return
			Ui.icon(c, k[0], Vector2(62, 44), 27, k[3])
			Ui.text(c, Vector2(116, 8), k[1], 36, k[3], {"title": true, "w": 600.0})
			Ui.text(c, Vector2(116, 52), k[2], 25, Ui.TEXT, {"w": 600.0}))
		if phase == 1 and stamped:
			Ui.pop(q, 0.3 + 0.28 * i, Vector2(160, 0))
			var tw := create_tween()
			tw.tween_interval(0.3 + 0.28 * i)
			tw.tween_callback(Sfx.play.bind("crate" if k.size() > 4 else "coin"))
		y += ch2
	if Game.photo and phase >= 1:                          # large on the side if there is room (the shop window gives way), else clipped to the invoice
		var ph := minf(side.size.y - y - 20.0, 400.0)
		if ph > 260.0:
			_photo(side, Rect2(150.0, y + 6.0, ph * 1.32, ph))
			y += ph
		else:
			var top := 160.0 + lines.size() * _lh(paper.size.y) + 6.0
			ph = minf(paper.size.y - 204.0 - top, 260.0)
			if ph > 120.0: _photo(paper, Rect2(44.0, top, ph * 1.4, ph))
	var t := Advice.temptation()
	if y + 170 < side.size.y and not t.next.is_empty():
		UiPanel.make(side, Rect2(0, side.size.y - 140, 750, 130), Ui.GOLD, func(c):
			Ui.text(c, Vector2(34, 12), "ONLY %s FROM" % Ui.cr(t.next.short), 26, Ui.DIM, {"title": true})
			Ui.text(c, Vector2(34, 42), str(t.next.name).to_upper(), 38, Ui.GOLD, {"title": true, "w": 660.0})
			Ui.bar(c, Rect2(36, 94, 660, 16), float(Game.p.credits) / t.next.cost, Ui.GOLD))

## What was odd about this job, for those who signed without reading.
func _small_print(y: float) -> float:
	var all := Array(m.get("riders", [])).map(func(id): return DB.item("riders", id))
	if all.is_empty(): return y
	var h := 66.0
	for q in all: h += 44.0 + Ui.para_h(q.desc, 690.0, 26) + 8.0
	UiPanel.make(side, Rect2(0, y, 750, h), Ui.PINK, func(c):
		Ui.text(c, Vector2(30, 12), "THE SMALL PRINT, ENLARGED", 34, Ui.PINK, {"title": true, "w": 690.0})
		var ty := 58.0
		for q in all:
			Ui.text(c, Vector2(30, ty), str(q.name).to_upper(), 36, Color(q.color), {"title": true, "w": 560.0})
			Ui.text(c, Vector2(590, ty), "+%d%%" % int(round(float(q.pay) * 100.0)), 36, Ui.GOLD, {"title": true, "w": 130.0, "al": 2})
			ty += 44.0
			Ui.para(c, Vector2(30, ty), q.desc, 690.0, 26)
			ty += Ui.para_h(q.desc, 690.0, 26) + 8.0)
	return y + h + 14.0

## Height of a line; with a photo to clip on they move together.
func _lh(h: float) -> float: return clampf((h - 160.0 - (440.0 if Game.photo else 230.0)) / maxf(1.0, lines.size()), 40.0, 58.0)

## Exhibit A.
func _photo(on: Control, q: Rect2) -> void:
	if is_instance_valid(exhibit): exhibit.queue_free()
	var small := q.size.y < 300.0
	var foot := 14.0 if small else 58.0
	var c := UiPanel.make(on, q, Ui.TEXT, func(c):
		c.draw_rect(Rect2(Vector2(10, 12), c.size), Color(Ui.INK, 0.7))
		c.draw_rect(Rect2(Vector2.ZERO, c.size), Color("f6f0e0"))
		c.draw_rect(Rect2(Vector2.ZERO, c.size), Ui.INK, false, 5.0)
		var f := Rect2(16, 16, c.size.x - 32, c.size.y - 16.0 - foot)
		var tx := Game.photo.get_size()
		var h := tx.x * f.size.y / f.size.x
		c.draw_texture_rect_region(Game.photo, f, Rect2(0, (tx.y - h) * 0.5, tx.x, h))
		c.draw_rect(f, Ui.INK, false, 4.0)
		if not small: Ui.text(c, Vector2(22, c.size.y - 50), "Exhibit A. Photographed by: nobody left.", 26, Ui.PAPER_INK, {"w": c.size.x - 44.0})
		c.draw_set_transform(Vector2(c.size.x - (92.0 if small else 150.0), 46.0 if small else 74.0), 0.2, Vector2.ONE * (0.62 if small else 1.0))
		c.draw_rect(Rect2(-120, -36, 240, 72), Color("f6f0e0", 0.82))
		c.draw_rect(Rect2(-120, -36, 240, 72), Color("c4122e"), false, 7.0)
		Ui.text(c, Vector2(-120, -32), "EVIDENCE", 50, Color("c4122e"), {"title": true, "w": 240.0, "al": 1})
		c.draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE), {"frame": false})
	c.pivot_offset = c.size * 0.5
	c.rotation = 0.035
	exhibit = c
	if phase == 1 and stamped:
		Ui.pop(c, 0.25, Vector2(0, 260))
		var tw := create_tween()
		tw.tween_interval(0.25)
		tw.tween_callback(Sfx.play.bind("shutter"))

## Time sheet of The Endless Shift: the five best shifts, this one marked.
func _records(y: float) -> void:
	var tab: Array = Game.p.flags.get("endless", [])
	var rank := int(r.get("rank", -1))
	var won := PackedStringArray()
	for k in [["time", "TIME"], ["kills", "WRECKS"], ["money", "MONEY"]]:
		if r.get("best", {}).get(k[0], false): won.append(k[1])
	UiPanel.make(side, Rect2(0, y, 750, 360), Ui.CYAN, func(c):
		Ui.text(c, Vector2(34, 14), "TIME SHEET", 40, Ui.CYAN, {"title": true})
		if not won.is_empty(): Ui.caption(c, Vector2(270, 16), "RECORD: " + ", ".join(won), 26, Ui.GOLD)
		for i in 4: Ui.text(c, Vector2([80, 230, 390, 540][i], 66), ["TIME", "SHIFT", "WRECKS", "MONEY"][i], 24, Ui.DIM, {"title": true, "w": 160.0, "al": 2 if i == 3 else 0})
		for i in 5:
			var ty := 98.0 + i * 48.0
			var me := i == rank
			if me: c.draw_rect(Rect2(20, ty - 1, 706, 42), Color(Ui.GOLD, 0.22))
			var k := Ui.GOLD if me else (Ui.TEXT if i < tab.size() else Ui.DIM)
			Ui.text(c, Vector2(34, ty), str(i + 1), 32, k, {"title": true})
			if i >= tab.size():
				Ui.text(c, Vector2(80, ty + 4), "vacant", 26, Ui.DIM)
				continue
			var q: Dictionary = tab[i]
			Ui.text(c, Vector2(80, ty), "%d:%02d" % [int(q.time) / 60, int(q.time) % 60], 32, k, {"title": true})
			Ui.text(c, Vector2(230, ty), str(int(q.shift)), 32, k, {"title": true})
			Ui.text(c, Vector2(390, ty), Ui.num(int(q.kills)), 32, k, {"title": true})
			Ui.text(c, Vector2(540, ty), Ui.cr(int(q.money)), 32, k, {"title": true, "w": 160.0, "al": 2}))

func _draw_paper(c: Control) -> void:
	var w := c.size.x
	var h := c.size.y
	var q := PackedVector2Array([Vector2(0, 0), Vector2(w, 0)])
	var n := 24
	for i in n + 1: q.append(Vector2(w - w * i / n, h - (12.0 if i % 2 else 0.0)))
	c.draw_colored_polygon(Ui.shift(q, Vector2(16, 20)), Color(Ui.INK, 0.75))
	c.draw_colored_polygon(q, Ui.PAPER)
	Ui.halftone(c, PackedVector2Array([Vector2(0, 0), Vector2(w, 0), Vector2(w, h - 12), Vector2(0, h - 12)]), Color("d8c9a0", 0.55), 0.4)
	var ln := q.duplicate()
	ln.append(q[0]); ln.append(q[1])
	c.draw_polyline(ln, Ui.INK, 8.0, true)
	var ink := Ui.PAPER_INK
	Ui.text(c, Vector2(56, 34), "INVOICE", 92, ink, {"title": true})
	Ui.text(c, Vector2(w - 456, 46), "No. %06d" % (abs(hash(str(m.get("id", "")) + str(Game.p.day))) % 1000000), 28, ink, {"w": 400.0, "al": 2})
	Ui.text(c, Vector2(w - 456, 82), "Day %d. Payable to: you, or next of kin." % int(Game.p.day), 24, Color(ink, 0.7), {"w": 400.0, "al": 2})
	c.draw_line(Vector2(56, 140), Vector2(w - 56, 140), ink, 6.0)
	var left := int(pos)
	var y := 160.0
	var lh := _lh(h)
	for l in lines:
		var s := str(l[0])
		if left <= 0: break
		var part := s.left(left)
		left -= s.length() + 6
		var big: bool = l[2] == "h"
		Ui.text(c, Vector2(56, y), part, 36 if big else 30, ink, {"title": big, "w": w - 340.0 if not big else w - 112.0})
		if left > -6 and not big:
			var v := str(l[1]) if l[1] is String else (Ui.cr(l[1]) if l[1] != 0 else "gone")
			Ui.text(c, Vector2(w - 316, y - 3), v, 34, ink if l[1] is String else (Color("b3122e") if int(l[1]) <= 0 else Color("0d6b3f")), {"title": true, "w": 260.0, "al": 2})
			var x := 70.0 + Ui.body_font().get_string_size(s, 0, -1, 30).x
			while x < w - 300.0:
				c.draw_circle(Vector2(x, y + 27), 1.8, Color(ink, 0.4))
				x += 13.0
		y += lh
	if phase >= 1:
		var ty := h - 196.0
		c.draw_line(Vector2(56, ty), Vector2(w - 56, ty), ink, 4.0)
		c.draw_line(Vector2(56, ty + 8), Vector2(w - 56, ty + 8), ink, 2.0)
		Ui.text(c, Vector2(56, ty + 22), "TOTAL", 66, ink, {"title": true})
		Ui.text(c, Vector2(w - 616, ty + 16), Ui.cr(int(count)), 78, Color("b3122e") if count < 0 else Color("0d6b3f"), {"title": true, "w": 560.0, "al": 2})
		Ui.text(c, Vector2(56, ty + 116), "Errors in your favour will be corrected at gunpoint.", 24, Color(ink, 0.65))
	if stamped:
		var k := lerpf(2.6, 1.0, ease(clampf(stamp_t / 0.13, 0.0, 1.0), 2.0))
		var g: String = r.get("grade", "C")
		var col := Color("7a2aa8") if g == "O" else Color("c4122e") if g in ["F", "D"] else (Color("0f7a48") if g in ["S", "A"] else Color("2a3aa8"))
		col.a = 0.88 * clampf(stamp_t / 0.1, 0.0, 1.0)
		c.draw_set_transform(Vector2(w * 0.60, h - 330.0), -0.22, Vector2(k, k))
		c.draw_arc(Vector2.ZERO, 118, 0, TAU, 60, col, 9.0, true)
		c.draw_arc(Vector2.ZERO, 100, 0, TAU, 60, col, 3.0, true)
		Ui.text(c, Vector2(-100, -98), g, 160, col, {"title": true, "w": 200.0, "al": 1})
		Ui.panel_bar(c, Rect2(-166, 34, 332, 58), col)
		Ui.text(c, Vector2(-166, 38), {"O": "CLOCKED OUT", "D": "DISPUTED", "F": "DECEASED", "S": "IMMACULATE", "A": "APPROVED", "B": "ACCEPTED", "C": "TOLERATED"}[g], 42, Ui.PAPER, {"title": true, "w": 332.0, "al": 1})
		c.draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)

func _process(dt: float) -> void:
	if phase == 0:
		pos += dt * 62.0
		var a := 0
		var i := -1
		while i + 1 < lines.size() and a <= pos:
			i += 1
			a += str(lines[i][0]).length() + 6
		if i != last_line:
			last_line = i
			Sfx.play("coin" if lines[i][2] == "m" else "ui_move", -6.0)
		elif int(pos) % 3 == 0: Sfx.play("text_blip", -14.0)
		paper.queue_redraw()
		if pos >= total_chars: _finish()
	elif phase == 1:
		var want := float(r.total_pay)
		if count != want or stamp_t < 0.4:
			count = want if absf(count - want) < 2.0 else lerpf(count, want, 1.0 - exp(-dt * 9.0))
			stamp_t += dt if stamped else 0.0
			paper.queue_redraw()

func _finish() -> void:
	if phase != 0: return
	phase = 1
	pos = total_chars + 10.0
	var tw := create_tween()
	tw.tween_interval(0.35)
	tw.tween_callback(func():
		stamped = true
		stamp_t = 0.0)
	tw.tween_interval(0.13)
	tw.tween_callback(func():
		Sfx.play("ui_stamp", 3.0)
		Pad.rumble(0.4, 0.9, 0.18)
		Ui.shake(stage, 18.0, 0.3)
		for c in side.get_children(): c.free()
		_build_side()
		side.visible = true
		Ui.pop(side, 0.1, Vector2(80, 0))
		if not r.get("loot", []).is_empty(): Sfx.play("powerup"))
	prompts([["ui_accept", "Sign"]])

func on_action(a: String) -> void:
	if not a in ["ui_accept", "alt"]: return
	if phase == 0: _finish()
	elif phase == 1:
		if stamp_t < 0.15: return
		if m.get("lab", false): _dock()          # a test: no story, no loot
		elif r.win and m.get("finale", false): leave("tale", {"tale": "ending", "finale": m})
		elif r.get("unlocked", "") != "":
			var back := {"mission": m, "result": r, "phase": 2}
			if DB.has("tales", "to_" + str(r.unlocked)): leave("tale", {"tale": "to_" + str(r.unlocked), "to": "results", "args": back})
			else: leave("results", back)
		else: _dock()
	else: _dock()

## Quick questions for the flight log (core/logbook.gd): was it fun, how hard was the way, how hard was the boss, anything to add?
const FUN := [["GREAT, AGAIN!", 5, Ui.GOLD], ["GOOD", 4, Ui.GREEN], ["IT WAS OK", 3, Ui.CYAN], ["MEH", 2, Ui.DIM], ["BORING", 1, Ui.DIM]]
const HARD := [["FAR TOO EASY", -2, Ui.CYAN], ["A BIT TOO EASY", -1, Ui.CYAN], ["JUST RIGHT", 0, Ui.GREEN], ["A BIT TOO HARD", 1, Ui.ORANGE], ["FAR TOO HARD", 2, Ui.RED]]
func _rate() -> void:
	var boss := int(r.get("met", 0)) > 0          # nobody can judge a boss they never saw
	if boss and m.has("whole"):          # started at the boss: there was nothing before it
		_question("1 OF 2: WAS IT FUN?", FUN, 0, func(fun: int): _question("2 OF 2: THE BOSS, HOW HARD?", HARD, 2, func(hard: int): _note(hard, fun, hard), false), true)
		return
	var of := 3 if boss else 2
	_question("1 OF %d: WAS IT FUN?" % of, FUN, 0, func(fun: int):
		_question("2 OF 3: BEFORE THE BOSS, HOW HARD?" if boss else "2 OF 2: HOW HARD WAS IT?", HARD, 2, func(hard: int):
			if not boss: _note(Tuning.NONE, fun, hard)
			else: _question("3 OF 3: THE BOSS ITSELF, HOW HARD?", HARD, 2, _note.bind(fun, hard)), false), true)

## Deferred: the question before is still closing.
func _question(title: String, answers: Array, start: int, then: Callable, skip := false) -> void:
	var o := answers.map(func(q): return [q[0], func(): then.call(q[1]), {"accent": q[2]}])
	if skip: o.push_front(["DO NOT COUNT THIS ONE", _walk_on if m.get("walk", false) else _dock])          # preselected: somebody hammering Enter must not balance the game
	(func(): UiModal.ask(stage, title, ("For the flight log. It stays on this computer." if Courier.lab.is_empty() or not Dev.on() else "For the flight log, here and on your own server.") if skip else "On %s." % Game.diff().name, o, Ui.GOLD, start).on_cancel = _dock).call_deferred()

func _note(boss: int, fun: int, hard: int) -> void:
	if m.has("test"):
		UiVerdict.ask(self, m, func(verdict: String, says: String):
			Logbook.rate(fun, hard, boss, says, m.test.merged({"verdict": verdict}))
			if verdict != "":
				Checklist.answer(m.test.id, verdict, says, int(m.test.round))
				Courier.ask_tests()
			UiVerdict.go_on(self, m, verdict))
		return
	var done := func(s: String):
		Logbook.rate(fun, hard, boss, s.strip_edges())
		if m.get("walk", false):
			Tuning.answer(m.id, fun, hard, boss)
			_walk_on()
		else: _dock()
	(func(): UiAsk.open(stage, "ANYTHING TO ADD?", "What was good, what was annoying, what is missing. Enter goes on, also with nothing.", "", done, true)).call_deferred()

## The balance walk goes on: the same story mission once more, or the next one.
func _walk_on() -> void: _offer.call_deferred()          # the question is still closing

func _offer() -> void:
	var o := []
	var nx := Tuning.next(m.id)
	var fly := func(q: Dictionary): leave_by(func(): Dev.walk(q))
	if not Tuning.of(m.id).ok: o.append(["AGAIN", fly.bind(DB.item("missions", m.id)), {"accent": Ui.GREEN, "h": 92.0, "sub": "So far: %s." % Tuning.state(m.id).to_lower()}])
	if not nx.is_empty() and nx.id != m.id: o.append(["NEXT: %s" % str(nx.name).to_upper(), fly.bind(nx), {"accent": Ui.GOLD}])
	o.append(["ENOUGH FOR TODAY", func(): leave("lab")])
	UiModal.ask(stage, "%d OF 20 ARE RIGHT" % Tuning.settled(), "", o, Ui.GOLD).on_cancel = func(): leave("lab")


## To the dock, past the loot if there is some.
func _dock() -> void:
	if Logbook.asks() and not rated:
		rated = true
		_rate()
		return
	var finds: Array = r.get("got", []) if keeps else []
	if m.get("lab", false): leave("lab")
	elif finds.is_empty(): leave("base")
	else: leave("loot", {"parts": finds, "to": "base"})

func on_cancel() -> void: on_action("ui_accept")

func _gui_input(e: InputEvent) -> void:
	if e is InputEventMouseButton and e.pressed and e.button_index == MOUSE_BUTTON_LEFT: on_action("ui_accept")

func _ready() -> void:
	super()
	mouse_filter = Control.MOUSE_FILTER_STOP

## Splash page: a region opened, or the whole campaign is over.
func _build_outro() -> void:
	var id: String = r.get("unlocked", "")
	var g: Dictionary = DB.item("regions", id)
	var col := Ui.col_of(g)
	var p := UiPanel.make(stage, Rect2(60, 50, W - 120, H - 160), col, func(c):
		var mid := Vector2(c.size.x * 0.5, c.size.y * 0.40)
		c.draw_rect(Rect2(Vector2.ZERO, c.size), Ui.INK.lerp(col, 0.10))
		for i in 28:
			var a: float = TAU * i / 28.0 + c.t * 0.05
			for poly in Geometry2D.intersect_polygons(PackedVector2Array([mid, mid + Vector2.from_angle(a) * 2400.0, mid + Vector2.from_angle(a + 0.11) * 2400.0]), PackedVector2Array([Vector2.ZERO, Vector2(c.size.x, 0), c.size, Vector2(0, c.size.y)])): c.draw_colored_polygon(poly, Color(col, 0.16))
		Ui.halftone(c, PackedVector2Array([Vector2.ZERO, Vector2(c.size.x, 0), c.size, Vector2(0, c.size.y)]), Color(col, 0.25), 0.6)
		var b := Ui.burst(mid, 800, 300, 20, 0.78, 6)
		Ui.ink_poly(c, Ui.shift(b, Vector2(14, 18)), Ui.INK, 8.0)
		Ui.ink_poly(c, b, col, 12.0)
		Ui.ink_poly(c, Ui.burst(mid, 720, 254, 20, 0.79, 6), Ui.INK, 2.0)
		Ui.text(c, Vector2(0, mid.y - 160), "NEW TERRITORY", 50, Ui.TEXT, {"title": true, "w": c.size.x, "al": 1})
		Ui.text(c, Vector2(0, mid.y - 110), g.name, 170, col, {"title": true, "w": c.size.x, "al": 1, "ink": 22})
		Ui.text(c, Vector2(0, mid.y + 92), g.get("tagline", ""), 32, Ui.TEXT, {"w": c.size.x, "al": 1})
		var e := PackedVector2Array([Vector2.ZERO, Vector2(c.size.x, 0), c.size, Vector2(0, c.size.y), Vector2.ZERO, Vector2(c.size.x, 0)])
		c.draw_polyline(e, Ui.INK, 20.0)
		Ui.neon(c, e, col, 5.0), {"frame": false, "live": true})
	p.clip_contents = true
	var o := UiEcon.outro(m)
	var s: String = o[0].text if not o.is_empty() else "Accounts thanks you for your continued violence."
	var f := UiPortrait.make(p, Rect2(50, p.size.y - 300, 250, 250), o[0].get("who", "accounts") if not o.is_empty() else "accounts")
	f.talk(s.length() * 0.05)
	UiPanel.make(p, Rect2(340, p.size.y - 270, 1330, 190), col, func(c):
		Ui.balloon(c, Rect2(6, 6, 1318, 178), Vector2(-44, 110))
		var th := Ui.para_h(s, 1200.0, 34)
		Ui.para(c, Vector2(65, 95 - th * 0.5), s, 1200.0, 34, Ui.INK, {"al": 1}), {"frame": false})
	prompts([["ui_accept", "Back to work"]])
