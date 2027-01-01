class_name Checklist
## The test list: flights that Maro should fly for the balance, each with everything set up, and a question afterwards. The tests are data (data/tests, format in docs/CONTRACT.md).
## Here: which one is next, how it is set up, what was answered. The screens: lab/lab.gd (page "tests") and lab/verdict.gd. Nothing of a test stays in the lab.
const PATH := "user://tests.json"          ## {done: {id: {round, verdict, says}}, last: {id: how late it was put behind the others}}
const VERDICTS := {"right": "KEEP IT", "work": "CHANGE IT", "old": "OLD WAS BETTER", "new": "NEW WAS BETTER", "same": "NO DIFFERENCE"}
const LIST := "user://test_list.json"      ## the last good one from the server
const REV := 3                             ## the number of the built-in list (data/tests); tools/tests.py raises it
static var rev := REV                      ## the number of the list in use
static var stored := 0                     ## the number of the one on the disk
static var silent := false                 ## the server did not answer
static var refused := ""                   ## what was wrong with its last list
static var _draw := {}                     ## test id -> which of its two flights is the changed one. Not on the disk: whoever quits in between starts the pair again.
static var called := false                 ## the game was started for a test

## Only for the maker: a computer with the lab's key, the switch in the lab, or the command.
static func shown() -> bool: return called or bool(Game.settings.get("test_list", false)) or FileAccess.file_exists(Courier.LAB_FILE)

# ---------- the list ----------
## For checks of the code: only the tests of 0.62, whatever Maro is asked at the moment. Returns what was there.
static func only_first() -> Dictionary:
	var was: Dictionary = DB.tables.tests
	DB.tables.tests = {}
	for t in JSON.parse_string(FileAccess.get_file_as_string("res://data/tests/first.json")): DB.tables.tests[t.id] = was.get(t.id, t)
	return was

## A list from the server: looked at and stored, not used yet. "" = good.
static func take(text: String) -> String:
	var j := JSON.new()
	var l = j.data if j.parse(text) == OK else null
	refused = ListCheck.wrong(l)
	if refused != "" or int(l.rev) <= maxi(rev, stored): return refused
	var f := FileAccess.open(LIST + ".new", FileAccess.WRITE)
	if f == null: return ""
	f.store_string(text)
	f.close()
	if DirAccess.rename_absolute(LIST + ".new", LIST) == OK: stored = int(l.rev)
	return ""

## Uses the stored list if it is newer. Only in the lab or between two tests, never between the flights of one. True = there is another list now.
static func adopt() -> bool:
	if not FileAccess.file_exists(LIST): return false
	var j := JSON.new()
	if j.parse(FileAccess.get_file_as_string(LIST)) != OK or ListCheck.wrong(j.data) != "": return false
	stored = int(j.data.rev)
	if stored <= rev: return false
	rev = stored
	var tab := {}
	for t in j.data.tests: tab[t.id] = t
	DB.tables.tests = tab
	return true

## Which list this is, for the lab.
static func about() -> String:
	if Courier.lab.is_empty(): return ""
	if refused != "": return refused + " Still list %d." % rev
	return "List %d. No answer from the server." % rev if silent else "List %d%s." % [rev, ", from the server" if rev > REV else ""]

# ---------- which one ----------
## Those that are still to fly, the next one first.
static func waiting() -> Array:
	var s := _read()
	var a := DB.all("tests").filter(func(t): return int(s.done.get(t.id, {}).get("round", 0)) < int(t.round))
	a.sort_custom(func(x, y):
		var p := float(s.last.get(x.id, 0.0))
		var q := float(s.last.get(y.id, 0.0))
		return float(x.order) < float(y.order) if p == q else p < q)
	return a

static func next() -> Dictionary:
	var a := waiting()
	return a[0] if not a.is_empty() else {}

static func state(id: String) -> String:
	var d: Dictionary = _read().done.get(id, {})
	return VERDICTS.get(d.get("verdict", ""), "FLOWN") if int(d.get("round", 0)) >= int(DB.item("tests", id).round) else "TO FLY"

static func skip(id: String) -> void:
	var s := _read()
	_behind(s, id)
	_write(s)

## verdict: "right", "work", or "again" = it stays on the list.
## round_: the one that was flown; the list may have another by now.
static func answer(id: String, verdict: String, says: String, round_ := 0) -> void:
	var s := _read()
	if verdict == "again": _behind(s, id)
	else: s.done[id] = {"round": round_ if round_ > 0 else int(DB.item("tests", id).round), "verdict": verdict, "says": says}
	_write(s)

static func _behind(s: Dictionary, id: String) -> void: s.last[id] = 1.0 + s.last.values().reduce(func(a, b): return maxf(a, b), 0.0)

## What makes no sense in the file is left out.
static func _read() -> Dictionary:
	var out := {"done": {}, "last": {}}
	var j := JSON.new()
	if not FileAccess.file_exists(PATH) or j.parse(FileAccess.get_file_as_string(PATH)) != OK or not j.data is Dictionary: return out
	var done = j.data.get("done")
	if done is Dictionary: for id in done: if done[id] is Dictionary and done[id].get("round") is float: out.done[id] = done[id]
	var last = j.data.get("last")
	if last is Dictionary: for id in last: if last[id] is float: out.last[id] = last[id]
	return out

static func _write(s: Dictionary) -> void:
	var f := FileAccess.open(PATH, FileAccess.WRITE)
	if f: f.store_string(JSON.stringify(s))

# ---------- the flight ----------
## A test with a change has one flight, flown twice: with today's numbers and with other ones (core/trials.gd). Nobody is told which is which before the answer, unless the test says blind: false.
static func count(t: Dictionary) -> int: return 2 if t.has("change") else t.flights.size()
static func flight(t: Dictionary, i: int) -> Dictionary: return t.flights[0 if t.has("change") else i]
static func blind(t: Dictionary) -> bool: return t.has("change") and t.get("blind", true)
static func changed(t: Dictionary, i: int) -> bool:
	if not t.has("change"): return false
	if not blind(t): return i == 1
	if not _draw.has(t.id): _draw[t.id] = randi() % 2
	return i == _draw[t.id]

## The story mission whose typical pilot flies it.
static func _like(f: Dictionary) -> Dictionary: return DB.item("missions", f.get("like", f.mission.id))

## One line: what is flown, and with what.
static func words(t: Dictionary, i: int) -> String:
	var f := flight(t, i)
	var n := "Flight %d of %d. " % [i + 1, count(t)] if count(t) > 1 else ""
	if t.has("change") and i == 1: return n + ("The same, one thing is different" if blind(t) else "The same with " + Trials.words(t.change))
	var q: Dictionary = f.mission
	var place := str(DB.item("regions", _like(f).region).name).capitalize()
	var a := ["%s: %s, %d skulls" % [place, str(q.id).capitalize(), int(f.get("danger", 3))] if q.kind == "job" else "%s: %s" % [place if q.kind == "story_mission" else "Rift", DB.item("missions", q.id).name]]
	if f.has("ship"): a.append(DB.item("ships", f.ship).name)
	for sl in f.get("parts", {}): if f.parts[sl] != null: a.append("%s level %d" % [DB.part(f.parts[sl][0]).name, int(f.parts[sl][1])])
	if f.get("bare", false): a.append("nothing else")
	if f.get("late", false): a.append("from just before the boss")
	for r in f.get("riders", []): a.append(DB.item("riders", r).name)
	return n + ", ".join(a)

## Puts the pilot together (Game.p) and returns the mission. The same every time.
static func prepare(t: Dictionary, i: int) -> Dictionary:
	var f := flight(t, i)
	var change: Array = t.change if changed(t, i) else []
	var like := _like(f)
	Game.p = Dev.typical(like)
	Game.p.seed = 1
	Game.p.difficulty = f.get("difficulty", "normal")
	if f.has("ship"): Dev.board(f.ship)
	if f.get("bare", false): for sl in Loadout.SLOTS: if not sl in ["shield", "generator"]: Game.p.loadout[sl] = null
	for sl in f.get("parts", {}):
		var q = f.parts[sl]
		Game.p.loadout[sl] = Dev.part(q[0]) if q != null else null
		if q != null: Game.p.loadout[sl].lvl = int(q[1])
	var def := {}
	match f.mission.kind:
		"story_mission": def = DB.item("missions", f.mission.id)
		"job": def = Jobs.make(f.mission.id, like.region, int(f.mission.get("sd", 1)), Pilot.power(), int(f.get("danger", 3)), f.get("riders", []))
		"hole": def = Rifts.build(f.mission.id, like.region)
	def = def.duplicate()
	def.lab = true
	def.test = {"id": t.id, "round": int(t.round), "flight": i, "of": count(t)}
	if blind(t): def.test.blind = true
	if not change.is_empty(): def.trial = change
	return Takeoff.of(def, f.get("late", false))

## Flies it. `walking` keeps the lab from remembering ship and switches of the test; Dev.enter() brings back what was there.
static func begin(t: Dictionary, i := 0) -> void:
	if i == 0: _draw.erase(t.id)
	if Dev.on(): Dev.remember()
	else: Dev.enter()
	Dev.trial = true
	Dev.walking = true
	Dev.rules.honest()
	Game.goto("mission", {"mission": prepare(t, i)})

# ---------- started with a command ----------
## ./play.sh test, or test=ID. {} = an ordinary start, {test} = fly it, {say} = open the list and say this.
static func wanted(args: PackedStringArray) -> Dictionary:
	if args.is_empty() or not (args[0] == "test" or args[0].begins_with("test=")): return {}
	if Courier.ready() and not Courier._agreed(): return {}          # the first screen asks first
	called = true
	var id := args[0].trim_prefix("test").trim_prefix("=")
	if id != "": return {"test": DB.item("tests", id)} if DB.has("tests", id) else {"say": "There is no test called %s." % id}
	return {"test": next()} if not next().is_empty() else {"say": "Nothing left to fly."}
