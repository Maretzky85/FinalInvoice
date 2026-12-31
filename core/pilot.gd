class_name Pilot
## How strong the pilot in Game.p is. Two measures, and they differ: a lucky find can shoot like the next planet and cost nothing.
## strength(): what they can really do. For enemies that have to match the pilot. power(): what the gear is worth. For the size of jobs and ambushes on offer.
## The sidekick boost counts since 2026-12-31. TO CHECK by flying: docs/agents/pilot-strength.md
## Only one main gun fires at a time, so of front and front2 the better one counts.

## {dps: damage per second, tough: how much they can take}
static func strength() -> Dictionary:
	var ship: Dictionary = DB.item("ships", Game.p.ship)
	var dps := 0.0
	var f2 = Game.p.loadout.front2
	var better: bool = f2 != null and (Game.p.loadout.front == null or Arms.dps_of(f2) > Arms.dps_of(Game.p.loadout.front))
	var side := Module.DRONE_BOOST if Module.has("drone_boost", ship) else 1.0
	for sl in ["front2" if better else "front", "rear", "left", "right"]:
		var it = Game.p.loadout[sl]
		if it != null: dps += Arms.dps_of(it) * float(ship.get("fire", 1.0)) * (0.4 if sl == "rear" else (side if sl in ["left", "right"] else 1.0))
	return {"dps": maxf(20.0, dps), "tough": tough(ship, Game.p.loadout.shield)}

## How much a ship with this shield (or null) can take.
static func tough(ship: Dictionary, shield) -> float:
	if shield == null: return float(ship.hull)
	var q := Arms.of(shield)
	return float(ship.hull) + float(q.cap) * 1.5 + float(q.regen) * 6.0

## 0 at the start to about 1 with top gear.
static func power() -> float:
	var v := float(DB.item("ships", Game.p.ship).price)
	for sl in Game.SLOTS: v += 0 if sl in ["front", "front2"] else Game.value(Game.p.loadout[sl])
	v += maxi(Game.value(Game.p.loadout.front), Game.value(Game.p.loadout.front2))
	return clampf(log(1.0 + v / 4000.0) / log(1.0 + 600000.0 / 4000.0), 0.0, 1.0)
