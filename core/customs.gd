class_name Customs
## Contraband, the smuggling job, and what a scan in flight (play/scan.gd) does to it. r.customs: "" nothing happened, dumped, seized, lost (they gave up), shot.
const FINE := 0.4           ## of the value of the goods, or of the fee for the box
const THRILL := 0.2         ## what buyers add when the goods got through a patrol
const GRUDGE := 5           ## what the lawyers think of a cutter that did not come back

## Is there something to find on this flight? The box of a smuggling job, or illegal goods in the pilot's own hold.
static func watching(def := {}) -> bool: return smuggling(def) or not Cargo.illegal().is_empty() and not Systems.house_rule("no_police", false)

static func smuggling(def: Dictionary) -> bool: return def.get("kind", "") == "smuggle"

static func units() -> int:
	var n := 0
	for g in Cargo.illegal(): n += Cargo.have(g)
	return n

static func value() -> int:
	var v := 0.0
	for g in Cargo.illegal(): v += Cargo.have(g) * float(DB.item("goods", g).base)
	return int(v)

## A smuggling job is done when the box got through: no box, no fee. Called by Settlement before the fee.
static func judge(def: Dictionary, r: Dictionary) -> void:
	if not r.win or not smuggling(def): return
	r.fee = 0.0 if r.customs in ["dumped", "seized"] else 1.0
	r.job = ["The box", {"dumped": "OVERBOARD", "seized": "SEIZED"}.get(r.customs, "DELIVERED")]

## What the patrol did to the hold and to the pilot's name, whether or not he came home afterwards. Called by Settlement while the cargo is still there.
static func settle(def: Dictionary, r: Dictionary) -> void:
	var how: String = r.customs
	if how == "" or not smuggling(def) and Cargo.illegal().is_empty(): return
	if how == "shot": Companies.add("legal", -GRUDGE)
	if how in ["dumped", "seized"]:
		var box := Jobs.base_fee(def) if smuggling(def) else 0
		if how == "seized": r.lines.append(["Customs fine", -mini(int((value() + box) * FINE), int(Game.p.credits) / 4 + 100)])
		if units() > 0: r.lines.append(["Goods %s: %d units" % [how, units()], 0])
		for g in Cargo.illegal(): Cargo.remove(g, Cargo.have(g))
	elif r.win and value() > 0: r.lines.append(["Contraband bonus from the buyer", int(value() * THRILL)])
