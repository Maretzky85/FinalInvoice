class_name Checklist
## The test list: flights that Maro should fly for the balance, each with everything set up, and a question afterwards. The tests are data (data/tests, format in docs/CONTRACT.md).
## Here: which one is next, how it is set up, what was answered. The screens: lab/lab.gd (page "tests") and lab/verdict.gd. Nothing of a test stays in the lab.
const PATH := "user://tests.json"          ## {done: {id: {round, verdict, says}}, last: {id: how late it was put behind the others}}
const VERDICTS := {"right": "RIGHT", "work": "NEEDS WORK"}
static var called := false                 ## the game was started for a test

## Only for the maker: a computer with the lab's key, the switch in the lab, or the command.
static func shown() -> bool: return called or bool(Game.settings.get("test_list", false)) or FileAccess.file_exists(Courier.LAB_FILE)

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
static func answer(id: String, verdict: String, says: String) -> void:
	var s := _read()
	if verdict == "again": _behind(s, id)
	else: s.done[id] = {"round": int(DB.item("tests", id).round), "verdict": verdict, "says": says}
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
## The story mission whose typical pilot flies it.
static func _like(f: Dictionary) -> Dictionary: return DB.item("missions", f.get("like", f.mission.id))

## One line: what is flown, and with what.
static func words(t: Dictionary, i: int) -> String:
	var f: Dictionary = t.flights[i]
	var q: Dictionary = f.mission
	var place := str(DB.item("regions", _like(f).region).name).capitalize()
	var a := ["%s: %s, %d skulls" % [place, str(q.id).capitalize(), int(f.get("danger", 3))] if q.kind == "job" else "%s: %s" % [place if q.kind == "story_mission" else "Rift", DB.item("missions", q.id).name]]
	if f.has("ship"): a.append(DB.item("ships", f.ship).name)
	for sl in f.get("parts", {}): if f.parts[sl] != null: a.append("%s level %d" % [DB.part(f.parts[sl][0]).name, int(f.parts[sl][1])])
	if f.get("bare", false): a.append("nothing else")
	for r in f.get("riders", []): a.append(DB.item("riders", r).name)
	return ("Flight %d of %d. " % [i + 1, t.flights.size()] if t.flights.size() > 1 else "") + ", ".join(a)

## Puts the pilot together (Game.p) and returns the mission. The same every time.
static func prepare(t: Dictionary, i: int) -> Dictionary:
	var f: Dictionary = t.flights[i]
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
	def.test = {"id": t.id, "round": int(t.round), "flight": i, "of": t.flights.size()}
	return Takeoff.of(def)

## Flies it. `walking` keeps the lab from remembering ship and switches of the test; Dev.enter() brings back what was there.
static func begin(t: Dictionary, i := 0) -> void:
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
