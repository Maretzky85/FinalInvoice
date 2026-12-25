class_name UiPortrait
extends Control
## A framed live portrait. talk(seconds) moves the mouth for that long.
var who := "accounts"
var col := Ui.CYAN
var talking := 0.0
var t := randf() * 10.0
var _acc := 0.0

static func make(parent: Node, r: Rect2, id: String) -> UiPortrait:
	var p := UiPortrait.new()
	p.position = r.position
	p.size = r.size
	p.mouse_filter = Control.MOUSE_FILTER_IGNORE
	parent.add_child(p)
	p.set_who(id)
	return p

func set_who(id: String) -> void:
	who = id
	col = Color(DB.item("characters", id).color) if DB.has("characters", id) else Ui.DIM
	queue_redraw()

func talk(secs: float) -> void: talking = secs

func _init() -> void:
	clip_contents = true

func _process(dt: float) -> void:
	t += dt
	talking -= dt
	_acc += dt
	if _acc > 0.03:
		_acc = 0.0
		queue_redraw()

func _draw() -> void:
	Portraits.draw(self, who, Rect2(Vector2.ZERO, size), t, talking > 0.0)
	var c := PackedVector2Array([Vector2(1, 1), Vector2(size.x - 1, 1), size - Vector2(1, 1), Vector2(1, size.y - 1), Vector2(1, 1), Vector2(size.x - 1, 1)])
	draw_polyline(c, Ui.INK, 16.0)
	var i := PackedVector2Array([Vector2(8, 8), Vector2(size.x - 8, 8), size - Vector2(8, 8), Vector2(8, size.y - 8), Vector2(8, 8), Vector2(size.x - 8, 8)])
	Ui.neon(self, i, col, 3.0, 0.7)
