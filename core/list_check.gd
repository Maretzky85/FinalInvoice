class_name ListCheck
## Is this test list good? It may come from the server (core/courier.gd), so everything is looked at before anything of it is used. Format: docs/CONTRACT.md, tests.
const FORMAT := 1
const TESTS := 60
const FLIGHTS := 4
const LONG := 120

## "" = good. Otherwise one sentence about the first mistake.
static func wrong(l) -> String:
	if not l is Dictionary or not _whole(l.get("format"), 1, 999) or not _whole(l.get("rev"), 1, 1000000000): return "This is no test list."
	var v := RegEx.create_from_string("^\\d{1,3}(\\.\\d{1,3}){1,2}$")
	if not l.get("needs") is String or v.search(l.needs) == null: return "List %d does not say which version it needs." % int(l.rev)
	if int(l.format) != FORMAT or Updater.newer(l.needs, Updater.mine()): return "List %d needs version %s: take the update on the title screen." % [int(l.rev), l.needs]
	if not l.get("tests") is Array or l.tests.is_empty() or l.tests.size() > TESTS: return "List %d has no tests, or too many." % int(l.rev)
	var seen := {}
	for t in l.tests:
		if not t is Dictionary or not t.get("id") is String or RegEx.create_from_string("^[a-z0-9-]{1,40}$").search(t.id) == null: return "A test without a proper id."
		var s := "twice" if seen.has(t.id) else _test(t)
		if s != "": return "%s: %s." % [t.id, s]
		seen[t.id] = true
	return ""

static func _whole(v, lo: int, hi: int) -> bool: return (v is float or v is int) and v >= lo and v <= hi and v == floorf(v)
static func _text(v, most := LONG) -> bool: return v is String and v.strip_edges() != "" and v.length() <= most

static func _test(t: Dictionary) -> String:
	for k in ["name", "watch", "ask", "item"]: if not _text(t.get(k), 40 if k == "name" else LONG): return k + " is missing or too long"
	if not _whole(t.get("round"), 1, 9999): return "round is no number"
	if not (t.get("order") is float or t.get("order") is int): return "order is no number"
	if not t.get("picks") is Array or t.picks.size() != 3 or not t.picks.all(func(p): return _text(p, 39)): return "three short answers, please"
	if not t.get("flights") is Array or t.flights.is_empty() or t.flights.size() > FLIGHTS: return "no flights, or too many"
	for f in t.flights:
		var s := _flight(f) if f is Dictionary else "a flight that is none"
		if s != "": return s
	if t.has("about") and not _text(t.about, 40): return "about is empty or too long"
	if not t.get("blind", true) is bool: return "blind is yes or no"
	if not t.has("change"): return ""
	if t.flights.size() != 1: return "a change needs exactly one flight"
	if t.change is Array and t.change.is_empty(): return "the change is empty"
	var s := Trials.wrong(t.change)
	if s == "" and t.change.any(func(c): return c["in"] == "bosses") and not t.flights[0].get("late", false): return "a boss is compared from just before the boss: late"
	return s if s != "" else _felt(t.flights[0], t.change)

## A change of something that is not on board, or that makes no difference at the level that is flown, would be two equal flights and a wrong answer.
static func _felt(f: Dictionary, change: Array) -> String:
	var who := Dev.typical(DB.item("missions", f.get("like", f.mission.id)))
	var on := {}                  # part -> levels
	var parts: Dictionary = f.get("parts", {})
	for sl in Loadout.SLOTS:
		var it = who.loadout.get(sl)
		var p = parts[sl] if parts.has(sl) else null if it == null or (f.get("bare", false) and not sl in ["shield", "generator"]) else [it.id, it.lvl]
		if p != null and Loadout.has_slot(sl, f.get("ship", who.ship)): on[p[0]] = on.get(p[0], []) + [int(p[1])]
	for c in change:
		if c["in"] == "bosses" and not DB.item("missions", f.mission.id).get("events", []).any(func(e): return e.get("boss", "") == c.id): return "%s is not in this war" % c.id
		if c["in"] == "ships" and c.id != f.get("ship", who.ship): return "%s is not the ship that is flown" % c.id
		if not c["in"] in Trials.LEVELS: continue
		if not on.has(c.id): return "%s is not on board" % c.id
		for path in c.mul:
			var was: Array = on[c.id].map(_stats.bind(c.id))
			Trials.use([{"in": c["in"], "id": c.id, "mul": {path: c.mul[path]}}])
			var now: Array = on[c.id].map(_stats.bind(c.id))
			Trials.use([])
			if was == now: return "%s x%s changes nothing on %s at this level" % [path, c.mul[path], c.id]
	return ""

static func _flight(f: Dictionary) -> String:
	var q = f.get("mission")
	if not q is Dictionary or not q.get("id") is String or not _whole(q.get("sd", 1), 0, 99999999): return "no mission"
	var story := func(id) -> bool: return id is String and DB.has("missions", id) and DB.item("missions", id).get("story", false)
	match q.get("kind"):
		"story_mission": if not story.call(q.id): return "no mission called " + q.id
		"job": if not Jobs.KINDS.has(q.id): return "no job called " + q.id
		"hole": if not DB.has("missions", q.id) or DB.item("missions", q.id).get("kind", "") != "rift": return "no rift called " + q.id
		_: return "no such kind of mission"
	if not story.call(f.get("like", q.id)): return "like: the story mission whose pilot flies"
	if DB.item("missions", f.get("like", q.id)).region == "ledger" or DB.item("missions", q.id if DB.has("missions", q.id) else f.like).region == "ledger": return "the Ledger is not for testing"
	if not f.get("difficulty", "normal") is String or not Game.DIFF.has(f.get("difficulty", "normal")): return "no such difficulty"
	if not f.get("bare", false) is bool: return "bare is yes or no"
	if not f.get("late", false) is bool: return "late is yes or no"
	if f.get("late", false) and (q.kind != "story_mission" or Takeoff.boss_time(DB.item("missions", q.id)) <= 0.0): return "late: there is no boss to start at"
	if not _whole(f.get("danger", 3), 1, 5): return "danger is 1 to 5"
	var ship = f.get("ship", "sparrow")
	if not ship is String or not DB.has("ships", ship): return "no such ship"
	if not f.has("ship"): ship = Dev.typical(DB.item("missions", f.get("like", q.id))).ship
	var riders = f.get("riders", [])
	if not riders is Array or riders.size() > 5 or not riders.all(func(r): return r is String and DB.has("riders", r)): return "no such small print"
	var parts = f.get("parts", {})
	if not parts is Dictionary: return "parts are no list of slots"
	if f.get("bare", false) and not parts.get("front") is Array: return "no gun in front"
	for sl in parts:
		if not sl in Loadout.SLOTS or not Loadout.has_slot(sl, ship): return "no slot called %s on this ship" % sl
		var p = parts[sl]
		if p == null:
			if Loadout.needed(sl): return "nobody flies without " + sl
			continue
		if not p is Array or p.size() != 2 or not p[0] is String or not (DB.has("weapons", p[0]) or DB.has("gear", p[0])): return "no part for " + sl
		if not Loadout.fits(p[0], sl): return "%s does not fit %s" % [p[0], sl]
		if not _whole(p[1], 1, Loadout.max_level(p[0])): return "%s has no such level" % p[0]
	return ""

## The numbers at this level, without those of the others.
static func _stats(l: int, id: String) -> String:
	var s := Arms.stats(id, l)
	s.erase("levels")
	return JSON.stringify(s)
