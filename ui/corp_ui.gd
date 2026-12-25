class_name UiCorp
extends RefCounted
## Drawing helpers for corporations and news: logo, reputation bar, client list with gifts, news ticker.

static func col(id: String) -> Color: return Color(DB.item("corps", id).color) if DB.has("corps", id) else Ui.DIM

static func logo(ci: CanvasItem, id: String, c: Vector2, r: float, tint := Color.TRANSPARENT) -> void:
	var k := col(id) if tint.a == 0.0 else tint
	match str(DB.item("corps", id).get("logo", "star")):
		"heart":
			var p := PackedVector2Array()
			for i in 24:
				var a := TAU * i / 24.0
				p.append(c + Vector2(16.0 * pow(sin(a), 3), -(13.0 * cos(a) - 5.0 * cos(2 * a) - 2.0 * cos(3 * a) - cos(4 * a))) * r / 16.0)
			Ui.ink_poly(ci, p, k, maxf(2.0, r * 0.14))
			ci.draw_line(c + Vector2(-.34, 0) * r, c + Vector2(.34, 0) * r, Ui.INK, r * 0.2)
			ci.draw_line(c + Vector2(0, -.34) * r, c + Vector2(0, .34) * r, Ui.INK, r * 0.2)
		"scales":
			for w in [[Ui.INK, r * 0.42], [k, r * 0.2]]:
				ci.draw_line(c + Vector2(0, -.85) * r, c + Vector2(0, .75) * r, w[0], w[1], true)
				ci.draw_line(c + Vector2(-.8, -.55) * r, c + Vector2(.8, -.55) * r, w[0], w[1], true)
				ci.draw_line(c + Vector2(-.5, .8) * r, c + Vector2(.5, .8) * r, w[0], w[1], true)
			for s in [-0.75, 0.75]:
				var y := 0.12 if s < 0.0 else -0.05
				var q := PackedVector2Array([c + Vector2(s - .38, y) * r, c + Vector2(s + .38, y) * r, c + Vector2(s + .2, y + .32) * r, c + Vector2(s - .2, y + .32) * r])
				Ui.ink_poly(ci, q, k, maxf(1.5, r * 0.09))
		var n: Ui.icon(ci, n, c, r, k)

## Bar from -100 to 100 with the zero in the middle and a notch at the perk.
static func bar(ci: CanvasItem, r: Rect2, id: String) -> void:
	var v := Corps.rep(id)
	var mid := r.get_center().x
	ci.draw_rect(r.grow(3), Ui.INK)
	ci.draw_rect(r, Color("2d2850"))
	var x := r.size.x * 0.5 * v / 100.0
	if v != 0: ci.draw_rect(Rect2(minf(mid, mid + x), r.position.y, absf(x), r.size.y), Ui.GREEN if v > 0 else Ui.RED)
	ci.draw_rect(Rect2(mid - 1.5, r.position.y - 3, 3, r.size.y + 6), Ui.TEXT)
	var px := mid + r.size.x * 0.5 * Corps.PERK_AT / 100.0
	ci.draw_rect(Rect2(px - 1.5, r.position.y - 3, 3, r.size.y + 6), Ui.GOLD if v < Corps.PERK_AT else Ui.INK)

static func signed(v: int) -> String: return "%s%d" % ["+" if v > 0 else "", v]
static func tone(v: int) -> Color: return Ui.GREEN if v >= 10 else (Ui.RED if v < -9 else Ui.DIM)

## What a station owner's opinion does here, in one line.
static func terms(id: String) -> String:
	var a := PackedStringArray(["takes %d%% of sales" % int(round(Trade.cut_for(id) * 100.0))])
	var k := int(round(clampf(Corps.rep(id) / 80.0, -1.0, 1.0) * 10.0))
	if k > 0: a.append("parts %d%% off" % k)
	elif k < 0: a.append("parts +%d%%" % -k)
	if Corps.rep(id) <= Corps.ANGRY: a.append("sends ambushes")
	return ", ".join(a)

## One headline with its effect. Returns its width.
static func headline(c: CanvasItem, at: Vector2, w: float, e: Dictionary, here := "") -> void:
	var up: bool = float(e.mul) > 1.0
	var k := Ui.ORANGE if up else Ui.GREEN
	Ui.icon(c, "up" if up else "down", at + Vector2(13, 17), 12, k)
	var tail := "%s%d%%, %d day%s" % ["+" if up else "", int(round((float(e.mul) - 1.0) * 100.0)), e.left, "" if e.left == 1 else "s"]
	var tw := Ui.title_font().get_string_size(tail, 0, -1, 27).x
	Ui.text(c, at + Vector2(w - tw, 1), tail, 27, k, {"title": true})
	Ui.text(c, at + Vector2(38, 2), str(e.head) + ("" if here == "" else ". " + here), 25, Ui.TEXT, {"w": w - tw - 60.0})

## The news box: one or two headlines; a single one gets its punchline.
static func news_box(c: CanvasItem, w: float, news: Array) -> void:
	if news.is_empty(): return
	if news.size() == 1:
		headline(c, Vector2(30, 14), w, news[0], goods_of(news[0]))
		Ui.text(c, Vector2(68, 54), news[0].text, 25, Ui.DIM, {"w": w - 50.0})
		return
	for i in mini(2, news.size()): headline(c, Vector2(30, 14 + i * 40), w, news[-1 - i], goods_of(news[-1 - i]))

## Names of the goods an event touches: "Decaf, Bolts".
static func goods_of(e: Dictionary) -> String:
	return ", ".join(PackedStringArray(e.goods.map(func(g): return str(DB.item("goods", g).name)))) + (" on %s" % str(DB.item("regions", e.region).name).capitalize() if e.has("region") else "")

## The client list: reputation, perks and a gift button each.
static func open(screen: UiScreen, done := Callable()) -> void:
	var m := UiCorpList.new()
	m.done = done
	m.back = screen.get_viewport().gui_get_focus_owner()
	m.position = Vector2(-600, 0)
	m.size = Vector2(screen.W + 1200, screen.H)
	m.z_index = 40
	screen.stage.add_child(m)
