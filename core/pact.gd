class_name Pact
## The small print a pilot adds to a job of their own free will: every line makes the flight harder, pays its share of the fee,
## and together they decide how good the extra part at the end is. State: Game.p.flags.pact = {job, ids}, for one job at a time.
const MOST := 3
const FROM := 3                     ## flights before the offer appears
const STEPS := [0.0, 0.6, 1.1]      ## trouble needed for a green, blue, purple part
const ORANGE := 1.8                 ## from here on it is orange every third time

static func offered(job: Dictionary) -> bool:
	return int(Game.p.stats.missions) >= FROM and not job.get("kind", "") in ["overtime", "founder", "sealed", "bounty", "newyear"]

static func mine(job: Dictionary) -> Array:
	var f: Dictionary = Game.p.flags.get("pact", {})
	return f.ids if f.get("job", "") == job.id else []

static func choices(job: Dictionary) -> Array:
	return DB.all("riders").filter(func(r): return not job.get("kind", "") in r.get("not_in", []) and not r.id in job.get("riders", []))

## The line this one cannot stand next to, or {}.
static func clash(job: Dictionary, id: String) -> Dictionary:
	for q in job.get("riders", []) + mine(job):
		if q != id and (q in DB.item("riders", id).get("not", []) or id in DB.item("riders", q).get("not", [])): return DB.item("riders", q)
	return {}

## Writes a line in or strikes it out. False if it does not fit.
static func toggle(job: Dictionary, id: String) -> bool:
	var ids := mine(job).duplicate()
	if id in ids: ids.erase(id)
	elif ids.size() >= MOST or not clash(job, id).is_empty(): return false
	else: ids.append(id)
	if ids.is_empty(): Game.p.flags.erase("pact")
	else: Game.p.flags.pact = {"job": job.id, "ids": ids}
	return true

static func trouble(ids: Array) -> float:
	var k := 0.0
	for id in ids: k += float(DB.item("riders", id).get("pay", 0))
	return k

## The least the extra part will be: 1 green, 2 blue, 3 purple; 0 = no part.
static func grade(ids: Array) -> int:
	if ids.is_empty(): return 0
	var k := trouble(ids) + 0.001
	return STEPS.filter(func(s): return k >= s).size()

## The job as it will be flown.
static func sign_job(job: Dictionary) -> Dictionary:
	if not offered(job) or mine(job).is_empty(): return job
	var d := job.duplicate(true)
	d.own = mine(job).duplicate()
	d.riders = job.get("riders", []) + d.own
	return d

static func _tier(def: Dictionary) -> float: return 4.0 if Game.year() > 0 else Region.of(def.get("loot_region", def.region)).tier

static func may_be_orange(def: Dictionary) -> bool: return Arms.legends_at(_tier(def))

## After a job that was won with at least half the fee: the part. A lost one keeps its small print for the next try.
static func settle(def: Dictionary, r: Dictionary) -> void:
	if not r.win or not def.has("own"): return
	Game.p.flags.erase("pact")
	if float(r.get("fee", 1.0)) < 0.5: return
	var tier := _tier(def)
	var orange := may_be_orange(def) and trouble(def.own) + 0.001 >= ORANGE and randf() < 0.34
	r.own_part = Arms.legend(tier) if orange else Arms.improve(Arms.roll(tier, 0.3), grade(def.own))
	if not r.has("loot"): r.loot = []
	r.loot.append(r.own_part)
