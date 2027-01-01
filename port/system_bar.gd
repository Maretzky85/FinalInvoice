class_name UiSystemBar
extends UiBtn
## Chooses the group of slots (UiSlots.SYSTEMS): left and right, or a click. An arrow marks a group with an upgrade in reach.
signal chosen(system: int)
var now := 0

static func put(parent: Node, r: Rect2, start: int) -> UiSystemBar:
	var b := UiSystemBar.new()
	b.now = start
	b.snd = ""
	b.position = r.position
	b.custom_minimum_size = r.size
	b.size = r.size
	b.painter = b._paint
	b.on_side = b.turn
	b.go.connect(b.turn.bind(1))
	parent.add_child(b)
	return b

func turn(d: int) -> void: choose(posmod(now + d, UiSlots.SYSTEMS.size()))

func choose(i: int) -> void:
	if i == now: return
	now = i
	Sfx.play("ui_page")
	queue_redraw()
	chosen.emit(i)

func _cell(i: int) -> Rect2:
	var w := (size.x - 36.0) / UiSlots.SYSTEMS.size()
	return Rect2(16.0 + i * w, 11, w - 4.0, size.y - 26)

func _gui_input(e: InputEvent) -> void:
	if e is InputEventMouseButton and e.pressed and e.button_index == MOUSE_BUTTON_LEFT:
		for i in UiSlots.SYSTEMS.size(): if _cell(i).has_point(e.position): choose(i)
		accept_event()
		return
	super(e)

static func _wants(i: int) -> bool:
	return UiSlots.SYSTEMS[i][1].any(func(sl):
		var it = Game.p.loadout.get(sl)
		return it != null and int(it.lvl) < Loadout.max_level(it.id) and Loadout.upgrade_cost(it.id, int(it.lvl)) <= int(Game.p.credits))

func _paint(c: UiBtn, hot: float, ink: Color) -> void:
	for i in UiSlots.SYSTEMS.size():
		var r := _cell(i)
		var on := i == now
		if on: c.draw_rect(r, Ui.GOLD if hot < 0.5 else Ui.INK)
		var tone := (Ui.INK if hot < 0.5 else Ui.GOLD) if on else ink
		Ui.text(c, r.position + Vector2(0, r.size.y * 0.5 - 18), UiSlots.SYSTEMS[i][0], 25, tone, {"title": true, "w": r.size.x, "al": 1})
		if _wants(i) and not on: Ui.icon(c, "up", Vector2(r.end.x - 10, r.position.y + 8), 8, Ui.GREEN if hot < 0.5 else Ui.INK)
