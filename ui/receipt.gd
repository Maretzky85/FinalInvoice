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
	add_to_group("receipt")         # the FPS counter makes room (core/gfx.gd)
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
	var word := "PAID" if amount < 0 else "GOT"
	var f := Ui.title_font()
	var a := f.get_string_size(word, 0, -1, 26).x + f.get_string_size(Ui.num(absi(amount)), 0, -1, 32).x + 88.0
	var b := minf(Ui.body_font().get_string_size(what, 0, -1, 26).x, size.x - a - 70.0)
	var r := Rect2(size.x - a - b - 64.0, 0, a + b + 64.0, size.y)
	modulate.a = clampf((SHOWN - t) * 2.0, 0.0, 1.0)
	draw_rect(r, Ui.INK.lerp(col, 0.75 * maxf(0.0, 1.0 - t * 3.0)))
	draw_rect(r, col, false, 3.0)
	Ui.price_tag(self, r.position.x + 16 + a, (size.y - 40.0) * 0.5, amount, false, word)
	Ui.text(self, r.position + Vector2(a + 36, 9), what, 26, Ui.TEXT, {"w": b + 20.0})
