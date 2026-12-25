class_name UiScheme
extends Control
## The bonus scheme: which bonus each streak level gives (core/streak.gd). Emits closed.
signal closed
var back: Control
var rows := []

static func open(parent: Control) -> UiScheme:
	var o := UiScheme.new()
	o.back = parent.get_viewport().gui_get_focus_owner()
	o.size = parent.size
	o.z_index = 41
	parent.add_child(o)
	return o

func _ready() -> void:
	var w := 1500.0
	var h := 838.0
	var box := UiPanel.make(self, Rect2((size.x - w) * 0.5, maxf(8.0, (size.y - h) * 0.5), w, h), Ui.GOLD, func(c):
		Ui.text(c, Vector2(46, 20), "BONUS SCHEME", 58, Ui.GOLD, {"title": true})
		Ui.text(c, Vector2(420, 26), "Wrecks in a row raise your streak. Each level adds its bonus to the ones before.", 25, Ui.TEXT)
		Ui.text(c, Vector2(420, 58), "A hit on the hull or a long pause costs one level.    Best combo so far: x%d" % int(Game.p.stats.get("best_combo", 0)), 25, Ui.DIM))
	var y := 104.0
	for lv in range(1, 6):
		var b := UiBtn.at(box, Rect2(40, y, w - 80, 122), "", _cycle.bind(lv, 1), {"snd": "", "accent": Streak.color(lv), "on_side": func(d): _cycle(lv, d)})
		b.painter = _row.bind(lv)
		rows.append(b)
		y += 128.0
	rows.append(UiBtn.at(box, Rect2(w - 380, y + 4, 340, 66), "DONE", close, {"center": true, "accent": Ui.GREEN, "snd": "ui_back"}))
	Ui.chain(rows)
	Ui.grab(rows[0])
	Ui.pop(box)

func _row(c: UiBtn, heat: float, ink: Color, lv: int) -> void:
	var a := Streak.options(lv)
	var now := Streak.chosen(lv)
	Ui.text(c, Vector2(26, 8), str(int(a[0].at)), 60, ink if heat > 0.5 else Streak.color(lv), {"title": true})
	Ui.text(c, Vector2(26, 78), "WRECKS", 24, ink, {"title": true})
	var x := 160.0
	for s in a:
		var r := Rect2(x, 12, 400, 48)
		var on: bool = s.id == now.id
		var free := Streak.open(s)
		c.draw_rect(r, Streak.color(lv) if on else Color(Ui.INK, 0.55))
		c.draw_rect(r, Ui.INK if on or heat > 0.5 else Color(Ui.DIM, 0.5), false, 3.0)
		Ui.text(c, r.position + Vector2(0, 6), s.name if free else "COMBO x%d UNLOCKS" % int(s.best), 28 if free else 24, Ui.INK if on else (Ui.TEXT if free else Ui.DIM), {"title": true, "w": r.size.x, "al": 1})
		x += 416.0
	Ui.text(c, Vector2(162, 72), now.desc, 26, ink)

func _cycle(lv: int, d: int) -> void:
	if Streak.cycle(lv, d):
		Sfx.play("ui_equip")
		Game.save()
	else: Sfx.play("ui_deny")
	for b in rows: b.queue_redraw()

func close() -> void:
	if is_queued_for_deletion(): return
	queue_free()
	if back and is_instance_valid(back): Ui.grab(back)
	closed.emit()

func _draw() -> void: draw_rect(Rect2(Vector2(-900, 0), size + Vector2(1800, 0)), Color(Ui.INK, 0.72))

func _unhandled_input(e: InputEvent) -> void:
	for a in ["ui_cancel", "tab_prev", "tab_next", "alt", "pause", "ui_accept"]:
		if e.is_action_pressed(a):
			get_viewport().set_input_as_handled()
			if a in ["ui_cancel", "pause"]:
				Sfx.play("ui_back")
				close()
			return
