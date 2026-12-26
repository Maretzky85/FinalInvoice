class_name HudScan
extends HudPart
## The scan of the customs patrol: how much they know, how long they stay, and the three ways out.
func paint(_p: Player, W: float, _H: float, blink: bool) -> void:
	var s := m.scan
	if not s.active() or s.e.off or m.hud.warn_t > 0.0: return
	var w := 760.0
	var r := Rect2((W - w) / 2, 14, w, 124)
	var col := Scan.RED if s.lit and blink else Scan.BLUE
	panel(r, col)
	txt(r.position + Vector2(30, 40), "THEY ARE LOOKING" if s.lit else "OUT OF THE LIGHT", 32, col)
	txt(r.position + Vector2(30, 40), "GONE IN %d" % ceili(s.left), 28, Color.WHITE, F, HORIZONTAL_ALIGNMENT_RIGHT, w - 60)
	bar(Rect2(r.position + Vector2(30, 54), Vector2(w - 60, 18)), s.seen, Scan.RED)
	var tip := "Hold %s: throw it out.   Or stay out of the light.   Or shoot." % Pad.glyph("swap")
	if s.anger > 0.35: txt(r.position + Vector2(30, 106), "KEEP SHOOTING AND THIS IS A FIGHT", 28, Color("ffb35a"), F, HORIZONTAL_ALIGNMENT_CENTER, w - 60)
	elif s.held > 0.0: bar(Rect2(r.position + Vector2(30, 88), Vector2(w - 60, 18)), s.held / Scan.HOLD, Color.WHITE)
	else: txt(r.position + Vector2(30, 106), tip, 26, Color.WHITE, T, HORIZONTAL_ALIGNMENT_CENTER, w - 60, 6)
