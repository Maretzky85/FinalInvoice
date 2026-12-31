class_name Cargo
## The hold and its books. Every crate comes and goes through here, so what is aboard and what was paid for it always belong together.
## State: Game.p.cargo {good: units}, Game.p.flags.paid {good: average price paid for one}. Room: Game.cargo_used, Game.cargo_max.

static func have(good: String) -> int: return int(Game.p.cargo.get(good, 0))
static func room() -> int: return maxi(0, Game.cargo_max() - Game.cargo_used())

## Goods aboard that nobody should see.
static func illegal() -> Array: return Game.p.cargo.keys().filter(func(g): return DB.item("goods", g).get("illegal", false))

## Loads as many as fit and returns how many that were. paid = for all of them together; 0 = found or given.
static func add(good: String, n: int, paid := 0) -> int:
	n = mini(n, room())
	if n <= 0: return 0
	var was := have(good)
	_paid()[good] = (cost(good) * was + paid) / (was + n)
	Game.p.cargo[good] = was + n
	return n

## Unloads up to n, sold or lost, and returns how many that were. The rest keeps its price.
static func remove(good: String, n: int) -> int:
	n = clampi(n, 0, have(good))
	if n == 0: return 0
	Game.p.cargo[good] = have(good) - n
	if have(good) == 0:
		Game.p.cargo.erase(good)
		_paid().erase(good)
	return n

## What the hold brings on landing: the fixed price of each good (data/goods, base), and never less than was paid for it.
static func worth() -> int:
	var v := 0.0
	for g in Game.p.cargo: v += have(g) * maxf(float(DB.item("goods", g).base), cost(g))
	return int(v)

## Unloads everything and writes it on the invoice. Called by Settlement when the pilot came home.
static func pay_out(r: Dictionary) -> void:
	var n := Game.cargo_used()
	if n == 0: return
	r.lines.append(["Cargo delivered: %d unit%s" % [n, "" if n == 1 else "s"], worth()])
	clear()

static func clear() -> void: for g in Game.p.cargo.keys(): remove(g, have(g))

## What one unit cost on average, free ones included. 0 = nothing was paid, or none is aboard.
static func cost(good: String) -> float: return float(_paid().get(good, 0.0)) if have(good) > 0 else 0.0

static func _paid() -> Dictionary:
	if not Game.p.flags.has("paid"): Game.p.flags.paid = {}
	return Game.p.flags.paid
