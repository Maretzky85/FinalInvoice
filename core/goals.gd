class_name Goals
## Three optional goals per story mission (data/goals): a reason to fly one again. Each pays once; all three of a mission bring a good part,
## all of them a paint job. State: Game.p.flags.goals = {mission: [numbers of the goals reached]}. They survive New Game+.
const PAY := 0.3            ## share of the full fee per goal
const PAINT := "month"
## How a goal reads. %d = its number.
const TEXT := {
	"share": "Shoot down %d%% of everything",
	"combo": "Reach a combo of %d",
	"close": "%d close calls: bullets that just miss you",
	"razed": "Flatten %d buildings",
	"hull": "Never drop below %d%% hull",
	"hits": "Take no more than %d hits",
	"calm": "Win without overtime",
	"thrift": "Win without your special",
	"cases": "Bring home %d briefcases"}

static func of(id: String) -> Array: return DB.item("goals", id).get("goals", []) if DB.has("goals", id) else []

static func text(g: Array) -> String:
	var s: String = TEXT[g[0]]
	return s % int(g[1]) if g.size() > 1 else s

static func have(id: String) -> Array: return Game.p.get("flags", {}).get("goals", {}).get(id, []).map(func(i): return int(i))

static func reached(g: Array, r: Dictionary) -> bool:
	var n := int(g[1]) if g.size() > 1 else 0
	match g[0]:
		"share": return 100.0 * int(r.kills) >= n * maxi(1, int(r.total))
		"combo": return int(r.best_combo) >= n
		"close": return int(r.get("close", 0)) >= n
		"razed": return int(r.get("razed", 0)) >= n
		"hull": return 100.0 * float(r.get("low", 0.0)) >= n
		"hits": return int(r.get("hits", 999)) <= n
		"calm": return int(r.get("fury", 0)) == 0
		"thrift": return int(r.get("specials", 0)) == 0
		"cases": return int(r.get("feats", {}).get("cases", 0)) >= n
	return false

static func total() -> int:
	var n := 0
	for d in DB.all("goals"): n += have(d.id).size()
	return n

static func most() -> int:
	var n := 0
	for d in DB.all("goals"): n += d.goals.size()
	return n

## What n goals pay. A mission flown before pays as much as a new one.
static func pay(def: Dictionary, n := 1) -> int: return int(n * PAY * float(def.get("reward", 0)) * float(Game.diff().pay) * Contracts.year_pay(def))

## After a story mission that was won. Adds to the bill and to the loot; r.goals = what was reached for the first time.
static func settle(def: Dictionary, r: Dictionary) -> void:
	if not r.win or not def.get("story", false): return
	var all := of(def.id)
	var old := have(def.id)
	var fresh := range(all.size()).filter(func(i): return not i in old and reached(all[i], r))
	if fresh.is_empty(): return
	if not Game.p.flags.has("goals"): Game.p.flags.goals = {}
	Game.p.flags.goals[def.id] = old + fresh
	r.goals = fresh.map(func(i): return text(all[i]))
	r.lines.append(["Extra goals: %d" % fresh.size(), pay(def, fresh.size())])
	if old.size() + fresh.size() == all.size():
		r.goals_part = Arms.improve(Arms.roll(4.0 if Game.year() > 0 else Region.of(def.region).tier, 0.5), 2)
		if not r.has("loot"): r.loot = []
		r.loot.append(r.goals_part)
	if total() >= most() and not Paint.owned(PAINT):
		Paint.own(PAINT)
		r.paint = DB.item("paints", PAINT).name
