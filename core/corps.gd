class_name Corps
## Four rival clients (data/corps) with a reputation of -100..100 in Game.p.flags.rep. Stations belong to one of them ("corp" in data/locations).
## Good standing: smaller cut on sales, cheaper parts, tips on contracts, fewer ambushes, one perk each. Bad standing: the opposite.
const PERK_AT := 50
const ANGRY := -30
const GIFT := 8              ## opinion a gift buys
const NAMES := [[-60, "WANTED"], [-30, "DISLIKED"], [-9, "FROWNED UPON"], [10, "UNKNOWN"], [25, "TOLERATED"], [50, "TRUSTED"], [80, "PARTNER"], [101, "FAMILY"]]

static func rep(id: String) -> int:
	return int(Game.p.get("flags", {}).get("rep", {}).get(id, 0))

static func add(id: String, n: int) -> int:
	if not DB.has("corps", id) or n == 0: return 0
	if not Game.p.flags.has("rep"): Game.p.flags.rep = {}
	var was := rep(id)
	Game.p.flags.rep[id] = clampi(was + n, -100, 100)
	return rep(id) - was

static func standing(id: String) -> String:
	for n in NAMES:
		if rep(id) < n[0]: return n[1]
	return "FAMILY"

static func owner(loc := "") -> String:
	return DB.item("locations", loc if loc != "" else Game.p.loc).get("corp", "")

static func rival(id: String) -> String: return DB.item("corps", id).get("rival", "") if id != "" else ""

static func perk(id: String) -> bool: return rep(id) >= PERK_AT

# ---------- contracts ----------
## Who pays for this contract: "" for story missions and ambushes. Half of the work comes from the owner of the station.
static func client_for(c: Dictionary) -> String:
	if c.has("client"): return c.client
	if c.get("story", false) or c.get("kind", "") == "ambush" or not c.has("kind"): return ""
	var h := absi(hash("client" + str(c.id)))
	if h % 2 == 0 and not Game.p.is_empty(): return owner()
	var all := DB.all("corps")
	return all[(h / 2) % all.size()].id

## What the contract does to your name: {client, rival, gain, loss}.
static func stakes(c: Dictionary) -> Dictionary:
	var id := client_for(c)
	if id == "": return {}
	var g := 5 + int(c.get("danger", 2))
	return {"client": id, "rival": rival(id), "gain": g, "loss": g / 2}

## Extra share of the fee a friendly client adds: up to 15%.
static func tip_share(id: String) -> float: return clampf(rep(id), 0, 100) * 0.0015 if id != "" else 0.0

## Called by Game.finish_mission before the sum: moves reputations and adds invoice lines. r.lines = [[text, amount], ...]; r.rep = {corp: change}.
static func on_mission(def: Dictionary, r: Dictionary) -> void:
	var lines: Array = r.get("lines", [])
	r.rep = {}
	var s := stakes(def)
	if not s.is_empty():
		if r.win and float(r.get("fee", 1.0)) >= 0.5:      # a job done badly is no favour
			var tip := int(float(def.get("reward", 0)) * float(Game.diff().pay) * tip_share(s.client))
			if tip > 0: lines.append([DB.item("corps", s.client).tip, tip])
			r.rep[s.client] = add(s.client, s.gain)
			r.rep[s.rival] = add(s.rival, -s.loss)
		else: r.rep[s.client] = add(s.client, -3)
	if not r.win and perk("grave"):
		var bill := 0
		for l in lines: bill += mini(0, int(l[1]))
		if bill < 0: lines.append(["Grave & Sons loyalty coffin", -bill])

## Selling contraband: noticed once per day.
static func smuggled() -> void:
	if Systems.perk("no_police", false): return
	var f: Dictionary = Game.p.flags
	if int(f.get("smuggle_day", -1)) == int(Game.p.day): return
	f.smuggle_day = int(Game.p.day)
	add("legal", -4)
	add("wellness", 3)

# ---------- prices, ambushes, gifts ----------
## Price factor for new parts at a station: 0.9 for friends, 1.1 for enemies.
static func part_factor(loc := "") -> float:
	return 1.0 - 0.1 * clampf(rep(owner(loc)) / 80.0, -1.0, 1.0)

## One line for the outfitter, "" when prices are normal.
static func discount_note() -> String:
	var k := int(round((1.0 - part_factor()) * 100.0))
	if absi(k) < 1: return ""
	var n: String = str(DB.item("corps", owner()).short).capitalize()
	return "%s friends pay %d%% less. Full refund of what you paid." % [n, k] if k > 0 else "%s adds %d%% for people like you." % [n, -k]

static func ambush_risk(risk: float, to: String) -> float:
	var r := rep(owner(to))
	if r <= ANGRY: risk += 0.12
	elif r >= 25: risk *= 0.75
	if perk("legal"): risk *= 0.5
	return clampf(risk, 0.0, 0.7)

static func gift_cost(id: String) -> int:
	return int(Encounters.unit(best_region()) * (1.6 + maxf(0.0, rep(id)) * 0.04) / 10.0) * 10

static func gift(id: String) -> int:
	if int(Game.p.credits) < gift_cost(id) or rep(id) >= 40: return 0        # friendship above that has to be earned
	var cost := gift_cost(id)
	var n := add(id, GIFT)
	Game.pay(-cost, "gift for %s, opinion +%d" % [str(DB.item("corps", id).name).capitalize(), n])
	return n

static func best_region() -> String:
	var out := "earth"
	for r in DB.all("regions"):
		if r.id in Game.p.regions: out = r.id
	return out
