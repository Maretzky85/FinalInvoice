class_name PadMap
## A small picture of the pad: every flight action sits where its button is, so one learns the place and not the letter. On a keyboard: the keys in a row.
## Used in flight (play/hud_pad.gd) and in the pause menu. Reads the buttons that are really set.
const ACTIONS := ["fire", "swap", "missile", "special", "overtime", "mode"]
const ICONS := {"fire": "front", "swap": "swap", "missile": "missile", "special": "special", "overtime": "star", "mode": "side"}
const COLORS := {"fire": Color("28e6ff"), "swap": Color("28e6ff"), "missile": Color("ff8a2e"), "special": Color("c45cff"), "overtime": Color("ffd23a"), "mode": Color("7dffb0")}
## In units of the radius of one button, from the middle of the four.
const SPOTS := {"b0": Vector2(0, 1.45), "b1": Vector2(1.45, 0), "b2": Vector2(-1.45, 0), "b3": Vector2(0, -1.45), "b9": Vector2(-1.9, -3.1), "b10": Vector2(1.9, -3.1), "a4": Vector2(-1.9, -5.5), "a5": Vector2(1.9, -5.5)}
enum {NONE, WAIT, READY, NOW}          ## not on this ship, not yet, can be used, use it!

## [{act, at, code}]: places on the pad; what has none (a stick, a back button, a key) stands in a row below.
static func layout() -> Array:
	var o := []
	var row := []
	for a in ACTIONS:
		var codes: Array = Pad.pads_of(a) if Pad.using_pad else []
		var on := codes.filter(func(c): return SPOTS.has(c))
		if not on.is_empty(): o.append({"act": a, "at": SPOTS[on[0]], "code": on[0]})
		else: row.append({"act": a, "code": codes[0] if not codes.is_empty() else ""})
	for i in row.size():
		row[i].at = Vector2((i - (row.size() - 1) * 0.5) * 2.2, 3.7) if Pad.using_pad else Vector2((i % 3 - 1) * 2.4, (i / 3) * 3.0 - 1.4)
	return o + row

## state: func(action) -> one of the four above.
static func draw(ci: CanvasItem, mid: Vector2, r: float, state: Callable) -> void:
	var all := layout()
	if Pad.using_pad:
		for c in SPOTS:
			if not c.begins_with("a"): _button(ci, mid + SPOTS[c] * r, r, c, Color(1, 1, 1, 0.13), Color(0.03, 0.03, 0.08, 0.55))
	for q in all:
		var s: int = state.call(q.act)
		if s == NONE: continue
		var at: Vector2 = mid + q.at * r
		var col: Color = COLORS[q.act]
		var glow := 0.5 + 0.5 * sin(Time.get_ticks_msec() * 0.012)
		_button(ci, at, r, q.code, Color(col, 0.35) if s == WAIT else (Color.WHITE if s == NOW and glow > 0.5 else col), Color(0.03, 0.03, 0.08, 0.85) if s != NOW else Color(col, 0.35 + 0.4 * glow))
		Ui.icon(ci, ICONS[q.act], at, r * 0.5, Color(col, 0.3) if s == WAIT else col)
		var name_ := Pad.label(q.code) if q.code != "" else Pad.glyph(q.act)
		var w := 5.0 * r
		var side := Vector2(0, r * 1.05)
		if q.code == "b3": side = Vector2(0, -r * 1.75)
		elif q.code in ["b9", "b10", "a4", "a5"]: side = Vector2(0, -r * 1.55)
		Ui.text(ci, at + side - Vector2(w * 0.5, 0), name_, int(maxf(16.0, r * 0.62)), Color(1, 1, 1, 0.4 if s == WAIT else 0.95), {"title": true, "w": w, "al": 1, "ink": 6})

## Shoulders are flat, the rest is round.
static func _button(ci: CanvasItem, at: Vector2, r: float, code: String, line: Color, fill: Color) -> void:
	if code in ["b9", "b10", "a4", "a5"]:
		var q := Rect2(at - Vector2(r * 1.35, r * 0.62), Vector2(r * 2.7, r * 1.24))
		ci.draw_rect(q, fill)
		ci.draw_rect(q, line, false, maxf(2.0, r * 0.12))
	else:
		ci.draw_circle(at, r * 0.95, fill)
		ci.draw_arc(at, r * 0.95, 0.0, TAU, 28, line, maxf(2.0, r * 0.12), true)
