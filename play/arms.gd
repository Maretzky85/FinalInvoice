class_name Arms
## Weapon and gear numbers per level.
## Merged stats of a part at a level: base fields + the overrides of levels 1..lvl.
static func stats(id: String, lvl: int) -> Dictionary:
	var b: Dictionary = DB.part(id)
	var s := b.duplicate()
	var ls: Array = b.get("levels", [])
	for i in mini(lvl, ls.size()): s.merge(ls[i], true)
	return s

## Damage per second if everything hits one target.
static func dps(id: String, lvl: int) -> float:
	var s := stats(id, lvl)
	if not s.has("dmg") or s.slot == "special": return 0.0
	var m := 0.0
	for sh in s.get("shots", [[0, 0, 1]]): m += float(sh[2]) if sh.size() > 2 else 1.0
	if s.kind == "orbit": m *= 0.2      # a blade touches a target only part of its circle
	return float(s.dmg) * float(s.rate) * m

static func drain(id: String, lvl: int) -> float:
	var s := stats(id, lvl)
	return 0.0 if s.get("slot") == "special" else float(s.get("energy", 0)) * float(s.get("rate", 0))
