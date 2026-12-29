class_name MenuStick
## The left stick in menus: one push is one step. A stick reports many small movements, several in one frame, and trembles around any limit;
## taken as they come, a menu jumps. So: pressed far out, let go only near the middle, and of a slanted push only the stronger direction counts.
const OUT := 0.55
const IN := 0.35
var at := {}          ## device: where its stick is
var held := {}        ## device: the action it holds, "" = none

## What this movement means, as presses and releases of ui_left, ui_right, ui_up, ui_down.
func read(e: InputEventJoypadMotion) -> Array[InputEventAction]:
	var o: Array[InputEventAction] = []
	if not e.axis in [JOY_AXIS_LEFT_X, JOY_AXIS_LEFT_Y]: return o
	var p: Vector2 = at.get(e.device, Vector2.ZERO)
	p[0 if e.axis == JOY_AXIS_LEFT_X else 1] = e.axis_value
	at[e.device] = p
	var was: String = held.get(e.device, "")
	var far := maxf(absf(p.x), absf(p.y))
	var now := was
	if far < IN: now = ""
	elif was == "" and far > OUT: now = ("ui_left" if p.x < 0.0 else "ui_right") if absf(p.x) >= absf(p.y) else ("ui_up" if p.y < 0.0 else "ui_down")
	if now == was: return o
	held[e.device] = now
	for q in [[was, false], [now, true]]:
		if q[0] == "": continue
		var a := InputEventAction.new()
		a.action = q[0]
		a.pressed = q[1]
		a.device = e.device
		o.append(a)
	return o

func forget(device: int) -> void:
	at.erase(device)
	held.erase(device)
