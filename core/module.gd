class_name Module
## The module bay: one slot, for a talent that otherwise only one ship has (talent in data/ships, data/modules). Bought once, changed for free.
## Opens after Earth. State: Game.p.flags.module = fitted id, Game.p.flags.modules = owned ids. Effects: Player.can(), Pilot.strength(), UiEcon.budget().
const DRONE_BOOST := 1.4             ## how much faster sidekicks fire with the talent drone_boost

static func is_open() -> bool: return Game.p.get("regions", []).size() > 1 or Game.year() > 0
static func fitted() -> String: return str(Game.p.get("flags", {}).get("module", "")) if not Game.p.is_empty() else ""
static func owned(id: String) -> bool: return id in Game.p.flags.get("modules", [])

## The ship can do this by itself or with the module.
static func has(talent: String, ship: Dictionary) -> bool: return talent != "" and (ship.get("talent", "") == talent or fitted() == talent)

## Fits it, buys it first if necessary; the fitted one comes out again. False = no money, or no bay yet.
static func fit(id: String) -> bool:
	if not is_open(): return false
	if not owned(id):
		var d: Dictionary = DB.item("modules", id)
		if int(Game.p.credits) < int(d.price): return false
		if not Game.p.flags.has("modules"): Game.p.flags.modules = []
		Game.p.flags.modules.append(id)
		Game.p.flags.module = id
		Game.pay(-int(d.price), str(d.name))
	else: Game.p.flags.module = "" if fitted() == id else id
	Game.changed.emit()
	return true
