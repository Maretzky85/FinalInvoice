class_name UiLevelBar
extends UiBtn
## All levels of a fitted part in one row. Left and right try a level on, go makes the deal. Says what it costs and what stays in the purse.
signal tried(level: int)
var part := {}
var level := 1                  ## the level tried on

static func of(p: Dictionary, start: int, cb: Callable) -> UiLevelBar:
	var b := UiLevelBar.new()
	b.part = p
	b.level = start
	b.accent = UiEcon.part_color(p)
	b.snd = ""
	b.custom_minimum_size.y = 128
	b.painter = b._paint
	b.on_side = b.move
	b.go.connect(cb)
	return b

func top() -> int: return Game.max_level(part.id)
func price_of() -> int: return Refund.step(part, level)
func changes() -> bool: return level != int(part.lvl)

func move(d: int) -> void: try_on(clampi(level + d, Refund.lowest(part), top()))

func try_on(l: int) -> void:
	if l == level: return
	level = l
	Sfx.play("ui_move")
	tried.emit(level)
	queue_redraw()

func _cell(i: int) -> Rect2:
	var w := (size.x - 48.0) / top()
	return Rect2(22.0 + i * w, 50, w - 6.0, 54)

## A click on a level tries it on; a click on the level tried on makes the deal.
func _gui_input(e: InputEvent) -> void:
	if e is InputEventMouseButton and e.pressed and e.button_index == MOUSE_BUTTON_LEFT:
		for i in top():
			if _cell(i).has_point(e.position) and i + 1 != level and i + 1 >= Refund.lowest(part):
				try_on(i + 1)
				accept_event()
				return
	super(e)

func _paint(c: UiBtn, hot: float, ink: Color) -> void:
	var lv := int(part.lvl)
	var m := price_of()
	var word := "LEVEL %d" % lv
	if level > lv: word = "UP TO LEVEL %d" % level
	elif level < lv: word = "BACK TO LEVEL %d" % level
	elif lv == top(): word = "LEVEL %d, THE BEST THERE IS" % lv
	var w := Ui.text(c, Vector2(26, 10), word, 30, ink, {"title": true})
	if changes():
		var left := int(Game.p.credits) + m
		var tw := Ui.price_tag(c, size.x - 28, 8, m, left < 0)
		Ui.text(c, Vector2(44 + w, 14), "%s short" % Ui.num(-left) if left < 0 else "leaves %s" % Ui.num(left), 24, ink if hot > 0.5 else (Ui.RED if left < 0 else Ui.DIM), {"w": size.x - w - tw - 90.0, "al": 2})
	for i in top():
		var r := _cell(i)
		var l := i + 1
		var own := l <= lv
		var gain := l > lv and l <= level
		var lose := l <= lv and l > level
		var fill := accent if own else Color(Ui.INK, 0.75)
		if gain: fill = Ui.GREEN
		if lose: fill = Color(Ui.RED, 0.8)
		c.draw_rect(r, fill)
		c.draw_rect(r, Color.WHITE if l == level else Ui.INK, false, 6.0 if l == level else 3.0)
		var star: bool = l in Arms.TIERS and not Arms.mods_for(part.id, l).is_empty()
		var tone := Ui.INK if own or gain or lose else Ui.DIM
		Ui.text(c, r.position + Vector2(0, 6), str(l), 32, tone, {"title": true, "w": r.size.x - (26.0 if star else 0.0), "al": 1})
		if star: Ui.icon(c, "star", r.position + Vector2(r.size.x * 0.5 + 16, 27), 12, Ui.GOLD if not own and not gain else Ui.INK)
