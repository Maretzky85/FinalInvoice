class_name Refund
## What the shop pays for a part. Everything you paid while the part has not flown, LATE of it afterwards: trying is free, changing your mind after a story mission is not.
## A part remembers the level it took off with (flown). Finds bring scrap value at any time, only the levels bought for them count as paid.
const LATE := 0.7

## Every part aboard has now been used, and nobody waits at the counter with what was sold.
static func takeoff(p: Dictionary) -> void:
	for part in p.loadout.values() + p.stash: if part != null: part.flown = int(part.lvl)
	p.erase("sold")

static func used(part: Dictionary) -> bool: return part.has("flown")

static func base(part: Dictionary) -> int:
	var b := DB.part(part.id)
	if b.get("unique", false): return 0                           # boss loot was free
	if part.get("found", false): return int(int(b.price) * float(Rarity.info(part).scrap))
	return int(round((int(b.price) - int(part.get("off", 0))) * (LATE if used(part) else 1.0)))      # off = bought with a discount

## The money for giving back level l.
static func level(part: Dictionary, l: int) -> int:
	return int(round(Game.upgrade_cost(part.id, l - 1) * (LATE if l <= int(part.get("flown", 0)) else 1.0)))

static func lowest(part: Dictionary) -> int: return int(part.get("lvl0", 1))

static func value(part) -> int:
	return 0 if part == null else base(part) + levels(part, lowest(part))

## The money for going down to this level.
static func levels(part: Dictionary, to: int) -> int:
	var v := 0
	for l in range(to + 1, int(part.lvl) + 1): v += level(part, l)
	return v

## What moving to this level does to the purse: below 0 = the player pays.
static func step(part: Dictionary, to: int) -> int:
	if to <= int(part.lvl): return levels(part, to)
	var c := 0
	for l in range(int(part.lvl), to): c -= Game.upgrade_cost(part.id, l)
	return c
