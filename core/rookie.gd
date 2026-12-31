class_name Rookie
## What is different for a pilot in the first flights: the pages of the port open one at a time, and Dolores gives advice. What she says and shows: UiCoach.
const LAST := 12                 ## flights after which she stops

static func here() -> bool: return int(Game.p.stats.missions) < LAST

## Pages open one at a time, so that nobody has to learn everything at once.
static func open_now(k: String) -> bool:
	var n := int(Game.p.stats.missions)
	if n >= 5 or Game.year() > 0 or k in Game.p.flags.get("dock_lit", []): return true         # what was open once stays open
	match k:
		"jobs": return n >= 1
		"extras", "paint": return open_now("hangar")
		"news": return n >= 2
		"market": return n >= 2 or Game.cargo_used() > 0
		"hangar": return n >= 3 or Game.p.ships.size() > 1 or Loadout.ship_stock().any(func(s): return not s.id in Game.p.ships and int(s.price) <= int(Game.p.credits))
		"bar": return n >= 4
	return true

static func opens(k: String) -> String:
	var left: int = {"jobs": 1, "market": 2, "news": 2, "hangar": 3, "extras": 3, "paint": 3, "bar": 4}.get(k, 0) - int(Game.p.stats.missions)
	return "after your next flight" if left <= 1 else "in %d flights" % left

## Dolores talks to this pilot. Not in the lab, and only if the options let her explain.
static func advised() -> bool: return here() and not Dev.on() and Game.settings.get("dolores", "explains") == "explains"

## What the next level of the main gun costs, if she would tell this pilot to buy it now. 0 = she would not.
static func gun_advice() -> int:
	if not advised(): return 0
	var gun = Game.p.loadout.front
	var up: int = Loadout.upgrade_cost(gun.id, int(gun.lvl)) if gun != null and int(gun.lvl) < 3 else 0
	return up if up <= int(Game.p.credits) else 0
