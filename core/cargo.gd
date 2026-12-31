class_name Cargo
## The hold: goods found in flight or given by somebody. There is no market: coming home pays for all of it, at the fixed price of each good (data/goods, base).
## State: Game.p.cargo {good: units}. Room: Game.cargo_used, Game.cargo_max.

static func have(good: String) -> int: return int(Game.p.cargo.get(good, 0))
static func room() -> int: return maxi(0, Game.cargo_max() - Game.cargo_used())

## Goods aboard that nobody should see.
static func illegal() -> Array: return Game.p.cargo.keys().filter(func(g): return DB.item("goods", g).get("illegal", false))

## Loads as many as fit and returns how many that were.
static func add(good: String, n: int) -> int:
	n = mini(n, room())
	if n <= 0: return 0
	Game.p.cargo[good] = have(good) + n
	return n

## Unloads up to n and returns how many that were.
static func remove(good: String, n: int) -> int:
	n = clampi(n, 0, have(good))
	if n == 0: return 0
	Game.p.cargo[good] = have(good) - n
	if have(good) == 0: Game.p.cargo.erase(good)
	return n

static func clear() -> void: Game.p.cargo.clear()

## What the hold brings on landing.
static func worth() -> int:
	return Game.p.cargo.keys().reduce(func(v, g): return v + have(g) * int(DB.item("goods", g).base), 0)

## Unloads everything and writes it on the invoice. Called by Settlement when the pilot came home.
static func pay_out(r: Dictionary) -> void:
	var n := Game.cargo_used()
	if n == 0: return
	r.lines.append(["Cargo delivered: %d unit%s" % [n, "" if n == 1 else "s"], worth()])
	clear()

## Goods from the days of the market (core/migrate.gd): paid on the first invoice, whatever happened up there.
static func pay_old(r: Dictionary) -> void:
	var owed := int(Game.p.flags.get("owed", 0))
	Game.p.flags.erase("owed")
	if owed > 0: r.lines.append(["The market closed: your goods, paid out", owed])
