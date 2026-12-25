class_name UiFooter
extends Control
## Row of button prompts; follows the device in use; prompts can be clicked. items: [[action, text], ...]
var items := []
var spots := []

func _ready() -> void:
	z_index = 5
	Pad.device_changed.connect(queue_redraw)

func show_prompts(a: Array) -> void:
	if a == items: return
	items = a
	queue_redraw()

func _draw() -> void:
	draw_rect(Rect2(-600, 6, size.x + 1200, 80), Color(Ui.INK, 0.86))
	draw_line(Vector2(-600, 6), Vector2(size.x + 600, 6), Color(Ui.CYAN, 0.5), 2.0)
	spots.clear()
	var x := 44.0
	for it in items:
		var x0 := x
		var g: String = "D-PAD" if it[0] == "move" and Pad.using_pad else ("ARROWS" if it[0] == "move" else Pad.glyph(it[0]))
		if it[0] == "tabs":
			x += Ui.key(self, Vector2(x, 12), Pad.glyph("tab_prev")) + 6.0
			g = Pad.glyph("tab_next")
		x += Ui.key(self, Vector2(x, 12), g) + 10.0
		x += Ui.text(self, Vector2(x, 15), it[1], 26, Ui.TEXT)
		spots.append([Rect2(x0, 6, x - x0, 54), it[0]])
		x += 38.0

func _gui_input(e: InputEvent) -> void:
	if e is InputEventMouseButton and e.pressed and e.button_index == MOUSE_BUTTON_LEFT:
		for s in spots:
			if s[0].has_point(e.position):
				var a: String = {"tabs": "tab_next", "move": ""}.get(s[1], s[1])
				if a == "": return
				for down in [true, false]:
					var ev := InputEventAction.new()
					ev.action = a
					ev.pressed = down
					Input.parse_input_event(ev)
