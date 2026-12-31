class_name HudPad
extends HudPart
## Beside the ship panel: which button does what, lit when it can be used. Switched off in OPTIONS, GAME.

static func on() -> bool: return Game.settings.get("pad_map", true)

static func area(W: float, H: float) -> Rect2: return Rect2(W - EDGE - 282.0 - 150.0, H - 178.0, 140.0, 170.0)

func paint(p: Player, W: float, H: float, _blink: bool) -> void:
	if not on() or m.manual or p.dead: return
	PadMap.draw(self, area(W, H).get_center() + Vector2(0, 26 if Pad.using_pad else 0), 19.0, state.bind(p))

## What this button is worth right now.
static func state(a: String, p: Player) -> int:
	match a:
		"swap": return PadMap.READY if not p.guns.at("front").is_empty() and not p.guns.at("front2").is_empty() else PadMap.NONE
		"missile": return PadMap.NONE if p.rack == null else (PadMap.READY if p.rack.tubes > 0 else PadMap.WAIT)
		"special": return PadMap.NONE if p.special.w.is_empty() else (PadMap.READY if p.special.cd <= 0.0 and p.special.ammo > 0 else PadMap.WAIT)
		"overtime": return PadMap.READY if p.overtime_t > 0.0 else (PadMap.NOW if p.overtime >= 100.0 else PadMap.WAIT)
		"mode": return PadMap.READY if p.guns.stance.offered() else PadMap.NONE
	return PadMap.READY
