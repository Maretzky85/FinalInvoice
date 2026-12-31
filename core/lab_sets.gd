class_name LabSets
## Ready-made loadouts of the test lab, by style. The ship stays; places it does not have stay empty.
const SETS := [
	{"name": "CLOSE RANGE", "sub": "A torch, a shotgun and saws. Go and hug them.", "parts": {"front": "flame", "front2": "scatter", "rear": "rear_flak", "left": "side_saw", "right": "side_saw", "missile": "ms_dumb", "special": "sp_umbrella", "shield": "shield_5", "generator": "gen_5"}},
	{"name": "BULLETS", "sub": "Magazines, tracers, noise.", "parts": {"front": "vulcan", "front2": "autocannon", "rear": "rear_flank", "left": "side_gatling", "right": "side_gatling", "missile": "ms_cluster", "special": "sp_bomb", "shield": "shield_3", "generator": "gen_3"}},
	{"name": "BEAMS AND LIGHTNING", "sub": "Goes through everybody. Hungry for energy.", "parts": {"front": "beam", "front2": "lightning", "rear": "rear_halo", "left": "side_lance", "right": "side_tesla", "missile": "ms_heat", "special": "sp_beam", "shield": "shield_4", "generator": "gen_5"}},
	{"name": "MISSILES", "sub": "Everything finds its own way.", "parts": {"front": "loot_mars", "front2": "odd_plane", "rear": "rear_swarm", "left": "side_missile", "right": "side_missile", "missile": "ms_swarm", "special": "sp_salvo", "shield": "shield_4", "generator": "gen_5"}},
	{"name": "SLOW AND HEAVY", "sub": "Few shots. Each one is remembered.", "parts": {"front": "rail", "front2": "plasma", "rear": "rear_flak", "left": "side_rocket", "right": "side_rocket", "missile": "ms_torp", "special": "sp_hole", "shield": "shield_3", "generator": "gen_4"}},
	{"name": "SHIELD BREAKERS", "sub": "Ion and energy, against everything that glows.", "parts": {"front": "ion", "front2": "wave", "rear": "rear_halo", "left": "side_tesla", "right": "side_tesla", "missile": "ms_emp", "special": "sp_emp", "shield": "shield_4", "generator": "gen_5"}},
	{"name": "THE ODD ONES", "sub": "Discos, heads and bananas.", "parts": {"front": "odd_disco", "front2": "odd_head", "rear": "odd_banana", "left": "odd_yoyo", "right": "odd_help", "missile": "ms_board", "special": "sp_umbrella", "shield": "shield_4", "generator": "gen_5"}},
	{"name": "ALL LEGENDS", "sub": "What nobody finds in one career.", "parts": {"front": "leg_hasta", "front2": "leg_bill", "rear": "leg_corner", "left": "leg_wax", "right": "leg_wax", "missile": "ms_board", "special": "sp_hole", "shield": "leg_audit", "generator": "leg_giga"}}]

## At the level the ship is at.
static func wear(parts: Dictionary) -> void:
	Dev.rules.now.level = Dev.level()
	for sl in Loadout.SLOTS: Game.p.loadout[sl] = Dev.part(parts[sl]) if parts.has(sl) and Loadout.has_slot(sl) else null

## The ship carries exactly this set, at any level.
static func worn(parts: Dictionary) -> bool:
	return Loadout.SLOTS.all(func(sl): return not Loadout.has_slot(sl) or (Game.p.loadout[sl].id if Game.p.loadout[sl] != null else "") == parts.get(sl, ""))

## Something in every place, never two main guns of one kind; the generator is a good one, or most of it would not fire.
static func surprise() -> void:
	var got := {}
	for sl in Loadout.SLOTS:
		var all := Catalogue.parts(Loadout.kind(sl)).filter(func(w): return not w.id in [got.get("front"), Game.p.loadout[sl].id if Game.p.loadout[sl] != null else ""])
		if sl == "generator": all = all.filter(func(w): return int(w.get("tier", 1)) >= 3)
		got[sl] = all.pick_random().id
	wear(got)
