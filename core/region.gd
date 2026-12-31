class_name Region
## The strength of the four regions in one table. Everything that scales with the place (pay, health, loot) reads it here.
const TABLE := {
	"earth": {"expect": 0.18, "pay": 1100, "dps": 55.0, "tough": 150.0, "wage": 1.0, "unit": 250, "shot": 6.0, "scenery": 1.0, "scaled": 1.0, "guest": 1.0, "case": 1.6, "tier": 2.0, "rift": 1.7, "rival": "rival_chip", "loan": ["side_drone", 3]},
	"moon": {"expect": 0.42, "pay": 2800, "dps": 140.0, "tough": 210.0, "wage": 2.7, "unit": 600, "shot": 9.0, "scenery": 2.0, "scaled": 3.7, "guest": 2.6, "case": 2.5, "tier": 2.0, "rift": 1.1, "rival": "rival_vivian", "loan": ["side_missile", 3]},
	"mars": {"expect": 0.65, "pay": 5500, "dps": 300.0, "tough": 340.0, "wage": 4.6, "unit": 1400, "shot": 13.0, "scenery": 3.0, "scaled": 6.0, "guest": 5.0, "case": 3.3, "tier": 3.0, "rift": 1.1, "rival": "rival_gus", "loan": ["side_gatling", 4]},
	"ledger": {"expect": 0.85, "pay": 11000, "dps": 600.0, "tough": 420.0, "wage": 9.0, "unit": 2800, "shot": 17.0, "scenery": 4.5, "scaled": 14.0, "guest": 10.0, "case": 4.0, "tier": 4.0, "rift": 1.25, "rival": "rival_copy", "loan": ["side_rocket", 5]}}
## expect: Pilot.power() it is balanced for. pay: fee of a job. dps, tough: what a pilot there has, see Pilot.strength().
## wage: pay per wreck compared to Earth. unit: money in encounters. shot: damage of a small bullet. scenery: health of buildings.
## scaled: health of enemies marked "scaled" (their data has Earth numbers); guest: the same for surprises.
## case, tier: how good parts in briefcases and rewards are. rift: fee of a rift compared to a job.
## rival: boss id of the duel. loan: sidekick lent by the union.

## The regions as the story goes through them.
const ORDER := ["earth", "moon", "mars", "ledger"]

static func of(id: String) -> Dictionary: return TABLE.get(id, TABLE.earth)
