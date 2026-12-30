class_name Tuning
## The balance walk: how strong each story war is, found by flying it and saying "too easy", "too hard" or "just right".
## Every answer moves that war one step ("far too..." two); its boss has a strength of its own. A change of direction halves the step, so it settles. Data: data/tuning (built in) and user://tuning.json (since then).
## tools/tune.sh has bots check the result and moves it into data/tuning.
const PATH := "user://tuning.json"
const STEP := 0.2
const FINE := 0.05               ## a smaller step than this is settled
const RANGE := [0.4, 3.0]
## Health and damage in the story wars of a region, found by flying (docs/BALANCE.md). New Game+ measures the pilot itself, and the Ledger has not been flown yet.
const PUSH := {"earth": 1.15, "moon": 1.35, "mars": 1.5}
## Those that are at their edge already, and the very first one.
const GENTLE := ["earth_1", "earth_2", "earth_5"]
static var _mine := {}
static var _read := false

static func table() -> Dictionary:
	if not _read:
		_read = true
		var d = JSON.parse_string(FileAccess.get_file_as_string(PATH)) if FileAccess.file_exists(PATH) else null
		_mine = d if d is Dictionary else {}
	return _mine

## {k: strength, step, last: direction of the last answer, ok, fun: last answer, n: flights}
static func of(id: String) -> Dictionary:
	var e := {"k": 1.0, "step": STEP, "last": 0, "boss": 1.0, "boss_step": STEP, "boss_last": 0, "ok": false, "fun": 0, "n": 0}
	if DB.has("tuning", id): e.merge(DB.item("tuning", id), true)
	e.merge(table().get(id, {}), true)
	return e

## hard and boss: -2 far too easy, -1 a bit, 0 right, 1 a bit too hard, 2 far too hard. NONE = there was no boss.
const NONE := 9
static func answer(id: String, fun: int, hard: int, boss := NONE) -> void:
	var e := of(id)
	e.erase("id")
	e.n = int(e.n) + 1
	e.fun = fun
	var right := _move(e, "k", "step", "last", hard)
	e.ok = (boss == NONE or _move(e, "boss", "boss_step", "boss_last", boss)) and right
	table()[id] = e
	_save()

## One step for one strength. True if it is settled.
static func _move(e: Dictionary, k: String, step: String, last: String, hard: int) -> bool:
	if hard == 0: return true
	var d := signi(hard)
	if int(e[last]) == -d: e[step] = float(e[step]) * 0.5
	e[last] = d
	var f := 1.0 + float(e[step]) * absi(hard)
	e[k] = clampf(float(e[k]) * f if d < 0 else float(e[k]) / f, RANGE[0], RANGE[1])
	return float(e[step]) < FINE

## Health of the bosses of this war.
static func boss(def: Dictionary) -> float: return float(of(str(def.get("id", ""))).boss) if def.get("story", false) else 1.0

static func has_boss(def: Dictionary) -> bool: return def.get("events", []).any(func(q): return q.has("boss"))

static func forget(id: String) -> void:
	table().erase(id)
	_save()

static func _save() -> void:
	var f := FileAccess.open(PATH, FileAccess.WRITE)
	if f: f.store_string(JSON.stringify(_mine, "\t"))

## More pressure rather than more health: damage counts in full, fire rate and health by the root. Nobody enjoys sponges.
static func apply(diff: Dictionary, def: Dictionary) -> void:
	if not def.get("story", false): return
	var more := pow(push(def), float(diff.get("push", 0.0)))
	diff.hp = float(diff.hp) * more
	diff.dmg = float(diff.dmg) * more
	var k := float(of(str(def.get("id", ""))).k)
	if k == 1.0: return
	diff.dmg = float(diff.dmg) * k
	diff.hp = float(diff.hp) * sqrt(k)
	diff.fire = float(diff.fire) * sqrt(k)

static func push(def: Dictionary) -> float: return 1.0 if Game.year() > 0 or def.get("id", "") in GENTLE else float(PUSH.get(def.get("region", ""), 1.0))

static func wars() -> Array:
	var a := []
	for r in Dev.REGIONS: a.append_array(Game.story(r))
	return a

static func settled() -> int: return wars().filter(func(m): return of(m.id).ok).size()

## The first war that is not settled, {} when all are.
static func next(after := "") -> Dictionary:
	var a := wars()
	var i := 0
	for j in a.size(): if a[j].id == after: i = j + 1
	for j in a.size():
		var m: Dictionary = a[(i + j) % a.size()]
		if not of(m.id).ok: return m
	return {}

static func state(id: String) -> String:
	var e := of(id)
	if int(e.n) == 0: return "NOT FLOWN"
	var s := "" if is_equal_approx(float(e.k), 1.0) else " %+d%%" % int(round((float(e.k) - 1.0) * 100.0))
	return ("BORING" if int(e.fun) == 1 else "RIGHT" if e.ok else "TOO EASY" if int(e.last) < 0 else "TOO HARD" if int(e.last) > 0 else "BOSS TOO EASY" if int(e.boss_last) < 0 else "BOSS TOO HARD") + s
