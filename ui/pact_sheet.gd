class_name UiPactSheet
extends Control
## The pilot's own small print: every rider there is, up to three may be written into the chosen job (core/pact.gd).
signal closed
var back: Control
var box: UiPanel
var job := {}
var rows := []
var done_btn: UiBtn
const ROW := 82.0

static func open(parent: Control, m: Dictionary) -> UiPactSheet:
	var o := UiPactSheet.new()
	o.job = m
	o.back = parent.get_viewport().gui_get_focus_owner()
	o.size = parent.size
	o.z_index = 42
	parent.add_child(o)
	return o

func _ready() -> void:
	var w := 1640.0
	var h := 960.0
	box = UiPanel.make(self, Rect2((size.x - w) * 0.5, (size.y - h) * 0.5, w, h), Ui.PINK, _paint)
	var all := Pact.choices(job)
	var half := ceili(all.size() / 2.0)
	for i in all.size():
		var b := UiBtn.at(box, Rect2(40 + (i / half) * 790, 140 + (i % half) * ROW, 770, ROW - 8), "", _write.bind(all[i].id), {"snd": "", "accent": Color(all[i].color), "on_side": func(_d): _across(i, half)})
		b.painter = _row.bind(all[i])
		rows.append(b)
	done_btn = UiBtn.at(box, Rect2(1180, h - 122, 420, 84), "DONE", close, {"center": true, "accent": Ui.GOLD, "snd": "ui_back", "font_size": 42})
	Ui.chain(rows + [done_btn])
	Ui.grab(rows[0])
	Ui.pop(box)

func _across(i: int, half: int) -> void: Ui.grab(rows[mini(i + half if i < half else i - half, rows.size() - 1)])

func _write(id: String) -> void:
	if not Pact.toggle(job, id):
		Sfx.play("ui_deny")
		return
	Sfx.play("ui_stamp" if id in Pact.mine(job) else "ui_page")
	box.queue_redraw()
	for b in rows: b.queue_redraw()

func _row(c: UiBtn, heat: float, ink: Color, r: Dictionary) -> void:
	var on: bool = r.id in Pact.mine(job)
	var no := {} if on else Pact.clash(job, r.id)
	var full: bool = not on and Pact.mine(job).size() >= Pact.MOST
	var dim := 0.4 if not no.is_empty() or full else 1.0
	var col := Color(ink if heat > 0.5 else Color(r.color), dim)
	c.draw_rect(Rect2(20, 21, 32, 32), col, false, 4.0)
	if on: Ui.icon(c, "check", Vector2(36, 37), 15, ink if heat > 0.5 else Ui.GREEN)
	Ui.text(c, Vector2(70, 2), str(r.name).to_upper(), 30, col, {"title": true, "w": 560.0})
	Ui.text(c, Vector2(650, 2), "+%d%%" % int(round(float(r.pay) * 100.0)), 30, Color(ink if heat > 0.5 else Ui.GOLD, dim), {"title": true, "w": 100.0, "al": 2})
	var s := str(r.desc) if no.is_empty() else "Does not go with \"%s\"." % no.name
	Ui.text(c, Vector2(70, 38), s, 23, Color(ink if heat > 0.5 else Ui.TEXT, dim), {"w": 680.0})

func _paint(c: Control) -> void:
	var w := c.size.x
	var y := c.size.y - 212.0
	var ids := Pact.mine(job)
	Ui.text(c, Vector2(40, 18), "ADD YOUR OWN SMALL PRINT", 58, Ui.PINK, {"title": true})
	Ui.text(c, Vector2(42, 88), "Pick up to three lines that make \"%s\" harder. More fee, and an extra part if you win." % job.name, 27, Ui.TEXT, {"w": w - 90.0})
	var k := Pact.trouble(ids)
	var g := Pact.grade(ids)
	Ui.text(c, Vector2(42, y + 74), "TROUBLE", 32, Ui.DIM, {"title": true})
	var r := Rect2(180, y + 84, 900, 26)
	var top := 2.2
	c.draw_rect(r.grow(4), Ui.INK)
	c.draw_rect(Rect2(r.position, Vector2(r.size.x * minf(1.0, k / top), r.size.y)), Rarity.LEVELS[g].col if g > 0 else Ui.DIM)
	for i in 4:                      # marks: green from the first line on, then blue, purple, orange
		var at: float = (Pact.STEPS + [Pact.ORANGE])[i]
		var x := r.position.x + r.size.x * at / top
		c.draw_line(Vector2(x, r.position.y - 6), Vector2(x, r.end.y + 6), Rarity.LEVELS[i + 1].col, 5.0)
		Ui.text(c, Vector2(x + 6, r.end.y + 6), ["GREEN", "BLUE", "PURPLE", "MAYBE ORANGE"][i], 23, Rarity.LEVELS[i + 1].col, {"title": true})
	var say := "Nothing added. A quiet, honest job." if g == 0 else "+%d%% fee and a part, at least %s." % [int(round(k * 100.0)), ["", "green", "blue", "purple"][g]]
	Ui.text(c, Vector2(42, y + 160), say, 30, Rarity.LEVELS[g].col if g > 0 else Ui.DIM, {"w": 1080.0})

func close() -> void:
	if is_queued_for_deletion(): return
	queue_free()
	if back and is_instance_valid(back): Ui.grab(back)
	closed.emit()

func _draw() -> void: draw_rect(Rect2(Vector2(-900, 0), size + Vector2(1800, 0)), Color(Ui.INK, 0.8))

func _unhandled_input(e: InputEvent) -> void:
	for a in ["ui_cancel", "tab_prev", "tab_next", "alt", "pause", "ui_accept"]:
		if e.is_action_pressed(a):
			get_viewport().set_input_as_handled()
			if a in ["ui_cancel", "pause", "alt"]:
				Sfx.play("ui_back")
				close()
			return
