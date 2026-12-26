class_name Dev
## The test lab: a file of its own (save_90) in which everything can be had for free. The three files of the player are only ever read.
## Opened with F12 or from the title. Menus: ui/dev_sheet.gd. In flight: play/dev_flight.gd.
const SLOT := 90
const RICH := 5000000
const REGIONS := ["earth", "moon", "mars", "ledger"]
const STARTS := ["Day one", "Earth, half way", "The Moon", "Mars", "The Ledger", "After the last war"]
## Typical purchases by region progress.
const KITS := [
	{"ship": "sparrow", "front": ["pulse", 1], "shield": ["shield_1", 1], "generator": ["gen_1", 1]},
	{"ship": "sparrow", "front": ["spread", 3], "front2": ["vulcan", 2], "missile": ["ms_dumb", 2], "left": ["side_drone", 2], "right": ["side_drone", 2], "special": ["sp_bomb", 1], "shield": ["shield_1", 3], "generator": ["gen_2", 2]},
	{"ship": "pickpocket", "front": ["wave", 3], "front2": ["scatter", 3], "missile": ["ms_heat", 2], "rear": ["rear_flank", 2], "left": ["side_missile", 3], "right": ["side_missile", 3], "special": ["sp_bomb", 2], "shield": ["shield_3", 2], "generator": ["gen_3", 2]},
	{"ship": "mule", "front": ["plasma", 3], "front2": ["autocannon", 2], "missile": ["ms_swarm", 3], "rear": ["rear_flak", 3], "left": ["side_gatling", 4], "right": ["side_gatling", 4], "special": ["sp_emp", 2], "shield": ["shield_3", 4], "generator": ["gen_4", 3]},
	{"ship": "stiletto", "front": ["lightning", 5], "front2": ["autocannon", 4], "missile": ["ms_torp", 3], "rear": ["rear_swarm", 3], "left": ["side_rocket", 4], "right": ["side_rocket", 4], "special": ["sp_beam", 2], "shield": ["shield_4", 5], "generator": ["gen_5", 3]},
	{"ship": "bottomline", "front": ["beam", 6], "front2": ["splitter", 5], "missile": ["ms_board", 4], "rear": ["rear_halo", 5], "left": ["side_lance", 5], "right": ["side_lance", 5], "special": ["sp_hole", 4], "shield": ["shield_5", 5], "generator": ["gen_5", 7]}]
## Damage per second that a pilot who spends every credit well has before each war: medians of six to eight whole careers, tools/career.gd, v25.
const MEASURED := [24, 150, 225, 305, 370, 450, 515, 585, 645, 710, 735, 865, 880, 1200, 1330, 1480, 1570, 1645, 1665, 1865]
const HUMAN := 0.7               ## people do not shop like calculators
static var god := false          ## nothing hurts
static var fuel := false         ## energy, overtime, specials and missiles never run out
static var meter := true         ## damage per second on the screen
static var pace := 1.0           ## speed of time
static var level := 7            ## of the parts handed out
static var late := false         ## flights start just before the boss

static func on() -> bool: return Game.slot == SLOT

static func enter() -> void:
	if not Game.load_slot(SLOT):
		Game.start_new(SLOT, "normal")
		start(2)

## A pilot as they would be at this point of the story, i into STARTS.
static func start(i: int) -> void:
	Game.p = Game.new_profile(Game.p.get("difficulty", "normal"))
	outfit(KITS[i])
	var far := clampi(i - 1, 0, 3)
	Game.p.regions = REGIONS.slice(0, far + 1)
	for r in 4: if r < far or i == 5: Game.p.done.append_array(Game.story(REGIONS[r]).map(func(m): return m.id))
	if i == 1: Game.p.done.append_array(["earth_1", "earth_2"])
	Game.p.stats.missions = [0, 3, 8, 14, 20, 30][i]
	Game.p.credits = [1000, 3000, 12000, 40000, 120000, RICH][i]
	Game.save()

## A typical pilot for this story war: the kit of the region, all levels moved until the guns do what pilots really have there.
static func pilot(m: Dictionary) -> void:
	var r := maxi(0, REGIONS.find(str(m.region)))
	var nr := int(m.get("order", 1))
	Game.p = Game.new_profile("normal")
	start(0 if r == 0 and nr == 1 else r + 1)
	Game.p.done = []
	for q in Tuning.wars():
		if q.id == m.id: break
		Game.p.done.append(q.id)
	if r > 0 or nr > 1:
		var want: float = MEASURED[r * 5 + nr - 1] * HUMAN
		var plain: Dictionary = Game.p.loadout.duplicate(true)
		var best := {}
		var off := INF
		for d in range(-4, 7):
			for sl in plain: if plain[sl] != null: Game.p.loadout[sl] = {"id": plain[sl].id, "lvl": clampi(int(plain[sl].lvl) + d, 1, Game.max_level(plain[sl].id))}
			var miss := absf(log(float(Contracts.strength().dps) / want))
			if miss < off:
				off = miss
				best = Game.p.loadout.duplicate(true)
		Game.p.loadout = best
	Game.save()

## One flight of the balance walk: no cheats, the whole mission, on the normal difficulty.
static func walk(m: Dictionary) -> void:
	god = false
	fuel = false
	pace = 1.0
	pilot(m)
	m = m.duplicate()
	m.walk = true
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
	var part := {"id": id, "lvl": mini(level, Game.max_level(id))}
	if DB.part(id).get("legend", false): part.merge({"found": true, "rare": 4, "clause": ""})
	var homes: Array = Game.homes(part)
	if homes.is_empty(): return false
	var free := homes.filter(func(sl): return Game.p.loadout[sl] == null)
	var sl: String = free[0] if not free.is_empty() else homes[0]
	if Game.p.loadout[sl] != null: Game.p.stash.append(Game.p.loadout[sl])
	Game.p.loadout[sl] = part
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

static func fly(def: Dictionary) -> void: Game.goto("mission", {"mission": Encounters.prepare(cut(def) if late else def)})
