class_name Trials
## Other numbers for one flight, to find out which are better (the test list, core/checklist.gd). A change: {"in": "weapons", "id": "vulcan", "mul": {"dmg": 1.25}}.
## The entry in DB.tables is exchanged for a changed copy and put back afterwards; the original is never touched. Only in memory. Game.goto switches it: on for the mission that carries `trial`, off for everything else.
const TABLES := ["weapons", "gear", "ships", "enemies", "bosses"]
const LEVELS := ["weapons", "gear"]                          ## a level replaces fields of the base: it has to change too
const NEVER := ["price", "tier", "order", "levels"]          ## nobody shops in a test flight
const WHOLE := ["mag", "count", "rack", "ammo", "pierce", "burst", "split", "bounce", "copies", "wrap", "payer", "shatter", "n"]          ## read as whole numbers; at least one of it
const RANGE := [0.25, 4.0]
const MOST := 10
## [more, less], for people. Others go by the name of the field.
const WORDS := {"dmg": ["more damage", "less damage"], "rate": ["faster fire", "slower fire"], "every": ["longer pauses between shots", "shorter pauses between shots"], "hp": ["more health", "less health"], "hull": ["more hull", "less hull"],
	"cap": ["more shield", "less shield"], "regen": ["faster recharging", "slower recharging"], "pay": ["more pay", "less pay"], "speed": ["more speed", "less speed"], "mag": ["more shots in the magazine", "fewer shots in the magazine"],
	"reload": ["longer reloading", "shorter reloading"], "cooldown": ["longer cooldown", "shorter cooldown"], "energy": ["more energy", "less energy"], "count": ["more shots at once", "fewer shots at once"]}
static var _was := {}          ## [table, id] -> the original

static func on() -> bool: return not _was.is_empty()

## Puts everything back, then applies these. [] = only back.
static func use(change: Array) -> void:
	if _was.is_empty() and change.is_empty(): return
	for k in _was: DB.tables[k[0]][k[1]] = _was[k]
	_was.clear()
	for c in change:
		var k := [c["in"], c.id]
		if not _was.has(k):
			_was[k] = DB.tables[k[0]][k[1]]
			DB.tables[k[0]][k[1]] = _was[k].duplicate(true)
		for path in c.mul: _change(DB.tables[k[0]][k[1]], k[0], path, float(c.mul[path]))
	LabFit._known.clear()          # calculated from the numbers

## Asks with today's numbers, in the middle of a flight with others: the enemies must not get tougher because of a gun that is only tried out (core/challenge.gd). Otherwise more than one thing would be different.
static func plain(ask: Callable):
	var mine := {}
	for k in _was:
		mine[k] = DB.tables[k[0]][k[1]]
		DB.tables[k[0]][k[1]] = _was[k]
	var out = ask.call()
	for k in mine: DB.tables[k[0]][k[1]] = mine[k]
	return out

## How many numbers are different now.
static func _change(e: Dictionary, table: String, path: String, f: float) -> int:
	var p := path.split(".")
	var n := _walk(e, p, 0, f)
	if table in LEVELS: for l in e.get("levels", []): n += _walk(l, p, 0, f)
	return n

## A list on the way means each of its entries.
static func _walk(x, p: PackedStringArray, i: int, f: float) -> int:
	if x is Array: return x.reduce(func(n, y): return n + _walk(y, p, i, f), 0)
	if not x is Dictionary or not x.has(p[i]): return 0
	var v = x[p[i]]
	if i < p.size() - 1: return _walk(v, p, i + 1, f)
	if not (v is float or v is int): return 0
	x[p[i]] = maxf(1.0, roundf(v * f)) if p[i] in WHOLE else v * f
	return 0 if is_equal_approx(float(x[p[i]]), float(v)) else 1

## "" = it can be done. Otherwise what is wrong with it.
static func wrong(change) -> String:
	if not change is Array: return "the change is no list"
	var seen := {}
	for c in change:
		if not c is Dictionary or not c.get("in") is String or not c.get("id") is String or not c.get("mul") is Dictionary or c.mul.is_empty(): return "a change needs in, id and mul"
		if not c["in"] in TABLES or not DB.has(c["in"], c.id): return "nothing called %s in %s" % [c.id, c["in"]]
		for path in c.mul:
			var f = c.mul[path]
			var p := str(path).split(".")
			if not path is String or p[0] in NEVER or p[-1] in NEVER: return "%s has no number %s to change" % [c.id, path]
			if not (f is float or f is int) or not is_finite(f) or f < RANGE[0] or f > RANGE[1]: return "%s of %s: a factor from 0.25 to 4" % [path, c.id]
			if _change(DB.item(c["in"], c.id).duplicate(true), c["in"], path, float(f)) == 0: return "%s x%s changes nothing on %s" % [path, f, c.id]
			var k := "%s/%s/%s" % [c["in"], c.id, path]
			if seen.has(k): return k + " twice"
			seen[k] = true
	return "more than %d numbers" % MOST if seen.size() > MOST else ""

## "25% more damage on Petty Cash"
static func words(change: Array) -> String:
	var a := []
	for c in change:
		for path in c.mul:
			var d := float(c.mul[path]) - 1.0
			var n := str(path).get_slice(".", str(path).get_slice_count(".") - 1)
			a.append("%d%% %s on %s" % [int(round(absf(d) * 100.0)), WORDS.get(n, ["more " + n, "less " + n])[0 if d >= 0.0 else 1], DB.item(c["in"], c.id).get("name", c.id)])
	return ", ".join(a)

## For the black box: {"weapons/vulcan/dmg": 1.25}
static func record(change: Array) -> Dictionary:
	var d := {}
	for c in change: for path in c.mul: d["%s/%s/%s" % [c["in"], c.id, path]] = float(c.mul[path])
	return d
