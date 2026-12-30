class_name Customs
## Contraband and what a scan in flight (play/scan.gd) does to it. r.customs: "" nothing happened, dumped, seized, lost (they gave up), shot.
const FINE := 0.4           ## of the value of the goods
const THRILL := 0.2         ## what buyers add when the goods got through a patrol
const GRUDGE := 5           ## what the lawyers think of a cutter that did not come back

static func goods() -> Array: return Game.p.cargo.keys().filter(func(g): return DB.item("goods", g).get("illegal", false))
static func watching() -> bool: return not goods().is_empty() and not Systems.perk("no_police", false)

static func units() -> int:
	var n := 0
	for g in goods(): n += int(Game.p.cargo[g])
	return n

static func value() -> int:
	var v := 0.0
	for g in goods(): v += int(Game.p.cargo[g]) * float(DB.item("goods", g).base)
	return int(v)

## What the patrol did to the hold and to the pilot's name, whether or not he came home afterwards. Called by Settlement while the cargo is still there.
static func settle(r: Dictionary) -> void:
	var how: String = r.customs
	if how == "" or goods().is_empty(): return
	if how == "shot": Corps.add("legal", -GRUDGE)
	if how in ["dumped", "seized"]:
		if how == "seized": r.lines.append(["Customs fine", -mini(int(value() * FINE), int(Game.p.credits) / 4 + 100)])
		r.lines.append(["Goods %s: %d units" % [how, units()], 0])
		for g in goods(): Game.p.cargo.erase(g)
	elif r.win: r.lines.append(["Contraband bonus from the buyer", int(value() * THRILL)])
