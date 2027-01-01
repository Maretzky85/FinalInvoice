extends Node
## Economy rules + validation of every data file. Prints FAIL lines, then TEST OK or TEST FAILED.
var bad := 0
func ok(c: bool, what: String) -> void:
	if not c:
		bad += 1
		print("FAIL ", what)

const MOVES := ["straight","sine","dive","swoop","hover","chase","kamikaze","strafe","orbit","path","ground","ground_drive","hold","flyby","rise"]
const GUNS := ["aimed","fan","ring","spiral","rain","homing","laser","mine","wall"]
const BMOVES := ["sway","figure8","charge","hold"]
const FORMS := ["line","v","col","arc","rand","pair","wall","sides"]

const GROUPS := ["scripts", "migrate", "flights", "pilot", "threat", "wishes", "earned", "takeoff", "tape", "school", "economy", "hold", "refunds", "missiles", "clauses", "rarity", "legends", "challenge", "push", "padmap", "gpu", "elites", "surprises", "guests", "luck", "graze", "pact", "goals", "scan", "smuggler", "odd", "odd_mods", "hits", "hired", "shots", "checklist", "trials", "lists", "compare", "lab", "keepers", "advice", "recipes", "walk", "stance", "modules", "crew", "forms", "bounties", "quote", "new_year", "paints", "content", "campaign", "jobs", "privateer", "streaks", "rifts", "places", "bars", "looks", "voices"]
func _ready() -> void:
	seed(5)
	Game.slot = 97
	var args := OS.get_cmdline_user_args()          # names of groups to run; none = all
	for g in GROUPS:
		if not args.is_empty() and not g in args: continue
		seed(5)
		var t := Time.get_ticks_msec()
		await call(g)
		print("%-10s %.1f s" % [g, (Time.get_ticks_msec() - t) / 1000.0])
	DirAccess.remove_absolute(Game.save_path(97))
	print("TEST OK" if bad == 0 else "TEST FAILED: %d" % bad)
	get_tree().quit(0 if bad == 0 else 1)

## Which rules come with which flight, asked the way everybody asks.
func flights() -> void:
	Game.p = Dev.career(3)
	for k in Jobs.KINDS.keys() + DB.all("missions").filter(func(m): return m.has("kind")).map(func(m): return m.kind): ok(Flight.KINDS.has(k), "a kind of flight without rules: " + k)
	for k in Flight.KINDS: for rule in (Flight.KINDS[k][1] if Flight.KINDS[k].size() > 1 else {}): ok(rule in Flight.new(), "%s: no such rule as %s" % [k, rule])
	for t in Flight.TYPES: for rule in Flight.TYPES[t]: ok(rule in Flight.new(), "no such rule as " + rule)
	var story := Flight.of(DB.item("missions", "moon_2"))
	ok(story.type == Flight.Type.STORY and story.takes_small_print and not story.counts_as_job and not story.for_a_company, "a story mission")
	var job := Flight.of(Jobs.make("patrol", "earth", 1, 0.3))
	ok(job.type == Flight.Type.JOB and job.counts_as_job and job.for_a_company and job.allows_surprises and not job.keeps_all_on_death, "a job")
	var endless := Flight.of(Jobs.endless())
	ok(endless.type == Flight.Type.JOB and endless.keeps_all_on_death and not endless.counts_as_job and not endless.takes_small_print, "The Endless Shift")
	var ambush := Flight.of(Jobs.make("ambush", "earth", 1, 0.3))
	ok(ambush.type == Flight.Type.AMBUSH and not ambush.counts_as_job and not ambush.for_a_company and not ambush.allows_surprises, "an ambush")
	var rift := Flight.of(Rifts.build("rift_1", "earth"))
	ok(rift.type == Flight.Type.RIFT and rift.sets_own_strength and not rift.for_a_company, "a rift")
	ok(Flight.of(School.def()).type == Flight.Type.TRAINING, "orientation")
	for q in [["a job", Jobs.make("patrol", "earth", 1, 0.3), 1], ["a rift", Rifts.build("rift_1", "earth"), 0], ["an ambush", Jobs.make("ambush", "earth", 1, 0.3), 0]]:
		var was := int(Game.p.stats.get("jobs", 0))
		Game.finish_mission(q[1], {"win": true, "money": 100, "kills": 50, "total": 50})
		ok(int(Game.p.stats.get("jobs", 0)) - was == q[2], "signed contracts after " + q[0])
	var ev := range(9).map(func(i): return {"t": 100.0 + i, "say": "x"})
	ok(Surprise.moment({"id": "t", "kind": "patrol", "events": ev}) > 0.0, "a patrol can be interrupted")
	ok(Surprise.moment({"id": "t", "kind": "chase", "events": ev}) < 0.0, "a train robbery is not")

## The two measures of a pilot.
func pilot() -> void:
	Game.p = Game.new_profile()
	var bare := Pilot.strength()
	ok(Pilot.power() >= 0.0 and Pilot.power() < 0.2 and bare.dps >= 20.0, "a beginner")
	var gun = Game.p.loadout.front
	Game.p.loadout.front2 = gun.duplicate()
	ok(is_equal_approx(Pilot.strength().dps, bare.dps), "a second main gun of the same kind adds nothing")
	Game.p.loadout.front = null
	ok(is_equal_approx(Pilot.strength().dps, bare.dps), "whichever slot it is in")
	Game.p.loadout.shield = null
	ok(is_equal_approx(Pilot.strength().tough, float(DB.item("ships", Game.p.ship).hull)), "without a shield only the hull counts")
	Game.p = Dev.career(3)
	var rich := Pilot.strength()
	ok(rich.dps > bare.dps and rich.tough > bare.tough and Pilot.power() > 0.2 and Pilot.power() <= 1.0, "a later pilot is more of everything")
	Game.p.flags.module = "drone_boost"
	var helped := Pilot.strength()
	ok(is_equal_approx(helped.tough, rich.tough) and helped.dps > rich.dps, "a sidekick boost counts, and only for the guns")
	ok(is_equal_approx(Pilot.budget().dps - helped.dps, Arms.dps_of(Game.p.loadout.rear) * float(DB.item("ships", Game.p.ship).get("fire", 1.0)) * 0.6), "the workshop shows the same, but for the rear gun")
	Game.p.loadout.left = null
	Game.p.loadout.right = null
	var alone: float = Pilot.strength().dps
	Game.p.flags.module = ""
	ok(is_equal_approx(Pilot.strength().dps, alone), "no sidekicks, nothing to boost")

## Every flight can say before takeoff how strong its enemies are, and the mission flies with just that.
func threat() -> void:
	Game.p = Dev.career(3)
	var story := DB.item("missions", "mars_3")
	var calm := Threat.of(story)
	ok(calm.wage == 1.0 and calm.boss == Tuning.boss(story) and calm.shot == 1.0, "a story mission")
	Game.p.flags.tries = {"mars_3": 2}
	ok(Threat.of(story).dmg < calm.dmg * 0.8 and Threat.of(story).hp < calm.hp, "lost tries make it easier")
	Game.p.flags.tries = {}
	Game.p.difficulty = "hard"
	ok(Threat.of(story).hp > calm.hp and Threat.of(story).shot > calm.shot, "a harder level")
	Game.p.difficulty = "normal"
	var job := Jobs.make("patrol", "mars", 1, 0.5, 3)
	job.riders = []
	var plain := Threat.of(job)
	for r in DB.all("riders"):
		job.riders = [r.id]
		var t := Threat.of(job)
		ok(is_equal_approx(t.hp, plain.hp * float(r.fx.get("foe_hp", 1.0))) and is_equal_approx(t.fire, plain.fire * float(r.fx.get("foe_fire", 1.0))), "small print: " + r.id)
	var rift := Rifts.build("rift_1", "moon")
	rift.riders = []
	ok(is_equal_approx(Threat.of(rift).wage, float(rift.tune.pay)) and is_equal_approx(Threat.of(rift).dmg, float(Game.diff().dmg) * float(rift.tune.dmg)), "a rift brings its own")
	Game.p.flags.year = 1
	job.riders = []
	ok(is_equal_approx(Threat.of(job).wage, Jobs.year_pay(job)) and Threat.of(job).wage > 1.0, "another year pays better")
	ok(Threat.of(job, false).wage == 1.0, "unless nobody is looking")
	Game.p.flags.year = 0
	for def in [story, job, rift]:
		var want := Threat.of(def)
		var m := _flight(def)
		ok(m.threat == want and m.tally.wage == want.wage, "%s is flown as announced" % def.id)
		m.free()

## What the purse can pay for: together, not one or the other.
func wishes() -> void:
	Game.p = Dev.career(2)
	var costs := []
	for sl in Loadout.SLOTS:
		var q = Game.p.loadout[sl]
		if q != null and int(q.lvl) < Loadout.max_level(q.id): costs.append(Loadout.upgrade_cost(q.id, int(q.lvl)))
	costs.sort()
	for n in [0, 1, 3, costs.size()]:
		Game.p.credits = costs.slice(0, n).reduce(func(a, b): return a + b, 0)
		ok(Advice.temptation().can == n, "money for %d upgrades, promised %d" % [n, Advice.temptation().can])
	Game.p.credits = costs[-1]
	ok(Advice.temptation().can < costs.size(), "the dearest one, or some of the others")
	ok(int(Advice.temptation().next.cost) > int(Game.p.credits), "the wish is just out of reach")
	Game.p.loadout.front2 = {"id": "vulcan", "lvl": 7}
	Game.p.loadout.front = null
	ok(is_equal_approx(Pilot.budget({}, "committee").dps, Pilot.budget({"front2": null}, "committee").dps), "a ship without a main gun does not count one")

## "Total earned" counts what was earned. Money that only comes back does not.
func earned() -> void:
	Game.p = Dev.career(2)
	Game.p.credits = 100000
	var was := int(Game.p.stats.earned)
	Game.p.loadout.front = {"id": "pulse", "lvl": 1}
	ok(Loadout.upgrade("front") and Loadout.upgrade("front") and Loadout.downgrade("front") and Loadout.downgrade("front") and int(Game.p.credits) == 100000, "up and down again costs nothing")
	ok(int(Game.p.stats.earned) == was, "a refund is no income")
	Loadout.give_part({"id": "vulcan", "lvl": 3})
	var worth := Loadout.value(Game.p.stash[-1])
	Loadout.sell_stash(Game.p.stash.size() - 1)
	ok(worth > 0 and int(Game.p.credits) == 100000 + worth and int(Game.p.stats.earned) == was, "nor is a sale")
	ok(Loadout.buy_back(0) and int(Game.p.credits) == 100000 and Game.p.stash[-1].id == "vulcan", "bought back for the same money")
	Encounters.apply({"cr": 1}, [])
	ok(int(Game.p.stats.earned) > was and int(Game.p.stats.earned) - was == int(Game.p.credits) - 100000, "a gift is")

## Every door into a flight leads to the same one, and it can be flown again.
func takeoff() -> void:
	Game.p = Dev.career(3)
	var buff: String = DB.all("buffs")[0].id
	for late in [false, true]:
		Game.p.flags.buffs = [buff]
		var flown := Takeoff.of(DB.item("missions", "mars_2"), late)
		ok(flown.buffs == [buff] and Encounters.buffs().is_empty(), "the buff is used, late start: %s" % late)
		for from_boss in [false, true]:
			var twice := Takeoff.again(flown, from_boss)
			ok(twice.get("buffs", []) == [buff], "and still there the second time, late start: %s, then %s" % [late, from_boss])
			ok(Takeoff.boss_time(twice) > 0.0 or from_boss, "all of it, or only the end")
	var job := Jobs.make("patrol", "mars", 1, 0.5, 2)
	job.riders = []
	Game.p.stats.missions = 20
	ok(Pact.toggle(job, Pact.choices(job)[0].id) and Takeoff.of(job).riders.size() == 1 and Takeoff.of(job).own.size() == 1, "the pilot's own small print is signed")
	# the lab offers what the port offers
	Dev.fresh()
	Dev.sign_up("job", "patrol")
	for l in DB.all("stations"):
		Game.p.station = l.id
		var want := Jobs.make("patrol", Systems.of(l.id), int(Dev.setup.mission.sd), Pilot.power(), 3)
		ok(Dev.mission().scene == want.scene and Dev.mission().events.size() == want.events.size(), "%s: the lab flies %s, the port %s" % [l.id, Dev.mission().scene, want.scene])
		for q in [["job", "duel"], ["hole", "rift_1"]]:
			Dev.sign_up(q[0], q[1])
			ok(DB.has("regions", str(Dev.mission().region)) and LabFit.words(LabFit.of(Dev.mission())).size() == 2, "%s: the lab knows where %s is" % [l.id, q[1]])
		Dev.sign_up("job", "patrol")

## Files of events: numbered parts of one session, the oldest make room.
func tape() -> void:
	var dir := "user://test_tape"
	for f in Tape.files(dir): DirAccess.remove_absolute(f)
	var t := Tape.new(dir, 3)
	t.flush()
	ok(t.is_blank() and Tape.files(dir).is_empty(), "nothing happened, nothing written")
	for i in Tape.FULL + 1: t.add(i * 0.1, "x", {"i": i})
	ok(Tape.files(dir).size() == 1 and t.events.size() == 1 and not t.is_blank(), "a full part is written at once")
	t.flush()
	var all := Tape.files(dir).map(func(f): return JSON.parse_string(FileAccess.get_file_as_string(f)))
	ok(all.size() == 2 and all[0].session == all[1].session and int(all[0].part) == 0 and int(all[1].part) == 1 and all[0].events.size() == Tape.FULL, "two parts of one session")
	for k in ["session", "install", "part", "version", "system", "started", "events"]: ok(all[0].has(k), "tools and server need " + k)
	for i in 3:
		t.add(0.0, "y", Tape.short({"text": "z".repeat(999), "n": 1}))
		t.flush()
	ok(Tape.files(dir).size() == 3 and JSON.parse_string(FileAccess.get_file_as_string(Tape.files(dir)[-1])).events[0][2].text.length() == Tape.LONG, "the oldest are gone, long texts are cut")
	var was := t.session
	t.add(0.0, "secret", {})
	t.rewind()
	ok(t.is_blank() and t.session != was, "a new session knows nothing of the old one")
	for f in Tape.files(dir): DirAccess.remove_absolute(f)
	DirAccess.remove_absolute(dir)

## Files as version 0.59 wrote them, read by this one: nothing of the player's is lost, and it happens once.
func migrate() -> void:
	var path := Game.save_path(97)
	var kept := path.replace(".json", ".v1.json")
	var old := JSON.stringify({"version": 1, "difficulty": "hard", "credits": 4321, "day": 9, "seed": 77, "loc": "moon_casino", "cargo": {"noodles": 3, "scrap": 2, "gone": 4}, "ship": "mule", "ships": ["sparrow", "mule"], "stash": [{"id": "vulcan", "lvl": 3, "clause": "overtime", "found": true}],
		"done": ["earth_1", "earth_2"], "regions": ["earth", "moon"], "stats": {"kills": 50, "missions": 12, "contracts": 7},
		"flags": {"used_fury": true, "overtime": [{"time": 300, "kills": 9, "money": 5, "shift": 2, "day": 3}], "overtime_best": {"time": 300, "kills": 9, "money": 5, "runs": 4}, "last_job": {"kind": "overtime", "win": false}, "module": "fury_plus", "modules": ["ram", "fury_plus"], "rep": {"grave": 12}, "paid": {"noodles": 50.0, "scrap": 5}, "prices": {"earth_port": {"noodles": [20, 3]}}, "depth": {}, "news": [{"id": "air_leak", "until": 12}], "news_day": 9, "dock_lit": ["jobs", "market"]}})
	FileAccess.open(path, FileAccess.WRITE).store_string(old)
	ok(str(Game.peek_slot(97).station) == "moon_casino" and FileAccess.get_file_as_string(path) == old and not FileAccess.file_exists(kept), "a look at an old file changes nothing on disk")
	ok(Game.load_slot(97), "an old file loads")
	for again in 2:
		var p := Game.p
		ok(p.station == "moon_casino" and int(p.credits) == 4321 and p.ship == "mule" and p.difficulty == "hard" and int(p.version) == Migrate.VERSION, "place, money and ship")
		ok(int(p.stats.jobs) == 7 and int(p.stats.missions) == 12 and int(p.stats.deaths) == 0, "jobs flown; what the old file lacks is filled in")
		ok(p.flags.endless.size() == 1 and int(p.flags.endless_best.runs) == 4 and int(Jobs.endless().records.time) == 300, "records of The Endless Shift")
		ok(p.flags.used_overtime and p.flags.last_job.kind == "endless" and Module.fitted() == "overtime_plus" and p.flags.modules == ["ram", "overtime_plus"], "hint, last job, modules")
		ok(p.stash[0].clause == "overtime" and Companies.rep("grave") == 12, "the clause of a part and the opinions stay")
		ok(int(p.flags.owed) == 3 * 50 + 2 * 20 and p.cargo.is_empty() and p.flags.dock_lit == ["jobs"] and not ["paid", "prices", "depth", "news", "news_day"].any(func(k): return p.flags.has(k)), "the market closed: the hold is owed, %s" % p.flags.get("owed"))
		ok(not p.has("loc") and not p.stats.has("contracts") and not ["used_fury", "overtime", "overtime_best"].any(func(k): return p.flags.has(k)), "no old names left")
		ok(FileAccess.get_file_as_string(kept) == old, "the old file is kept beside it")
		Game.save()
		Game.p = {}
		ok(Game.load_slot(97), "and loads again as a new one")
	for lost in [true, false]:
		var r := Game.finish_mission({"id": "x", "region": "earth"}, {"win": not lost, "money": 0, "kills": 1, "total": 9, "best_combo": 1})
		ok(r.lines.any(func(l): return "market" in l[0] and int(l[1]) == 190) == lost and not Game.p.flags.has("owed"), "paid once, on the first invoice, even after a crash")
	DirAccess.remove_absolute(kept)
	var mine := {"music": 0.1, "keys": {"fury": [70], "fire": [32]}, "pads": {"fury": ["b0"]}, "pad_book": {"Deck": {"pads": {"fury": ["b9"]}, "swap_ab": true}, "Other": {}}}
	for again in 2:
		mine = Migrate.settings(JSON.parse_string(JSON.stringify(mine)))
		ok(mine.keys == {"overtime": [70.0], "fire": [32.0]} and mine.pads == {"overtime": ["b0"]} and mine.pad_book.Deck == {"pads": {"overtime": ["b9"]}, "swap_ab": true} and mine.music == 0.1, "own keys and buttons")
	for odd in [{}, {"flags": null, "stats": 3}, {"keys": null, "pad_book": {"x": null}}]: ok(int(Migrate.profile(odd.duplicate()).version) == Migrate.VERSION and int(Migrate.settings(odd.duplicate()).version) == Migrate.VERSION, "a damaged file does not stop it")
	ok(Migrate.lab({"kind": "war", "id": "moon_1"}).kind == "story_mission" and Migrate.lab({"kind": "job"}).kind == "job", "the lab's mission")
	var r = Recipe.read('Here you are: {"name": "Old", "world": "moon", "beats": ["hello", {"drop": "fury"}]}')
	ok(r.beats[1].drop == "overtime" and Recipe.check(r).is_empty(), "a recipe from before still flies: %s" % [Recipe.check(r)])

## Every script compiles, also those that are only loaded when somebody opens a shop.
func scripts(dir := "res://") -> void:
	for f in DirAccess.get_files_at(dir):
		if f.ends_with(".gd"): ok(load(dir.path_join(f)).can_instantiate(), "does not compile: " + dir.path_join(f))
	for d in DirAccess.get_directories_at(dir):
		if not d.begins_with(".") and d != "build": scripts(dir.path_join(d))

## Goods come aboard, are lost, or are paid out on landing.
func hold() -> void:
	for way in ["crash", "patrol", "thieves", "contraband thieves"]:
		Game.p = Game.new_profile()
		Game.p.stats.missions = 5
		var g := "fun" if way in ["patrol", "contraband thieves"] else "noodles"
		Cargo.add(g, 5)
		match way:
			"crash", "patrol": Game.finish_mission({"id": "x", "region": "earth"}, {"win": way == "patrol", "money": 0, "kills": 1, "total": 9, "best_combo": 1, "customs": "seized" if way == "patrol" else ""})
			"thieves": Encounters.apply({"lose": 1.0}, [])
			"contraband thieves": Encounters.apply({"lose_illegal": true}, [])
		ok(Cargo.have(g) == 0 and Game.p.cargo.is_empty(), way + ": still aboard: %d" % Cargo.have(g))
	# coming home pays for all of it, also after loading the file
	Game.p = Game.new_profile()
	Cargo.add("noodles", 2)
	Cargo.add("scrap", 3)
	Game.p = JSON.parse_string(JSON.stringify(Game.p))
	var home := Game.finish_mission({"id": "x", "region": "earth"}, {"win": true, "money": 0, "kills": 1, "total": 9, "best_combo": 1, "crates": {"bolts": 1}})
	ok(_delivered(home) == 2 * 36 + 3 * 20 + 92 and Game.p.cargo.is_empty(), "the hold brings %d" % _delivered(home))
	# a full hold takes no more
	ok(Cargo.add("scrap", 999) == Game.cargo_max() and Cargo.room() == 0 and Cargo.add("noodles", 1) == 0, "a full hold")
	ok(Cargo.remove("scrap", 999) == Game.cargo_max() and Cargo.remove("scrap", 1) == 0 and Game.p.cargo.is_empty(), "an empty hold")
	for g in DB.all("goods"): ok(int(g.base) > 0, g.id + ": no price")

## Automatic missiles: only when switched on, only while firing, only when they will hit something.
func missiles() -> void:
	Game.p = Game.new_profile()
	Game.p.loadout.missile = {"id": "ms_dumb", "lvl": 1}
	var m := Mission.new()
	m.def = {"id": "t", "region": "earth", "scene": "farms", "events": [{"t": 999.0, "spawn": "earth_dart"}]}
	m.manual = true
	m.god = true
	add_child(m)
	for i in 120: m.step(1.0 / 60)
	var r := m.player.rack
	var full := r.tubes
	var fly := func(on: bool, fire: bool, dx: float) -> bool:
		Game.p.flags["auto_missile"] = on
		r.fill()
		r.cd = 0.0
		var e := Enemy.new()
		m.add_child(e)
		e.setup(m, DB.item("enemies", "earth_dart"), m.player.pos + Vector2(dx, -8), 1.0)
		e.off = false            # on the screen
		m.enemies.append(e)
		m.player.input.fire = fire
		m.player.input.missile = false
		r.step(1.0 / 60)
		m.player.input.fire = false
		m.enemies.erase(e)
		e.free()
		return r.tubes < full
	ok(not fly.call(false, true, 0.0), "missiles do not fire by themselves unless asked to")
	ok(fly.call(true, true, 0.0), "autofire shoots at somebody ahead")
	ok(not fly.call(true, false, 0.0), "autofire waits for the trigger")
	ok(not fly.call(true, true, 9.0), "autofire does not waste missiles")
	m.free()

## ORIENTATION: every lesson can be passed, nobody dies, and the real pilot comes back untouched.
func school() -> void:
	Game.p = Game.new_profile()
	Game.p.credits = 777
	var real := Game.p
	var before := JSON.stringify(real)
	Game.settings.erase("trained")
	var m := Mission.new()
	m.def = School.def()
	m.manual = true
	add_child(m)
	ok(not is_same(Game.p, real) and Game.p.loadout.front2 != null, "school: a pilot of its own")
	var seen := []
	var p := m.player
	for k in 60 * 240:
		if m.state == "done": break
		var l: String = m.school.lesson()
		if l != "" and not l in seen: seen.append(l)
		var e := m.nearest(p.pos, 99.0)
		p.input = {"move": Vector2(sin(k * 0.05), 0) if l in ["", "move"] else Vector2(clampf((e.pos.x if e else 0.0) - p.pos.x, -1, 1), 0), "fire": true, "special": false, "overtime": l == "overtime" and m.school.t > 2.0, "swap": k % 30 == 0 and p.guns.active != ("front2" if l == "plate" else "front"),
			"missile": l == "missile" and e != null and absf(e.pos.x - p.pos.x) < 1.0, "mode": false, "dump": false}
		m.step(1.0 / 60)
	ok(m.state == "done" and seen == School.LESSONS.map(func(q): return q.id), "school: all lessons in order, stuck in " + str(seen) + " after %d s" % int(m.clock))
	ok(not p.dead and Game.settings.get("trained", false) and "start" in Lessons.known(), "school: passed, and the basics are not explained again")
	ok(is_same(Game.p, real) and JSON.stringify(real) == before, "school: the real pilot is back, untouched")
	print("school takes %d s" % int(m.clock))
	m.free()

func economy() -> void:
	Game.p = Game.new_profile()
	Game.p.credits = 50000
	var c := 50000
	ok(Loadout.buy_part("spread", "front"), "buy spread")
	ok(Game.p.stash.size() == 1 and Game.p.stash[0].id == "pulse", "old gun goes to the stash")
	for i in 9: Loadout.upgrade("front")
	ok(int(Game.p.loadout.front.lvl) == Loadout.max_level("spread"), "upgrade to max")
	ok(Loadout.equip_from_stash(0, "front"), "swap back")
	Loadout.sell_stash(0)
	ok(int(Game.p.credits) == c, "full refund, got %d" % Game.p.credits)
	ok(not Loadout.unequip("front"), "front gun cannot be removed")
	ok(not Loadout.buy_part("spread", "rear"), "front gun does not fit the rear")
	Loadout.buy_part("spread", "front")
	var before := int(Game.p.credits)
	Loadout.upgrade("front"); Loadout.downgrade("front")
	ok(int(Game.p.credits) == before, "downgrade refunds")
	var bills := []
	var note := func(n: int, what: String): bills.append([n, what])
	Game.receipt.connect(note)
	before = int(Game.p.credits)
	Loadout.upgrade("front")
	ok(bills.size() == 1 and bills[0][0] == int(Game.p.credits) - before and "level 2" in bills[0][1], "an upgrade tells what was paid for: %s" % [bills])
	Loadout.downgrade("front")
	for q in ["pulse", "spread"]:
		Loadout.buy_part(q, "front")
		Loadout.sell_stash(Game.p.stash.size() - 1)
	ok(int(Game.p.credits) == before, "buying and selling there and back costs nothing")
	Game.receipt.disconnect(note)
	Game.p.credits = 10
	ok(not Loadout.upgrade("front"), "no credit, no upgrade")
	Game.p.credits = 100
	var r := Game.finish_mission({"id": "x", "region": "earth"}, {"win": false, "money": 50, "kills": 1, "total": 9, "best_combo": 1})
	ok(int(Game.p.credits) >= 0, "death never bankrupts below zero")
	ok(r.grade == "F", "death grade")
	Game.save()
	var p := JSON.stringify(Game.p)
	Game.p = {}
	ok(Game.load_slot(97) and Game.p.size() > 5 and p.length() > 100, "save and load")
	for s in DB.all("ships"):
		Game.p = Game.new_profile()
		Game.p.credits = 9999999
		ok(Loadout.buy_ship(s.id), "buy ship " + s.id)
		for sl in Loadout.SLOTS: ok(Loadout.has_slot(sl) or Game.p.loadout[sl] == null, "%s has a part in a missing slot %s" % [s.id, sl])

func model_ok(id: String) -> bool:
	var b := id.split("/")
	if b.size() != 2 or not ResourceLoader.exists("res://models/%s.gd" % b[0]): return false
	var n = load("res://models/%s.gd" % b[0]).build(b[1])
	if n == null: return false
	n.free()
	return true

func check_guns(gs: Array, w: String) -> void:
	for g in gs:
		ok(g.get("type", "?") in GUNS, w + ": gun type " + str(g.get("type")))
		ok(float(g.get("every", 0)) > 0.0, w + ": gun without 'every'")

func content() -> void:
	for cat in ["weapons", "gear", "ships"]:
		for w in DB.all(cat):
			for k in ["name", "desc", "price"]: ok(w.has(k), "%s %s lacks %s" % [cat, w.id, k])
			if w.has("model"): ok(model_ok(w.model), "model of " + w.id)
	for e in DB.all("enemies"):
		if e.id.begins_with("t_"): continue
		for k in ["name", "model", "hp", "r", "pay", "move"]: ok(e.has(k), "enemy %s lacks %s" % [e.id, k])
		ok(model_ok(e.model), "model of " + e.id)
		if e.has("turret"): ok(model_ok(e.turret), "turret of " + e.id)
		ok(e.move.type in MOVES, "%s: move %s" % [e.id, e.move.type])
		check_guns(e.get("guns", []), e.id)
	for b in DB.all("bosses"):
		if b.id.begins_with("t_"): continue
		ok(model_ok(b.model), "model of " + b.id)
		var ids := []
		for q in b.get("parts", []):
			ids.append(q.id)
			ok(q.has("model") and model_ok(q.model), "%s: model of part %s" % [b.id, q.id])
			check_guns(q.get("guns", []), b.id + "." + q.id)
		for q in b.get("shielded_by", []): ok(q in ids, "%s shielded_by unknown %s" % [b.id, q])
		ok(float(b.phases[-1].get("until", 0)) == 0.0, b.id + ": last phase must have until 0")
		for ph in b.phases:
			check_guns(ph.get("guns", []), b.id)
			ok(ph.get("move", {"type": "sway"}).type in BMOVES, "%s: boss move" % b.id)
			if ph.has("adds"): ok(DB.has("enemies", ph.adds.enemy), b.id + ": adds " + str(ph.adds.enemy))
		if b.has("loot"): ok(DB.has("weapons", b.loot) or DB.has("gear", b.loot), b.id + ": loot")
	for m in DB.all("missions"):
		ok(DB.has("regions", m.region), m.id + ": region")
		var last := -1.0
		for e in m.events:
			ok(float(e.t) >= last, "%s: events out of order at %s" % [m.id, e.t])
			last = float(e.t)
			if e.has("spawn"):
				ok(DB.has("enemies", e.spawn), "%s: enemy %s" % [m.id, e.spawn])
				ok(e.get("form", "line") in FORMS, "%s: form %s" % [m.id, e.get("form")])
			if e.has("boss"): ok(DB.has("bosses", e.boss), "%s: boss %s" % [m.id, e.boss])
			if e.has("say"): ok(DB.has("characters", e.get("who", "handler")) or e.has("name"), "%s: speaker %s" % [m.id, e.get("who")])
		for b in m.get("brief", []): ok(DB.has("characters", b.who), "%s: brief speaker %s" % [m.id, b.who])
	for l in DB.all("stations"):
		ok(DB.has("systems", Systems.of(l.id)) and DB.has("regions", l.region) and l.has("bar"), "%s: system, region or bar" % l.id)

## The whole story in order: everything unlocks, jobs can be made everywhere.
func campaign() -> void:
	Game.p = Game.new_profile()
	for reg in DB.all("regions"):
		ok(reg.id in Game.p.regions, "region %s never unlocked" % reg.id)
		if not DB.has("pools", reg.id):
			ok(false, "no pool for " + reg.id)
			continue
		var guard := 0
		while not Game.next_story(reg.id).is_empty() and guard < 20:
			guard += 1
			Game.finish_mission(Game.next_story(reg.id), {"win": true, "money": 1000, "kills": 90, "total": 100, "best_combo": 20, "hits": 3})
		ok(guard >= 5, "%s has %d story missions" % [reg.id, guard])
	for l in DB.all("stations"):
		var c := Game.jobs(l.id)
		ok(c.size() >= 2, "contracts at " + l.id)
		for m in c: ok(m.events.size() > 10, "contract content at " + l.id)
	ok(Jobs.make("ambush", "earth", 4, 0.3).events.size() > 5, "ambush")
	var was: Dictionary = Game.p.loadout.duplicate(true)
	for sl in ["front", "front2", "rear", "left", "right"]: Game.p.loadout[sl] = null
	var weak := Challenge.of(Jobs.make("patrol", "earth", 4, 0.2, 3))
	Game.p.loadout.front = {"id": "vulcan", "lvl": 9}
	var strong := Challenge.of(Jobs.make("patrol", "earth", 4, 0.2, 3))
	ok(weak.is_empty() and float(strong.get("hp", 1.0)) > 1.1, "side jobs match a strong pilot, never a weak one: %s %s" % [weak, strong])
	Game.p.loadout = was
	var last := ""
	for i in 12:
		for e in Jobs.make("hunt", "lost", i, 0.2).events:
			if not e.has("boss"): continue
			ok(e.boss != last, "never the same target twice in a row")
			last = e.boss
			Game.p.flags.last_mini = last
	ok(last != "", "a hunt has a target")
	Game.p.flags.erase("last_mini")

func clauses() -> void:
	for i in 300:
		var q := Arms.roll(1.0 + i % 4)
		ok(Arms.of(q).size() > 3 and Arms.title(q) != "", "roll")
	for w in DB.all("weapons"):
		for c in Arms.clauses_for(w.id):
			var a := Arms.dps_of({"id": w.id, "lvl": 3})
			var b := Arms.dps_of({"id": w.id, "lvl": 3, "clause": c.id})
			ok(w.slot == "special" or (b > a * 0.8 and b < a * 1.6), "%s + %s: %.0f -> %.0f" % [w.id, c.id, a, b])
	Game.p = Game.new_profile()
	var c0 := int(Game.p.credits)
	Loadout.give_part({"id": "vulcan", "lvl": 3, "clause": "lean", "found": true})
	Game.p.credits = 100000
	Loadout.equip_from_stash(0, "front")
	Loadout.upgrade("front")
	ok(not (Loadout.downgrade("front") and Loadout.downgrade("front")), "found level is not refundable")
	ok(int(Game.p.credits) == 100000, "found part upgrade refund")

## Money back: all of it until takeoff, 70% afterwards, and no way to make money out of it.
func refunds() -> void:
	Game.p = Game.new_profile()
	Game.p.credits = 100000
	var price := int(DB.part("spread").price)
	Loadout.buy_part("spread", "front")
	Loadout.set_level("front", 4)
	var paid := 100000 - int(Game.p.credits)
	ok(paid == price - Loadout.deal({"id": "spread", "lvl": 1}, 4) and Loadout.value(Game.p.loadout.front) == paid, "new: worth what was paid")
	Loadout.takeoff()
	ok(absi(Loadout.value(Game.p.loadout.front) - int(round(paid * 0.7))) <= 4, "flown: 70%%, is %d of %d" % [Loadout.value(Game.p.loadout.front), paid])
	var c := int(Game.p.credits)
	Loadout.upgrade("front"); Loadout.downgrade("front")
	ok(int(Game.p.credits) == c, "a new level on a used gun comes back in full")
	Loadout.downgrade("front")
	ok(int(Game.p.credits) == c + int(round(Loadout.upgrade_cost("spread", 3) * 0.7)), "a used level brings 70%")
	c = int(Game.p.credits)
	Loadout.upgrade("front"); Loadout.downgrade("front")
	ok(int(Game.p.credits) == c, "bought again, it is new again")
	ok(not Loadout.set_level("front", 99) and not Loadout.set_level("front", 0), "no levels that do not exist")
	Game.p.credits = 10
	ok(not Loadout.set_level("front", 7) and int(Game.p.credits) == 10, "no money, no deal, nothing taken")
	Game.p = Game.new_profile()
	Loadout.give_part({"id": "vulcan", "lvl": 2, "found": true, "rare": 2})
	var v := Loadout.value(Game.p.stash[0])
	Loadout.takeoff()
	ok(v > 0 and Loadout.value(Game.p.stash[0]) == v, "finds keep their scrap value")
	c = int(Game.p.credits)
	Loadout.mark_junk(0)
	Loadout.sell_parts(Loadout.junk())
	ok(int(Game.p.credits) == c + v and Game.p.stash.is_empty(), "junk sold")
	Game.p = JSON.parse_string(JSON.stringify(Game.p))
	ok(Loadout.buy_back(0) and int(Game.p.credits) == c and Game.p.stash.size() == 1, "bought back, after loading the file too")
	Loadout.sell_stash(0)
	Loadout.takeoff()
	ok(not Game.p.has("sold"), "after takeoff the counter is empty")
	var was = Game.settings.get("short_shelf", false)
	for l in DB.all("stations"):
		ok(DB.has("keepers", l.keeper.id), "%s has no opinions" % l.keeper.id)
		for sl in Loadout.SLOTS:
			Game.settings.short_shelf = false
			var all := Loadout.stock(sl, l.id)
			Game.settings.short_shelf = true
			var few := Loadout.stock(sl, l.id)
			ok(few.size() == mini(all.size(), Shelf.SIZE) and few == Loadout.stock(sl, l.id) and few.all(func(w): return w in all), "short shelf at %s, %s: %d of %d" % [l.id, sl, few.size(), all.size()])
			if not all.is_empty(): ok(all[0] in few, "the cheapest is always there")
	Game.settings.short_shelf = was

func rarity() -> void:
	var n := [0, 0, 0, 0, 0]
	var lucky := [0, 0, 0, 0, 0]
	for i in 4000:
		n[Rarity.roll()] += 1
		lucky[Rarity.roll(1.0)] += 1
	ok(n[1] > n[2] and n[2] > n[3] and n[3] > n[4] and n[4] > 40 and n[4] < 250, "rarity spread %s" % str(n))
	ok(lucky[0] == 0 and lucky[4] > n[4], "luck helps %s" % str(lucky))
	var old := {"id": "wave", "lvl": 3, "clause": "punitive", "found": true}
	var green := old.merged({"rare": 1})
	var gold := old.merged({"rare": 4})
	ok(Rarity.of(old) == 1 and is_equal_approx(Arms.dps_of(old), Arms.dps_of(green)), "finds from old saves keep their numbers")
	ok(is_equal_approx(Arms.dps_of(gold), Arms.dps_of(old) * 1.3) and Loadout.value(gold) > Loadout.value(old), "orange is stronger and dearer")
	for id in ["shield_1", "gen_1"]: ok(Arms.of({"id": id, "lvl": 1, "found": true, "rare": 4}).values() != Arms.of({"id": id, "lvl": 1}).values(), id + " gets better with rarity")
	for c in DB.all("elites"): ok(c.has("name") and c.has("color") and c.has("text"), "elite " + c.id)

func surprises() -> void:
	Game.p = Game.new_profile()
	for kind in Surprise.KINDS:
		for win in [true, false]:
			var m := Mission.new()
			m.manual = true
			m.def = DB.item("missions", "earth_3").duplicate(true)
			m.def.surprise = kind
			add_child(m)
			m.god = true
			var s := m.surprise
			ok(s.at > 25.0, kind + ": planned")
			m.def.events = m.def.events.filter(func(v): return v.has("spawn")).slice(0, 9)
			m.idx = 9
			m.def.events.append({"t": 900, "say": "x"})
			m.t = s.at
			m.player.pos = Vector2(0, 6)
			var most := 0
			for i in 60 * 34:
				m.step(1.0 / 60)
				most = maxi(most, s.mine.size())
				if win and i % 30 == 0 and (kind != "looter" or not s.bag.is_empty()):
					for e in s.mine.duplicate(): if not e.off and not e.dead: e.hurt(1e6)
				if s.at < 0.0: break
			ok(most > 0, "%s: came (%d)" % [kind, most])
			if win: ok(s.at < 0.0 and m.pickups.list.any(func(c): return c.kind == "case"), "%s: rewarded, got %d of %d" % [kind, s.got, s.want])
			elif kind == "looter": ok(s.at < 0.0 and s.mine.is_empty(), "looter gets away")
			m.free()

## Demolition targets are nobody's guests, and a guest is as tough as the rest of the job.
func guests() -> void:
	Game.p = Game.new_profile()
	for kind in Surprise.KINDS:
		var m := Mission.new()
		m.manual = true
		m.def = Jobs.make("raze", "earth", 3, 0.2)
		m.def.surprise = kind
		add_child(m)
		m.god = true
		m.player.pos = Vector2(0, 6)
		var fell := 0
		for i in 60 * 24:
			m.step(1.0 / 60)
			if m.surprise.on: break
			ok(m.surprise.mine.is_empty() or i % 60 > 0, kind + ": no guests before the surprise")
			for e in m.enemies: if e.has_meta("mark") and not e.off and not e.dead:
				e.hurt(1e6)
				fell += 1
		ok(fell > 3, "%s: buildings fell (%d)" % [kind, fell])
		ok(m.surprise.on or (int(m.tally.feats.get(kind, 0)) == 0 and m.pickups.list.filter(func(c): return c.kind == "case").size() + m.tally.loot.size() <= 2), kind + ": buildings hold no briefcases")
		for v in m.def.events: if v.has("spawn"): v.hp = 9.0
		ok(m.surprise.strength() == 9.0, "guests get the strength of the job")
		m.free()

## Losing an orange briefcase does not cost the luck; bringing it home does.
func luck() -> void:
	Game.p = Game.new_profile()
	Game.p.flags.dry = 6
	var orange := Arms.legend(2.0)
	var res := {"win": false, "kills": 0, "best_combo": 0, "hits": 30, "loot": [orange], "money": 10, "total": 10, "dry": 0}
	Game.finish_mission(DB.item("missions", "earth_2"), res.duplicate(true))
	ok(int(Game.p.flags.dry) == 6, "lost orange, same luck")
	res.win = true
	Game.finish_mission(DB.item("missions", "earth_2"), res.duplicate(true))
	ok(int(Game.p.flags.dry) == 0, "orange at home, luck starts again")
	Game.p = Game.new_profile()
	Game.p.stats.missions = 1
	Game.p.ships.append("pickpocket")
	ok(Rookie.open_now("hangar"), "two ships: the hangar stays open")

## A small mission without anything in it, for looking at one thing.
func _flight(def := {}) -> Mission:
	var m := Mission.new()
	m.manual = true
	m.god = true
	m.def = {"id": "t", "region": "earth", "scene": "farms", "events": [{"t": 999.0, "spawn": "earth_dart"}]}
	m.def.merge(def, true)
	add_child(m)
	for i in 100: m.step(1.0 / 60)
	return m

## A bullet that just misses counts once; one that hits, or stays far away, does not.
func graze() -> void:
	Game.p = Game.new_profile()
	var m := _flight()
	var shoot := func(dx: float) -> int:
		var was := m.tally.close
		var b := Bullets.B.new()
		b.pos = m.player.pos + Vector2(dx, -4)
		b.vel = Vector2(0, 9)
		m.bullets.foe.append(b)
		for i in 60: m.step(1.0 / 60)
		return m.tally.close - was
	m.player.overtime = 0.0
	ok(shoot.call(m.player.r + 0.6) == 1, "a close call counts once")
	ok(absf(m.player.overtime - Graze.OVERTIME) < 0.01, "and fills overtime")
	ok(shoot.call(0.0) == 0, "a hit is no close call")
	ok(shoot.call(4.0) == 0, "far away is no close call")
	m.free()

func pact() -> void:
	Game.p = Game.new_profile()
	var job := Jobs.make("patrol", "earth", 3, 0.2, 2, ["uninsured"])
	ok(not Pact.offered(job), "nothing for beginners")
	Game.p.stats.missions = 5
	ok(Pact.offered(job) and not Pact.offered(Jobs.endless()), "offered for normal jobs")
	ok(not Pact.choices(job).any(func(r): return r.id == "uninsured"), "what the client wrote is no choice")
	ok(Pact.toggle(job, "gilded") and not Pact.toggle(job, "fragile"), "lines that exclude each other")
	ok(Pact.toggle(job, "fumes") and Pact.toggle(job, "blackout") and not Pact.toggle(job, "quarter"), "three at most")
	ok(Pact.grade(["bigheads"]) == 1 and Pact.grade(["uninsured"]) == 2 and Pact.grade(["uninsured", "quarter"]) == 3 and Pact.grade([]) == 0, "grades")
	var signed := Pact.sign_job(job)
	ok(signed.riders.size() == 4 and job.riders.size() == 1, "signed on a copy")
	ok(Pact.sign_job(DB.item("missions", "earth_2")).get("own", []).is_empty(), "only for the chosen job")
	var res := {"win": false, "kills": 10, "best_combo": 0, "hits": 3, "loot": [], "money": 10, "total": 10}
	Game.finish_mission(signed, res.duplicate(true))
	ok(Pact.mine(job).size() == 3, "kept after a crash")
	res.win = true
	for i in 20:
		Game.p.flags.pact = {"job": job.id, "ids": ["uninsured", "quarter"]}
		var had: int = Game.p.stash.size()
		var r := Game.finish_mission(Pact.sign_job(Jobs.make("patrol", "earth", 3, 0.2)), res.duplicate(true))
		ok(Rarity.of(r.own_part) >= 3 and Game.p.stash.size() > had and Game.p.stash.any(func(q): return Arms.key(q) == Arms.key(r.own_part)), "the part is purple at least")
		ok(Rarity.of(r.own_part) != 3 or r.own_part.get("clause", "") != "", "and has its clause")
	ok(Pact.mine(job).is_empty(), "gone after a win")
	# a story mission with every single line flies
	for r in DB.all("riders"):
		var m := _flight({"id": "earth_2", "story": true, "riders": [r.id], "own": [r.id]})
		ok(m.duty != null and m.duty.effects.size() > 0, "small print in the story: " + str(r.id))
		m.finish(true)
		ok(m.get_meta("result").win, "ends well: " + str(r.id))
		m.free()

func goals() -> void:
	for d in DB.all("missions"): if d.get("story", true): ok(Goals.of(d.id).size() == 3, "three goals: " + str(d.id))
	for d in DB.all("goals"):
		ok(DB.has("missions", d.id), "goals for nothing: " + str(d.id))
		for g in d.goals: ok(Goals.TEXT.has(g[0]) and not "%" in Goals.text(g).replace("% of", "").replace("% hull", ""), "goal text: " + str(g))
	Game.p = Game.new_profile()
	Game.p.stats.missions = 5
	var def: Dictionary = DB.item("missions", "earth_1").duplicate(true)
	def.story = true
	var res := {"win": true, "kills": 95, "total": 100, "best_combo": 20, "hits": 9, "loot": [], "money": 10, "low": 0.4}
	var r := Game.finish_mission(def, res.duplicate(true))
	ok(r.goals.size() == 1 and Goals.have("earth_1") == [0] and not r.has("goals_part"), "one goal")
	ok(not Game.finish_mission(def, res.duplicate(true)).has("goals"), "pays once")
	res.best_combo = 160
	res.hits = 0
	r = Game.finish_mission(def, res.duplicate(true))
	ok(r.goals.size() == 2 and Rarity.of(r.goals_part) >= 2 and Game.p.stash.any(func(q): return q.id == r.goals_part.id), "all three bring a part")
	ok(r.lines.any(func(l): return str(l[0]).begins_with("Extra goals") and int(l[1]) > 0), "and money")
	Game.save()
	ok(Goals.have("earth_1").size() == 3, "remembered")
	ok(not Paint.owned("month"), "paint not yet")
	for d in DB.all("goals"): Game.p.flags.goals[d.id] = [0, 1, 2]
	Game.p.flags.goals.earth_1 = [1.0, 2.0]                 # as loaded from a file
	r = Game.finish_mission(def, res.duplicate(true))
	ok(r.goals.size() == 1 and Paint.owned("month"), "every goal: the paint")

## The four ways a customs patrol can end, and what the books say.
func scan() -> void:
	Game.p = Game.new_profile()
	Game.p.credits = 5000
	ok(not Customs.watching(), "nothing to hide")
	for way in ["dumped", "seized", "lost", "shot"]:
		Game.p.cargo = {"fun": 4, "scrap": 2}
		var ev := []
		for i in 9: ev.append({"t": 100.0 + i, "say": "x"} if i < 8 else {"t": 200.0, "spawn": "earth_dart"})
		var m := _flight({"id": "t", "kind": "patrol", "events": ev, "scan": true})
		m.player.guns.list = []
		ok(m.scan.at > 25.0 and m.surprise.at < 0.0, "a patrol is planned, and nothing else")
		m.t = m.scan.at
		for i in 60 * 40:
			var s := m.scan
			if s.phase == "scan" and not s.e.off:
				if way == "dumped": m.player.input.dump = true
				elif way == "lost": m.player.pos = s.e.pos + Vector2.from_angle(s.ang + 1.0) * 9.0          # always beside the light
				elif way == "shot": s.e.hurt(5.0)
			elif s.phase == "hostile": s.e.hurt(1e6)
			m.step(1.0 / 60)
			if s.phase == "over": break
		ok(m.scan.phase == "over", way + ": it ends")
		ok(m.tally.customs == way, "%s: %s" % [way, m.tally.customs])
		ok(not m.enemies.any(func(e): return not e.dead), way + ": nobody left behind")
		if way == "shot": ok(m.pickups.list.any(func(c): return c.kind == "case") or m.tally.loot.size() > 0, "shot: a briefcase")
		var r := m.tally.result(true)
		m.free()
		var had := int(Game.p.credits)
		r.merge({"rep": {}}, true)
		r = Game.finish_mission(DB.item("missions", "earth_2"), r)
		ok(Game.p.cargo.is_empty() and _delivered(r) == (2920 if way in ["lost", "shot"] else 40), way + ": the hold, %d" % _delivered(r))
		var money := 0
		for l in r.lines: if "fine" in str(l[0]) or "buyer" in str(l[0]): money += int(l[1])
		ok({"dumped": money == 0, "seized": money < 0, "lost": money > 0, "shot": money > 0}[way], "%s: money %d" % [way, money])

## Whatever the patrol did was done before the crash: a pilot who dies afterwards has the same trouble with the law, and never the bonus.
func smuggler() -> void:
	for win in [true, false]:
		for parcel in [false, true]:          # with friends at the parcel service the cargo survives a crash
			for way in ["", "lost", "shot", "dumped", "seized"]:
				Game.p = Game.new_profile()
				Game.p.credits = 5000
				Game.p.cargo = {"fun": 4, "scrap": 2}
				if parcel: Companies.add("parcel", 80)
				ok(Companies.perk("parcel") == parcel, "the parcel service")
				var legal := Companies.rep("legal")
				var r := Game.finish_mission({"id": "x", "region": "earth"}, {"win": win, "money": 50, "kills": 1, "total": 9, "best_combo": 1, "customs": way})
				var what := "%s, %s, parcel %s: " % [way, "home" if win else "shot down", parcel]
				ok(Companies.rep("legal") == legal - (Customs.GRUDGE if way == "shot" else 0), what + "the lawyers")
				var fine: bool = r.lines.any(func(l): return l[0] == "Customs fine" and int(l[1]) < 0)
				var bonus: bool = r.lines.any(func(l): return "buyer" in str(l[0]) and int(l[1]) > 0)
				ok(fine == (way == "seized"), what + "the fine")
				ok(bonus == (win and way in ["lost", "shot"]), what + "the bonus")
				var fun: bool = not way in ["dumped", "seized"]
				if win: ok(Game.p.cargo.is_empty() and _delivered(r) == (2920 if fun else 40), what + "the hold is paid out")
				else: ok(_delivered(r) == 0 and Game.p.cargo.has("fun") == (parcel and fun) and Game.p.cargo.has("scrap") == parcel, what + "the hold")

	# the smuggling job: always a patrol, paid in full when the box gets through, nothing when it does not
	for reg in DB.all("regions"):
		for d in range(1, 6):
			var q := Jobs.make("smuggle", reg.id, d * 31, 0.5, d)
			for i in 20: ok(Surprise.moment(q) > 0.0, "%s: no time for the patrol" % q.id)
	Game.p = Game.new_profile()
	var job := Jobs.make("smuggle", "earth", 7, 0.3, 3)
	job.client = ""
	ok(Customs.watching(job) and not Customs.watching(), "the patrol looks for the box, not for the hold")
	for win in [true, false]:
		for way in ["", "lost", "shot", "dumped", "seized"]:
			Game.p = Game.new_profile()
			Game.p.credits = 5000
			var r := Game.finish_mission(job, {"win": win, "money": 0, "kills": 9, "total": 20, "best_combo": 1, "customs": way})
			var fee: int = r.lines.reduce(func(a, l): return a + (int(l[1]) if str(l[0]).begins_with("Contract fee") else 0), 0)
			var fine: int = r.lines.reduce(func(a, l): return a + (int(l[1]) if l[0] == "Customs fine" else 0), 0)
			var what := "smuggling, %s, %s: " % [way, "home" if win else "shot down"]
			ok(fee == (Jobs.base_fee(job) if win and not way in ["dumped", "seized"] else 0), what + "fee %d" % fee)
			ok((fine < 0) == (way == "seized"), what + "fine %d" % fine)
			ok(Companies.rep("legal") == (-Customs.GRUDGE if way == "shot" else 0), what + "the lawyers")
	Game.p.station = "nofix_desk"
	Game.p.regions = ["earth", "moon"]
	for day in 60: ok(not Jobs.board(DB.item("stations", "nofix_desk"), day, 1, 0.5).any(func(q): return q.kind == "smuggle"), "nothing to smuggle where nobody looks")
	ok(range(60).any(func(day): return Jobs.board(DB.item("stations", "moon_casino"), day, 1, 0.5).any(func(q): return q.kind == "smuggle")), "smuggling on the board")

## What the invoice pays for the hold.
func _delivered(r: Dictionary) -> int:
	return r.lines.reduce(func(a, l): return a + (int(l[1]) if str(l[0]).begins_with("Cargo delivered") else 0), 0)

## Every odd gun does what its card says.
## Every gun has a family of effects, the effects stay within their budget, and the music style is obeyed.
func looks() -> void:
	var known := Flair.FAMILY.values() + Flair.KIND.values() + Flair.AMMO.values() + ["ice", "digital", "party"]
	for w in DB.all("weapons"): ok(Flair.family(w) in known, w.id + ": unknown effects " + Flair.family(w))
	for w in DB.all("weapons"):
		for n in [w.get("sfx", "shot_pulse")] + (["land_" + w.land] if w.has("land") else []): ok(ResourceLoader.exists("res://audio/%s.wav" % n), "%s: no sound %s" % [w.id, n])
	for w in DB.all("weapons"):          # every upgrade can be seen, on the shot and on the ship, and changes no number
		for l in range(2, Growth.TOP + 1): ok(Growth.of(Arms.of({"id": w.id, "lvl": l})) == Growth.of(Arms.of({"id": w.id, "lvl": l - 1})) + 1, "%s: level %d looks like the one before" % [w.id, l])
	for sl in ["front", "front2", "rear", "missile", "special", "pod"]:
		var before := 0
		for l in range(1, Growth.TOP + 1):
			var body := Kit.model("pods/side_drone" if sl == "pod" else str(DB.item("ships", "sparrow").model))
			if sl == "pod": Mounts.dress_pod(body, Arms.of({"id": "side_drone", "lvl": l}))
			else: Mounts.dress(body, {sl: {"id": {"front": "pulse", "front2": "vulcan", "rear": "rear_tail", "missile": "ms_dumb", "special": "sp_bomb"}[sl], "lvl": l}})
			var n := 0
			for q in body.find_children("*", "MeshInstance3D", true, false): for i in q.mesh.get_surface_count(): n += q.mesh.surface_get_array_len(i)
			ok(n > before, "%s: level %d adds nothing to the ship" % [sl, l])
			before = n
			body.free()
	var m := _flight()
	for f in known:
		m.flair.step()
		var most := m.flair.left
		for i in 60: m.flair.hit(f, Vector3.ZERO, Vector3.BACK, 1.0, Color.CYAN)
		ok(m.flair.left >= 0 and m.flair.left < most, f + ": budget")
		for i in 3: m.flair.muzzle({"fx": f, "color": "#ffffff", "shots": [[0, 0, 1], [0, 20, 1]]}, Vector2.ZERO, 1.0)
	for d in DB.all("enemies"): ok(Wreckage.kind(d) in Wreckage.KINDS, d.id + ": unknown wreck " + Wreckage.kind(d))
	for k in Wreckage.KINDS:
		ok(k == "metal" or ResourceLoader.exists("res://audio/die_%s.wav" % k), k + ": no sound")
		for size in [1.0, 3.6]:
			m.wreckage.step()
			m.wreckage.burst({"id": "x", "wreck": k}, Vector3.ZERO, size, Vector3.ZERO)
			ok(m.wreckage.left >= 0 and (k == "glass" or m.wreckage.left < Wreckage.BUDGET), k + ": pieces")
	for w in Skins.VOICES + ["earth", "founder"]: for big in [true, false]: ok(ResourceLoader.exists("res://audio/%s.wav" % Skins.voice(w + "_x", big)), w + ": gun sound")
	for w in Far.WORLD: ok(ResourceLoader.exists("res://terrain/%s.gd" % w.get_slice("/", 0)), "far: " + w)
	var was: String = Game.settings.get("band", "mixed")
	for x in [["synth", "earth", "earth"], ["rock", "earth_rock", "earth_rock"], ["mixed", "earth", "earth_rock"]]:
		Game.settings.band = x[0]
		ok(m.band.styled("earth", 0) == x[1] and m.band.styled("earth", 1) == x[2], "music style " + x[0])
		ok(m.band.styled("queue", 1) == "queue", "no rock version")
	Game.settings.band = was
	m.free()

func odd() -> void:
	var all := DB.all("weapons").filter(func(w): return w.has("odd"))
	ok(all.size() == 11, "eleven odd guns: %d" % all.size())
	Game.p = Game.new_profile()
	for w in all:
		ok(DB.all("stations").any(func(l): return Catalogue.sold_at(w, l)), w.id + ": sold somewhere")
		ok(Loadout.max_level(w.id) == 7, w.id + ": seven levels")
	for w in all:
		var q := _range({"id": w.id, "lvl": 3})
		var m: Mission = q[0]
		var e: Enemy = q[1]
		var spot := e.pos
		if w.slot == "side": spot = m.player.pos + Vector2(-2.3, -5)
		if w.slot == "rear": spot = m.player.pos + Vector2(-0.8, 4.5)
		if w.id == "odd_banana": e.hp_max = 400.0
		if w.id == "odd_pyramid": for i in 8: _target(m, 1e6, spot + Vector2(i * 1.6 - 5.6, -3.0 - 2.0 * (i % 3)))
		var seen := {}
		for i in 600:
			e.pos = spot
			if w.id == "odd_bubble" and i % 8 == 0: m.bullets.shoot(m.player.pos + Vector2(randf_range(-1, 1), -10), PI / 2.0, 6.0, 1.0, 0.3, Color.RED)
			var foes := m.bullets.foe.size()
			m.step(1.0 / 60)
			for b in m.bullets.mine:
				seen[b.w.id] = true
				if b.gen > 0: seen.gen = maxi(b.gen, int(seen.get("gen", 0)))
				if w.id == "odd_ball" and b.hits.size() > 0 and b.dmg > float(b.w.dmg) * 1.2: seen.grew = true
			if e.stun > 0.0: seen.stun = true
			if e.mute > 0.0: seen.mute = true
			if e.hired: seen.hired = true
			if e.ill and e.ill.burn > 0.0: seen.burn = true
			if e.ill and e.ill.venom > 0.0: seen.venom = true
		ok(m.tally.dealt > 50.0, w.id + " hits: %d" % int(m.tally.dealt))
		var want: Array = {"odd_bubble": ["gen"], "odd_corn": ["crumb"], "odd_ball": ["grew"], "odd_plane": ["burn"], "odd_gossip": ["venom"], "odd_pyramid": ["gen"], "odd_disco": ["burn"], "odd_banana": ["stun"]}.get(w.id, [])
		for x in want: ok(seen.has(x), "%s: %s of %s" % [w.id, x, seen])
		if w.id == "odd_pyramid": ok(seen.gen == 3, "three levels deep: %s" % seen)
		m.free()

func _ill(set_mods: Dictionary, hp: float, id := "vulcan") -> Array:
	var q := _range({"id": id, "lvl": 7, "mods": set_mods}, hp)
	q[0].player.input.fire = true
	return q

## The odd modifications, on guns of every kind.
func odd_mods() -> void:
	Game.p = Game.new_profile()
	for w in DB.all("weapons"):
		if w.slot in ["special", "missile"]: continue
		for t in Arms.TIERS:
			var ms := Arms.mods_for(w.id, t)
			ok(ms.size() >= 4 and ms.any(func(q): return q.get("odd", false)), "%s level %d: %d modifications" % [w.id, t, ms.size()])
	ok(Arms.mods_for("vulcan", 3).any(func(q): return q.id == "volt") and Arms.mods_for("pulse", 3).any(func(q): return q.id == "jacket"), "ammunition of the other kind")
	ok(Arms.cls(Arms.of({"id": "vulcan", "lvl": 3, "mods": {"3": "volt"}})) == "energy" and Arms.of({"id": "vulcan", "lvl": 3, "mods": {"3": "volt"}}).has("mag"), "energy rounds, still a magazine")
	# all of them on all kinds of guns, for errors
	for id in ["vulcan", "wave", "lightning", "beam", "splitter", "side_saw", "side_mine", "loot_mars"]:
		for md in DB.all("mods").filter(func(x): return x.get("odd", false)):
			var q := _ill({"7": md.id}, 60.0, id)
			var m: Mission = q[0]
			for i in 5: _target(m, 80.0, q[1].pos + Vector2(i - 2.0, -1.5))
			for i in 150: m.step(1.0 / 60)
			m.free()
	# hired: spared, fights, then falls apart and counts
	var q := _ill({"5": "v_turn"}, 200.0)
	var m: Mission = q[0]
	var e: Enemy = q[1]
	var foe := _target(m, 1e6, e.pos + Vector2(6, 0))
	for i in 200:
		m.step(1.0 / 60)
		if e.hired: break
	ok(e.hired and e.spared and not e.dead, "hired")
	m.player.input.fire = false
	m.bullets.mine.clear()
	for i in 120: m.step(1.0 / 60)
	ok(foe.hp < foe.hp_max and e.hired, "works for you")
	for i in 60 * 6: m.step(1.0 / 60)
	ok(e.dead and m.tally.kills == 1, "laid off, and billed")
	m.free()
	# the chain letter goes on without the gun
	q = _ill({"5": "v_spread"}, 40.0)
	m = q[0]
	e = q[1]
	var line := [_target(m, 40.0, e.pos + Vector2(-4, -3)), _target(m, 40.0, e.pos + Vector2(4, -3))]
	for i in 200:
		m.step(1.0 / 60)
		if e.dead: break
	m.player.input.fire = false
	m.bullets.mine.clear()
	ok(e.dead and line.all(func(x): return x.ill != null and x.ill.virus == "spread"), "jumps to two")
	var hurt := line.map(func(x): return x.hp)
	for i in 120: m.step(1.0 / 60)
	ok(line[0].dead or line[0].hp < hurt[0], "and bites")
	m.free()
	# a boss gets sick but keeps shooting
	m = _flight({"events": [{"t": 0.5, "boss": "earth_public"}]})
	for i in 60 * 8: m.step(1.0 / 60)
	var b: Boss = m.bosses[0]
	m.plague.touch({"virus": "turn", "venom": 0.5}, b, b.hp_max)
	m.plague.touch({"virus": "bug"}, b, b.hp_max)
	ok(not b.hired and b.mute <= 0.0, "bosses stay bosses")
	m.free()

## The test lab never writes to the player's files.
## Shopkeepers have something new to say every time.
func keepers() -> void:
	Game.p = Game.new_profile()
	for l in DB.all("stations"):
		Game.p.station = l.id
		for about in ["look", "buy", "sell", "dear"]:
			var last := ""
			var lines: Array = DB.item("keepers", l.keeper.id)[about]
			var heard := {}
			Keeper._said.clear()
			for i in lines.size() * 2:
				var s := Keeper.says(about)
				ok(s != "" and s != last, "%s repeats: %s" % [l.id, s])
				last = s
				if i < lines.size(): heard[s] = true
			ok(heard.size() == lines.size(), "%s says everything once first: %s" % [l.id, about])

## The test list: every flight of every test is what its file says, and nothing of it stays behind.
func checklist() -> void:
	if FileAccess.file_exists(Game.save_path(0)) or FileAccess.file_exists(Checklist.PATH):
		ok(false, "checklist: somebody's own files are here. Run it with tools/test.sh")
		return
	var items := {}
	for a in JSON.parse_string(FileAccess.get_file_as_string("res://docs/balance/areas.json")).areas: for i in a.items: items["%s-%s" % [a.id, i.id]] = i
	for t in DB.all("tests"):
		ok(items.has(t.item), t.id + ": belongs to an item")
		ok(t.has("about") and t.ask.ends_with("?"), t.id + ": a question, and what it is about")
		ok(t.picks.size() == 3 and t.picks.all(func(s): return s.length() in range(2, 40)), t.id + ": three short answers")
		for i in Checklist.count(t):
			var f := Checklist.flight(t, i)
			var what := "%s %d: " % [t.id, i]
			var def := Checklist.prepare(t, i)
			ok(not def.is_empty() and def.events.size() > 0 and def.region != "ledger", what + "a mission")
			ok(def.lab and def.test == {"id": t.id, "round": int(t.round), "flight": i, "of": Checklist.count(t)}.merged({"blind": true} if Checklist.blind(t) else {}) and not def.get("walk", false), what + "knows its test")
			ok((not f.has("ship") or Game.p.ship == f.ship) and Game.p.difficulty == f.get("difficulty", "normal"), what + "ship and difficulty")
			for sl in f.get("parts", {}):
				var q = f.parts[sl]
				var it = Game.p.loadout[sl]
				ok(it == null if q == null else it != null and it.id == q[0] and int(it.lvl) == int(q[1]) and int(it.lvl) <= Loadout.max_level(it.id) and Loadout.fits(it.id, sl) and Loadout.has_slot(sl), what + sl)
			if f.get("bare", false): for sl in Loadout.SLOTS: ok(Game.p.loadout[sl] == null or sl in ["shield", "generator"] or f.parts.has(sl), what + "bare, " + sl)
			if f.mission.kind == "job": ok(def.kind == f.mission.id and int(def.danger) == 3 and def.region == DB.item("missions", f.like).region, what + "the job")
			for r in f.get("riders", []): ok(r in def.riders, what + "small print " + r)
			ok(Checklist.words(t, i) != "", what + "words")
			var first: Array = def.events.filter(func(e): return e.has("boss"))
			ok(f.get("late", false) == def.has("whole") and (not def.has("whole") or (first.size() > 0 and float(first[0].t) <= 6.01 and def.has("test") and def.has("trial") == Checklist.changed(t, i))), what + "starts where it should")
			ok(JSON.stringify(Checklist.prepare(t, i).events) == JSON.stringify(def.events), what + "the same flight every time")
	var whole := Checklist.only_first()
	# which one is next
	var ids := func() -> Array: return Checklist.waiting().map(func(t): return t.id)
	ok(ids.call().size() == 11 and Checklist.next().id == "guns-equal" and Checklist.state("guns-equal") == "TO FLY", "a fresh list")
	Checklist.skip("guns-equal")
	ok(ids.call().size() == 11 and Checklist.next().id == "guns-sweep" and ids.call()[-1] == "guns-equal", "skipped: behind all others")
	Checklist.answer("guns-sweep", "right", "x")
	ok(ids.call().size() == 10 and Checklist.state("guns-sweep") == "KEEP IT", "answered")
	Checklist.answer("guns-found", "again", "")
	ok(ids.call().size() == 10 and ids.call()[-1] == "guns-found", "again: still waiting, the last one")
	DB.item("tests", "guns-sweep").round = 2
	ok(ids.call().size() == 11 and Checklist.state("guns-sweep") == "TO FLY", "a new round")
	DB.item("tests", "guns-sweep").round = 1
	# started with a command
	ok(Checklist.wanted(PackedStringArray()) == {} and Checklist.wanted(PackedStringArray(["fullscreen"])) == {} and not Checklist.called, "an ordinary start")
	ok(Checklist.wanted(PackedStringArray(["test"])).test.id == "story-crowd" and Checklist.called, "the next test")
	ok(Checklist.wanted(PackedStringArray(["test=guns-sweep"])).test.id == "guns-sweep", "a certain test")
	ok(Checklist.wanted(PackedStringArray(["test=nonsense"])).say == "There is no test called nonsense.", "an unknown name")
	for t in DB.all("tests"): Checklist.answer(t.id, "work", "")
	ok(Checklist.next().is_empty() and Checklist.wanted(PackedStringArray(["test"])).say == "Nothing left to fly.", "nothing left")
	ok(Checklist.wanted(PackedStringArray(["test=guns-sweep"])).test.id == "guns-sweep", "a certain one can be flown again")
	var conf: Dictionary = Courier.conf
	var agreed = Game.settings.get("agreed")
	Courier.conf = {"url": "x", "key": "x"}
	Game.settings.erase("agreed")
	ok(Checklist.wanted(PackedStringArray(["test"])) == {}, "the first screen is not skipped")
	Courier.conf = conf
	if agreed != null: Game.settings.agreed = agreed
	Checklist.called = false
	# broken files
	for s in ["not json", "[1]", '{"done": {"gone": {"round": 1}, "guns-sweep": 7}, "last": "x"}']:
		var f := FileAccess.open(Checklist.PATH, FileAccess.WRITE)
		f.store_string(s)
		f.close()
		ok(ids.call().size() == 11, "a broken list: " + s)
	DirAccess.remove_absolute(Checklist.PATH)
	# nothing of a test stays behind
	var was := Game.slot
	var host: Node = Game.host
	Game.start_new(0, "normal")
	Dev.enter()
	Dev.fresh()
	Dev.board("mule")
	Dev.sign_up("job", "raze")
	Dev.rules.now.god = true
	Dev.remember()
	var files := [Game.save_path(0), Game.save_path(Dev.SLOT), Dev.PATH]
	var before := files.map(func(f): return FileAccess.get_file_as_string(f))
	for t in DB.all("tests"):
		Game.host = Node.new()
		Checklist.begin(t)
		ok(not Dev.rules.now.god and Dev.trying(), t.id + ": honest")
		Game.save()
		Dev.remember()
		Game.host.free()
		Game.screen = null
		ok(files.map(func(f): return FileAccess.get_file_as_string(f)) == before, t.id + ": leaves no trace")
	Dev.enter()
	ok(Game.p.ship == "mule" and Dev.setup.mission.id == "raze" and Dev.rules.now.god, "the lab is as it was")
	Dev.fresh()
	for f in files: DirAccess.remove_absolute(f)
	Game.host = host
	Game.slot = was
	DB.tables.tests = whole

## Other numbers for one flight (core/trials.gd).
func trials() -> void:
	var fresh := JSON.stringify(DB.tables)
	var c := [{"in": "weapons", "id": "vulcan", "mul": {"dmg": 1.25}}]
	var was := range(1, 8).map(func(l): return float(Arms.stats("vulcan", l).dmg))
	var mag := float(Arms.stats("vulcan", 7).mag)
	var fit: Dictionary = LabFit.expected(DB.item("missions", "mars_1")).duplicate()
	Trials.use(c)
	for l in range(1, 8): ok(is_equal_approx(float(Arms.stats("vulcan", l).dmg), was[l - 1] * 1.25), "level %d hits harder" % l)
	Trials.use(c)
	ok(is_equal_approx(float(Arms.stats("vulcan", 7).dmg), was[6] * 1.25) and Trials.on(), "twice is not twice as much")
	LabFit.expected(DB.item("missions", "mars_1"))
	Trials.use([])
	ok(JSON.stringify(DB.tables) == fresh and not Trials.on(), "all back")
	ok(LabFit.expected(DB.item("missions", "mars_1")) == fit, "and what was calculated from it")
	Trials.use([{"in": "weapons", "id": "vulcan", "mul": {"mag": 1.25}}, {"in": "weapons", "id": "vulcan", "mul": {"rate": 2}}])
	ok(float(Arms.stats("vulcan", 7).mag) == roundf(mag * 1.25) and is_equal_approx(float(Arms.stats("vulcan", 1).rate), 22.0), "two changes of one gun, a magazine has whole shots")
	var guns := func(a: Array) -> Array: return a.map(func(g): return float(g.get("dmg", 0)))
	var cube: Array = guns.call(DB.item("enemies", "beta_cube").guns)
	var boss := func() -> Array: return DB.item("bosses", "nofix_policy").parts.map(func(p): return guns.call(p.get("guns", [])))
	Trials.use([])
	var policy: Array = boss.call()
	Trials.use([{"in": "enemies", "id": "beta_cube", "mul": {"guns.dmg": 2, "guns.count": 0.25}}, {"in": "bosses", "id": "nofix_policy", "mul": {"parts.guns.dmg": 2}}, {"in": "gear", "id": "local_hold", "mul": {"cap": 0.5}}])
	ok(guns.call(DB.item("enemies", "beta_cube").guns) == cube.map(func(x): return x * 2.0) and float(DB.item("enemies", "beta_cube").guns[0].count) == 1.0, "every gun of an enemy, never less than one shot")
	ok(boss.call() == policy.map(func(a): return a.map(func(x): return x * 2.0)) and policy.any(func(a): return not a.is_empty()), "the guns on all parts of a boss")
	ok(DB.item("gear", "local_hold").levels.map(func(l): return float(l.cap)) == [97.5, 115.0, 135.0, 157.5, 185.0], "what is only in the levels")
	Trials.use([])
	ok(JSON.stringify(DB.tables) == fresh, "all back again")
	# in words
	ok(Trials.words(c) == "25% more damage on Petty Cash" and Trials.words([{"in": "weapons", "id": "vulcan", "mul": {"dmg": 0.8, "reload": 1.5}}]) == "20% less damage on Petty Cash, 50% longer reloading on Petty Cash", "in words: " + Trials.words(c))
	ok(Trials.record(c) == {"weapons/vulcan/dmg": 1.25}, "for the black box")
	ok(Trials.wrong([{"in": "weapons", "id": "ms_board", "mul": {"rack": 1.05}}]) != "" and Trials.wrong([{"in": "weapons", "id": "vulcan", "mul": {"dmg": 1}}]) != "", "a change that changes nothing")
	Trials.use([{"in": "weapons", "id": "ms_board", "mul": {"rack": 1.5}}])
	ok(float(Arms.stats("ms_board", 1).rack) == 3.0, "whole missiles")
	Trials.use([])
	# what cannot be done
	ok(Trials.wrong(c) == "" and Trials.wrong([]) == "", "good ones")
	var many := {}
	for w in DB.all("weapons"): if w.has("dmg") and many.size() < 11: many[w.id] = {"in": "weapons", "id": w.id, "mul": {"dmg": 2}}
	var v := func(table, id, mul) -> Array: return [{"in": table, "id": id, "mul": mul}]
	for bad_ in [7, {}, [7], [{}], v.call("people", "vulcan", {"dmg": 2}), v.call("weapons", "vulcn", {"dmg": 2}), v.call("weapons", 7, {"dmg": 2}), v.call("weapons", "vulcan", {}), v.call("weapons", "vulcan", [1]), v.call("weapons", "vulcan", {"nonsense": 2}), v.call("weapons", "vulcan", {"": 2}), v.call("weapons", "vulcan", {"name": 2}), v.call("weapons", "vulcan", {"price": 2}), v.call("weapons", "vulcan", {"levels.dmg": 2}), v.call("weapons", "vulcan", {"dmg.dmg": 2}),
			v.call("weapons", "vulcan", {"dmg": 0.2}), v.call("weapons", "vulcan", {"dmg": 5}), v.call("weapons", "vulcan", {"dmg": "x"}), v.call("weapons", "vulcan", {"dmg": NAN}), c + c, many.values()]: ok(Trials.wrong(bad_) != "", "refused: %s" % [str(bad_).left(90)])
	ok(JSON.stringify(DB.tables) == fresh, "looking changes nothing")
	# Game.goto is the door
	var host: Node = Game.host
	var keep := Game.screen
	Game.screen = null
	Game.start_new(97, "normal")
	var def: Dictionary = DB.item("missions", "mars_1").merged({"trial": c})
	for next in [["mission", {"mission": def}, true], ["mission", {"mission": def}, true], ["title", {}, false], ["mission", {"mission": def}, true], ["mission", {"mission": DB.item("missions", "mars_1")}, false], ["mission", {"mission": def}, true], ["base", {}, false]]:
		Game.host = Node.new()
		Game.goto(next[0], next[1])
		ok(Trials.on() == next[2] and is_equal_approx(float(Arms.stats("vulcan", 7).dmg), was[6] * (1.25 if next[2] else 1.0)), "through the door to " + next[0])
		Game.host.free()
		Game.screen = null
	ok(JSON.stringify(DB.tables) == fresh, "nothing left of it")
	Game.host = host
	Game.screen = keep

func _built(rev := 99) -> Dictionary: return {"format": 1, "rev": rev, "needs": "0.1", "tests": DB.all("tests").duplicate(true)}

## A list from the server is looked at before it is used (core/list_check.gd).
func lists() -> void:
	ok(ListCheck.wrong(_built()) == "", "what Maro is asked at the moment: " + ListCheck.wrong(_built()))
	var whole := Checklist.only_first()
	ok(ListCheck.wrong(_built()) == "", "the built-in list is good: " + ListCheck.wrong(_built()))
	ok(ListCheck.wrong(JSON.parse_string(JSON.stringify(_built()))) == "", "also as it comes through the net")
	for x in [null, [], 7, "x", {}]: ok(ListCheck.wrong(x) != "", "no list: %s" % [x])
	var spoil := [["format", func(l): l.format = 2], ["format x", func(l): l.format = "x"], ["no rev", func(l): l.erase("rev")], ["rev x", func(l): l.rev = "x"], ["rev 0", func(l): l.rev = 0], ["needs 7", func(l): l.needs = 7], ["needs x", func(l): l.needs = "x"],
		["tests {}", func(l): l.tests = {}], ["tests []", func(l): l.tests = []], ["tests [7]", func(l): l.tests = [7]], ["61 tests", func(l): for i in 61: l.tests.append(l.tests[0].merged({"id": "t%d" % i}, true))]]
	for k in ["id", "round", "order", "name", "watch", "ask", "item", "picks", "flights"]:
		for v in [null, 7.5 if k != "order" else "x", "", [], {}]: spoil.append(["%s = %s" % [k, v], func(l): l.tests[0][k] = v])
		spoil.append(["no " + k, func(l): l.tests[0].erase(k)])
	for id in ["Ab", "a b", "a/b", "a".repeat(41)]: spoil.append(["id " + id, func(l): l.tests[0].id = id])
	spoil.append_array([["id twice", func(l): l.tests[1].id = l.tests[0].id], ["round 0", func(l): l.tests[0].round = 0], ["long name", func(l): l.tests[0].name = "x".repeat(41)], ["long ask", func(l): l.tests[0].ask = "x".repeat(121)], ["two picks", func(l): l.tests[0].picks = ["a", "b"]], ["long pick", func(l): l.tests[0].picks[1] = "x".repeat(40)], ["pick 7", func(l): l.tests[0].picks[1] = 7],
		["flights [7]", func(l): l.tests[0].flights = [7]], ["five flights", func(l): for i in 4: l.tests[0].flights.append(l.tests[0].flights[0])], ["blind", func(l): l.tests[0].blind = "x"], ["about", func(l): l.tests[0].about = ""], ["about 7", func(l): l.tests[0].about = 7]])
	var f := func(change: Dictionary) -> Callable: return func(l): l.tests[0].flights[0].merge(change, true)
	for change in [{"mission": 7}, {"mission": {}}, {"mission": {"kind": "x", "id": "mars_1"}}, {"mission": {"kind": "story_mission", "id": "x"}}, {"mission": {"kind": "story_mission", "id": "rift_1"}}, {"mission": {"kind": "story_mission", "id": "ledger_1"}}, {"mission": {"kind": "job", "id": "x"}, "like": "mars_1"}, {"mission": {"kind": "job", "id": "raze"}}, {"mission": {"kind": "job", "id": "raze"}, "like": "ledger_1"}, {"mission": {"kind": "job", "id": "raze", "sd": "x"}, "like": "mars_1"}, {"mission": {"kind": "hole", "id": "mars_1"}, "like": "mars_1"}, {"mission": {"kind": "hole", "id": "rift_1"}},
			{"like": 7}, {"like": "x"}, {"difficulty": "x"}, {"difficulty": 7}, {"bare": 1}, {"late": 1}, {"late": true, "mission": {"kind": "story_mission", "id": "earth_1"}}, {"late": true, "mission": {"kind": "job", "id": "raze"}, "like": "mars_2"}, {"danger": 0}, {"danger": 6}, {"ship": "x"}, {"ship": 7}, {"riders": ["x"]}, {"riders": [7]}, {"riders": "x"}, {"parts": []}, {"parts": {"nose": null}}, {"parts": {"front": null}}, {"parts": {}}, {"parts": {"front": ["x", 1]}}, {"parts": {"front": ["pulse"]}}, {"parts": {"front": [7, 1]}}, {"parts": {"front": "pulse"}}, {"parts": {"front": ["pulse", 0]}}, {"parts": {"front": ["pulse", 8]}}, {"parts": {"front": ["pulse", "x"]}}, {"parts": {"front": ["ms_dumb", 1]}}]: spoil.append([str(change), f.call(change)])
	for w in DB.all("ships"): if not w.get("no_slots", []).is_empty(): spoil.append(["a slot this ship lacks", f.call({"ship": w.id, "parts": {"front": ["pulse", 1], w.no_slots[0]: null}})])
	var c := [{"in": "weapons", "id": "pulse", "mul": {"dmg": 1.25}}]
	spoil.append_array([["empty change", func(l): l.tests[0].change = []], ["bad change", func(l): l.tests[0].change = [{"in": "weapons", "id": "x", "mul": {"dmg": 2}}]], ["change 7", func(l): l.tests[0].change = 7], ["two flights and a change", func(l): l.tests[1].change = c]])
	for s in spoil:
		var l := _built()
		s[1].call(l)
		ok(ListCheck.wrong(l) != "", "refused: " + s[0])
	var l := _built(8)
	l.needs = "99.0"
	ok(ListCheck.wrong(l) == "List 8 needs version 99.0: take the update on the title screen.", "a newer game")
	l = _built()
	l.tests[0].change = c
	ok(ListCheck.wrong(l) == "", "a comparison is good: " + ListCheck.wrong(l))
	var boss := _built()
	boss.tests[0].erase("parts")
	boss.tests[0].flights = [{"mission": {"kind": "story_mission", "id": "mars_2"}, "late": true}]
	boss.tests[0].change = [{"in": "bosses", "id": "mars_holy", "mul": {"phases.guns.dmg": 0.6}}]
	ok(ListCheck.wrong(boss) == "", "a boss, from just before it: " + ListCheck.wrong(boss))
	boss.tests[0].flights[0].erase("late")
	ok("late" in ListCheck.wrong(boss), "a boss nobody may reach is refused")
	boss.tests[0].flights[0].late = true
	boss.tests[0].change[0].id = "mars_steward"
	ok("is not in this war" in ListCheck.wrong(boss), "the wrong boss: " + ListCheck.wrong(boss))
	var fresh := JSON.stringify(DB.tables)
	for q in [["weapons", "vulcan", "dmg", 2], ["ships", "mule", "hull", 2], ["weapons", "wave", "dmg", 2], ["gear", "shield_5", "cap", 2]]:
		l.tests[0].change = [{"in": q[0], "id": q[1], "mul": {q[2]: q[3]}}]
		ok(ListCheck.wrong(l) != "" and Trials.wrong(l.tests[0].change) == "", "not on board: " + q[1])
	l.tests[0].flights[0].parts.missile = ["ms_board", 1]
	l.tests[0].change = [{"in": "weapons", "id": "ms_board", "mul": {"rack": 1.2}}]
	ok(Trials.wrong(l.tests[0].change) == "" and "changes nothing on ms_board at this level" in ListCheck.wrong(l), "nothing at this level: " + ListCheck.wrong(l))
	ok(JSON.stringify(DB.tables) == fresh and not Trials.on(), "looking leaves nothing")
	DB.tables.tests = whole

## Two flights, one with other numbers, and lists that come and go.
func compare() -> void:
	if FileAccess.file_exists(Checklist.PATH) or FileAccess.file_exists(Checklist.LIST) or FileAccess.file_exists(Game.save_path(0)):
		ok(false, "compare: somebody's own files are here. Run it with tools/test.sh")
		return
	var built: Dictionary = DB.tables.tests
	var fresh := JSON.stringify(DB.tables)
	var t := {"id": "petty", "item": "guns-equal", "order": 0, "round": 1, "name": "PETTY CASH, OLD OR NEW?", "watch": "Does it feel like a cannon?", "ask": "Why?", "picks": ["a", "b", "c"], "flights": [{"mission": {"kind": "story_mission", "id": "mars_1"}, "parts": {"front": ["vulcan", 5]}}], "change": [{"in": "weapons", "id": "vulcan", "mul": {"dmg": 1.25}}]}
	var l := _built(7)
	l.tests = [t]
	ok(ListCheck.wrong(l) == "", "good: " + ListCheck.wrong(l))
	ok(Checklist.count(t) == 2 and Checklist.blind(t), "flown twice, blind")
	var seen := {}
	for i in 40:
		Checklist._draw.erase(t.id)
		var a := Checklist.prepare(t, 0)
		var b := Checklist.prepare(t, 1)
		ok(a.has("trial") != b.has("trial") and not Trials.on(), "one of them, and only in its flight")
		ok(a.has("trial") == Checklist.prepare(t, 0).has("trial"), "drawn once for both")
		ok(JSON.stringify(a.events) == JSON.stringify(b.events) and a.test.of == 2 and a.test.blind and b.test.flight == 1, "the same war")
		seen[a.has("trial")] = true
	ok(seen.size() == 2, "both orders happen")
	for i in 2: ok(not "25%" in Checklist.words(t, i) and not "more" in Checklist.words(t, i), "the words do not tell")
	ok(Checklist.words(t, 1) == "Flight 2 of 2. The same, one thing is different", Checklist.words(t, 1))
	var open: Dictionary = t.merged({"blind": false})
	ok(not Checklist.changed(open, 0) and Checklist.changed(open, 1) and not Checklist.prepare(open, 0).test.has("blind") and Checklist.words(open, 1).ends_with("The same with 25% more damage on Petty Cash"), "not blind: first the old one")
	# the gun is stronger, the enemies are the same
	Checklist._draw[t.id] = 1
	var strong := t.duplicate(true)
	strong.change[0].mul.dmg = 3
	strong.flights[0].mission.id = "earth_3"          # there the enemies would react
	var old := Checklist.prepare(strong, 0)
	var foe := Threat.of(old, true)
	var dps := float(Pilot.strength().dps)
	var new := Checklist.prepare(strong, 1)
	Trials.use(new.trial)
	ok(float(Pilot.strength().dps) > dps * 1.5 and JSON.stringify(Threat.of(new, true)) == JSON.stringify(foe) and Trials.on(), "the gun is stronger, the enemies are the same")
	Trials.use([])
	for q in [["moon_3", "gear", "shield_3", "cap", 0.5], ["earth_3", "gear", "shield_1", "cap", 2], ["mars_3", "ships", "mule", "hull", 1.5]]:
		var s := {"id": "petty", "round": 1, "blind": false, "flights": [{"mission": {"kind": "story_mission", "id": q[0]}, "parts": {"front": ["leg_fee", 5]}}], "change": [{"in": q[1], "id": q[2], "mul": {q[3]: q[4]}}]}
		var d := Checklist.prepare(s, 1)
		var was := JSON.stringify(Threat.of(d, true))
		Trials.use(d.trial)
		ok(JSON.stringify(Threat.of(d, true)) == was, "the same enemies for another " + q[2])
		Trials.use([])
	# a list from the server
	var lab := Courier.lab
	Courier.lab = {}
	ok(Checklist.about() == "", "others hear nothing of lists")
	Courier.lab = {"url": "x", "key": "x"}
	ok(Checklist.about() == "List %d." % Checklist.REV, "built in")
	ok(Checklist.take(JSON.stringify(l)) == "" and DB.tables.tests == built and Checklist.rev == Checklist.REV, "stored, not used yet")
	ok(Checklist.adopt() and DB.all("tests").size() == 1 and Checklist.next().id == "petty" and Checklist.rev == 7 and not Checklist.adopt(), "used")
	ok(Checklist.about() == "List 7, from the server.", Checklist.about())
	Checklist.silent = true
	ok(Checklist.about() == "List 7. No answer from the server.", Checklist.about())
	Checklist.silent = false
	var file := FileAccess.get_file_as_string(Checklist.LIST)
	for s in ["", "no", "[]", JSON.stringify(_built(9).merged({"tests": [7]}, true))]: ok(Checklist.take(s) != "" and not Checklist.adopt() and Checklist.rev == 7 and FileAccess.get_file_as_string(Checklist.LIST) == file and Checklist.about().ends_with("Still list 7."), "a bad one changes nothing")
	ok(Checklist.take(JSON.stringify(_built(9).merged({"needs": "99.0"}, true))).begins_with("List 9 needs version 99.0"), "for a newer game")
	ok(Checklist.take(JSON.stringify(_built(6))) == "" and not Checklist.adopt() and Checklist.refused == "", "an older one is ignored")
	Checklist.answer("petty", "new", "a", 1)
	ok(Checklist.state("petty") == "NEW WAS BETTER" and Checklist.next().is_empty(), "answered")
	Checklist.take(JSON.stringify(l.merged({"rev": 8}, true)))
	ok(Checklist.adopt() and Checklist.next().is_empty(), "what is done stays done")
	Checklist.take(JSON.stringify(_built(10).merged({"tests": built.values()}, true)))
	ok(Checklist.adopt() and not DB.has("tests", "petty"), "a test is gone")
	Checklist.answer("petty", "old", "b", 1)
	ok(Checklist._read().done.petty.verdict == "old", "an answer that comes late is kept")
	# the next start
	Checklist.rev = Checklist.REV
	DB.tables.tests = built
	ok(Checklist.adopt() and Checklist.rev == 10, "still there after a restart")
	for s in ["{", "[]", JSON.stringify(_built(1))]:
		Checklist.rev = Checklist.REV
		DB.tables.tests = built
		var f := FileAccess.open(Checklist.LIST, FileAccess.WRITE)
		f.store_string(s)
		f.close()
		ok(not Checklist.adopt() and DB.tables.tests == built, "damaged or old: the built-in one")
	for p in [Checklist.PATH, Checklist.LIST]: DirAccess.remove_absolute(p)
	Checklist.stored = 0
	Checklist._draw.clear()
	Courier.lab = lab
	ok(JSON.stringify(DB.tables) == fresh, "nothing left of it")

func lab() -> void:
	if FileAccess.file_exists(Game.save_path(0)):
		ok(false, "lab: somebody's own files are here. Run it with tools/test.sh")
		return
	var was := Game.slot
	Game.start_new(0, "normal")
	Game.p.credits = 777
	Game.save()
	var before := FileAccess.get_file_as_string(Game.save_path(0))
	Dev.enter()
	ok(Dev.on() and Game.p.regions == ["earth", "moon"], "a pilot at the Moon")
	for i in Dev.STARTS.size():
		Dev.start(i)
		ok(int(Game.p.stats.missions) >= 0 and Game.p.loadout.front != null, "start %d" % i)
		ok(Systems.story_stop() != "" or i == 5, "start %d: a war is waiting" % i)
	for w in DB.all("weapons") + DB.all("gear"): ok(Dev.fit(w.id) and Loadout.SLOTS.any(func(sl): return Game.p.loadout[sl] != null and Game.p.loadout[sl].id == w.id), w.id + " fits")
	Dev.open_all()
	ok(Game.p.ships.size() == DB.all("ships").size() and Paint.owned("gold"), "ships and paint")
	ok(Dev.borrow(0) and Dev.on() and int(Game.p.credits) == 777, "a copy of file 1")
	Game.p.credits = 5
	Game.save()
	ok(FileAccess.get_file_as_string(Game.save_path(0)) == before, "file 1 is untouched")
	for d in DB.all("missions"):
		var c := Takeoff.cut(d)
		if Takeoff.boss_time(d) > 0.0: ok(c.events.size() < d.events.size() and c.events.any(func(e): return e.has("boss")) and c.whole == d, d.id + ": from the boss")
		else: ok(c == d, d.id + ": nothing to cut")
	# what is chosen is remembered, and a test leaves no trace
	Dev.fresh()
	Dev.hire("3")
	Dev.board("mule")
	Dev.put("front", "beam")
	Dev.sign_up("job", "raze")
	Dev.roll()
	Dev.rules.now.god = true
	Dev.remember()
	var job := JSON.stringify(Dev.mission())
	var ship := JSON.stringify(Game.p.loadout)
	ok(Dev.mission().kind == "raze" and JSON.stringify(Dev.mission()) == job, "the same job every time")
	for k in 2:                    # as after a flight, and as after the game was closed
		Dev.setup = {}
		Dev.rules.now.god = false
		Game.p = {}
		Dev.enter()
		ok(Dev.setup.pilot == "3" and Dev.rules.now.god and Game.p.ship == "mule" and JSON.stringify(Game.p.loadout) == JSON.stringify(JSON.parse_string(ship)), "the lab remembers the pilot, the ship and the rules")
		ok(JSON.stringify(Dev.mission()) == job, "and the very job")
		var file := FileAccess.get_file_as_string(Game.save_path(Dev.SLOT))
		Dev.trial = true
		Dev.fit("vulcan")
		Game.finish_mission(DB.item("missions", "moon_1"), {"win": true, "money": 5000, "kills": 5, "total": 10, "loot": [{"id": "vulcan", "lvl": 3}]})
		Game.save()
		ok(FileAccess.get_file_as_string(Game.save_path(Dev.SLOT)) == file, "a test is not written down")
	Game.slot = 0
	ok(not Dev.trying(), "a file of the player is always saved")
	Game.slot = Dev.SLOT
	for q in [["story_mission", "mars_2"], ["shift", ""], ["hole", "rift_2"]] + Jobs.KINDS.keys().filter(func(k): return k != "ambush").map(func(k): return ["job", k]):
		Dev.sign_up(q[0], q[1])
		ok(not Dev.mission().is_empty(), "mission: %s %s" % q)
	# the switches: every value survives the file, nonsense does not
	for k in LabRules.TABLE:
		for i in LabRules.TABLE[k].get("values", {0: 0, 1: 1}).size():
			Dev.rules.turn(k)
			var r := LabRules.new()
			r.take(JSON.parse_string(JSON.stringify(Dev.rules.now)))
			ok(r.now == Dev.rules.now and r.label(k) != "", "switch %s: %s" % [k, r.now])
	var odd := LabRules.new()
	odd.take({"god": "yes", "pace": 17, "level": "x", "nobody": 1})
	ok(odd.now == LabRules.new().now, "nonsense in the file")
	odd.now.god = true
	odd.now.meter = false
	ok(odd.bent() == ["immortal"], "what bends the rules")
	odd.honest()
	ok(not odd.now.god and not odd.now.meter, "honest: only what bends the rules")
	# the verdict: the typical pilot fits every story mission, and the ways not to fit are told apart
	for m in Tuning.story_missions():
		Dev.pilot(m)
		ok(LabFit.of(m).fair, "%s: fits the typical pilot: %s" % [m.id, LabFit.of(m).foe])
		Dev.start(0)
		if m.id != "earth_1": ok(LabFit.of(m).weak, m.id + ": day one is too weak")
		LabFit.make_fair(m)
		ok(LabFit.of(m).fair and int(Game.p.credits) == 1000, m.id + ": made fair, the purse stays")
	var train: Dictionary = DB.item("missions", "moon_2")
	Dev.start(2)
	for sl in ["front", "front2", "left", "right"]: Dev.set_level(sl, 7)
	Dev.put("front2", "leg_fee")
	var calm: Dictionary = LabFit.of(train)
	ok(calm.strong and not calm.thin, "strong guns, the usual shield: %s" % calm.foe)
	Dev.put("shield", "")
	ok(LabFit.of(train).thin and LabFit.of(train).foe.dmg < calm.foe.dmg, "no shield is told, and has less to carry: %s" % LabFit.of(train).foe)
	Dev.put("shield", "shield_5")
	Dev.set_level("shield", 5)
	ok(LabFit.of(train).thick and not LabFit.of(train).fair, "far too good a shield is told as well")
	for m in Tuning.story_missions():
		Dev.pilot(m)
		ok(is_equal_approx(Pilot.strength().tough, Challenge.body(m)) and Game.p.ship == Challenge.flown(m).ship, "%s: the typical pilot flies what pilots fly" % m.id)
	ok(LabFit.of(Jobs.endless()).is_empty(), "the endless shift fits everybody")
	for l in 4:
		Dev.start(l + 1)
		ok(DB.item("stations", Game.p.station).region == Region.ORDER[l], "a pilot stands where he belongs")
	ok(["pulse", "wave", "plasma", "beam"].map(func(i): return Catalogue.stage(DB.part(i))) == [0, 1, 2, 3], "stages")
	for i in 5:
		Dev.hire(str(i))
		ok(LabFit.of(DB.item("missions", Dev.FIRST[i])).fair and not Dev.changed(), "%s fits his first war" % Dev.STARTS[i])
	# another pilot, the same ship
	Dev.hire("1")
	ok(not Dev.changed(), "as he came")
	Dev.put("front", "leg_hasta")
	ok(Dev.changed(), "changed by hand")
	Dev.hire("3", true)
	ok(Game.p.loadout.front.id == "leg_hasta" and Game.p.ship == "sparrow" and "mars" in Game.p.regions and Dev.changed(), "a new career, the same ship")
	# sets and surprises fit every ship, and every part can be described
	for hull in DB.all("ships"):
		Dev.board(hull.id)
		for q in LabSets.SETS:
			for sl in q.parts: ok(Loadout.fits(q.parts[sl], sl), "%s: %s in %s" % [q.name, q.parts[sl], sl])
			LabSets.wear(q.parts)
			ok(LabSets.worn(q.parts) and Loadout.SLOTS.all(func(sl): return (Game.p.loadout[sl] != null) == Loadout.has_slot(sl)), "%s on %s" % [q.name, hull.id])
		LabSets.surprise()
		ok(Loadout.SLOTS.all(func(sl): return (Game.p.loadout[sl] != null) == Loadout.has_slot(sl)), "a surprise on " + hull.id)
	for w in DB.all("weapons") + DB.all("gear"):
		for l in [1, Loadout.max_level(w.id)]: ok(UiGist.words({"id": w.id, "lvl": l}) != "" and UiGist.number({"id": w.id, "lvl": l}) != "" and UiGist.GROUPS.any(func(g): return g[0] == UiGist.group(w)), w.id + " in words")
	if OS.has_environment("GIST"): for w in DB.all("weapons") + DB.all("gear"): print(w.slot, " | ", w.name, " | ", UiGist.group(w), " | ", UiGist.number({"id": w.id, "lvl": 3 if Loadout.max_level(w.id) > 1 else 1}), " | ", UiGist.words({"id": w.id, "lvl": 3 if Loadout.max_level(w.id) > 1 else 1}))
	Dev.sign_up("recipe", "nobody.json")
	ok(Dev.mission().is_empty(), "a recipe that is gone")
	Dev.enter()
	Dev.fresh()
	ok(Dev.setup.pilot == Dev.DAY_ONE.pilot and Dev.setup.mission == Dev.DAY_ONE.mission and not Dev.changed() and not Dev.rules.now.god and Game.p.ship == Challenge.flown(DB.item("missions", Dev.FIRST[2])).ship, "start fresh")
	Dev.start(2)
	var n := 0 if not FileAccess.file_exists(Logbook.PATH) else FileAccess.get_file_as_string(Logbook.PATH).count("\n")
	Game.finish_mission(DB.item("missions", "moon_1"), {"win": true, "money": 100, "kills": 5, "total": 10, "best_combo": 4, "time": 60.0, "hits": 1})
	ok(FileAccess.get_file_as_string(Logbook.PATH).count("\n") == n + (2 if n == 0 else 1), "one line per flight")
	ok(Logbook.line(DB.item("missions", "moon_1"), {"win": true, "money": 1, "kills": 1, "total": 1}).size() == Logbook.HEAD.size(), "as many fields as headlines")
	Game.slot = was

func advice() -> void:
	Game.p = Game.new_profile()
	ok(DB.all("missions").filter(func(m): return m.get("story", true)).size() == 20, "twenty wars")
	ok(Advice.steps().any(func(q): return q.go == "story"), "the way through")
	Dev.start(2)
	Loadout.from_kit(Dev.KITS[0])
	Game.p.credits = 0
	ok(Advice.steps()[0].go == "jobs", "weak and poor: a job first, is %s" % Advice.steps()[0].title)
	Game.p.credits = 90000
	ok(Advice.steps()[0].go == "outfit", "weak and rich: shopping first, is %s" % Advice.steps()[0].title)
	Loadout.from_kit(Dev.KITS[2])
	ok(Advice.steps()[0].go == "story", "strong: the war first, is %s" % Advice.steps()[0].title)
	Dev.start(5)
	ok(Advice.steps()[0].title == "THE STORY IS DONE", "after the end")
	for i in 6:
		Dev.start(i)
		print("ADVICE %s: %s" % [Dev.STARTS[i], ", ".join(Advice.steps().map(func(q): return q.title))])

func recipes() -> void:
	Game.p = Game.new_profile()
	Dev.start(3)
	var good := {"name": "Test", "pitch": "x", "world": "moon", "danger": 3, "cast": {"small": ["earth_drone", "ledger_bit"]}, "twists": ["bigheads"], "beats": ["hello", {"swarm": "mars_saw", "n": 6, "form": "arc", "move": "orbit", "fire": "ring"}, {"gravity": [3, 0]}, {"hole": "white", "x": 4}, {"say": "Hi", "who": "goose"}, "breather", {"boss": "earth_harvester"}]}
	ok(Recipe.check(good) == [], "a good one: %s" % [Recipe.check(good)])
	var bad := {"world": "venus", "twists": ["bigheads", "downsized"], "colour": 1, "beats": ["helo", {"swarm": "mars_sow", "move": "fly"}, {"say": 3}, {"boss": "gus"}, 7, {"swarm": "earth_tank", "move": "dive"}]}
	var says := "\n".join(Recipe.check(bad))
	for w in ["name", "venus", "colour", "do not go together", "hello", "mars_saw", "fly", "say", "rival_gus", "Beat 5", "ground"]: ok(says.contains(w), "tells about %s: %s" % [w, says])
	for x in [null, [], "x", {}, {"beats": {}}, {"name": 3, "world": [], "cast": [], "twists": 1, "beats": [null, [], {}]}, {"name": "a", "world": "earth", "danger": "x", "cast": {"small": "x"}, "beats": [{"swarm": ["a"]}, {"gravity": 1}, {"hole": 1}, {"scene": 4}]}]: ok(not Recipe.check(x).is_empty(), "nonsense: %s" % [x])
	ok(Recipe.read("<think>{a}</think>Sure!\n```json\n{\"name\": \"A\"}\n```") == {"name": "A"}, "finds the object")
	ok(Muse.kit().length() < 14000, "the instructions stay short: %d" % Muse.kit().length())
	# strength: an enemy of any region needs about the same time
	var d := Recipe.build({"name": "a", "world": "earth", "beats": [{"swarm": "earth_heli", "n": 1}, {"swarm": "ledger_cube", "n": 1}]})
	var hp: Array = d.events.map(func(e): return float(e.hp) * float(DB.item("enemies", e.spawn).hp))
	ok(hp[0] / hp[1] > 0.3 and hp[0] / hp[1] < 3.0, "comparable: %s" % [hp])
	# all of the blocks fly
	for beat in Recipe.SCENES.keys().map(func(q): return q) + [{"rapture": 5}, {"stop": 2}, {"ghost": "foe"}, {"hole": "black"}, {"speed": 15}, {"drop": "overtime"}, {"warn": "X"}]: ok(Recipe.check({"name": "b", "world": "beta", "beats": ["hello", beat]}).is_empty(), "beat %s" % [beat])
	var rng := RandomNumberGenerator.new()
	for i in 200:
		rng.seed = i
		var r := Recipe.surprise(rng)
		ok(Recipe.check(r).is_empty(), "dice %d: %s" % [i, Recipe.check(r)])
	var wrecks := 0                        # one flight depends on luck, six together do not
	for i in 6:
		rng.seed = i
		var m := Mission.new()
		m.manual = true
		m.def = Recipe.build(Recipe.surprise(rng))
		add_child(m)
		m.god = true
		m.bot = Bot.new()
		for k in 60 * 90:
			m.bot.think(m)
			m.step(1.0 / 60)
			if m.state == "done": break
		ok(m.tally.kills > 3, "dice %d flies: %d wrecks" % [i, m.tally.kills])
		wrecks += m.tally.kills
		m.free()
	ok(wrecks > 150, "six surprises: %d wrecks" % wrecks)
	Recipe.keep(good)
	ok(Recipe.mine().any(func(q): return q.recipe.name == "Test" and q.bad.is_empty()), "kept")

func walk() -> void:
	for m in Tuning.story_missions(): Tuning.forget(m.id)
	ok(Tuning.story_missions().size() == 20 and Tuning.next().id == "earth_1", "starts at the start")
	var was: float = Tuning.of("earth_2").k
	# somebody who finds everything below 1.5 too easy and above 1.7 too hard
	var n := 0
	while not Tuning.of("earth_2").ok and n < 20:
		var k: float = Tuning.of("earth_2").k
		Tuning.answer("earth_2", 3, -1 if k < 1.5 else (1 if k > 1.7 else 0))
		n += 1
	ok(Tuning.of("earth_2").k > 1.45 and Tuning.of("earth_2").k < 1.75 and n < 9, "settles: %s after %d" % [Tuning.of("earth_2").k, n])
	Tuning._read = false
	ok(Tuning.of("earth_2").ok and Tuning.settled() >= 1, "remembered")
	var q := {"dmg": 1.0, "hp": 1.0, "fire": 1.0}
	Tuning.apply(q, DB.item("missions", "earth_2"))
	ok(q.dmg > q.hp and q.hp > 1.0, "more pressure than health: %s" % q)
	var k0: float = Tuning.of("earth_2").k
	var b0: float = Tuning.of("earth_2").boss
	Tuning.answer("earth_2", 4, 0, -2)
	ok(is_equal_approx(Tuning.of("earth_2").k, k0) and is_equal_approx(Tuning.of("earth_2").boss, b0 * 1.4) and not Tuning.of("earth_2").ok, "way right, boss far too easy: only the boss changes")
	Tuning.forget("earth_2")
	ok(is_equal_approx(Tuning.of("earth_2").k, was), "forgotten")
	var last := 0.0
	var told := ""
	for m in Tuning.story_missions():
		Dev.pilot(m)
		var dps: float = Pilot.strength().dps
		told += "%s %d, " % [m.id, int(dps)]
		ok(dps >= last * 0.95 and Game.next_story(m.region).id == m.id, "%s: a pilot for it, %d dps" % [m.id, int(dps)])
		last = dps
	print("PILOTS ", told)
	Logbook.write(DB.item("missions", "earth_1"), {"win": true, "money": 1, "kills": 1, "total": 1})
	Logbook.rate(4, -1, 2, "boss \"too\" hard, honestly")
	ok(FileAccess.get_file_as_string(Logbook.PATH).strip_edges().ends_with(",4,-1,2,\"boss 'too' hard, honestly\""), "the answer is in the log")

## Rear gun to the front, sidekicks to the back, all as before; cards wait until the boss is gone.
func stance() -> void:
	Game.p = Game.new_profile()
	Game.p.ship = "pickpocket"
	Game.p.loadout.rear = {"id": "rear_tail", "lvl": 2}
	Game.p.loadout.left = {"id": "side_drone", "lvl": 2}
	var m := _flight()
	var g: Guns = m.player.guns
	var angles := func(sl): return g.at(sl).w.shots.map(func(x): return absf(wrapf(float(x[1]), -180.0, 180.0)))
	var tail: Array = angles.call("rear")
	ok(g.stance.can == ["round", "front", "back"] and tail.max() > 170.0, "stance: all three with a rear gun and a sidekick")
	g.turn()
	ok(g.stance.now == "front" and angles.call("rear").max() < 35.0 and angles.call("left").max() < 90.0, "stance: rear gun points forward")
	g.turn()
	ok(g.stance.now == "front", "stance: one press, one step")
	g.stance.wait = 0.0
	g.turn()
	ok(g.stance.now == "back" and angles.call("rear") == tail and angles.call("left").min() > 170.0, "stance: sidekicks point back, rear gun as built")
	g.stance.wait = 0.0
	g.turn()
	ok(g.stance.now == "round" and angles.call("left").max() < 90.0, "stance: as before")
	Game.p.loadout.rear = null
	Game.p.loadout.left = null
	ok(not _flight().player.guns.stance.offered(), "stance: nothing to turn, no button")
	m.manual = false
	m.state = "play"
	m.bosses = [null]
	m.teach("close")
	ok(m.lessons.queue.is_empty() and not "close" in Lessons.known(), "no card during a boss, and it is not used up")
	m.bosses = []
	m.teach("close")
	ok(m.lessons.queue == ["close"], "after the boss it is taught")
	m.lessons.last = -99.0
	m.hud.radio.talk.clear()
	m.lessons.step()
	ok(not get_tree().paused and m.hud.radio.talk.size() == 1 and "close" in Lessons.known(), "she says it on the radio and the flight goes on")
	m.hud.radio.talk.clear()
	m.lessons.last = -99.0
	Lessons.known().erase("ring")
	m.teach("ring")
	m.lessons.step()
	ok(m.hud.radio.talk.is_empty() and not "ring" in Lessons.known(), "no elite left: she waits for the next one")
	m.lessons.queue.clear()
	ok(not "brackets" in (Lessons.LINES.start[0] + Lessons.LINES.start[1]), "the first card does not promise a lock that the first missile lacks")
	Game.start_new(97, "normal")
	var lost := {"win": false, "money": 0, "kills": 1, "total": 9, "best_combo": 1}
	ok(Game.finish_mission({"id": "x", "region": "earth"}, lost.duplicate()).has("told"), "shot down with an upgrade in reach: she told you so")
	Game.p.loadout.front.lvl = 3
	ok(not Game.finish_mission({"id": "x", "region": "earth"}, lost.duplicate()).has("told"), "she keeps quiet if you listened")
	Game.settings.dolores = "chats"
	m.teach("close")
	ok(m.lessons.queue.is_empty(), "no cards when Dolores was told to stop")
	Game.settings.dolores = "explains"
	m.manual = true

func modules() -> void:
	Game.p = Game.new_profile()
	Game.p.credits = 100000
	ok(not Module.is_open() and not Module.fit("magnet"), "no bay before the Moon")
	Game.p.regions = ["earth", "moon"]
	var talents := DB.all("ships").map(func(s): return s.get("talent", "")).filter(func(q): return q != "")
	ok(talents.size() == DB.all("modules").size() and DB.all("modules").all(func(d): return d.id in talents), "every talent is a module")
	ok(Module.fit("magnet") and Module.fitted() == "magnet" and int(Game.p.credits) == 96000, "bought and fitted")
	ok(Module.fit("ram") and Module.fitted() == "ram", "one slot: the next one replaces it")
	var c := int(Game.p.credits)
	ok(Module.fit("magnet") and Module.fitted() == "magnet" and int(Game.p.credits) == c, "changing is free")
	ok(Module.fit("magnet") and Module.fitted() == "", "again: out")
	Game.p.credits = 10
	ok(not Module.fit("second_wind") and Module.fitted() == "", "no money, no module")
	Game.p.credits = 100000
	Module.fit("second_wind")
	var m := Mission.new()
	m.manual = true
	m.def = DB.item("missions", "earth_1")
	add_child(m)
	for i in 60: m.step(1.0 / 60)
	ok(m.player.can("second_wind") and not m.player.can("ram") and not m.player.can("nothing"), "the pilot can do it")
	m.player.shield = 0.0
	m.player.hull = 1.0
	m.player.iframe = 0.0
	m.player.hurt(50.0, m.player.pos)
	ok(not m.player.dead, "second wind from the module")
	m.free()
	Game.p.loadout.left = {"id": "side_drone", "lvl": 3}
	var plain: float = Pilot.budget().dps
	Module.fit("drone_boost")
	ok(Pilot.budget().dps > plain, "the outfitter counts it")

func crew() -> void:
	Game.p = Game.new_profile()
	Crew.hire("goose")
	ok(Crew.aboard() == "", "no seat before the Moon")
	Game.p.regions = ["earth", "moon", "mars"]
	var r := {"lines": [["Fee", 1000], ["Repair", -200]]}
	Crew.settle(r)
	ok(r.lines.size() == 2, "nobody aboard, nobody paid")
	Crew.hire("gran")
	Crew.settle(r)
	ok(r.lines.size() == 3 and int(r.lines[2][1]) == -80, "her cut: %s" % [r.lines])
	r = {"lines": [["Repair", -200]]}
	Crew.settle(r)
	ok(r.lines.size() == 1, "nothing earned, nothing taken")
	for id in ["darn", "gran", "goose"]:
		Game.p.flags.crew = ""
		Crew.hire(id)
		var m := Mission.new()
		m.manual = true
		m.def = {"id": "x", "region": "earth", "events": [{"t": 60, "warn": "X"}]}
		add_child(m)
		for i in 120: m.step(1.0 / 60)
		var p := m.player
		ok(m.mate != null and m.mate.did == 0 and p.control, id + ": quiet while nothing happens")
		match id:
			"darn":
				p.hull = p.hull_max * 0.3
				m.step(1.0 / 60)
				ok(p.hull > p.hull_max * 0.55, "darn mends: %s" % p.hull)
				p.hull = p.hull_max * 0.3
				m.step(1.0 / 60)
				ok(p.hull < p.hull_max * 0.35, "darn: once")
			"goose":
				for i in 8: m.bullets.shoot(p.pos + Vector2(2.5, 0).rotated(i), 0.0, 0.01, 1.0, 0.2, Color.RED)
				m.bullets.shoot(p.pos + Vector2(0, -12), 0.0, 0.01, 1.0, 0.2, Color.RED)
				for i in 3: m.step(1.0 / 60)
				ok(m.mate.did == 1 and m.bullets.foe.size() == 1, "goose: near ones gone, the far one stays: %d" % m.bullets.foe.size())
			"gran":
				p.pos = Vector2(0, -6)
				m.spawn({"spawn": "earth_drone", "n": 1, "form": "line", "x": 0, "hp": 1000.0})
				m.step(1.0 / 60)
				for e in m.enemies: e.pos = Vector2(1, 2)
				var had: float = m.enemies[0].hp if not m.enemies.is_empty() else 0.0
				for i in 60:
					for e in m.enemies: e.pos = Vector2(1, 2)
					m.step(1.0 / 60)
				ok(m.mate.did > 1 and not m.enemies.is_empty() and m.enemies[0].hp < had, "gran shoots backwards and hits: %d shots" % m.mate.did)
		m.free()

## Every big boss changes at half health, and nothing of it is left when it dies.
func forms() -> void:
	Game.p = Game.new_profile()
	for d in DB.all("bosses"):
		if d.get("rival", false): continue
		var m := Mission.new()
		m.manual = true
		m.def = {"id": "x", "region": "earth", "scene": "default", "events": [{"t": 0.5, "boss": d.id}]}
		add_child(m)
		m.god = true
		for i in 60 * 14: m.step(1.0 / 60)
		var b: Boss = m.bosses[0] if not m.bosses.is_empty() else null
		ok(b != null and not b.entering, d.id + ": is there")
		if b == null: continue
		for id in d.get("shielded_by", []): if b.parts.has(id): b.parts[id].hurt(1e7)
		b.hurt(b.hp - b.hp_max * 0.45 + b.armour.ward + b.armour.thick)
		b.hp = minf(b.hp, b.hp_max * 0.45)
		for i in 240: m.step(1.0 / 60)
		ok(b.formed and b.loose.all(func(q): return q.boss == null and (q.dead or m.enemies.has(q))), d.id + ": second form, %d loose" % b.loose.size())
		b.hp = 1.0
		for i in 600:
			if m.bosses.is_empty(): break
			b.hurt(1e7)
			m.step(1.0 / 60)
		ok(m.bosses.is_empty() and b.loose.all(func(q): return q.dead), d.id + ": dies whole")
		m.free()
	# the loose parts fall long before the core does
	var m := Mission.new()
	m.manual = true
	m.def = {"id": "x", "region": "earth", "scene": "default", "events": [{"t": 0.5, "boss": "earth_public"}]}
	add_child(m)
	m.god = true
	for i in 60 * 14: m.step(1.0 / 60)
	var b: Boss = m.bosses[0]
	for id in b.def.get("shielded_by", []): if b.parts.has(id): b.parts[id].hurt(1e7)
	b.hp = b.hp_max * 0.45
	for i in 120: m.step(1.0 / 60)
	ok(b.formed and not b.loose.is_empty(), "parts broke off")
	for q in b.loose:
		q.off = false
		q.hurt(1e7)
	for i in 60 * 14: m.step(1.0 / 60)
	for i in 2: await get_tree().process_frame               # freed only between frames
	ok(b.loose.all(func(q): return not is_instance_valid(q)), "the parts are gone")
	for i in 900:
		if m.bosses.is_empty(): break
		b.hp = minf(b.hp, 1.0)
		b.hurt(1e7)
		m.step(1.0 / 60)
	ok(m.bosses.is_empty(), "a boss dies even if its parts are long gone (hp %.0f, dying %.1f, %s)" % [b.hp, b.dying, m.state] if not m.bosses.is_empty() else "")
	m.free()

func bounties() -> void:
	Game.p = Game.new_profile()
	var b := Bounties.board()
	ok(b.size() == 3 and b[0].id != b[1].id and b[1].id != b[2].id and b[0].id != b[2].id, "three different bounties")
	for q in b: ok(Rarity.of(q.part) >= 2, "a reward worth the trouble")
	ok(JSON.parse_string(JSON.stringify(Game.p)) != null, "can be saved")
	var first: String = b[0].id
	ok(Bounties.swap(first) and not Bounties.board().any(func(q): return q.id == first), "swap")
	ok(not Bounties.swap(Bounties.board()[0].id), "one swap a day")
	var res := {"win": true, "kills": 0, "best_combo": 0, "hits": 30, "loot": [], "money": 10, "total": 10}
	for d in DB.all("bounties"):
		Game.p.stash = []
		Game.p.flags.bounties = [{"id": d.id, "have": 0, "part": {"id": "wave", "lvl": 2, "clause": "punitive", "found": true, "rare": 2}}]
		var r := res.duplicate(true)
		r.win = false
		r.feats = {d.feat: 1000}
		ok(Bounties.settle({}, r).is_empty(), d.id + ": crashed pilots are not paid")
		r = res.duplicate(true)
		r.feats = {}
		r.grade = "C"
		match d.feat:
			"kills", "best_combo", "razed", "bosses", "overtime": r[d.feat] = int(d.n)
			"grade_a": r.grade = "A"
			"win": r.hits = 3
			_: r.feats[d.feat] = int(d.n)
		var paid := []
		for i in 5: if paid.is_empty(): paid = Bounties.settle({}, r.duplicate(true))
		ok(paid.size() == 1 and paid[0][0] == d.name and Game.p.stash.size() == 1, d.id + ": pays")
		ok(Bounties.board().size() == 3, "board is full again")
	Game.p.flags.bounties_paid = 4
	Game.p.flags.bounties = []
	ok(not Bounties.board().any(func(q): return Rarity.of(q.part) == 4), "no legendary part on Earth")
	Game.p.regions = ["earth", "moon", "mars"]
	Game.p.flags.bounties = []
	ok(Bounties.board().filter(func(q): return Rarity.of(q.part) == 4).size() >= 1, "the fifth one is legendary")

func paints() -> void:
	Game.p = Game.new_profile()
	Game.p.credits = 3000
	ok(Paint.current() == "factory" and Paint.wear("miami") and int(Game.p.credits) == 1500 and Paint.current() == "miami", "buy paint")
	ok(Paint.wear("factory") and Paint.wear("miami") and int(Game.p.credits) == 1500, "paid once")
	ok(not Paint.wear("cycle") and not Paint.wear("purple") and not Paint.wear("gold"), "too dear, to be found, to be earned")
	var got := 0
	for i in 200: if Paint.find({"win": true, "feats": {"elite": 1}}) != "": got += 1
	ok(got == 3 and Paint.owned("purple"), "three can be found")
	for s in DB.all("ships"):
		var b := Kit.model(s.model)
		Paint.apply(b, "miami")
		ok(b.find_children("*", "MeshInstance3D", true, false).any(func(n): return n.get_surface_override_material(0) != null), s.id + " takes paint")
		b.free()
	ok(Rookie.open_now("outfit") and not Rookie.open_now("bar") and not Rookie.open_now("jobs"), "a new pilot sees two places")
	Game.p.stats.missions = 5
	for k in UiPort.PAGES: ok(Rookie.open_now(k), k + " is open later")

## The screens promise what the invoice pays: any difficulty, small print, a second flight, a second year.
func quote() -> void:
	var story_mission: Dictionary = DB.item("missions", "earth_2")
	var res := {"win": true, "kills": 60, "total": 100, "best_combo": 0, "hits": 9, "loot": [], "money": 0}      # full fee, grade C: no bonus
	for hard in ["easy", "normal", "hard"]:
		for year in [0, 1]:
			for flown in [false, true]:
				for riders in [[], ["uninsured", "fumes", "quarter"]]:
					Game.p = Game.new_profile()
					Game.p.difficulty = hard
					Game.p.flags.year = year
					if flown: Game.p.done = [story_mission.id]
					var def := story_mission.duplicate(true)
					def.riders = riders
					var told := Jobs.quote(def)
					var got := 0
					for l in Game.finish_mission(def, res.duplicate(true)).lines:
						if str(l[0]) == "Contract fee" or str(l[0]).begins_with("Rider:"): got += int(l[1])
					ok(told == got and got > 0, "%s, year %d, flown %s, %s: told %d, paid %d" % [hard, year, flown, riders, told, got])
	Game.p = Game.new_profile()
	Game.p.difficulty = "hard"
	ok(Jobs.quote(DB.item("missions", "earth_1")) == 812, "a quarter more for a SENIOR PARTNER")

func new_year() -> void:
	Game.p = Game.new_profile()
	ok(Challenge.of(DB.item("missions", "earth_3")).is_empty() and Jobs.year_pay({}) == 1.0, "first year is as always")
	ok(not Jobs.finished(), "no second year before the end")
	Game.p.done = DB.all("missions").map(func(m): return m.id)
	Game.p.regions = ["earth", "moon", "mars", "ledger"]
	Game.p.loadout.front = {"id": "loot_ledger", "lvl": 7}
	Game.p.credits = 12345
	ok(Jobs.finished() and Jobs.specials(DB.item("stations", "earth_port")).any(func(m): return m.kind == "newyear"), "offer")
	Game.new_year()
	ok(Game.year() == 1 and Game.next_story("earth").id == "earth_1" and int(Game.p.credits) == 12345 and Game.p.loadout.front.id == "loot_ledger", "second year")
	var y := Challenge.of(DB.item("missions", "earth_3"))
	var z := Challenge.of(DB.item("missions", "ledger_3"))
	ok(y.hp > 5.0 and y.pay > 3.0 and z.hp < 2.0 and is_equal_approx(z.pay, 1.0), "scales by region: %s %s" % [y, z])

## Every kind of gun leaves behind what its modifications promise, and leaves the enemies alone that work for the player.
func hits() -> void:
	for x in [["bullet", "vulcan"], ["lightning", "lightning"], ["beam", "beam"], ["bent beam", "beam"], ["blades", "side_saw"], ["stream", "leg_bill"]]:
		for want in ["vamp", "chill", "burn", "hired"]:
			var q := _range({"id": x[1], "lvl": 7})
			var m: Mission = q[0]
			var e: Enemy = q[1]
			var w: Dictionary = m.player.guns.list[0].w
			if want != "hired": w[want] = 0.5
			if x[0] == "bent beam": m.gravity().add_well({"x": 12, "y": -12, "pull": 0.5, "h": 0.1, "drift": [0, 0]})
			if x[0] == "blades": e.pos = m.player.pos + Vector2.from_angle(0.5) * float(w.shots[0][0])
			else: e.pos = m.player.pos + Vector2(0, -7)
			e.hp_max = 500.0           # frost and fire are shares of the health
			m.player.hull = m.player.hull_max * 0.3
			var hull := m.player.hull
			var hp := e.hp
			var seen := false
			for i in 120:
				if want == "hired":
					e.hired = true
					e.spared = true
				m.step(1.0 / 60)
				if want == "chill" and (e.cold != 0.0 or e.stun > 0.0): seen = true
				if want == "burn" and e.ill and e.ill.burn > 0.0: seen = true
			if want == "vamp": seen = m.player.hull > hull
			if want == "hired": ok(e.hp == hp, "%s: hits an enemy that was hired" % x[0])
			else: ok(seen and e.hp < hp, "%s: %s does nothing" % [x[0], want])
			m.free()

## A hired enemy is paid for as a wreck, wherever its job ends: in the picture, out of it, or when it flies away. Others still get away for free.
func hired() -> void:
	for x in ["in the picture", "out of the picture", "flies away", "was never hired"]:
		var q := _range({"id": "odd_head", "lvl": 5})
		var m: Mission = q[0]
		var e: Enemy = q[1]
		m.player.input.fire = false
		if x != "was never hired":
			m.plague._infect(m.plague._file(e), "turn")
			ok(e.hired, "hired, %s: could not be hired" % x)
		if x == "out of the picture": e.pos = Vector2(0, -17)
		if x in ["flies away", "was never hired"]: e.pos = Vector2(0, 40)
		var kills: int = m.tally.kills
		for i in int((Plague.HIRED + 0.5) * 60): m.step(1.0 / 60)
		ok(e.dead and not e.hired, "hired, %s: still there" % x)
		ok(m.tally.kills - kills == (0 if x == "was never hired" else 1), "hired, %s: %d wrecks" % [x, m.tally.kills - kills])
		m.free()

## A flight with one legendary part and a target that does not move.
func _range(part: Dictionary, hp := 1e6) -> Array:
	Game.p = Game.new_profile()
	for k in Game.p.loadout: Game.p.loadout[k] = null
	Game.p.loadout.generator = {"id": "gen_5", "lvl": 5}
	Game.p.loadout[Loadout.homes(part)[0]] = part
	var m := Mission.new()
	m.manual = true
	m.def = {"id": "x", "region": "earth", "scene": "default", "events": [{"t": 900, "say": "x"}]}
	add_child(m)
	m.god = true
	for i in 200: m.step(1.0 / 60)
	m.player.input.fire = true
	return [m, _target(m, hp, Vector2(m.player.pos.x, m.player.pos.y - 11.0))]

func _target(m: Mission, hp: float, at: Vector2) -> Enemy:
	var e := Enemy.new()
	m.add_child(e)
	e.setup(m, {"id": "t", "hp": hp, "r": 1.2, "pay": 0, "size": "s", "model": "pickups/crate", "move": {"type": "hold"}}, at)
	e.off = false
	m.enemies.append(e)
	return e

## Who is coming decides how strong they are: nothing for a typical pilot, more and more for a stronger one.
## The push of the story missions: who gets it and who does not.
func push() -> void:
	var got := func(level: String, id: String) -> float:
		var d: Dictionary = Game.DIFF[level].duplicate()
		var m := DB.item("missions", id)
		Tuning.apply(d, m)
		return float(d.dmg) / float(Game.DIFF[level].dmg) / float(Tuning.of(id).k)
	Game.p = Game.new_profile()
	ok(is_equal_approx(got.call("normal", "moon_2"), 1.35) and is_equal_approx(got.call("hard", "mars_2"), 1.5) and is_equal_approx(got.call("normal", "earth_4"), 1.15) and is_equal_approx(got.call("normal", "ledger_2"), 1.2), "wars are pushed")
	ok(is_equal_approx(got.call("easy", "moon_2"), 1.0) and Tuning.GENTLE.all(func(id): return is_equal_approx(got.call("normal", id), 1.0)), "not for beginners, not the first war")
	Game.p.flags.year = 1
	ok(is_equal_approx(got.call("normal", "moon_2"), 1.0), "New Game+ has its own measure")
	Game.p = Game.new_profile()

func challenge() -> void:
	for m in Tuning.story_missions():
		Dev.pilot(m)
		var typical := Challenge.of(m)
		ok(float(typical.get("hp", 1.0)) < 1.25 and float(typical.get("dmg", 1.0)) < 1.25, "%s stays as written for a typical pilot: %s" % [m.id, typical])
		ok(Challenge.typical(m) > 0.0, m.id + ": a war")
	Game.p = Game.new_profile()
	var story_mission := DB.item("missions", "earth_3")
	ok(Challenge.of(story_mission).is_empty(), "a weak pilot is left alone")
	var before := 1.0
	for lvl in [5, 7]:
		for sl in ["front", "left", "right"]: Game.p.loadout[sl] = {"id": "side_lance" if sl != "front" else "beam", "lvl": lvl}
		var hp := float(Challenge.of(story_mission).get("hp", 1.0))
		ok(hp > before, "stronger guns, stronger enemies: %s" % hp)
		before = hp
	Game.p.flags.tries = {"earth_3": 1}
	var second := float(Challenge.of(story_mission).get("hp", 1.0))
	Game.p.flags.tries.earth_3 = 2
	ok(second > 1.0 and second < before and Challenge.of(story_mission).is_empty(), "a lost try takes half of it away, two take all: %s" % second)
	Game.p.flags.tries = {}
	ok(Challenge.of(DB.item("missions", "earth_1")).is_empty() and Challenge.of(School.def()).is_empty(), "the first war and the flying lesson never change")
	var walk := story_mission.duplicate()
	walk.walk = true
	ok(Challenge.of(walk).is_empty(), "nor does the balance walk")
	Game.p.flags.year = 1
	ok(float(Challenge.of(story_mission).get("hp", 1.0)) > 1.0, "New Game+")
	Game.p = Game.new_profile()

## The picture of the pad: every action once, no two in one place, whatever is set.
func padmap() -> void:
	for with_pad in [true, false]:
		Pad.using_pad = with_pad
		for own in [{}, {"fire": ["a5"], "swap": ["b16"], "missile": ["b7"], "overtime": ["b0"]}]:
			PadBook.write(Pad.dev, "pads", own)
			var l := PadMap.layout()
			ok(l.size() == 6 and l.map(func(q): return q.act).all(func(a): return a in Pad.FLIGHT), "pad map: six actions")
			for i in l.size(): for k in i: ok(l[i].at.distance_to(l[k].at) > 1.9, "pad map: %s and %s apart" % [l[i].act, l[k].act])
	Pad.using_pad = true
	PadBook.write(Pad.dev, "pads", {})
	ok(PadMap.layout().all(func(q): return PadMap.SPOTS.has(q.code)), "pad map: by default everything has a place on the pad")
	Pad.using_pad = false

## Two cards in a pretend /sys, and the launcher with a pretend game that only says what it was given.
func gpu() -> void:
	var d := ProjectSettings.globalize_path("user://gputest")
	OS.execute("rm", ["-rf", d])
	for i in 3:
		var q: Array = [["0000:03:00.0", "0x1002", "12868124672", "amdgpu"], ["0000:08:00.0", "0x1002", "536870912", "amdgpu"], ["0000:09:00.0", "0x10de", "", "nvidia"]][i]
		var dev := "%s/dev/%s" % [d, q[0]]
		DirAccess.make_dir_recursive_absolute(dev)
		DirAccess.make_dir_recursive_absolute("%s/drm/card%d" % [d, i])
		DirAccess.make_dir_recursive_absolute("%s/drm/card%d-DP-1" % [d, i])
		FileAccess.open(dev + "/vendor", FileAccess.WRITE).store_string(q[1] + "\n")
		if q[2] != "": FileAccess.open(dev + "/mem_info_vram_total", FileAccess.WRITE).store_string(q[2] + "\n")
		DirAccess.open(d).create_link("/x/drivers/" + q[3], dev + "/driver")
		DirAccess.open(d).create_link(dev, "%s/drm/card%d/device" % [d, i])
	DirAccess.make_dir_recursive_absolute(d + "/app/game")
	FileAccess.open(d + "/app/run", FileAccess.WRITE).store_string(FileAccess.get_file_as_string("res://tools/launcher.sh"))
	FileAccess.open(d + "/app/game/FinalInvoice.x86_64", FileAccess.WRITE).store_string("#!/bin/sh\necho \"$DRI_PRIME $FINAL_INVOICE_START\"\n")
	for f in ["run", "game/FinalInvoice.x86_64"]: FileAccess.set_unix_permissions("%s/app/%s" % [d, f], 493)
	var was := Gpu.sys
	Gpu.sys = d + "/drm"
	ok(Gpu.cards() == [{"id": "pci-0000_03_00_0", "name": "AMD, 12 GB"}, {"id": "pci-0000_08_00_0", "name": "AMD, 0.5 GB"}, {"id": "nvidia", "name": "NVIDIA"}], "graphics cards: %s" % [Gpu.cards()])
	var say := func(env := "") -> String:
		var out := []
		OS.execute("sh", ["-c", "unset DRI_PRIME APPIMAGE APPDIR; %s '%s/app/run'" % [env, d]], out)
		return out[0].strip_edges()
	Gpu.choose("")
	ok(Gpu.chosen() == "" and Gpu.name_of(Gpu.chosen()) == "AUTOMATIC" and say.call() == "1 %s/app/run" % d, "nothing chosen: as before, %s" % say.call())
	ok(Gpu.choose("pci-0000_08_00_0") and Gpu.chosen() == "pci-0000_08_00_0" and say.call().begins_with("pci-0000_08_00_0 "), "the launcher takes the chosen card: %s" % say.call())
	ok(say.call("DRI_PRIME=0").begins_with("0 "), "the command line comes first")
	ok(say.call("APPIMAGE=/a/g.AppImage APPDIR='%s/app'" % d).ends_with(" /a/g.AppImage") and say.call("APPIMAGE=/a/g.AppImage APPDIR=/b").ends_with("/app/run"), "an AppImage starts itself again, never the file of another program")
	Gpu.choose("pci-1; reboot")
	ok(Gpu.chosen() == "" and say.call().begins_with("1 "), "nonsense in the file: automatic")
	OS.set_environment(Gpu.STARTER, "")
	ok(not Gpu.can_choose(), "not offered without the launcher")
	OS.set_environment(Gpu.STARTER, "/a/g")
	OS.set_environment("DRI_PRIME", "1")
	var did := []
	Gpu.restart(func(f): did.append(f); return true, func(): did.append(OS.get_environment("DRI_PRIME")))
	ok(Gpu.can_choose() and did == ["/a/g", ""], "restart: the launcher decides afresh")
	OS.set_environment(Gpu.STARTER, "")
	Gpu.choose("")
	Gpu.sys = was
	OS.execute("rm", ["-rf", d])

func legends() -> void:
	var all := (DB.all("weapons") + DB.all("gear")).filter(func(w): return w.get("legend", false))
	ok(all.size() == 11, "eleven legendary parts")
	for w in all:
		ok(str(w.get("quirk", "")) != "" and Loadout.max_level(w.id) >= 5, w.id + ": data")
		for l in DB.all("stations"): ok(not Catalogue.sold_at(w, l), w.id + ": not in shops")
	var seen := {}
	Game.p = Game.new_profile()
	for i in 300:
		var q := Arms.legend(1.0 + i % 4)
		seen[q.id] = true
		ok(Rarity.of(q) == 4 and int(q.lvl) in range(1, 5), "legend roll")
	ok(seen.size() == 11, "all of them drop")
	for i in 600:
		var q := Arms.roll(1.0 + i % 2, 1.0)
		ok(Rarity.of(q) < 4 and int(q.lvl) == 1, "a find on Earth is level 1 and never legendary: %s" % q)
	var two := 0
	for i in 600:
		var q := Arms.roll(3.0, 0.5)
		if int(q.rare) == 4: ok(DB.part(q.id).get("legend", false), "orange means legendary")
		if int(q.rare) == 3 and Arms.clauses(q).size() == 2: two += 1
		if int(q.rare) < 3: ok(Arms.clauses(q).size() < 2, "one clause below epic")
		ok(q.get("clause2", "") == "" or q.clause2 != q.clause, "two different clauses")
	ok(two > 40, "epic finds have two clauses: %d" % two)
	var dps := ""
	for w in all.filter(func(x): return x.has("kind")):
		var part := {"id": w.id, "lvl": 1, "clause": "", "found": true, "rare": 4}
		var q := _range(part)
		var m: Mission = q[0]
		var e: Enemy = q[1]
		if w.slot == "side": e.pos = m.player.pos + Vector2(-3.4, 0)
		if w.slot == "rear": e.pos = m.player.pos + Vector2(0, -4)
		var most := 0
		var spot := e.pos
		for i in 900:
			e.pos = spot
			m.step(1.0 / 60)
			for b in m.bullets.mine: most = maxi(most, b.gen)
		dps += "%s %d(%d) " % [w.id, int((e.hp_max - e.hp) / 15.0), int(Arms.dps_of(part))]
		ok(e.hp < e.hp_max - 200.0, w.id + " hits: %d" % int(e.hp_max - e.hp))
		match w.id:
			"leg_copier": ok(most == 2, "copies")
			"leg_fee": ok(m.tally.money > 0 or not m.pickups.list.is_empty(), "coins")
			"leg_hasta":
				var v := _target(m, 100.0, spot)
				e.dead = true
				var froze := false
				for i in 240:
					if v.dead: break
					m.step(1.0 / 60)
					froze = froze or v.stun > 0.0
				ok(froze and v.dead, "freezes first, dies then: frozen %s dead %s hp %.0f cold %.2f mine %d" % [froze, v.dead, v.hp, v.cold, m.bullets.mine.size()])
				ok(m.bullets.mine.any(func(b): return b.w.id == "ice"), "shatters")
			"leg_billed":
				e.dead = true
				var back := false
				for i in 90:
					m.step(1.0 / 60)
					back = back or m.bullets.mine.any(func(b): return b.pos.y > m.player.pos.y + 1.0)
				ok(back, "comes back")
			"leg_payer":
				for i in 12: _target(m, 0.1, e.pos)
				for i in 120: m.step(1.0 / 60)
				ok(m.player.guns.quirks.score == 10, "stacks: %d" % m.player.guns.quirks.score)
			"leg_wax":
				m.player.input.fire = false
				for i in 40: m.bullets.shoot(m.player.pos + Vector2.from_angle(i) * 6.0, i + PI, 5.0, 1.0, 0.3, Color.RED)
				var threw := false
				for i in 80:
					m.step(1.0 / 60)
					threw = threw or m.bullets.mine.any(func(b): return b.w.id == "reflect")
				ok(threw, "throws bullets back")
		m.free()
	print("LEGENDS real(nominal) dps: ", dps)
	var q := _range({"id": "leg_audit", "lvl": 1, "clause": "", "found": true, "rare": 4})
	var m: Mission = q[0]
	m.god = false
	m.player.hurt(500.0, Vector2.ZERO)
	ok(m.player.shield > 10.0 and m.player.hull == m.player.hull_max, "shield gets up again")
	m.player.iframe = 0.0
	m.player.hurt(m.player.shield + 5.0, Vector2.ZERO)
	ok(m.player.shield <= 0.0 and m.player.hull < m.player.hull_max, "but not twice")
	m.free()
	q = _range({"id": "leg_giga", "lvl": 1, "clause": "", "found": true, "rare": 4})
	m = q[0]
	m.player.energy = 0.0
	m.step(1.0 / 60)
	ok(m.player.energy > 100.0, "reactor surge")
	m.free()

## Every trait in a real flight: it appears, it dies, its briefcase falls and is taken.
func elites() -> void:
	Game.p = Game.new_profile()
	for c in DB.all("elites"):
		var m := Mission.new()
		m.manual = true
		m.def = DB.item("missions", "earth_3").duplicate(true)
		add_child(m)
		m.god = true
		for i in 240: m.step(1.0 / 60)
		m.spawner._make({"elite": true}, DB.item("enemies", "e_drone") if DB.has("enemies", "e_drone") else DB.item("enemies", m.def.events.filter(func(v): return v.has("spawn"))[0].spawn), Vector2(0, -6))
		var e: Enemy = m.enemies[-1]
		e.elite.kind = c
		e.elite.call_t = 0.1
		e.mv = {"type": "hold"}
		for i in 20: m.step(1.0 / 60)
		ok(e.elite.seen, c.id + ": was announced")
		var foe := m.bullets.foe.size()
		e.armour.ward = 0.0
		e.off = false
		e.hurt(1e6)
		ok(e.dead and m.pickups.list.any(func(q): return q.kind == "case" and q.has("part")), c.id + ": leaves a briefcase")
		if c.has("ring"): ok(m.bullets.foe.size() >= foe + int(c.ring), "severance ring")
		m.collect_all = true
		for i in 240: m.step(1.0 / 60)
		ok(m.tally.loot.size() >= 1 and m.tally.loot[0].has("rare"), c.id + ": the find is booked")
		m.free()

# ---------- encounters, companies, trade ----------
func _sample(region: String, rich := true) -> void:
	Game.p = Game.new_profile()
	Game.p.regions = ["earth", "moon", "mars", "ledger"]
	Game.p.ship = "mule"
	Game.p.ships = ["sparrow", "mule"]
	Game.p.station = DB.all("stations").filter(func(l): return l.region == region)[0].id
	Game.p.credits = 200000 if rich else 0
	Game.p.stats.missions = 9
	Game.p.stats.deaths = 1
	if rich: Game.p.cargo = {"noodles": 5, "forms": 4, "scrap": 6, "fun": 1}

func _sane(what: String) -> void:
	ok(int(Game.p.credits) >= 0, what + ": negative credits")
	ok(Game.cargo_used() <= Game.cargo_max(), what + ": hold overfull")
	for g in Game.p.cargo: ok(DB.has("goods", g) and int(Game.p.cargo[g]) > 0, what + ": cargo " + str(g))
	for q in Game.p.stash: ok(DB.has("weapons", q.id) or DB.has("gear", q.id), what + ": part")
	for b in Encounters.buffs(): ok(DB.has("buffs", b), what + ": buff " + str(b))
	ok(Encounters.passenger() == "" or DB.has("passengers", Encounters.passenger()), what + ": passenger")

func privateer() -> void:
	var sets := {}                                                    # flags some outcome raises, passengers some outcome boards
	for e in DB.all("encounters"):
		for c in e.choices:
			for o in c.out:
				for f in o.get("fx", {}).get("flag", []): sets[f] = true
				if o.get("fx", {}).get("passenger", "") != "": sets["p:" + o.fx.passenger] = true
	for q in DB.all("passengers"): ok(DB.has("characters", q.who) and q.lines.size() >= 3 and sets.has("p:" + q.id), "passenger " + q.id)
	for l in DB.all("stations"): ok(DB.has("companies", l.get("company", "")), l.id + ": owner")
	for q in DB.all("companies"): ok(DB.has("characters", q.who) and DB.item("companies", q.rival).rival == q.id, "company " + q.id)
	for n in DB.all("news"): ok(str(n.head) != "" and str(n.text) != "" and n.get("needs", "earth") in ["earth", "moon", "mars", "ledger"], "headline " + n.id)
	Game.p = Game.new_profile()
	for day in range(1, 60):
		Game.p.day = day
		var front := News.today()
		ok(front.size() == 2 and front[0].id != front[1].id and front.map(func(n): return n.id) == News.today().map(func(n): return n.id) and not front.any(func(n): return n.has("tip") or n.has("needs")), "the front page of day %d" % day)
	News.start("tip_decaf")
	ok(News.today()[0].id == "tip_decaf", "what the pilot started is in print")
	Game.p.day = 59 + News.IN_PRINT
	ok(News.today()[0].id != "tip_decaf", "and forgotten")
	ok(DB.all("encounters").size() >= 30, "encounter count")
	for e in DB.all("encounters"):
		if e.has("who"): ok(DB.has("characters", e.who) and e.has("say"), e.id + ": speaker")
		if e.art.has("model") and e.art.model != "player": ok(model_ok(e.art.model), e.id + ": model")
		ok(e.choices.size() in [2, 3], e.id + ": choices")
		ok(e.choices.any(func(c): return not c.has("cost") and not c.has("if")), e.id + ": no way out for a broke pilot")
		var cond: Dictionary = e.get("if", {})
		for f in [cond.get("flag", ""), "p:" + cond.get("passenger", "")]: ok(f in ["", "p:"] or sets.has(f), "%s: nothing leads to %s" % [e.id, f])
		for reg in cond.get("regions", ["earth", "moon", "mars", "ledger"]):
			for rich in [true, false]:
				for i in e.choices.size():
					for k in e.choices[i].out.size():
						_sample(reg, rich)
						if not rich and Encounters.blocked(e.choices[i]) != "": continue
						var who: String = cond.get("passenger", "")
						if who != "": Game.p.flags.passenger = who
						var r := Encounters.choose(e, i, k)
						var w := "%s/%d/%d in %s" % [e.id, i, k, reg]
						ok(r.text.length() > 5 and (r.who == "" or DB.has("characters", r.who)), w + ": text")
						_sane(w)
						if not r.fight.is_empty():
							ok(r.fight.events.size() > 5, w + ": fight")
							var res := Game.finish_mission(r.fight, {"win": true, "money": 500, "kills": 50, "total": 60, "best_combo": 5, "hits": 1, "time": 40.0})
							ok(res.total_pay > 500, w + ": fight pays")
							_sane(w + " after the fight")
						if e.get("once", false): ok(not Encounters.ready(e), w + ": repeats")
	# long careers of random choices: everything turns up, never twice in a row, about four hops in ten
	var seen := {}
	var hops := 0
	var met := 0
	for run in 60:
		_sample(["earth", "moon", "mars", "ledger"][run % 4])
		if run % 3 == 0:
			for q in DB.all("companies"): Companies.add(q.id, [60, -60][(run / 3) % 2])
		var last := false
		for h in 70:
			hops += 1
			var ns := Game.neighbours()
			Game.p.station = ns.pick_random()
			Game.p.day = int(Game.p.day) + 1
			var id := Encounters.pick()
			ok(id == "" or not last, "two encounters in a row")
			ok(id == "" or h >= 2, "encounter on the first hops")
			last = id != ""
			if id == "": continue
			met += 1
			seen[id] = true
			var e := DB.item("encounters", id)
			var can := range(e.choices.size()).filter(func(i): return Encounters.blocked(e.choices[i]) == "")
			ok(not can.is_empty(), id + ": stuck")
			Encounters.choose(e, can.pick_random())
			_sane("career " + id)
	for e in DB.all("encounters"): ok(seen.has(e.id), "never met: " + e.id)
	ok(absf(float(met) / hops - 0.37) < 0.06, "encounter rate %.2f" % (float(met) / hops))
	# an old save without any of the new keys
	Game.p = Game.new_profile()
	Game.p.flags = {}
	ok(Encounters.passenger() == "" and Encounters.buffs().is_empty() and Companies.rep("grave") == 0, "old save")
	var def := DB.item("missions", "earth_1")
	ok(Encounters.prepare(def) == def, "nothing to prepare")
	Encounters.apply({"buff": ["kit", "plating"], "passenger": "gran"}, [])
	var d := Encounters.prepare(def)
	ok(d.events.size() == def.events.size() + 4 and d.buffs.size() == 2 and Encounters.buffs().is_empty() and not def.has("buffs"), "buffs and passenger enter the mission")
	var m := Mission.new()                                            # flies with them
	m.def = d
	m.manual = true
	add_child(m)
	ok(is_equal_approx(m.player.hull, float(DB.item("ships", Game.p.ship).hull) * 1.35), "plating reaches the ship")
	m.free()
	# companies
	var c := {"id": "c_x", "kind": "patrol", "client": "grave", "danger": 3, "reward": 1000, "region": "earth"}
	Game.finish_mission(c, {"win": true, "money": 0, "kills": 1, "total": 1, "best_combo": 1})
	ok(Companies.rep("grave") == 8 and Companies.rep("wellness") == -4, "contract moves reputation")
	Companies.add("grave", 100)
	var before := int(Game.p.credits)
	Game.finish_mission(c, {"win": false, "money": 0, "kills": 1, "total": 1, "best_combo": 1})
	ok(int(Game.p.credits) == before, "loyalty coffin pays the repair bill")
	Game.p.credits = 100000
	Game.p.station = "earth_yard"
	ok(Loadout.part_price("spread") < int(DB.part("spread").price), "friends pay less")
	Loadout.buy_part("spread", "front")
	Loadout.unequip("front")
	Game.p.stash.append(Game.p.loadout.front)
	Loadout.sell_stash(Game.p.stash.size() - 1)
	ok(int(Game.p.credits) == 100000, "discounted part refunds what was paid")
	loops()

## No money out of nothing: a part bought from friends and sold to enemies.
func loops() -> void:
	_sample("earth")
	Game.p.credits = 100000
	Game.p.station = "earth_yard"
	Companies.add("grave", 100)
	Companies.add("parcel", -100)
	for i in 4:
		Game.p.station = "earth_yard"
		Loadout.buy_part("spread", "front")
		Loadout.upgrade("front")
		Game.p.station = "earth_port"
		Game.p.stash.append(Game.p.loadout.front)
		Game.p.loadout.front = null
		Loadout.sell_stash(Game.p.stash.size() - 1)
	ok(int(Game.p.credits) <= 100000, "part loop between stations: %d" % Game.p.credits)

## Jobs: every kind, region, danger; riders; fees; The Endless Shift; the Founder.
func jobs() -> void:
	Game.p = Game.new_profile()
	var kinds := Jobs.KINDS.keys()
	for r in DB.all("riders"):
		for k in ["name", "desc", "pay", "fx", "color"]: ok(r.has(k), "rider %s lacks %s" % [r.id, k])
		for n in r.get("not", []): ok(DB.has("riders", n), "rider %s excludes unknown %s" % [r.id, n])
	for reg in DB.all("regions"):
		for k in kinds:
			for d in range(1, 6):
				var m := Jobs.make(k, reg.id, d * 77, 0.5, d, 2, d == 3)
				ok(JSON.stringify(m) == JSON.stringify(Jobs.make(k, reg.id, d * 77, 0.5, d, 2, d == 3)), "%s is not repeatable" % m.id)
				ok(m.riders.size() == 2 and m.events.size() > 8, "%s: riders or events" % m.id)
				var last := -1.0
				for e in m.events:
					ok(float(e.t) >= last, "%s: events out of order" % m.id)
					last = float(e.t)
					if e.has("spawn"): ok(DB.has("enemies", e.spawn) and e.form in FORMS, "%s: spawn %s" % [m.id, e.spawn])
					if e.has("boss"): ok(DB.has("bosses", e.boss), "%s: boss %s" % [m.id, e.boss])
					if e.has("say"): ok(DB.has("characters", e.who), "%s: speaker %s" % [m.id, e.who])
				if d == 3: ok(DB.has("weapons", m.part.id) or DB.has("gear", m.part.id), "%s: part" % m.id)
				if k in ["raze", "salvage"]: ok(int(m.quota) > 5, "%s: quota %s" % [m.id, m.quota])
	# fees: riders pay on top, cuts are taken off, a lost convoy pays nothing
	Game.p.credits = 0
	var job := {"id": "c_t", "kind": "escort", "region": "earth", "reward": 1000, "client": "", "riders": ["uninsured"]}
	var res := {"win": true, "money": 0, "kills": 5, "total": 10, "best_combo": 1, "time": 9.0, "hits": 1, "fee": 1.0, "cuts": [["x", -0.1]]}
	ok(int(Game.finish_mission(job, res.duplicate(true)).total_pay) == 1500, "rider pay and cuts")
	var lost := res.duplicate(true)
	lost.fee = 0.0
	lost = Game.finish_mission(job, lost)
	ok(int(lost.total_pay) == 0 and lost.grade == "D", "a lost convoy pays nothing, got %s %s" % [lost.total_pay, lost.grade])
	# a delivery pays by the size of the hold, and the board says so
	var parcel := {"id": "c_d", "kind": "courier", "region": "earth", "reward": 1000, "client": "", "riders": ["uninsured"]}
	var pays := {}
	for s in ["sparrow", "mule"]:
		Game.p.ship = s
		var done := Game.finish_mission(parcel, {"win": true, "money": 0, "kills": 1, "total": 10, "best_combo": 1, "hits": 1})
		pays[s] = int(done.total_pay)
		ok(Jobs.quote(parcel) == pays[s], "%s: promised %d, paid %d" % [s, Jobs.quote(parcel), pays[s]])
	ok(pays.mule - pays.sparrow == 594, "the Mule's freight: %s" % pays)
	Game.p.ship = "sparrow"
	# The Endless Shift: nothing is lost, best shifts first
	ok(not Jobs.endless_open(), "overtime opens after the first region")
	for m in Game.story("earth"): Game.p.done.append(m.id)
	ok(Jobs.specials(DB.item("stations", "earth_port")).size() == 1, "overtime on the board")
	Game.p.cargo = {"noodles": 2}
	for secs in [100.0, 300.0, 200.0]:
		var c := int(Game.p.credits)
		var o := Game.finish_mission(Jobs.endless(), {"win": false, "money": 500, "kills": 50, "total": 80, "best_combo": 9, "time": secs, "shift": 2, "crates": {"noodles": 1}})
		ok(int(Game.p.credits) == c + 500 + _delivered(o) and _delivered(o) == 36 * (3 if secs == 100.0 else 1) and Game.p.cargo.is_empty() and o.grade == "O", "overtime keeps everything, crates too")
	ok(Game.p.flags.endless.map(func(q): return int(q.time)) == [300, 200, 100] and int(Game.p.flags.endless_best.runs) == 3, "overtime table")
	Game.p.regions = ["earth", "moon", "mars", "ledger"]
	var rng := RandomNumberGenerator.new()
	for n in 8:
		var s := Jobs.shift(n, rng, Pilot.strength())
		ok(s.events.size() > 15 and s.events.any(func(e): return e.has("boss")) and float(s.dmg) > 0.0, "shift %d" % n)
	# the Founder
	ok(Jobs.founder_state() == "hint", "founder is hinted at")
	Game.p.stats.jobs = 5
	Game.p.stats.best_combo = 100
	ok(Jobs.founder_state() == "open" and Jobs.specials(DB.item("stations", "moon_casino"))[0].kind == "founder", "founder opens")
	Game.finish_mission(Jobs.founder(), {"win": true, "money": 1, "kills": 5, "total": 5, "best_combo": 1, "time": 9.0, "hits": 1, "fee": 1.0, "cuts": []})
	ok(Jobs.founder_state() == "done", "founder beaten")
	for m in Game.story("ledger"): Game.p.done.append(m.id)
	ok(Jobs.founder_state() == "again", "bonus round after the finale")

## Combo levels: data complete, choices unlock, a hit costs one level.
func streaks() -> void:
	Game.p = Game.new_profile()
	for lv in range(1, 6):
		var o := Streak.options(lv)
		ok(o.size() == 3, "streak level %d has three choices" % lv)
		for s in o: ok(int(s.at) == Streak.AT[lv - 1] and not s.fx.is_empty(), "streak %s fits its level" % s.id)
		ok(not Streak.cycle(lv, 1), "streak level %d starts with one choice" % lv)
	Game.p.stats.best_combo = 999
	ok(Streak.cycle(1, 1) and Streak.chosen(1).id == Streak.options(1)[1].id, "streak choice changes")
	var s := Streak.new()
	for c in [[9, 0], [10, 0], [30, 10], [59, 10], [100, 60], [400, 100]]:
		s._apply(Streak.level_of(c[0]))
		ok(s.fall(c[0]) == c[1] and s.level == Streak.level_of(c[1]), "a hit at combo %d leaves %d" % c)
	Game.p.streak = {"1": "nonsense"}
	ok(Streak.chosen(1).id == Streak.options(1)[0].id, "unknown streak choice falls back")

## Rifts: when they open, what they pay, and the rules of gravity.
func rifts() -> void:
	var ms := Rifts.missions()
	ok(ms.size() == 5, "five rift missions")
	for m in ms:
		ok(not m.get("story", true) and DB.item("weapons", m.gift).get("unique", false) and m.hint != "" and m.objective != "", m.id + ": data")
		for l in DB.all("stations"):
			for sl in Loadout.SLOTS: ok(not Loadout.stock(sl, l.id).any(func(w): return w.id == m.gift), "%s is sold at %s" % [m.gift, l.id])
	for reg in DB.all("regions"): ok(Game.story(reg.id).all(func(m): return m.get("kind", "") != "rift"), "a rift counts as story in " + reg.id)
	Game.p = Game.new_profile()
	Game.p.seed = 4711
	Game.p.flags = {}                                                  # as in an old save
	ok(Rifts.open().is_empty() and not Game.p.flags.has("rifts"), "no rift before the third story mission")
	for m in Game.story("earth").slice(0, 3): Game.p.done.append(m.id)
	var first := Rifts.open()
	ok(first.size() == 1 and first[0].mission == "rift_1" and int(first[0].days_left) == 4, "the first rift opens")
	for k in ["id", "mission", "system", "pos", "days_left", "name", "hint", "danger", "reward_part"]: ok(first[0].has(k), "open() lacks " + k)
	ok(Rifts.enter("nonsense").is_empty(), "unknown rift")
	var days := 0
	for d in 300:
		Game.p.day = 1 + d
		var o := Rifts.open()
		ok(JSON.stringify(o) == JSON.stringify(Rifts.open()), "rifts are not repeatable")
		days += o.size()
		for q in o: ok(int(q.days_left) in [1, 2, 3, 4] and q.pos[0] > 0.1 and q.pos[0] < 0.9 and q.pos[1] > 0.1 and q.pos[1] < 0.9 and q.system in Game.p.regions and q.mission == "rift_1", "rift on day %d" % d)
	ok(days > 85 and days < 125, "rifts are open on %d of 300 days" % days)
	# a career: lose one, clear them all, then again in a harder form; parts come once
	Game.p.day = 1
	var seen := []
	var parts := []
	var lost := false
	for guard in 400:
		if seen.size() >= 7: break
		var o := Rifts.open()
		if o.is_empty():
			Game.p.day = int(Game.p.day) + 1
			continue
		var def := Rifts.enter(o[0].id)
		ok(def.id == o[0].mission and float(def.reward) > 0.0 and Duty.wanted(def) and Companies.client_for(def) == "", "enter " + o[0].id)
		var c0 := int(Game.p.credits)
		var done: int = Game.p.done.size()
		var r := Game.finish_mission(def, {"win": lost, "money": 1000, "kills": 90, "total": 100, "best_combo": 5, "hits": 2, "time": 100.0})
		ok(Game.p.done.size() == done, "a rift changes the story")
		if not lost:
			lost = true
			ok(int(Game.p.credits) < c0 + 1000 and Rifts.cleared(def.id) == 0 and Rifts.open().size() == 1, "a lost rift costs repairs and stays open")
			continue
		ok(Rifts.open().is_empty(), "a cleared rift closes")
		seen.append(def.id)
		for q in r.get("loot", []): parts.append(q.id)
		if seen.size() > 5: ok(def.riders.size() >= 1 and not def.has("part") and not def.has("brief") and def.name != DB.item("missions", def.id).name, "the harder form")
		Game.p = JSON.parse_string(JSON.stringify(Game.p))                # as if saved and loaded
	ok(seen == ["rift_1", "rift_2", "rift_3", "rift_4", "rift_5", "rift_1", "rift_2"], "rift career %s" % [seen])
	ok(parts == ms.map(func(m): return m.gift), "one part per first clear: %s" % [parts])
	# gravity
	var slowest := 99.0
	for s in DB.all("ships"): slowest = minf(slowest, float(s.speed))
	Game.p = Game.new_profile()
	var m := Mission.new()
	m.def = {"id": "t_grav", "region": "moon", "terrain": "rift", "scene": "disc", "events": [{"t": 999.0, "say": "x"}]}
	m.manual = true
	add_child(m)
	for i in 120: m.step(1.0 / 60.0)
	ok(m.grav == null, "gravity costs nothing without wells")
	var g := m.gravity()
	for x in [-1.0, 0.0, 1.0]: g.add_well({"x": x, "y": 2, "r": 12, "pull": 9, "drift": [0, 0]})
	g.event({"slope": [9, 9]})
	for i in 90: m.step(1.0 / 60.0)
	for i in 60: ok(g.ship_pull(Vector2.from_angle(i * 0.7) * i * 0.2).length() < slowest * 0.45, "pull too strong for the slowest ship")
	m.player.hull = m.player.hull_max
	m.player.shield = 0.0
	for i in 60:
		m.player.pos = Vector2(0, 2)
		m.step(1.0 / 60.0)
	ok(m.player.hull < m.player.hull_max and m.player.hull > m.player.hull_max * 0.4, "a second in the horizon hurts but does not kill: %.0f" % m.player.hull)
	m.player.ship = m.player.ship.duplicate()
	m.player.ship.speed = slowest
	m.player.input.move = Vector2(-1, -1)                                # against the slope as well
	for i in 60: m.step(1.0 / 60.0)
	ok(m.player.pos.distance_to(Vector2(0, 2)) > 5.0 and not m.player.dead, "the slowest ship can leave three holes at once")
	m.player.input.move = Vector2.ZERO
	g.event({"clear": true, "slope": [0, 0]})
	for i in 400: m.step(1.0 / 60.0)
	ok(g.wells.is_empty() and g.slope == Vector2.ZERO, "wells close")
	m.player.pos = Vector2(10, 7)
	var b := m.bullets.shoot(Vector2(-3, -10), PI / 2.0, 9.0, 1.0, 0.3, Color.RED)
	g.stop(1.0)
	for i in 30: m.step(1.0 / 60.0)
	ok(absf(b.pos.y + 10.0) < 0.3, "bullets hang in frozen time")
	m.free()

## Enemy shots leave the screen through Bullets.near and remove, also in the middle of their own movement.
func shots() -> void:
	Game.p = Game.new_profile()
	var fresh := func(def: Dictionary) -> Mission:
		var m := Mission.new()
		m.def = def
		m.manual = true
		m.god = true
		add_child(m)
		for i in 120: m.step(1.0 / 60.0)
		m.bullets.clear_foe()
		return m
	var plain := {"id": "t", "region": "earth", "scene": "farms", "events": [{"t": 999.0, "spawn": "earth_dart"}]}
	# the client is lost: nothing may shoot any more, whatever was in the air first
	var m: Mission = fresh.call(Jobs.make("escort", "earth", 3, 0.2))
	var job: Object = m.duty.job
	for i in 6: m.bullets.shoot(job.pos + Vector2(-9, -8 - i), PI / 2.0, 0.01, 1.0, 0.3, Color.RED)
	m.bullets.shoot(job.pos, PI / 2.0, 0.01, 1.0, 0.3, Color.RED)
	job.hp = 0.01
	job.last = -9.0
	m.step(1.0 / 60.0)
	ok(m.state == "outro" and m.bullets.foe.is_empty(), "client lost: state %s, shots left %d" % [m.state, m.bullets.foe.size()])
	m.free()
	# no bullet hell (docs/BALANCE.md): fewer shots are heavier shots, a collision stays what it was
	var fired := func(hell: bool, level: String) -> Array:          # [shots, harm of one] of ten seconds under one gun
		Game.settings.hell = hell
		Game.p.difficulty = level
		var story_mission: Mission = fresh.call(plain)
		var e := Enemy.new()
		story_mission.add_child(e)
		e.setup(story_mission, {"id": "t", "hp": 9999, "r": 1.2, "pay": 0, "size": "s", "model": "pickups/crate", "move": {"type": "hold"}, "guns": [{"type": "aimed", "every": 0.5, "delay": 0.5, "speed": 0.01, "dmg": 10}]}, Vector2(0, -8))
		for i in 600: e.battery.step(1.0 / 60.0)
		var out := [story_mission.bullets.foe.size(), story_mission.bullets.foe[0].dmg]
		story_mission.free()
		return out
	var calm: Array = fired.call(false, "hard")
	var hell: Array = fired.call(true, "hard")
	var usual: Array = fired.call(false, "normal")
	Game.settings.hell = false
	ok(absi(calm[0] - usual[0]) <= 1, "SENIOR PARTNER does not shoot more often: %s, FREELANCER %s" % [calm, usual])
	ok(absf(float(hell[0]) / calm[0] - Threat.HELL) < 0.1 and is_equal_approx(hell[1] * Threat.HELL, calm[1]), "BULLET HELL: more shots, each weaker: %s, without %s" % [hell, calm])
	ok(is_equal_approx(hell[1], 10.0 * Game.DIFF.hard.dmg), "and as strong as they were before there was a choice")
	for e in DB.all("enemies"): for g in e.get("guns", []):
		var rate := float(g.get("count", 1)) * float(g.get("burst", 1)) / float(g.get("every", 2.0))
		ok(rate <= 10.01, "%s: %.1f shots a second from one gun" % [e.id, rate])
	m = fresh.call(plain)
	var b := m.bullets
	var at := Vector2(-8, -8)
	for x in [0.0, 1.0, 2.0, 5.0]: b.shoot(at + Vector2(x, 0), 0.0, 0.01, 1.0, 1.0, Color.RED)      # radius 0.7
	ok(b.near(at, 1.5).size() == 3 and b.near(at, 1.5, false).size() == 2, "near: by the edge %d, by the middle %d" % [b.near(at, 1.5).size(), b.near(at, 1.5, false).size()])
	b.remove(b.near(at, 1.5))
	ok(b.foe.size() == 1 and b.near(at, 50.0).size() == 1, "remove: the far one stays, left %d" % b.foe.size())
	b.clear_foe()
	# a hit takes others away and a new one is fired, while the list is being moved
	var p := m.player
	for x in [-6.0, 0.0, 6.0]: b.shoot(p.pos + Vector2(x, 0), 0.0, 0.01, 1.0, 0.3, Color.RED)
	var trap := Trap.new()
	trap.pos = p.pos
	trap.r = p.r
	trap.hit = func():
		b.remove(b.near(p.pos, 7.0))
		b.shoot(p.pos + Vector2(0, -12), 0.0, 0.01, 1.0, 0.3, Color.RED)
	m.player = trap
	b._foe(1.0 / 60.0)
	m.player = p
	trap.free()
	ok(b.foe.size() == 1 and b.foe[0].pos.distance_to(p.pos) > 11.0, "removed in the middle of the step, left %d" % b.foe.size())
	m.free()

class Trap extends Player:
	var hit: Callable
	func hurt(_d: float, _from: Vector2, _steady := false, _leak := 0.0, _by := "") -> void: hit.call()

## Systems, lanes, routes, the day rule, old saves.
func places() -> void:
	var order := ["earth", "moon", "mars", "ledger"]
	Game.p = Game.new_profile()
	ok(DB.all("systems").size() == 10 and DB.all("stations").size() == 17, "10 systems, 17 stations")
	for s in DB.all("systems"):
		ok(not Systems.stations(s.id).is_empty(), "system %s has no station" % s.id)
		ok(s.get("main", false) == (s.id in order) and (s.get("main", false) or s.has("only")), "system %s: main or something of its own" % s.id)
	for l in DB.all("stations"):
		ok(DB.has("looks", l.get("look", "port")), "%s: look" % l.id)
		ok(DB.has("characters", l.keeper.id), "%s: keeper" % l.id)
	for i in order.size():                                       # the story never needs a hidden lane; its jobs are one button away from anywhere
		Game.p = Game.new_profile()
		Game.p.regions = order.slice(0, i + 1)
		for r in order.slice(0, i): for m in Game.story(r): Game.p.done.append(m.id)
		for r in order.slice(0, i + 1): ok(r in Systems.reach(), "%s needs a hidden lane" % r)
		for r in order.slice(i + 1): ok(not r in Systems.reach(), "%s is open too early" % r)
		for all in [false, true]:
			if all: for l in Systems.lanes(): Systems.reveal(l.id)
			for l in DB.all("stations"):
				if not Systems.station_open(l.id): continue
				Game.p.station = l.id
				var stop := Systems.story_stop()
				ok(stop != "" and (stop == l.id or not Systems.route(l.id, stop).is_empty()), "no way to the story from %s" % l.id)
				ok(not Game.next_story(DB.item("stations", stop).region).is_empty(), "no story job at %s" % stop)
				ok(not Game.jobs().is_empty(), "no contracts at %s" % l.id)
	for l in DB.all("stations"): ok(Systems.station_open(l.id), "%s cannot be reached" % l.id)
	Game.p = Game.new_profile()                                  # every hidden lane has a way to open it, and each way works
	Game.p.regions = order.duplicate()
	for l in Systems.lanes():
		Game.p.flags = {}
		if Systems.lane_open(l): continue
		ok(l.hint != "", "lane %s: hint" % l.id)
		ok(l.open.has("rumour") or l.open.has("chart") or l.open.has("rep") or l.open.has("done"), "lane %s never opens" % l.id)
		if l.open.has("chart"):
			Game.p.station = Systems.stations(l.a)[0].id
			Game.p.credits = int(l.open.chart)
			ok(People.charts().any(func(x): return x.id == l.id) and People.buy_chart(l) and Systems.lane_open(l) and int(Game.p.credits) == 0, "chart of %s" % l.id)
		for c in l.open.get("rep", {}):
			Game.p.flags = {"rep": {c: int(l.open.rep[c])}}
			ok(Systems.update().any(func(x): return x.id == l.id) and Systems.lane_open(l), "friends open %s" % l.id)
		if l.open.has("done"):
			Game.p.flags = {}
			for m in Game.story(l.open.done): Game.p.done.append(m.id)
			ok(Systems.update().any(func(x): return x.id == l.id), "a finished region opens %s" % l.id)
			Game.p.done = []
	for l in DB.all("stations"):                                # inside a system every flight is free, with cargo too
		for to in Systems.stations(Systems.of(l.id)):
			if to.id == l.id: continue
			_sample("earth", false)
			Game.p.station = l.id
			var d := int(Game.p.day)
			ok(Game.travel(to.id).is_empty() and int(Game.p.day) == d and Game.p.station == to.id, "free local flight %s" % l.id)
			Game.p.cargo = {"scrap": 1}
			Game.travel(l.id)
			ok(int(Game.p.day) == d and Game.cargo_used() == 1, "with a crate as well, %s" % l.id)
	for id in ["earth_port", "earth_yard", "moon_base", "moon_casino", "mars_dig", "mars_bazaar", "ledger_gate", "ledger_core"]:      # a save from before the jump lanes
		_sample("earth")
		Game.p.station = id
		for k in ["bar", "met", "lanes", "last_job", "news_next", "drink_at"]: Game.p.flags.erase(k)
		Game.save()
		Game.p = {}
		ok(Game.load_slot(97) and Game.p.station == id and Systems.station_open(id), "old save at %s" % id)
		ok(not Game.neighbours().is_empty() and not Game.jobs().is_empty() and not People.guests().is_empty() and People.comment() != "", "old save works at %s" % id)

## Everybody in the bars: data, every button, every outcome; rumours are true; drinks and the day's guests behave.
func bars() -> void:
	var n := 0
	for p in DB.all("people"):
		if p.kind == "tender":
			ok(not p.lines.is_empty(), "%s: lines" % p.id)
			continue
		n += 1
		ok(DB.has("characters", p.who), "%s: character %s" % [p.id, p.get("who", "")])
		for l in p.get("stations", []): ok(DB.has("stations", l), "%s: station %s" % [p.id, l])
		var reg: String = p.get("if", {}).get("regions", ["mars"])[0]
		for ch in (p.chapters.size() if p.kind == "story" else 1):
			var g := {"p": p, "used": false, "i": 0}
			_sample(reg)
			if p.has("stations"): Game.p.station = p.stations[0]
			Game.p.flags.met = {p.id: [1, ch]}
			ok(People.say(p) != "" and People.say(p).length() < 260, "%s: say" % p.id)
			var acts := People.acts(g)
			ok(not acts.is_empty() and acts.size() <= 4, "%s: answers" % p.id)
			ok(acts.any(func(a): return not a.has("cost") and not a.has("price")) or p.kind != "chat" and p.kind != "story", "%s: no free answer" % p.id)
			for i in acts.size():
				for o in maxi(1, acts[i].get("out", []).size()):
					_sample(reg)
					if p.has("stations"): Game.p.station = p.stations[0]
					Game.p.flags.met = {p.id: [1, ch]}
					var r := People.act({"p": p, "used": false, "i": 0}, i, o if acts[i].has("out") else -1)
					ok(not r.job.is_empty() or r.text != "", "%s: answer %d says nothing" % [p.id, i])
					if not r.job.is_empty(): ok(int(r.job.reward) > 0 and r.job.region in Game.p.regions, "%s: job" % p.id)
					ok(int(Game.p.credits) >= 0 and Game.cargo_used() <= Game.cargo_max(), "%s: a sane purse" % p.id)
	ok(n >= 25, "only %d people" % n)
	var seen := {}
	var least := 9
	for d in 120:
		_sample("earth")
		Game.p.day = d + 3
		Game.p.station = DB.all("stations")[d % 17].id
		var a := People.guests().map(func(g): return g.p.id)
		var bar: Dictionary = Game.p.flags.bar.duplicate(true)
		Game.p.flags.erase("bar")
		ok(a == People.guests().map(func(g): return g.p.id) and bar == Game.p.flags.bar, "guests change within a day")
		least = mini(least, a.size())
		ok(a.size() <= 3, "a crowd")
		for x in a: seen[x] = true
	ok(least >= 1, "an empty bar")
	ok(seen.size() >= 20, "only %d people turn up" % seen.size())
	for d in 30:                                                 # a job told in a bar is there tomorrow, for that money
		_sample("mars", false)
		Game.p.seed = d * 31
		Game.p.day = 4 + d
		var c := []
		var told := People.fact("job", d, c)
		Game.p.day = 5 + d
		ok(c.size() == 1 and DB.all("stations").any(func(l): return str(l.name).capitalize() in told and Game.jobs(l.id).any(func(m): return m.name in told and Ui.cr(Jobs.quote(m)) in told)), "a false rumour: " + told)
	# goods that are not aboard are bought on the spot, at their fixed price
	Game.p = Game.new_profile()
	Game.p.credits = 1000
	Cargo.add("noodles", 1)
	var chips := []
	Encounters.hand_over({"goods": {"noodles": 3}}, chips)
	ok(int(Game.p.credits) == 1000 - 72 and Game.p.cargo.is_empty(), "two noodles bought, one from the hold: %s" % [chips])
	Game.p.credits = 60
	ok(Encounters.blocked({"cost": {"goods": {"noodles": 2}}}) != "" and Encounters.blocked({"cost": {"goods": {"noodles": 1}}}) == "", "only with the money for it")
	for l in DB.all("stations"):
		_sample("earth")
		Game.p.station = l.id
		var c := int(Game.p.credits)
		ok(People.drink_blocked() == "" and not People.buy_drink().is_empty() and int(Game.p.credits) < c, "a drink at %s" % l.id)
		if l.bar.drink.has("buff"): ok(People.drink_blocked() != "" and People.buy_drink().is_empty(), "two drinks at %s" % l.id)
		Game.p.flags.last_job = {"win": false, "grade": "F", "kind": "patrol", "name": "X", "day": Game.p.day, "hits": 9}
		ok(People.comment() != "", "comment at %s" % l.id)

## Everybody has a voice in every style, and the lines are recorded. A new line: tools/gen_voices.py lines
func voices() -> void:
	var was = Game.settings.get("voice_style", "calm")
	for style in ["wild", "calm", "robots"]:
		Game.settings["voice_style"] = style
		for c in DB.all("characters"):
			for t in ["Nobody ever wrote this line down for anyone.", "Short one.", "Really?"]:
				var v := Sfx.voice_for(c.id, t)
				ok((v == "") == (c.id in Sfx.SILENT) and (v == "" or v.begins_with(c.id + "_") and Sfx._spoken(v)), "%s, %s: %s" % [style, c.id, v])
		var n := 0
		for m in DB.all("missions"):
			for q in m.get("brief", []) + m.get("events", []):
				var t = q.get("say", q.get("text", ""))
				var who: String = q.get("who", "handler")
				if not t is String or t == "" or t.contains("%") or not (style == "robots" or who in Sfx.MACHINES): continue
				n += 1
				ok(Sfx.voice_for(who, t).begins_with("line_"), "not recorded: " + t)
		ok(n > (150 if style == "robots" else 30), "%s: %d lines read" % [style, n])
		var before := ""
		for i in 20:
			var v := Sfx.voice_for("handler", "A line that is long enough to be a normal one.")
			ok(v != before and Sfx._spoken(v), "never the same twice: " + v)
			before = v
		ok(Sfx.voice_for("someone new", "Hello.").begins_with("any"), "strangers")
	Game.settings["voice_style"] = was
