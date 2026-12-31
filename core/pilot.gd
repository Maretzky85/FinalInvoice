class_name Pilot
## How strong the pilot in Game.p is. Two measures, and they differ: a lucky find can shoot like the next planet and cost nothing.
## strength(): what they can really do. For enemies that have to match the pilot. power(): what the gear is worth. For the size of jobs and ambushes on offer.
## The sidekick boost counts since 2026-12-31. TO CHECK by flying: docs/agents/pilot-strength.md
## Only one main gun fires at a time, so of front and front2 the better one counts.

## {dps: damage per second, tough: how much they can take}. A rear gun counts less: it rarely hits what is in front.
static func strength() -> Dictionary:
	var ship: Dictionary = DB.item("ships", Game.p.ship)
	var dps := 0.0
	for g in _guns(ship, {}): dps += g.dps * (0.4 if g.sl == "rear" else 1.0)
	return {"dps": maxf(20.0, dps), "tough": tough(ship, Game.p.loadout.shield)}

## What the menus show, everything in full: {power, store: of the generator; draw: energy the guns use; dps}.
## For the loadout as it is, or with changes: swap = {slot: part or null}, or on another ship.
static func budget(swap := {}, ship_id := "") -> Dictionary:
	var ship: Dictionary = DB.item("ships", ship_id if ship_id != "" else Game.p.ship)
	var out := {"power": 0.0, "draw": 0.0, "dps": 0.0, "store": 0.0}
	var gen = swap.get("generator", Game.p.loadout.generator)
	if gen != null:
		out.power = float(Arms.of(gen).get("power", 0)) * float(ship.get("energy", 1.0))
		out.store = float(Arms.of(gen).get("store", 0))
	for g in _guns(ship, swap):
		out.dps += g.dps
		out.draw += g.draw
	return out

## The guns that fire at the same time, with what ship and talents make of them: [{sl, dps, draw}]. The only place that adds up a loadout.
static func _guns(ship: Dictionary, swap: Dictionary) -> Array:
	var out := []
	for sl in ["front", "front2", "rear", "left", "right"]:
		var it = swap.get(sl, Game.p.loadout[sl])
		if it == null or not Loadout.has_slot(sl, ship.id): continue
		var k := float(ship.get("fire", 1.0)) * (Module.DRONE_BOOST if sl in ["left", "right"] and Module.has("drone_boost", ship) else 1.0)
		var g := {"sl": sl, "dps": Arms.dps_of(it) * k, "draw": Arms.drain_of(it) * k}
		if sl == "front2" and not out.is_empty():          # one main gun at a time: the stronger one
			if g.dps > out[0].dps: out[0] = g
		else: out.append(g)
	return out

## How much a ship with this shield (or null) can take.
static func tough(ship: Dictionary, shield) -> float:
	if shield == null: return float(ship.hull)
	var q := Arms.of(shield)
	return float(ship.hull) + float(q.cap) * 1.5 + float(q.regen) * 6.0

## 0 at the start to about 1 with top gear.
static func power() -> float:
	var v := float(DB.item("ships", Game.p.ship).price)
	for sl in Loadout.SLOTS: v += 0 if sl in ["front", "front2"] else Loadout.value(Game.p.loadout[sl])
	v += maxi(Loadout.value(Game.p.loadout.front), Loadout.value(Game.p.loadout.front2))
	return clampf(log(1.0 + v / 4000.0) / log(1.0 + 600000.0 / 4000.0), 0.0, 1.0)
