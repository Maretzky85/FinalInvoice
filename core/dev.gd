class_name Dev
## The test lab: a file of its own (save_90) in which everything can be had for free. The three files of the player are only ever read.
## Opened with F12 or from the title: ui/lab.gd. In flight: play/dev_flight.gd, and ui/dev_sheet.gd in the pause menu.
const SLOT := 90
const RICH := 5000000
const REGIONS := ["earth", "moon", "mars", "ledger"]
const STARTS := ["Day one", "Earth, half way", "The Moon", "Mars", "The Ledger", "After the last war"]
## The story mission each of them stands before: they come with what it takes.
const FIRST := ["earth_1", "earth_3", "moon_1", "mars_1", "ledger_1", ""]
## Typical purchases by region progress.
const KITS := [
	{"ship": "sparrow", "front": ["pulse", 1], "shield": ["shield_1", 1], "generator": ["gen_1", 1]},
	{"ship": "sparrow", "front": ["spread", 3], "front2": ["vulcan", 2], "missile": ["ms_dumb", 2], "left": ["side_drone", 2], "right": ["side_drone", 2], "special": ["sp_bomb", 1], "shield": ["shield_1", 3], "generator": ["gen_2", 2]},
	{"ship": "pickpocket", "front": ["wave", 3], "front2": ["scatter", 3], "missile": ["ms_heat", 2], "rear": ["rear_flank", 2], "left": ["side_missile", 3], "right": ["side_missile", 3], "special": ["sp_bomb", 2], "shield": ["shield_3", 2], "generator": ["gen_3", 2]},
	{"ship": "mule", "front": ["plasma", 3], "front2": ["autocannon", 2], "missile": ["ms_swarm", 3], "rear": ["rear_flak", 3], "left": ["side_gatling", 4], "right": ["side_gatling", 4], "special": ["sp_emp", 2], "shield": ["shield_3", 4], "generator": ["gen_4", 3]},
	{"ship": "stiletto", "front": ["lightning", 5], "front2": ["autocannon", 4], "missile": ["ms_torp", 3], "rear": ["rear_swarm", 3], "left": ["side_rocket", 4], "right": ["side_rocket", 4], "special": ["sp_beam", 2], "shield": ["shield_4", 5], "generator": ["gen_5", 3]},
	{"ship": "bottomline", "front": ["beam", 6], "front2": ["splitter", 5], "missile": ["ms_board", 4], "rear": ["rear_halo", 5], "left": ["side_lance", 5], "right": ["side_lance", 5], "special": ["sp_hole", 4], "shield": ["shield_5", 5], "generator": ["gen_5", 7]}]
static var rules := LabRules.new()         ## the switches

const PROMISE := "Your three files are only read here, never written."
const PATH := "user://lab.json"
## What was chosen in the lab, kept in PATH together with the switches. The ship, its parts and the money are the pilot's own file.
## pilot: number of STARTS, "file0" to "file2", or "" = nobody knows any more; mission {kind: story_mission, job, shift, hole or recipe; id; sd: which job of that kind}
const DAY_ONE := {"pilot": "2", "mission": {"kind": "story_mission", "id": "moon_1", "sd": 1}}
static var setup := DAY_ONE.duplicate(true)
static var trial := false        ## a test is running: nothing of it is written down
static var walking := false      ## a flight of the balance walk: the switches are off for once

static func on() -> bool: return Game.slot == SLOT
static func trying() -> bool: return trial and on()

## Into the lab. A test that was flown is forgotten here: the file still has the pilot as he was before it.
static func enter() -> void:
	trial = false
	walking = false
	var known := FileAccess.file_exists(PATH)
	_recall()
	if not Game.load_slot(SLOT):
		Game.start_new(SLOT, "normal")
		fresh()
	elif not known: setup.pilot = ""

static func fresh() -> void:
	setup = DAY_ONE.duplicate(true)
	rules.reset()
	Game.p.difficulty = "normal"
	hire(setup.pilot)
	remember()

## Everything that is chosen, on disk.
static func remember() -> void:
	if walking: return
	var d := setup.duplicate(true)
	d.switches = rules.now
	var f := FileAccess.open(PATH, FileAccess.WRITE)
	if f: f.store_string(JSON.stringify(d))
	if on(): Game.save()

static func _recall() -> void:
	var d = JSON.parse_string(FileAccess.get_file_as_string(PATH)) if FileAccess.file_exists(PATH) else null
	if not d is Dictionary: d = {}
	setup = DAY_ONE.duplicate(true)
	if d.get("pilot") is String: setup.pilot = d.pilot
	if d.get("came") is String: setup.came = d.came
	if d.get("fair") is String: setup.fair = d.fair
	if d.get("mission") is Dictionary: setup.mission.merge(Migrate.lab(d.mission), true)
	rules.take(d.switches if d.get("switches") is Dictionary else {})

# ---------- the pilot and the ship ----------
static func who() -> String:
	if setup.pilot.begins_with("file"): return "Copy of file %d" % (int(setup.pilot.trim_prefix("file")) + 1)
	return STARTS[int(setup.pilot)] if setup.pilot != "" else "As you left them"

## keep: the ship of the lab stays, only the career behind it changes.
static func hire(id: String, keep := false) -> void:
	var mine := {"ship": Game.p.ship, "loadout": Game.p.loadout}
	if id.begins_with("file"):
		if not borrow(int(id.trim_prefix("file"))): return
	else:
		start(int(id))
		if FIRST[int(id)] != "": dress(typical(DB.item("missions", FIRST[int(id)])))
	setup.pilot = id
	setup.came = _ship_as_text()
	if keep: dress(mine)

## The ship is not the one the pilot came with any more. Unknown pilots count as changed.
static func changed() -> bool: return setup.get("came", "") != _ship_as_text()

## The ship was made fair (LabFit) and nobody has touched it since: it goes along to the next story mission.
static func fair() -> bool: return setup.get("fair", "") == _ship_as_text()
static func call_it_fair() -> void: setup.fair = _ship_as_text()

static func _ship_as_text() -> String:
	return "%s %s" % [Game.p.ship, " ".join(Game.SLOTS.map(func(sl):
		var it = Game.p.loadout[sl]
		return "-" if it == null else "%s:%d:%s" % [Arms.key(it), int(it.lvl), "+".join(it.get("mods", {}).values())]))]

## Ship and parts of another pilot {ship, loadout}.
static func dress(like: Dictionary) -> void:
	if not like.ship in Game.p.ships: Game.p.ships.append(like.ship)
	if Game.cargo_used() > int(DB.item("ships", like.ship).cargo): Cargo.clear()
	Game.p.ship = like.ship
	Game.p.loadout = like.loadout.duplicate(true)

static func board(ship: String) -> void:
	if not ship in Game.p.ships: Game.p.ships.append(ship)
	if Game.cargo_used() > int(DB.item("ships", ship).cargo): Cargo.clear()
	Game.use_ship(ship)

## "" = nothing. What is there already stays as it is, with its modifications.
static func put(sl: String, id: String) -> void:
	var it = Game.p.loadout[sl]
	if id == "": Game.p.loadout[sl] = null
	elif it == null or it.id != id: Game.p.loadout[sl] = part(id)

## The level the ship is at: that of its main gun, unless that one cannot go as far as the others.
static func level() -> int:
	var it = Game.p.loadout.front
	return int(rules.now.level) if it == null or int(it.lvl) == Game.max_level(it.id) and int(it.lvl) < int(rules.now.level) else int(it.lvl)

static func set_level(sl: String, to: int) -> void:
	var it = Game.p.loadout[sl]
	if it == null: return
	it.lvl = clampi(to, 1, Game.max_level(it.id))
	if it.has("flown"): it.flown = mini(int(it.flown), int(it.lvl))
	for t in it.get("mods", {}).keys(): if int(t) > int(it.lvl): it.mods.erase(t)

## A new part, as the lab hands it out.
static func part(id: String) -> Dictionary:
	var q := {"id": id, "lvl": mini(rules.now.level, Game.max_level(id))}
	if DB.part(id).get("legend", false): q.merge({"found": true, "rare": 4, "clause": ""})
	return q

## The first region of the story where every port sells things as good as this: 0 = Earth.
static func stage(w: Dictionary) -> int:
	for i in REGIONS.size():
		if DB.all("stations").all(func(l): return l.region != REGIONS[i] or l.has("system") or float(l.tech) >= float(w.get("tier", 1))): return i
	return REGIONS.size() - 1

const RANKS := ["", "ODD", "FOUND", "LEGEND"]
static func rank(w: Dictionary) -> int: return 3 if w.get("legend", false) else (2 if w.get("unique", false) or w.has("only_at") else (1 if w.has("odd") else 0))

## Everything there is of one kind of part, the plain and cheap ones first.
static func parts(kind: String) -> Array:
	var all := (DB.all("weapons") + DB.all("gear")).filter(func(w): return w.slot == kind)
	all.sort_custom(func(a, b): return [rank(a), int(a.get("tier", 1)), int(a.get("price", 0))] < [rank(b), int(b.get("tier", 1)), int(b.get("price", 0))])
	return all

# ---------- the mission ----------
static func sign_up(kind: String, id: String) -> void:
	setup.mission.kind = kind
	setup.mission.id = id

static func roll() -> void: setup.mission.sd = randi() % 9999

## The chosen mission for the pilot as he is now, the same every time. {} = there is no such thing any more.
static func mission() -> Dictionary:
	var q: Dictionary = setup.mission
	var here: String = DB.item("stations", Game.p.station).region
	match q.kind:
		"story_mission": return DB.item("missions", q.id) if DB.has("missions", q.id) else {}
		"job": return Jobs.make(q.id, here, int(q.sd), Pilot.power(), 3) if Jobs.KINDS.has(q.id) else {}
		"shift": return Jobs.endless()
		"hole": return Rifts.build(q.id, here) if DB.has("missions", q.id) else {}
		"recipe":
			for r in Recipe.mine(): if r.file == q.id and r.bad.is_empty(): return Recipe.build(r.recipe)
	return {}

## A pilot as they would be at this point of the story, i into STARTS.
static func start(i: int) -> void:
	Game.p = career(i, Game.p.get("difficulty", "normal"))
	Game.save()

static func career(i: int, difficulty := "normal") -> Dictionary:
	var was: Dictionary = Game.p
	Game.p = Game.new_profile(difficulty)
	outfit(KITS[i])
	var far := clampi(i - 1, 0, 3)
	Game.p.regions = REGIONS.slice(0, far + 1)
	for r in 4: if r < far or i == 5: Game.p.done.append_array(Game.story(REGIONS[r]).map(func(m): return m.id))
	if i == 1: Game.p.done.append_array(["earth_1", "earth_2"])
	Game.p.stats.missions = [0, 3, 8, 14, 20, 30][i]
	Game.p.credits = [1000, 3000, 12000, 40000, 120000, RICH][i]
	for l in DB.all("stations"): if l.region == REGIONS[far] and not l.has("system"):
		Game.p.station = l.id
		break
	var out: Dictionary = Game.p
	Game.p = was
	return out

## A typical pilot for this story mission: the ship and shield that pilots really have there, the guns of the region, their levels moved until they do what pilots really shoot with.
static func pilot(m: Dictionary) -> void:
	Game.p = typical(m)
	Game.save()

static func typical(m: Dictionary) -> Dictionary:
	var was: Dictionary = Game.p
	var r := maxi(0, REGIONS.find(str(m.region)))
	var nr := int(m.get("order", 1))
	Game.p = career(0 if r == 0 and nr == 1 else r + 1)
	var kit: Dictionary = KITS[0 if r == 0 and nr == 1 else r + 1].duplicate()
	kit.merge(Challenge.flown(m), true)
	outfit(kit)
	Game.p.done = []
	for q in Tuning.story_missions():
		if q.id == m.id: break
		Game.p.done.append(q.id)
	if r > 0 or nr > 1:
		var want: float = Challenge.typical(m)
		var plain: Dictionary = Game.p.loadout.duplicate(true)
		var best := {}
		var off := INF
		for d in range(-4, 7):
			for sl in plain: if plain[sl] != null and sl != "shield": Game.p.loadout[sl] = {"id": plain[sl].id, "lvl": clampi(int(plain[sl].lvl) + d, 1, Game.max_level(plain[sl].id))}
			var miss := absf(log(float(Pilot.strength().dps) / want))
			if miss < off:
				off = miss
				best = Game.p.loadout.duplicate(true)
		Game.p.loadout = best
	var out: Dictionary = Game.p
	Game.p = was
	return out

## One flight of the balance walk: no cheats, the whole mission, on the normal difficulty.
static func walk(m: Dictionary) -> void:
	if on(): remember()
	trial = true
	walking = true
	rules.honest()
	pilot(m)
	m = m.duplicate()
	m.walk = true
	m.lab = true
	Game.goto("mission", {"mission": m})

static func outfit(k: Dictionary) -> void:
	Game.p.ship = k.ship
	if not k.ship in Game.p.ships: Game.p.ships.append(k.ship)
	for sl in Game.SLOTS: Game.p.loadout[sl] = {"id": k[sl][0], "lvl": k[sl][1]} if k.has(sl) and Game.has_slot(sl) else null

## Copies one of the player's files into the lab.
static func borrow(i: int) -> bool:
	if Game.peek_slot(i).is_empty() or not Game.load_slot(i): return false
	Game.slot = SLOT
	Game.save()
	return true

## Puts a part on the ship, into the first slot it fits. What was there goes to the stash.
static func fit(id: String) -> bool:
	var new := part(id)
	var homes: Array = Game.homes(new)
	if homes.is_empty(): return false
	var free := homes.filter(func(sl): return Game.p.loadout[sl] == null)
	var sl: String = free[0] if not free.is_empty() else homes[0]
	if Game.p.loadout[sl] != null: Game.p.stash.append(Game.p.loadout[sl])
	Game.p.loadout[sl] = new
	Game.changed.emit()
	return true

static func open_all() -> void:
	Game.p.regions = REGIONS.duplicate()
	Game.p.stats.missions = maxi(30, int(Game.p.stats.missions))
	for s in DB.all("ships"): if not s.id in Game.p.ships: Game.p.ships.append(s.id)
	for q in DB.all("paints"): Paint.own(q.id)
	Game.changed.emit()

static func boss_time(def: Dictionary) -> float:
	var t: Array = def.get("events", []).filter(func(e): return e.has("boss")).map(func(e): return float(e.t))
	return maxf(0.0, t.min() - 6.0) if not t.is_empty() else 0.0

## The same mission without everything before its first boss.
static func cut(def: Dictionary) -> Dictionary:
	var from := boss_time(def)
	if from <= 0.0: return def
	var whole := def
	def = def.duplicate(true)
	def.whole = whole
	def.events = def.events.filter(func(e): return float(e.t) >= from)
	for e in def.events: e.t = float(e.t) - from
	return def

## The chosen test. It leads back to the lab (ui/results.gd), and nothing of it is kept.
static func fly() -> void:
	remember()
	trial = true
	var def := mission().duplicate()
	def.lab = true
	Game.goto("mission", {"mission": Encounters.prepare(cut(def) if rules.now.late else def)})
