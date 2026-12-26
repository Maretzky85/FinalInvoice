class_name UiReceipt
extends Control
## Says what money was just spent on or earned with, at the right end of the bottom bar. Listens to Game.receipt, so every payment shows up here.
const SHOWN := 7.0
var amount := 0
var what := ""
var t := 0.0

static func make(parent: Control, r: Rect2) -> UiReceipt:
	var o := UiReceipt.new()
	o.position = r.position
	o.size = r.size
	parent.add_child(o)
	return o

func _ready() -> void:
	mouse_filter = MOUSE_FILTER_IGNORE
	z_index = 60                    # above every overlay
	hide()
	Game.receipt.connect(_got)

func _got(n: int, text: String) -> void:
	amount = n
	what = text
	t = 0.0
	show()
	queue_redraw()

func _process(dt: float) -> void:
	if not visible: return
	t += dt
	if t > SHOWN: hide()
	elif t < 0.5 or t > SHOWN - 0.5: queue_redraw()

func _draw() -> void:
	var col := Ui.cash(amount)
	var verb := "PAID" if amount < 0 else "RECEIVED"
	var sum := "%s %s" % [verb, Ui.cr(absi(amount))]
	var a := Ui.title_font().get_string_size(sum, 0, -1, 32).x
	var b := minf(Ui.body_font().get_string_size(what, 0, -1, 26).x, size.x - a - 142.0)
	var r := Rect2(size.x - a - b - 136.0, 0, a + b + 136.0, size.y)
	modulate.a = clampf((SHOWN - t) * 2.0, 0.0, 1.0)
	draw_rect(r, Ui.INK.lerp(col, 0.75 * maxf(0.0, 1.0 - t * 3.0)))
	draw_rect(r, col, false, 3.0)
	Ui.cash_icon(self, r.position + Vector2(40, size.y * 0.5), 12.0, amount < 0)
	Ui.text(self, r.position + Vector2(72, 5), sum, 32, col, {"title": true})
	Ui.text(self, r.position + Vector2(72 + a + 26, 9), what, 26, Ui.TEXT, {"w": b + 20.0})
