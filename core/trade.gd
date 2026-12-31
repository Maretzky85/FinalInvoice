class_name Trade
## Market depth: news events that move prices for some days, prices that react to big orders, and the station's cut of every sale.
## State lives in Game.p.flags: news [{id, until}], news_day, depth {"station|good": [units, day]}, prices (below). Missing keys mean a quiet market.
const STEP := 0.005      ## one unit bought or sold moves the price by this share
const HEAL := 0.78       ## share of that push left after each day
const MAX_NEWS := 2

# ---------- news ----------
## Events running today: [{news entry, left: days left}]. Rolls the missing days first; the same seed gives the same news.
static func news() -> Array:
	return _live().map(func(n):
		var e: Dictionary = DB.item("news", n.id).duplicate()
		e.left = int(n.until) - int(Game.p.day)
		return e)

static func _live() -> Array:
	var f: Dictionary = Game.p.get("flags", {})
	var day := int(Game.p.get("day", 1))
	if not f.has("news"): f.news = []
	if not f.has("news_day"): f.news_day = maxi(1, day - 1)
	while int(f.news_day) < day:
		f.news_day = int(f.news_day) + 1
		_roll(f, int(f.news_day))
	return f.news.filter(func(n): return int(n.until) > day and DB.has("news", n.id))

static func _roll(f: Dictionary, day: int) -> void:
	f.news = f.news.filter(func(n): return int(n.until) > day - 6)          # ended ones are kept a while: no reruns
	var live: Array = f.news.filter(func(n): return int(n.until) > day)
	var next: Array = f.get("news_next", [])                                # told in a bar: it has to come true
	if next.size() == 2 and int(next[1]) == day and DB.has("news", next[0]):
		start(next[0], day)
		return
	var h := absi(hash("news%d|%d" % [int(Game.p.get("seed", 0)), day]))
	if day < 3 or live.size() >= MAX_NEWS or h % 100 >= 38: return
	var busy := []
	for n in f.news:
		if DB.has("news", n.id): busy.append_array(DB.item("news", n.id).goods)
	var pool := DB.all("news").filter(func(e): return not e.get("tip", false) and open_news(e) and not e.goods.any(func(g): return g in busy))
	if not pool.is_empty(): start(pool[(h / 100) % pool.size()].id, day)

static func open_news(e: Dictionary) -> bool:
	return e.get("needs", e.get("region", "earth")) in Game.p.regions and e.get("region", "earth") in Game.p.regions

static func start(id: String, day := -1) -> void:
	if day < 0:
		news()
		day = int(Game.p.day)
	var f: Dictionary = Game.p.flags
	f.news = f.get("news", []).filter(func(n): return n.id != id)
	f.news.append({"id": id, "until": day + int(DB.item("news", id).days)})

static func hits(e: Dictionary, good: String, station: String) -> bool:
	return good in e.goods and (not e.has("region") or Systems.of(station) == e.region)

## The event that moves this price today, or {}.
static func event(good: String, station: String) -> Dictionary:
	for n in _live():
		if hits(DB.item("news", n.id), good, station): return DB.item("news", n.id)
	return {}

## Every event felt at a station.
static func events_at(station: String) -> Array:
	return news().filter(func(e): return Game.goods_here(station).any(func(g): return hits(e, g.id, station)))

# ---------- depth ----------
static func _push(good: String, station: String) -> float:
	var d = Game.p.get("flags", {}).get("depth", {}).get(station + "|" + good)
	return 0.0 if d == null else float(d[0]) * pow(HEAL, maxi(0, int(Game.p.day) - int(d[1])))

static func _set_push(good: String, station: String, v: float) -> void:
	if not Game.p.flags.has("depth"): Game.p.flags.depth = {}
	if absf(v) < 0.0001: Game.p.flags.depth.erase(station + "|" + good)
	else: Game.p.flags.depth[station + "|" + good] = [v, int(Game.p.day)]

## Called by Game.price: base price with the news, then the pressure of your own orders (extra = units on top of them).
static func adjust(v: float, good: String, station: String, extra := 0.0) -> int:
	var e := event(good, station)
	if not e.is_empty(): v *= float(e.mul)
	return maxi(1, int(v * exp(STEP * (_push(good, station) + extra)) + 0.0001))

## The station's share of a sale: 0 for friends, 12% for enemies.
static func cut(station := "") -> float:
	return minf(cut_for(Companies.owner(station if station != "" else Game.p.station)), float(Systems.house_rule("cut", 1.0, station)))

static func cut_for(company: String) -> float: return clampf(0.04 - 0.0008 * Companies.rep(company), 0.0, 0.12)

## Total price of buying n units here, one after another.
static func buy_cost(good: String, n: int) -> int:
	var s := 0
	for i in n: s += Game.price(good, "", -1, i)
	return s

## What n units bring here after the cut.
static func sell_value(good: String, n: int, station := "") -> int:
	var s := 0
	for i in range(1, n + 1): s += Game.price(good, station, -1, -i)
	return int(s * (1.0 - cut(station)))

## Units you can pay for.
static func affordable(good: String, n: int) -> int:
	var money := int(Game.p.credits)
	for i in n:
		money -= Game.price(good, "", -1, i)
		if money < 0: return i
	return n

## Keeps the books after a trade: n > 0 bought, n < 0 sold.
static func moved(good: String, n: int) -> void:
	_set_push(good, Game.p.station, _push(good, Game.p.station) + n)
	if n < 0 and DB.item("goods", good).get("illegal", false): Companies.smuggled()

# ---------- what the pilot remembers: Game.p.flags.prices[station][good] = [price, day] ----------
static func memory() -> Dictionary:
	if not Game.p.flags.has("prices"): Game.p.flags.prices = {}
	return Game.p.flags.prices

## Writes down today's prices of a station.
static func note(station: String) -> void:
	var m := {}
	for g in Game.goods_here(station): m[g.id] = [Game.price(g.id, station), int(Game.p.day)]
	memory()[station] = m

## Known prices of a good at other stations: [[station id, price, day], ...], best first.
static func known(good: String) -> Array:
	var out := []
	var mem := memory()
	for l in mem:
		if l != Game.p.station and mem[l].has(good) and DB.has("stations", l): out.append([l, int(mem[l][good][0]), int(mem[l][good][1])])
	out.sort_custom(func(a, b): return a[1] > b[1])
	return out

static func average(good: String) -> int:
	var k := known(good)
	if k.is_empty(): return 0
	var s := 0
	for x in k: s += x[1]
	return s / k.size()
