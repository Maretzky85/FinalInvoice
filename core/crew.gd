class_name Crew
## The co-pilot's seat: one person, hired and sent home for free, paid with a cut of what a flight earns. In flight: play/copilot.gd.
## Opens after two story missions on the Moon. State: Game.p.flags.crew = id (data/crew).
static func is_open() -> bool: return "moon_2" in Game.p.get("done", []) or "mars" in Game.p.get("regions", []) or Game.year() > 0
static func aboard() -> String: return str(Game.p.get("flags", {}).get("crew", "")) if not Game.p.is_empty() else ""

## Takes the seat, or leaves it if already in it.
static func hire(id: String) -> void:
	if not is_open(): return
	Game.p.flags.crew = "" if aboard() == id else id
	Game.changed.emit()

## The cut, as the last line of the invoice. Nothing earned, nothing taken.
static func settle(r: Dictionary) -> void:
	if not DB.has("crew", aboard()): return
	var d: Dictionary = DB.item("crew", aboard())
	var sum: int = r.lines.reduce(func(a, l): return a + int(l[1]), 0)
	var cut := int(sum * float(d.cut))
	if cut > 0: r.lines.append(["%s, %d%%" % [d.name, int(round(float(d.cut) * 100.0))], -cut])
