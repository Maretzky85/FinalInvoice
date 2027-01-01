class_name UiPartView
extends UiPanel
## One part from all sides: it fires at dummies, its numbers against the fitted one, and what it does to the energy. Two cards when it would replace another part.
var cand = null              ## the part shown: {id, lvl} or null
var note := ""               ## where it comes from
var aim := ""                ## slot it would go into; "" = none
var nothing := ""            ## headline when there is no part
var preview: WeaponPreview
var other: WeaponPreview     ## the fitted part, while two cards are compared
var duel := false            ## two cards are shown

static func put(parent: Node, r: Rect2) -> UiPartView:
	var v := UiPartView.new()
	v.position = r.position
	v.size = r.size
	v.mouse_filter = MOUSE_FILTER_IGNORE
	v.painter = v._paint
	v.preview = v._make_preview()
	v.other = v._make_preview()
	parent.add_child(v)
	return v

func _make_preview() -> WeaponPreview:
	var v := WeaponPreview.new()
	v.hide()
	add_child(v)
	return v

func show_part(part, into: String, text: String, empty := "NOTHING") -> void:
	cand = part
	aim = into
	note = text
	nothing = empty
	var it = Game.p.loadout.get(aim)
	duel = UiCompare.needed(it, part)
	_place(preview, UiCompare.picture(size.x, 1) if duel else Rect2(26, 196, 290, size.y - 352), part)
	_place(other, UiCompare.picture(size.x, 0), it if duel else null)
	edge = UiEcon.part_color(part) if part != null else Ui.DIM
	queue_redraw()

## A part firing in this place of the panel; nothing for null, shields and generators.
func _place(v: WeaponPreview, r: Rect2, part) -> void:
	v.visible = part != null and DB.part(part.id).has("kind")
	v.custom_minimum_size = r.size
	v.position = r.position
	v.size = r.size
	if v.visible: v.show_part(part)
	else: v.stop()

func _paint(c: Control) -> void:
	var w := c.size.x
	var it = Game.p.loadout.get(aim)
	if cand == null:
		Ui.text(c, Vector2(34, 22), nothing, 52, Ui.DIM, {"title": true})
		Ui.para(c, Vector2(36, 92), "An empty slot. Aerodynamic, cheap, and useless." if note == "Nothing fitted." else note, w - 80.0, 28)
	elif duel: UiCompare.draw(c, w, it, cand, "%s NOW" % UiSlots.NAMES[aim], note.to_upper())
	else:
		var p := DB.part(cand.id)
		Ui.text(c, Vector2(34, 18), Arms.title(cand).to_upper(), 50, c.edge, {"title": true, "w": w - 230.0})
		Ui.level_pips(c, Vector2(w - 170, 42), int(cand.lvl), Loadout.max_level(cand.id), c.edge, 14.0)
		var ex := UiEcon.extras(cand)
		if ex.is_empty(): Ui.para(c, Vector2(36, 84), p.desc, w - 76.0, 26, Ui.TEXT)
		else:
			var cw := Ui.caption(c, Vector2(34, 82), "%s: %s" % [Rarity.info(cand).name, " + ".join(ex.map(func(x): return x[0]))], 24, c.edge)
			var d: String = p.desc
			var what := UiEcon.extras_text(cand)
			var long := Ui.wrap_text(what, w - cw - 90.0, 26).size() > 1      # what it does matters more than the joke
			if long: Ui.para(c, Vector2(36, 126), what, w - 76.0, 25, ex[0][2])
			else: Ui.text(c, Vector2(52 + cw, 86), what, 26, ex[0][2], {"w": w - cw - 90.0})
			while Ui.wrap_text(d, w - 76.0, 24).size() > 2 and d.trim_suffix(".").rfind(". ") > 0: d = d.left(d.trim_suffix(".").rfind(". ") + 1)
			if not long: Ui.para(c, Vector2(36, 128), d, w - 76.0, 24, Ui.DIM)
		var weapon: bool = p.has("kind")
		var x := 340.0 if weapon else 40.0
		var y := 200.0
		if weapon:
			Ui.para(c, Vector2(x, y - 6), UiEcon.traits(cand), w - x - 36.0, 25, c.edge)
			y += 58.0
		var now := UiEcon.stats(cand)
		var old := UiEcon.stats(it) if it != null else []
		var same: bool = it == null and aim == "" or it != null and int(it.lvl) == int(cand.lvl) and Arms.key(it) == Arms.key(cand)
		for i in now.size():
			var v: float = now[i][1]
			var o: float = old[i][1] if i < old.size() else 0.0
			var top := maxf(maxf(v, o) * 1.12, 0.001)
			var up: bool = now[i][2]
			Ui.text(c, Vector2(x, y), now[i][0], 25, Ui.DIM, {"title": true})
			var tw := 0.0
			if not same and absf(v - o) > 0.04:
				var good := (v > o) == up
				tw = Ui.text(c, Vector2(w - 200, y - 2), "%s%s" % ["+" if v > o else "", Ui.dec(v - o)], 27, Ui.GREEN if good else Ui.RED, {"w": 160.0, "al": 2}) + 16.0
			Ui.text(c, Vector2(w - 240 - tw, y - 6), Ui.dec(v), 34, Ui.TEXT, {"title": true, "w": 200.0, "al": 2})
			Ui.bar(c, Rect2(x + 2, y + 36, w - x - 48.0, 16), v / top, c.edge, o / top if not same else -1.0, up)
			y += 72.0
		Ui.para(c, Vector2(x, y + 2), UiEcon.rule(cand), w - x - 36.0, 25, Ui.TEXT)
	_draw_budget(c, Vector2(34, c.size.y - 142), w - 70.0)

func _draw_budget(c: Control, at: Vector2, w: float) -> void:
	var a := Pilot.budget()
	var b := Pilot.budget({aim: cand}) if Loadout.SLOTS.has(aim) and Loadout.has_slot(aim) else a
	c.draw_line(at + Vector2(0, -8), at + Vector2(w, -8), Color(Ui.CYAN, 0.35), 2.0)
	var over: bool = b.draw > b.power * 1.005
	Ui.icon(c, "energy", at + Vector2(14, 19), 17, Ui.ORANGE if over else Ui.CYAN)
	Ui.text(c, at + Vector2(40, 0), "ENERGY", 30, Ui.TEXT, {"title": true})
	Ui.text(c, at + Vector2(160, 4), "guns use %s of %s" % [Ui.dec(b.draw), Ui.dec(b.power)], 26, Ui.ORANGE if over else Ui.TEXT)
	var dd: float = b.dps - a.dps
	var s := "TOTAL %s DPS" % Ui.num(int(round(b.dps)))
	Ui.text(c, at + Vector2(w - 260, 0), s, 30, Ui.TEXT if absf(dd) < 0.5 else (Ui.GREEN if dd > 0 else Ui.RED), {"title": true, "w": 260.0, "al": 2})
	var top := maxf(maxf(a.power, b.power), maxf(a.draw, b.draw)) * 1.1 + 0.01
	var r := Rect2(at + Vector2(2, 44), Vector2(w - 10, 22))
	Ui.bar(c, r, b.draw / top, Ui.ORANGE if over else Ui.CYAN, a.draw / top, false)
	var px: float = r.position.x + r.size.x * b.power / top
	c.draw_line(Vector2(px + 5, r.position.y - 7), Vector2(px - 1, r.end.y + 7), Ui.INK, 10.0, true)
	c.draw_line(Vector2(px + 5, r.position.y - 6), Vector2(px - 1, r.end.y + 6), Ui.GREEN, 5.0, true)
	var msg := "Enough power to hold the trigger until the war ends."
	if b.power <= 0.0: msg = "No generator. That is a coffin with wings."
	elif over: msg = "Holding the trigger, guns fire at %d%%. Get a generator or smaller dreams." % int(100.0 * b.power / b.draw)
	Ui.text(c, at + Vector2(0, 80), msg, 25, Ui.ORANGE if over else Ui.DIM, {"w": w})
