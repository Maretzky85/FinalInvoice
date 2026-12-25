class_name UiWipe
extends Control
## Comic page turn: skewed ink slabs with neon edges.
var k := 0.0               # 0 = open, 1 = covered

func _init() -> void:
	z_index = 100
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	process_mode = Node.PROCESS_MODE_ALWAYS

func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)

func open() -> void:
	k = 1.0
	var tw := create_tween()
	tw.tween_method(_cover, 1.0, 0.0, 0.3).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)

func close(cb: Callable) -> void:
	var tw := create_tween()
	tw.tween_method(_cover, 0.0, 1.0, 0.2).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	tw.tween_callback(cb)

func _cover(v: float) -> void:
	k = v
	queue_redraw()

func _draw() -> void:
	if k <= 0.0: return
	var n := 5
	var h := size.y / n
	for i in n:
		var u := clampf(k * 1.5 - 0.1 * i, 0.0, 1.0)
		var w := (size.x + 260.0) * u
		if w <= 1.0: continue
		var x := -130.0 if i % 2 == 0 else size.x + 130.0 - w
		var q := PackedVector2Array([Vector2(x + 30, h * i - 2), Vector2(x + w + 30, h * i - 2), Vector2(x + w - 30, h * (i + 1) + 2), Vector2(x - 30, h * (i + 1) + 2)])
		draw_colored_polygon(q, Ui.INK)
		if u < 1.0:
			var e := PackedVector2Array([q[1], q[2]]) if i % 2 == 0 else PackedVector2Array([q[0], q[3]])
			Ui.neon(self, e, [Ui.CYAN, Ui.PINK, Ui.GOLD, Ui.CYAN, Ui.PURPLE][i], 5.0)
