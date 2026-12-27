class_name UiLesson
extends Control
## A card from Dolores over the stopped flight. Closes with the fire or OK button, with pause for good (no more cards), or with the button it is about, which then works at once.
signal done(action: String)
const WAIT := 0.7           ## the fire button is hammered in a fight: no closing by accident
const CPS := 45.0
var what := ""
var title := ""
var text := ""
var t := 0.0

static func make(hud: Control, id: String, card: Array) -> UiLesson:
	var o := UiLesson.new()
	o.what = id
	o.title = card[0]
	o.text = UiHandbook.words(card[1])
	o.size = hud.get_viewport_rect().size
	hud.get_parent().add_child(o)
	return o

func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	mouse_filter = MOUSE_FILTER_IGNORE
	Sfx.play("ui_ok")

func _process(dt: float) -> void:
	var was := int(t * CPS)
	t += dt
	if was < text.length(): Sfx.talk("handler", text, was, int(t * CPS))
	queue_redraw()

func _input(e: InputEvent) -> void:
	if e.is_echo() or e is InputEventMouseMotion: return
	for a in ["fire", "ui_accept", "pause", what]:
		if InputMap.has_action(a) and e.is_action_pressed(a):
			get_viewport().set_input_as_handled()
			if t > WAIT:
				set_process_input(false)
				done.emit(a)
			return

func _draw() -> void:
	draw_rect(Rect2(Vector2.ZERO, size), Color(Ui.INK, 0.62))
	var w := 1240.0
	var th := Ui.para_h(text, w - 380.0, 40)
	var h := maxf(330.0, 150.0 + th + 90.0)
	var u := ease(minf(1.0, t * 5.0), 0.3)
	var r := Rect2((size.x - w) / 2, (size.y - h) / 2 + 60.0 * (1.0 - u), w, h)
	draw_rect(Rect2(r.position + Vector2(10, 12), r.size), Color(Ui.INK, 0.7))
	draw_rect(r, Ui.PANEL2)
	draw_rect(r, Ui.GOLD, false, 6.0)
	var face := Rect2(r.position + Vector2(36, 40), Vector2(240, 240))
	draw_rect(face, Color(Ui.GOLD.darkened(0.75)))
	Portraits.draw(self, "handler", face, t, t * CPS < text.length())
	draw_rect(face, Ui.GOLD, false, 4.0)
	Ui.text(self, r.position + Vector2(316, 28), title, 72, Ui.GOLD, {"title": true, "w": w - 360.0})
	Ui.para(self, r.position + Vector2(318, 128), text, w - 380.0, 40)
	if t > WAIT: Ui.text(self, Vector2(r.position.x + 40, r.end.y - 48), "%s  SHUT UP, DOLORES" % Pad.glyph("pause"), 32, Ui.TEXT, {"title": true})
	if t > WAIT: Ui.text(self, Vector2(r.position.x + 316, r.end.y - 64), "%s  GO ON" % Pad.glyph("fire"), 38, Color(Ui.GREEN, 0.7 + 0.3 * sin(t * 6.0)), {"title": true, "w": w - 360.0, "al": 2})
