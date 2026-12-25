class_name UiPanel
extends Control
## A comic panel; `painter` (called with this control) draws the content. Set edge/opts and call queue_redraw() to change it.
var edge := Ui.CYAN
var opts := {}
var painter := Callable()
var frame := true
var live := false          ## redraw every frame
var tag := ""              ## caption on the top edge
var tag_col := Ui.GOLD
var t := 0.0

static func make(parent: Node, r: Rect2, col: Color, paint := Callable(), o := {}) -> UiPanel:
	var p := UiPanel.new()
	p.position = r.position
	p.size = r.size
	p.edge = col
	p.painter = paint
	p.opts = o
	p.tag = o.get("tag", "")
	p.tag_col = o.get("tag_col", Ui.GOLD)
	p.frame = o.get("frame", true)
	p.live = o.get("live", false)
	p.mouse_filter = Control.MOUSE_FILTER_IGNORE
	parent.add_child(p)
	return p

func _process(dt: float) -> void:
	t += dt
	if live: queue_redraw()

func _draw() -> void:
	if frame: Ui.panel(self, Rect2(Vector2.ZERO, size), edge, opts)
	if painter.is_valid(): painter.call(self)
	if tag != "": Ui.caption(self, Vector2(26, -20), tag, 28, tag_col)
