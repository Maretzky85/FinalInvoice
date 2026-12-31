class_name Loadout
## The pilot's ship, the parts fitted to it and the stash: what fits where, buying, selling, upgrading, changing ships. State: Game.p.ship, ships, loadout, stash, sold.
## A part: {id, lvl} and, if they apply, clause, mods {gun level: id}, found, lvl0 (the level it was found at), flown (the level it last took off with), off (discount it was bought with), junk.
## Refunds: everything you paid while the part has not flown, LATE of it afterwards. Trying is free, changing your mind after a story mission is not.
## Finds bring scrap value at any time, only the levels bought for them count as paid. Money that comes back is no income.
## Functions that change something return false if it cannot be done, and tell the screens (Game.changed).
const SLOTS := ["front", "front2", "rear", "left", "right", "missile", "special", "shield", "generator"]
const NEEDED := ["front", "shield", "generator"]
const MAX_LEVEL := 7
const LATE := 0.7

# ---------- parts: weapons and gear ----------
## Which part slot-kind goes in a loadout slot: weapons have slot front/rear/side/special, gear has shield/generator.
static func fits(id: String, sl: String) -> bool:
	return DB.part(id).slot == kind(sl)

static func has_slot(sl: String, ship := "") -> bool:
	var s: Dictionary = DB.item("ships", ship if ship != "" else Game.p.ship)
	return not ("front" if sl == "front2" else sl) in s.get("no_slots", [])

## The kind of part that goes there.
static func kind(sl: String) -> String: return {"front2": "front", "left": "side", "right": "side"}.get(sl, sl)

## Nobody flies without these.
static func needed(sl: String) -> bool: return sl in NEEDED

## Cost of going from lvl to lvl + 1.
static func upgrade_cost(id: String, lvl: int) -> int:
	return int(round(float(DB.part(id).price) * 0.35 * lvl / 10.0) * 10)

static func max_level(id: String) -> int:
	return mini(MAX_LEVEL, DB.part(id).levels.size()) if DB.part(id).has("levels") else 1

## Price of a new part here: friends of the station's owner pay less, enemies more.
static func part_price(id: String) -> int:
	return int(round(float(DB.part(id).price) * Companies.part_factor() / 10.0)) * 10

static func buy_part(id: String, sl: String) -> bool:
	var price := part_price(id)
	if int(Game.p.credits) < price or not fits(id, sl) or not has_slot(sl): return false
	Game.book(-price, str(DB.part(id).name))
	if Game.p.loadout[sl] != null: Game.p.stash.append(Game.p.loadout[sl])
	Game.p.loadout[sl] = {"id": id, "lvl": 1}
	if price != int(DB.part(id).price): Game.p.loadout[sl].off = int(DB.part(id).price) - price
	Game.changed.emit()
	return true

static func upgrade(sl: String) -> bool: return Game.p.loadout[sl] != null and set_level(sl, int(Game.p.loadout[sl].lvl) + 1)
static func downgrade(sl: String) -> bool: return Game.p.loadout[sl] != null and set_level(sl, int(Game.p.loadout[sl].lvl) - 1)

## Buys levels or gives them back, all in one deal.
static func set_level(sl: String, to: int) -> bool:
	var it = Game.p.loadout[sl]
	if it == null or to == int(it.lvl) or to < lowest(it) or to > max_level(it.id): return false
	var money := deal(it, to)
	if int(Game.p.credits) + money < 0: return false
	var up := to > int(it.lvl)
	it.lvl = to
	if used(it): it.flown = mini(int(it.flown), to)      # a level bought again is new again
	Game.book(money, "%s, %s level %d" % [DB.part(it.id).name, "now" if up else "back to", to], false)
	Game.changed.emit()
	return true

## Modifications: one free choice at gun levels 3, 5 and 7, changeable at any outfitter.
static func set_mod(sl: String, tier: int, id: String) -> bool:
	var it = Game.p.loadout[sl]
	if it == null or int(it.lvl) < tier or not Arms.mods_for(it.id, tier).any(func(q): return q.id == id): return false
	if not it.has("mods"): it.mods = {}
	it.mods[str(tier)] = id
	Game.changed.emit()
	return true

## Slots of this ship that take the part, empty ones first.
static func homes(part) -> Array:
	if part == null: return []
	var a := SLOTS.filter(func(sl): return has_slot(sl) and fits(part.id, sl))
	return a.filter(func(sl): return Game.p.loadout[sl] == null) + a.filter(func(sl): return Game.p.loadout[sl] != null)

static func equip_from_stash(i: int, sl: String) -> bool:
	var it = Game.p.stash[i]
	if not fits(it.id, sl) or not has_slot(sl): return false
	Game.p.stash.remove_at(i)
	it.erase("junk")
	if Game.p.loadout[sl] != null: Game.p.stash.append(Game.p.loadout[sl])
	Game.p.loadout[sl] = it
	Game.changed.emit()
	return true

static func unequip(sl: String) -> bool:
	if Game.p.loadout[sl] == null or needed(sl): return false
	Game.p.stash.append(Game.p.loadout[sl])
	Game.p.loadout[sl] = null
	Game.changed.emit()
	return true

static func sell_stash(i: int) -> void: sell_parts([Game.p.stash[i]])

## Sells stored parts in one deal. Until takeoff they can be bought back for the same money.
static func sell_parts(parts: Array) -> void:
	var total := 0
	if not Game.p.has("sold"): Game.p.sold = []
	for it in parts:
		var v := value(it)
		Game.p.stash.remove_at(Game.p.stash.find_custom(func(q): return is_same(q, it)))
		it.erase("junk")
		Game.p.sold.push_front({"part": it, "paid": v})
		total += v
	Game.book(total, "%s, sold" % DB.part(parts[0].id).name if parts.size() == 1 else "%d parts, sold" % parts.size(), false)
	Game.changed.emit()

static func buy_back(i: int) -> bool:
	var sold: Dictionary = Game.p.sold[i]
	if int(Game.p.credits) < int(sold.paid): return false
	Game.p.sold.remove_at(i)
	Game.p.stash.append(sold.part)
	Game.book(-int(sold.paid), "%s, bought back" % DB.part(sold.part.id).name)
	Game.changed.emit()
	return true

static func junk() -> Array: return Game.p.stash.filter(func(q): return q.get("junk", false))

static func mark_junk(i: int) -> void:
	if not Game.p.stash[i].erase("junk"): Game.p.stash[i].junk = true
	Game.changed.emit()

## part: {id, lvl, clause, found}. lvl0 = level it was found at: only upgrades above it are refunded.
static func give_part(part: Dictionary) -> void:
	var q := part.duplicate()
	if q.get("found", false): q.lvl0 = int(q.lvl)
	Game.p.stash.append(q)
	Game.changed.emit()

## Parts on sale here: tier within the station's tech level, not "unique".
static func stock(sl: String, station := "") -> Array:
	var l: Dictionary = DB.item("stations", station if station != "" else Game.p.station)
	return Shelf.today((DB.all("weapons") + DB.all("gear")).filter(func(w): return w.slot == kind(sl) and sold_at(w, l)), l.id)

static func sold_at(w: Dictionary, l: Dictionary) -> bool:
	if w.get("unique", false) or w.get("legend", false) or float(w.get("tier", 1)) > float(l.tech): return false
	return not w.has("only_at") or l.id in w.only_at

# ---------- ships ----------
static func ship_stock(station := "") -> Array:
	var l: Dictionary = DB.item("stations", station if station != "" else Game.p.station)
	return DB.all("ships").filter(func(s): return float(s.get("tier", 1)) <= float(l.tech) or s.id in Game.p.ships)

## Ships are kept once bought; switching is free in any hangar. Parts that do not fit move to the stash.
static func buy_ship(id: String) -> bool:
	if id in Game.p.ships: return use_ship(id)
	var price := int(DB.item("ships", id).price)
	if int(Game.p.credits) < price: return false
	Game.book(-price, "%s, a ship" % DB.item("ships", id).name)
	Game.p.ships.append(id)
	if not use_ship(id): Game.changed.emit()          # bought, but the cargo does not fit
	return true

static func use_ship(id: String) -> bool:
	if not id in Game.p.ships or Game.cargo_used() > int(DB.item("ships", id).cargo): return false
	Game.p.ship = id
	for sl in SLOTS:
		if Game.p.loadout[sl] != null and not has_slot(sl):
			Game.p.stash.append(Game.p.loadout[sl])
			Game.p.loadout[sl] = null
	for sl in NEEDED:    # never leave a hangar without the essentials
		if Game.p.loadout[sl] != null or not has_slot(sl): continue
		var best := -1
		for i in Game.p.stash.size():
			if fits(Game.p.stash[i].id, sl) and (best < 0 or value(Game.p.stash[i]) > value(Game.p.stash[best])): best = i
		if best >= 0: Game.p.loadout[sl] = Game.p.stash.pop_at(best)
	Game.changed.emit()
	return true

# ---------- what a part is worth ----------
## Every part aboard has now been used, and nobody waits at the counter with what was sold.
static func takeoff() -> void:
	for part in Game.p.loadout.values() + Game.p.stash: if part != null: part.flown = int(part.lvl)
	Game.p.erase("sold")

static func used(part: Dictionary) -> bool: return part.has("flown")

static func _base(part: Dictionary) -> int:
	var b := DB.part(part.id)
	if b.get("unique", false): return 0                           # boss loot was free
	if part.get("found", false): return int(int(b.price) * float(Rarity.info(part).scrap))
	return int(round((int(b.price) - int(part.get("off", 0))) * (LATE if used(part) else 1.0)))      # off = bought with a discount

## The money for giving back level l.
static func refund(part: Dictionary, l: int) -> int:
	return int(round(upgrade_cost(part.id, l - 1) * (LATE if l <= int(part.get("flown", 0)) else 1.0)))

static func lowest(part: Dictionary) -> int: return int(part.get("lvl0", 1))

static func value(part) -> int:
	return 0 if part == null else _base(part) + _levels(part, lowest(part))

## The money for going down to this level.
static func _levels(part: Dictionary, to: int) -> int:
	var v := 0
	for l in range(to + 1, int(part.lvl) + 1): v += refund(part, l)
	return v

## What moving to this level does to the purse: below 0 = the player pays.
static func deal(part: Dictionary, to: int) -> int:
	if to <= int(part.lvl): return _levels(part, to)
	var c := 0
	for l in range(int(part.lvl), to): c -= upgrade_cost(part.id, l)
	return c

# ---------- a whole kit at once ----------
## Dresses the pilot in a kit: {ship, slot: [part, level]}. Without a ship they keep theirs. What was fitted before is gone.
static func from_kit(k: Dictionary) -> void:
	Game.p.ship = k.get("ship", Game.p.ship)
	if not Game.p.ship in Game.p.ships: Game.p.ships.append(Game.p.ship)
	for sl in SLOTS: Game.p.loadout[sl] = {"id": k[sl][0], "lvl": k[sl][1]} if k.has(sl) and has_slot(sl) else null
