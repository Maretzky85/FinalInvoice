class_name Arms
## Weapon and gear numbers per level.
## Merged stats of a part at a level: base fields + the overrides of levels 1..lvl.
static func stats(id: String, lvl: int) -> Dictionary:
	var b: Dictionary = DB.part(id)
	var s := b.duplicate()
	var ls: Array = b.get("levels", [])
	for i in mini(lvl, ls.size()): s.merge(ls[i], true)
	if s.has("mag"): s.energy = 0.0        # magazines instead of generator power
	return s

## Damage type: energy (shields x1.5, armour x0.75), kinetic (shields x0.5, armour x1.25, magazine), explosive (even), ion (shields x3, everything else x0.6). See Enemy.hurt.
static func cls(s: Dictionary) -> String:
	if s.has("adapter"): return str(cls_raw(s)) + ("+" if cls_raw(s) in ["energy", "kinetic"] else "")
	return cls_raw(s)

static func cls_raw(s: Dictionary) -> String:
	if s.has("class"): return s.class
	return {"orbit": "kinetic", "homing": "explosive", "mine": "explosive", "bomb": ""}.get(s.get("kind", ""), "energy")

## Share of the time a gun with a magazine really fires.
static func uptime(s: Dictionary) -> float:
	if not s.has("mag"): return 1.0
	var t := float(s.mag) / float(s.rate)
	return t / (t + float(s.reload))

## Stats of an owned part {id, lvl, clause}: clauses are riders on found parts (data/clauses): mul and add per field.
static func of(part: Dictionary) -> Dictionary:
	var s := stats(part.id, int(part.lvl))
	if part.get("clause", "") != "": _apply(s, DB.item("clauses", part.clause))
	for t in part.get("mods", {}):
		if int(t) <= int(part.lvl) and DB.has("mods", part.mods[t]): _apply(s, DB.item("mods", part.mods[t]))
	Rarity.strengthen(s, part)
	return s

static func _apply(s: Dictionary, c: Dictionary) -> void:
	for k in c.get("mul", {}):
		if s.has(k): s[k] = float(s[k]) * float(c.mul[k])
	for k in c.get("add", {}): s[k] = float(s.get(k, 0)) + float(c.add[k])
	for k in c.get("set", {}): s[k] = c.set[k]

## The three modifications offered for a weapon at level 3, 5 or 7. Always the same three for the same gun.
const TIERS := [3, 5, 7]
static func mods_for(id: String, tier: int) -> Array:
	var b := stats(id, 1)
	if not b.has("kind") or b.slot in ["special", "missile"]: return []
	var kl := cls(b)
	var a := DB.all("mods").filter(func(q):
		if int(q.tier) != tier or (q.has("kinds") and not b.kind in q.kinds) or (q.has("classes") and not kl in q.classes): return false
		if q.has("mag") and q.mag != b.has("mag"): return false
		return not (q.id == "ricochet" and b.get("return", false)) and not (q.id in ["ricochet", "fork"] and b.has({"ricochet": "bounce", "fork": "split"}[q.id])))
	a.sort_custom(func(x, y): return hash(id + x.id) < hash(id + y.id))
	return a.slice(0, 3)

## Tiers that are open on this part but have no modification yet.
static func open_mods(part) -> Array:
	if part == null: return []
	return TIERS.filter(func(t): return int(part.lvl) >= t and not part.get("mods", {}).has(str(t)) and not mods_for(part.id, t).is_empty())

static func title(part: Dictionary) -> String:
	var n: String = DB.part(part.id).name
	return n if part.get("clause", "") == "" else "%s %s" % [DB.item("clauses", part.clause).name, n]

## Clauses that may go on a part.
static func clauses_for(id: String) -> Array:
	var b: Dictionary = DB.part(id)
	return DB.all("clauses").filter(func(c):
		if b.slot in ["shield", "generator"]: return b.slot in c.get("slots", [])
		return not c.has("slots") and not b.slot in ["special", "missile"] and (not c.has("kinds") or b.kind in c.kinds) and not (c.id == "elastic" and b.get("return", false)))

## A random found part up to a tier: the loot in briefcases. luck 0..1 makes better ones likelier.
static func roll(tier: float, luck := 0.0) -> Dictionary:
	var pool: Array = (DB.all("weapons") + DB.all("gear")).filter(func(w):
		return not w.get("unique", false) and not w.has("only_at") and not w.slot in ["special", "missile"] and float(w.get("tier", 1)) <= tier and float(w.get("tier", 1)) >= tier - 1.0 and w.id not in ["pulse", "shield_1", "gen_1"])
	var w: Dictionary = pool.pick_random()
	var cs := clauses_for(w.id).filter(func(c): return not c.get("rare", false) or randf() < 0.3)
	var rare := Rarity.roll(luck)
	return {"id": w.id, "lvl": randi_range(1, 3), "clause": cs.pick_random().id if rare > 0 and not cs.is_empty() else "", "found": true, "rare": rare}

## Damage per second if everything hits one target.
static func dps(id: String, lvl: int) -> float: return dps_of({"id": id, "lvl": lvl})

static func dps_of(part: Dictionary) -> float:
	var s := of(part)
	if not s.has("dmg") or s.slot in ["special", "missile"]: return 0.0
	var m := 0.0
	for sh in s.get("shots", [[0, 0, 1]]): m += float(sh[2]) if sh.size() > 2 else 1.0
	if s.kind == "orbit": m *= 0.2      # a blade touches a target only part of its circle
	return float(s.dmg) * float(s.rate) * m * uptime(s) * (1.0 + 2.0 * float(s.get("crit", 0))) * (1.0 + float(s.get("again", 0)))

static func drain(id: String, lvl: int) -> float: return drain_of({"id": id, "lvl": lvl})

static func drain_of(part: Dictionary) -> float:
	var s := of(part)
	return 0.0 if s.get("slot") in ["special", "missile"] else float(s.get("energy", 0)) * float(s.get("rate", 0))
