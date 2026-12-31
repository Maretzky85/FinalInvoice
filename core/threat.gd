class_name Threat
## How strong the enemies of a flight are, all things considered. Known before takeoff: it needs only the definition of the flight and the pilot in Game.p.
## In the flight it is Mission.threat; enemies, bosses and their guns read it. The Endless Shift goes on from there with every shift (play/jobs/endless_job.gd).
## What single waves have of their own ("hp" of an event) comes on top.
const HELL := 1.25

## {hp, dmg: health and damage; fire: how often they shoot; shot: how hard each shot hits on top of dmg (collisions do not); boss: health of the bosses on top; wage: pay per wreck}
## adapt = false: whoever is coming makes no difference (previews).
static func of(def: Dictionary, adapt := true) -> Dictionary:
	var out: Dictionary = (Game.diff() if not Game.p.is_empty() else Game.DIFF.normal).duplicate()
	var tries := Game.mercy(def)          # each lost try at a story mission makes the next a little easier
	out.dmg = float(out.dmg) * (1.0 - 0.12 * tries)
	out.hp = float(out.hp) * (1.0 - 0.08 * tries)
	for k in def.get("foe", {}): out[k] = float(out[k]) * float(def.foe[k])          # this mission's own strength
	Tuning.apply(out, def)
	out.boss = Tuning.boss(def)
	var tune: Dictionary = def.get("tune", {})          # flights that are made to fit the pilot: rifts, the Founder
	out.dmg = float(out.dmg) * float(tune.get("dmg", 1.0))
	out.wage = float(tune.get("pay", 1.0))
	var fx := Jobs.effects(def)
	out.hp = float(out.hp) * float(fx.get("foe_hp", 1.0))
	out.fire = float(out.fire) * float(fx.get("foe_fire", 1.0))
	var more := Challenge.of(def) if adapt else {}
	if not more.is_empty():
		out.hp = float(out.hp) * more.hp
		out.dmg = float(out.dmg) * more.dmg
		out.wage *= more.pay
	return out

## So many times the enemy shots, each of them weaker by as much (Battery): as much harm in all, in more or fewer pieces. Flying into an enemy hurts as before.
static func crowd() -> float: return HELL if Game.settings.hell else 1.0
