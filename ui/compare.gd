class_name UiCompare
## Two item cards side by side, like in Borderlands: the fitted part and the one it would be swapped for.
const TOP := 14.0
const PIC := Rect2(12, 92, 0, 150)       ## place of the firing preview inside a card
const NUMBERS := 424.0                   ## top of the numbers
const ROW := 48.0

## Worth two cards: another part, not just another level of the same one.
static func needed(now, other) -> bool:
	return now != null and other != null and not (now.id == other.id and now.get("clause", "") == other.get("clause", "") and now.get("found", false) == other.get("found", false) and Rarity.of(now) == Rarity.of(other))

static func card(w: float, i: int) -> Rect2:
	var cw := (w - 60.0) * 0.5
	return Rect2(22.0 + i * (cw + 12.0), TOP, cw, NUMBERS + 3 * ROW - TOP)

static func picture(w: float, i: int) -> Rect2:
	var r := card(w, i)
	var pw := minf(r.size.x - 24.0, 320.0)                 # wider ones would cut off the ship
	return Rect2(r.position + Vector2((r.size.x - pw) * 0.5, PIC.position.y), Vector2(pw, PIC.size.y))

static func draw(c: Control, w: float, now: Dictionary, other: Dictionary, now_head: String, other_head: String) -> void:
	_card(c, card(w, 0), now, now_head, Ui.DIM, picture(w, 0), [])
	_card(c, card(w, 1), other, other_head, Ui.GOLD, picture(w, 1), UiEcon.stats(now))

## One card alone; place 0 or 1. against = part whose numbers it is measured with.
static func one(c: Control, w: float, i: int, part: Dictionary, head: String, against = null) -> void:
	_card(c, card(w, i), part, head, Ui.DIM if i == 0 else Ui.GOLD, picture(w, i), UiEcon.stats(against) if against != null else [])

static func empty(c: Control, w: float, i: int, head: String, text: String) -> void:
	var r := card(w, i)
	c.draw_rect(r, Color(Ui.INK, 0.55))
	c.draw_rect(Rect2(r.position, Vector2(r.size.x, 30)), Ui.DIM)
	c.draw_rect(r, Color(Ui.DIM, 0.9), false, 3.0)
	Ui.text(c, r.position + Vector2(10, 1), head, 23, Ui.INK, {"title": true, "w": r.size.x - 20.0, "al": 1})
	Ui.para(c, r.position + Vector2(40, 210), text, r.size.x - 80.0, 28, Ui.DIM, {"al": 1})

## old = numbers to beat; empty = no arrows.
static func _card(c: Control, r: Rect2, part: Dictionary, head: String, head_col: Color, pic: Rect2, old: Array) -> void:
	var col := UiEcon.part_color(part)
	var x := r.position.x + 14.0
	var w := r.size.x - 28.0
	c.draw_rect(r, Color(Ui.INK, 0.55))
	c.draw_rect(Rect2(r.position, Vector2(r.size.x, 30)), head_col)
	c.draw_rect(r, Color(head_col, 0.9), false, 3.0)
	Ui.text(c, r.position + Vector2(10, 1), head, 23, Ui.INK, {"title": true, "w": r.size.x - 20.0, "al": 1})
	Ui.text(c, Vector2(x, r.position.y + 34), Arms.title(part).to_upper(), 30, col, {"title": true, "w": w})
	Ui.level_pips(c, Vector2(x + 2, r.position.y + 73), int(part.lvl), Game.max_level(part.id), col, 11.0)
	Ui.text(c, Vector2(x + 150, r.position.y + 66), "LEVEL %d" % int(part.lvl), 21, Ui.DIM, {"title": true})
	if Rarity.has(part): Ui.text(c, Vector2(x, r.position.y + 66), Rarity.info(part).name, 22, col, {"title": true, "w": w, "al": 2})
	if not DB.part(part.id).has("kind"): Ui.icon(c, DB.part(part.id).slot, pic.get_center(), 52, col)
	var y := pic.end.y + 6.0
	var lines := []
	var cl := UiEcon.clause(part)
	if not cl.is_empty(): lines.append([cl.desc, Ui.col_of(cl)])
	for t in part.get("mods", {}):
		if int(t) <= int(part.lvl): lines.append([DB.item("mods", part.mods[t]).desc, Ui.GOLD])
	if DB.part(part.id).has("kind"): lines.append([UiEcon.traits(part), col])
	lines.append([UiEcon.rule(part), Ui.TEXT])
	for l in lines:
		if l[0] == "" or y + Ui.para_h(l[0], w, 21) > NUMBERS - 2.0: continue
		y += Ui.para(c, Vector2(x, y), l[0], w, 21, l[1]) + 2.0
	var s := UiEcon.stats(part)
	for i in s.size():
		y = NUMBERS + i * ROW
		c.draw_line(Vector2(x, y - 2), Vector2(x + w, y - 2), Color(Ui.DIM, 0.25), 2.0)
		Ui.text(c, Vector2(x, y + 9), s[i][0], 22, Ui.DIM, {"title": true, "w": w - 130.0})
		var v: float = s[i][1]
		var d: float = v - float(old[i][1]) if i < old.size() else 0.0
		var tone := Ui.TEXT
		if absf(d) > 0.04:                       # the arrow means better or worse, whatever way the number goes
			var good: bool = (d > 0.0) == s[i][2]
			tone = Ui.GREEN if good else Ui.RED
			Ui.icon(c, "up" if good else "down", Vector2(x + w - 13, y + 22), 13, tone)
		Ui.text(c, Vector2(x + w - 132, y + 1), Ui.dec(v), 34, tone, {"title": true, "w": 100.0, "al": 2})
