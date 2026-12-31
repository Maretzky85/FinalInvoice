class_name Customs
## Contraband and what a scan in flight (play/scan.gd) does to it. r.customs: "" nothing happened, dumped, seized, lost (they gave up), shot.
const FINE := 0.4           ## of the value of the goods
const THRILL := 0.2         ## what buyers add when the goods got through a patrol
const GRUDGE := 5           ## what the lawyers think of a cutter that did not come back

static func watching() -> bool: return not Cargo.illegal().is_empty() and not Systems.house_rule("no_police", false)

static func units() -> int:
	var n := 0
	for g in Cargo.illegal(): n += Cargo.have(g)
	return n

static func value() -> int:
	var v := 0.0
	for g in Cargo.illegal(): v += Cargo.have(g) * float(DB.item("goods", g).base)
	return int(v)

## What the patrol did to the hold and to the pilot's name, whether or not he came home afterwards. Called by Settlement while the cargo is still there.
static func settle(r: Dictionary) -> void:
	var how: String = r.customs
	if how == "" or Cargo.illegal().is_empty(): return
	if how == "shot": Companies.add("legal", -GRUDGE)
	if how in ["dumped", "seized"]:
		if how == "seized": r.lines.append(["Customs fine", -mini(int(value() * FINE), int(Game.p.credits) / 4 + 100)])
		r.lines.append(["Goods %s: %d units" % [how, units()], 0])
		for g in Cargo.illegal(): Cargo.remove(g, Cargo.have(g))
	elif r.win: r.lines.append(["Contraband bonus from the buyer", int(value() * THRILL)])
