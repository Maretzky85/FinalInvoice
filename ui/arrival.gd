class_name UiArrival
extends Node
## The big banner on landing: name and one line about the place. Stays long enough to read; any button sends it away and does nothing else.
const LETTERS := 14.0          ## read per second
var left := 0.0
var band: UiPanel

static func show_in(screen: UiScreen, station: Dictionary) -> UiArrival:
	var a := UiArrival.new()
	a.left = 1.8 + str(station.desc).length() / LETTERS
	var w := screen.W
	var col := Ui.color_station(station)
	a.band = UiPanel.make(screen.stage, Rect2(0, screen.H * 0.5 - 130, w, 250), col, func(c):
		c.draw_colored_polygon(PackedVector2Array([Vector2(-700, 20), Vector2(w + 700, 0), Vector2(w + 700, 220), Vector2(-700, 250)]), Color(Ui.INK, 0.94))
		Ui.neon(c, PackedVector2Array([Vector2(-700, 20), Vector2(w + 700, 0)]), col, 5.0)
		Ui.neon(c, PackedVector2Array([Vector2(-700, 250), Vector2(w + 700, 220)]), col, 5.0)
		Ui.text(c, Vector2(0, 32), station.name, 120, col, {"title": true, "w": w, "al": 1, "ink": 16})
		Ui.text(c, Vector2(0, 178), station.desc, 34, Ui.TEXT, {"w": w, "al": 1})
		Ui.key(c, Vector2(w - 110, 180), Pad.glyph("ui_accept")), {"frame": false})
	a.band.z_index = 30
	a.band.position.x = -w * 1.2
	a.band.create_tween().tween_property(a.band, "position:x", 0.0, 0.3).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	a.band.add_child(a)
	Sfx.play("ui_stamp")
	return a

func _process(dt: float) -> void:
	left -= dt
	if left <= 0.0: _away()

func _input(e: InputEvent) -> void:
	if e.is_action("feedback") or (e.is_action("pause") and not e.is_action("ui_cancel")): return      # these work everywhere
	if (e is InputEventKey or e is InputEventJoypadButton or e is InputEventMouseButton) and e.is_pressed() and not e.is_echo():
		get_viewport().set_input_as_handled()
		_away()

func _away() -> void:
	set_process(false)
	set_process_input(false)
	var tw := band.create_tween()
	tw.tween_property(band, "position:x", 2600.0, 0.25).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
	tw.tween_callback(band.queue_free)
