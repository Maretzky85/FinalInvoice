class_name UiCredits
extends Control
## Who made this, and the licences that have to travel with the game: the fonts (fonts/OFL-*.txt) and Godot with everything inside it (asked from the engine itself).
## Left / right = page, up / down = scroll.
const WHO := """FINAL INVOICE

Game design, creative direction and playtesting
Maro

Built together with
Claude, an AI by Anthropic

Engine
Godot Engine, godotengine.org

Fonts
Bangers, by The Bangers Project Authors (our 1 has a foot)
Comic Neue, by The Comic Neue Project Authors

Bows to
Tyrian 2000, Raptor, Privateer, and every tracker musician of 1992

No accountants were harmed. Several were invoiced."""
const PAGES := ["CREDITS", "FONTS", "GODOT", "INSIDE GODOT"]
var back: Control
var page := 0
var body: RichTextLabel

static func open(parent: Control) -> UiCredits:
	var o := UiCredits.new()
	o.back = parent.get_viewport().gui_get_focus_owner()
	o.size = parent.size
	o.z_index = 42
	parent.add_child(o)
	return o

static func text_of(i: int) -> String:
	match i:
		0: return WHO
		1: return "\n\n\n".join(["Bangers", "ComicNeue"].map(func(f): return FileAccess.get_file_as_string("res://fonts/OFL-%s.txt" % f)))
		2: return "This game uses Godot Engine, available under the following license:\n\n" + Engine.get_license_text()
	var out := PackedStringArray(["Godot contains the work of many others."])
	for c in Engine.get_copyright_info():
		for q in c.parts: out.append("%s\n%s\nLicense: %s" % [c.name, "\n".join(Array(q.copyright).map(func(x): return "(c) " + x)), q.license])
	var lic := Engine.get_license_info()
	for k in lic: out.append("%s\n\n%s" % [k, lic[k]])
	return "\n\n".join(out)

func _ready() -> void:
	var w := 1500.0
	var h := minf(960.0, size.y - 80.0)
	var box := UiPanel.make(self, Rect2((size.x - w) * 0.5, (size.y - h) * 0.5, w, h), Ui.GOLD, func(c):
		var x := 50.0
		for i in PAGES.size(): x += Ui.text(c, Vector2(x, 26), PAGES[i], 50 if i == page else 34, Ui.GOLD if i == page else Ui.DIM, {"title": true}) + 46.0
		Ui.text(c, Vector2(50, h - 52), "LEFT / RIGHT: PAGE     UP / DOWN: SCROLL     %s: BACK" % Pad.glyph("ui_cancel"), 26, Ui.DIM, {"title": true}))
	body = RichTextLabel.new()
	body.position = Vector2(50, 110)
	body.size = Vector2(w - 100, h - 180)
	body.add_theme_font_override("normal_font", Ui.body_font())
	body.add_theme_font_size_override("normal_font_size", 28)
	body.focus_mode = FOCUS_ALL
	body.add_theme_stylebox_override("focus", StyleBoxEmpty.new())
	box.add_child(body)
	_show(0)
	body.grab_focus()
	Ui.pop(box)

func _show(i: int) -> void:
	page = posmod(i, PAGES.size())
	body.text = text_of(page)
	body.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER if page == 0 else HORIZONTAL_ALIGNMENT_LEFT
	body.scroll_to_line(0)
	body.get_parent().queue_redraw()

func _process(dt: float) -> void:
	var d := Input.get_axis("ui_up", "ui_down")
	if d != 0.0: body.get_v_scroll_bar().value += d * dt * 1400.0

func _input(e: InputEvent) -> void:
	if e is InputEventMouse: return
	for a in ["ui_left", "ui_right", "ui_cancel", "ui_accept", "pause"]:
		if not e.is_action_pressed(a): continue
		if a in ["ui_left", "ui_right"]:
			Sfx.play("ui_move")
			_show(page + (1 if a == "ui_right" else -1))
		else: close()
		break
	get_viewport().set_input_as_handled()          # nothing gets past it to the title

func close() -> void:
	if is_queued_for_deletion(): return
	Sfx.play("ui_back")
	queue_free()
	if back and is_instance_valid(back): Ui.grab(back)

func _draw() -> void: draw_rect(Rect2(Vector2(-900, 0), size + Vector2(1800, 0)), Color(Ui.INK, 0.8))
