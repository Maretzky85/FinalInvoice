class_name HudShip
extends HudPart
## Bottom right: guns, missiles, energy, magazines, overtime and the special.

func paint(p: Player, W: float, H: float, blink: bool) -> void:
	var x := W - EDGE - 282.0
	var y := H - 270.0
	panel(Rect2(x, y, 272, 250), Color("ffd23a") if p.overtime_t > 0.0 else CY)
	var bx := x + 26.0
	var bw := 218.0
	_draw_arms(p, x, y - 122.0)
	var low := p.starved < 0.4
	txt(Vector2(bx, y + 36), "NO POWER!" if low and blink else "ENERGY", 28, Color("ff4a4a") if low else Color("b98aff"))
	bar(Rect2(bx, y + 46, bw, 22), p.energy / p.store, Color("b98aff"))
	var mags := p.guns.list.filter(func(q): return q.w.has("mag") and (not q.sl.begins_with("front") or q.sl == p.guns.active))
	for i in mags.size():      # magazines: brass while loaded, blinking while reloading
		var q: Dictionary = mags[i]
		var mw := bw / mags.size()
		var re: bool = q.rl > 0.0
		bar(Rect2(bx + mw * i, y + 74, mw - (5.0 if i < mags.size() - 1 else 0.0), 9), 1.0 - q.rl / float(q.w.reload) if re else float(q.mag) / float(q.w.mag), Color(1, 1, 1, 0.5 if blink else 0.25) if re else Color("ffcf70"))
	var full := p.overtime >= 100.0
	txt(Vector2(bx, y + 118), ("OVERTIME! %.0f" % ceil(p.overtime_t)) if p.overtime_t > 0.0 else ("OVERTIME: " + Pad.glyph("overtime") if full else "OVERTIME"), 28, Color.WHITE if full and blink else Color("ffd23a"))
	bar(Rect2(bx, y + 128, bw, 22), p.overtime_t / p.overtime_max if p.overtime_t > 0.0 else p.overtime / 100.0, Color.WHITE if full and blink else Color("ffd23a"))
	if p.special.w.is_empty(): return
	var rdy := p.special.cd <= 0.0 and p.special.ammo > 0
	txt(Vector2(bx, y + 190), str(p.special.w.name).to_upper(), 28, Color.WHITE if rdy else Color(1, 1, 1, 0.45), F, HORIZONTAL_ALIGNMENT_LEFT, bw)
	var n := int(p.special.w.get("ammo", 1))
	for i in maxi(n, p.special.ammo): draw_rect(Rect2(bx + i * 24, y + 202, 17, 26), Color(p.special.w.color) if i < p.special.ammo else Color(1, 1, 1, 0.12))
	if p.special.cd > 0.0: draw_rect(Rect2(bx, y + 234, bw * (1.0 - clampf(p.special.cd / float(p.special.w.cooldown), 0, 1)), 5), Color(p.special.w.color))
	txt(Vector2(bx, y + 226), "[%s]" % Pad.glyph("special"), 24, Color(1, 1, 1, 0.7), F, HORIZONTAL_ALIGNMENT_RIGHT, bw)

## Where rear and side guns point.
func _draw_stance(p: Player, x: float, y: float) -> void:
	panel(Rect2(x, y, 272, 34), CY)
	var on := p.guns.stance.now != "round"
	txt(Vector2(x + 16, y + 25), "GUNS: " + Stance.NAMES[p.guns.stance.now], 20, Color("7dffb0") if on else Color(1, 1, 1, 0.75))
	txt(Vector2(x + 26, y + 25), "[%s]" % Pad.glyph("mode"), 19, Color(1, 1, 1, 0.6), F, HORIZONTAL_ALIGNMENT_RIGHT, 226)

## Main guns (the one in use is lit) and the missile rack.
func _draw_arms(p: Player, x: float, y: float) -> void:
	var two: bool = not p.guns.at("front2").is_empty() and not p.guns.at("front").is_empty()
	if p.guns.stance.offered(): _draw_stance(p, x, y - (40.0 if two or p.rack else -72.0))
	if not two and p.rack == null: return
	panel(Rect2(x, y, 272, 112), CY)
	var ly := y + 32.0
	if two:
		for sl in ["front", "front2"]:
			var on: bool = p.guns.active == sl
			var g: Dictionary = p.guns.at(sl)
			var c := Color(g.w.color)
			draw_rect(Rect2(x + 16, ly - 17, 8, 20), c if on else Color(c, 0.3))
			txt(Vector2(x + 32, ly), str(g.w.name).to_upper(), 22 if on else 19, Color.WHITE if on else Color(1, 1, 1, 0.4), F, HORIZONTAL_ALIGNMENT_LEFT, 180)
			if not on: txt(Vector2(x + 26, ly), "[%s]" % Pad.glyph("swap"), 19, Color(1, 1, 1, 0.6), F, HORIZONTAL_ALIGNMENT_RIGHT, 226)
			ly += 27.0
	if p.rack != null:
		ly = y + (94.0 if two else 66.0)
		var n := int(p.rack.w.rack)
		var c := Color(p.rack.w.color)
		if not two: txt(Vector2(x + 16, y + 34), str(p.rack.w.name).to_upper(), 22, Color.WHITE, F, HORIZONTAL_ALIGNMENT_LEFT, 230)
		for i in n:
			var r := Rect2(x + 16 + i * 21, ly - 17, 13, 22)
			draw_rect(r, Color(1, 1, 1, 0.14))
			var f := 1.0 if i < p.rack.tubes else (clampf(p.rack.refill / float(p.rack.w.reload), 0.0, 1.0) if i == p.rack.tubes else 0.0)
			draw_rect(Rect2(r.position + Vector2(0, r.size.y * (1.0 - f)), Vector2(r.size.x, r.size.y * f)), c if i < p.rack.tubes else Color(c, 0.4))
		txt(Vector2(x + 26, ly), "AUTO" if Rack.auto() else "[%s]" % Pad.glyph("missile"), 19, Color(1, 1, 1, 0.6), F, HORIZONTAL_ALIGNMENT_RIGHT, 226)
