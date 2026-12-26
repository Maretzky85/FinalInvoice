class_name DuelJob
extends Job
## Another mercenary, with a shield of their own.
func boss_dead(b: Boss) -> void: if randf() < 0.15 + 0.13 * int(m.def.get("danger", 1)): m.pickups.drop(b.pos, 0.5)
func close(r: Dictionary) -> void: r.fee = 1.0

func paint(W: float, _blink: bool) -> void:
	if m.bosses.is_empty() or m.bosses[0] == null or m.bosses[0].pilot == null: return
	var b: Duelist = m.bosses[0].pilot
	var w := minf(980.0, W - 720.0)
	if b.sh_max > 0.0: duty.bar(Rect2((W - w) / 2, 94, w, 10), b.sh / b.sh_max, HudPart.CY)
