extends Node
## Bot plays missions. Arguments after --:
##  mission=ID | job=KIND:REGION:DANGER[:RIDER+RIDER] (n=how many) | job=founder[::again] | job=endless:LAST_REGION | all=REGION     kit=0..5 (loadout strength)  speed=N (steps per frame; headless)  skill=0.8
##  shots=DIR every=SECS (needs a display, e.g. xvfb-run)  god=1  diff=easy|normal|hard  from=SECS (skip the timeline ahead)  max=SECS  ship=ID
##  seed=N  flies the same mission every time and prints a fingerprint of the flight (tools/same.sh compares two versions of the code with it)
##  test=ID | test=all  the flights of the test list (core/checklist.gd), each with its own pilot
##  walk=1  a typical pilot for each story mission (Dev.pilot), as in the balance walk
##  module=ram  crew=goose   crowd=0.6  so many times the enemy shots, each as much stronger (Mission.crowd)
##  prints CROWD: enemy shots on the screen, usual / busy (the busiest tenth) / worst, busy without a boss, and whose they are in busy moments
##  save=FILE  the ship from a real save file (it is only read)   match=0  jobs without Challenge   story=HP,DMG,TOUGH | story=off  (Challenge)
##  or an explicit loadout: front=ID:LVL rear=ID:LVL left=.. right=.. special=.. shield=.. generator=..
var a := {"kit": "0", "speed": "1", "skill": "0.8", "every": "5", "max": "420", "diff": "normal"}
var m: Mission
var queue := []
var next_shot := 0.5
var n := 0
var wall := 0
var peak := 0.0
var looks := []             ## enemy shots, ten times a second: [how many, boss there, {who: how many}]
var duel := 0.0             ## seconds from a boss taking its first hit to the last one, all bosses together
var trace := 0              ## fingerprint of everything that happened so far, with seed=N

func _ready() -> void:
	for s in OS.get_cmdline_user_args():
		var kv := s.split("=", true, 1)
		if kv.size() == 2: a[kv[0]] = kv[1]
	if a.has("seed"): seed(int(a.seed))
	Game.slot = 99
	Game.host = self
	Game.p = Game.new_profile(a.diff)
	if a.has("year"): Game.p.flags.year = int(a.year)          # New Game+
	var k: Dictionary = Dev.KITS[int(a.kit)].duplicate()
	k.ship = a.get("ship", k.ship)
	for sl in Loadout.SLOTS:          # front=ID:LVL:CLAUSE:MOD3:MOD5:MOD7, or none
		var q: PackedStringArray = str(a.get(sl, "none")).split(":")
		if q[0] != "none": k[sl] = [q[0], int(q[1]) if q.size() > 1 else 1]
		elif a.has(sl): k.erase(sl)
	Loadout.from_kit(k)
	for sl in Loadout.SLOTS:
		if not a.has(sl) or Game.p.loadout[sl] == null: continue
		var q: PackedStringArray = str(a[sl]).split(":")
		if q.size() > 2 and q[2] != "": Game.p.loadout[sl].clause = q[2]
		for i in range(3, q.size()):
			if not Game.p.loadout[sl].has("mods"): Game.p.loadout[sl].mods = {}
			Game.p.loadout[sl].mods[str(i * 2 - 3)] = q[i]
	if a.has("save"):
		var real: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(a.save))
		for key in ["ship", "loadout", "regions"]: Game.p[key] = real[key]
	if a.has("story"): Challenge.tune(a.story)
	Challenge.on = a.get("match", "1") == "1"
	if a.has("contraband"): Game.p.cargo = {"fun": int(a.contraband)}          # customs will want a look
	if a.has("test"):
		for t in DB.all("tests"): if a.test in ["all", t.id]: for i in Checklist.count(t): queue.append([t, i])
	elif a.has("job"):
		var c: PackedStringArray = a.job.split(":")
		match c[0]:
			"endless":      # job=endless:<last unlocked region>
				Game.p.regions = Region.ORDER.slice(0, 1 + Region.ORDER.find(c[1]))
				queue.append(Jobs.endless())
			"founder": queue.append(Jobs.founder(c.size() > 2 and c[2] == "again"))
			_:
				for i in int(a.get("n", 1)): queue.append(Jobs.make(c[0], c[1], randi() % 9999, Pilot.power(), int(c[2]) if c.size() > 2 else 2, Array(c[3].split("+")) if c.size() > 3 else []))
	elif a.has("rift"):      # rift=1..5[:times cleared before]  (n=how many)
		var c: PackedStringArray = a.rift.split(":")
		Game.p.regions = Region.ORDER.slice(0, clampi(int(a.kit), 1, 4))
		for i in int(a.get("n", 1)): queue.append(Rifts.build("rift_" + c[0], Game.p.regions[-1], int(c[1]) if c.size() > 1 else 0, i))
	elif a.has("all"):
		for x in DB.all("missions"):
			if x.region == a.all and x.get("story", true): queue.append(x)
	else: queue.append(DB.item("missions", a.get("mission", "earth_1")))
	next()

func next() -> void:
	if m:
		m.queue_free()
		m = null
	if queue.is_empty():
		print("DEMO DONE")
		get_tree().quit()
		return
	if a.has("seed"): seed(int(a.seed))
	trace = 0
	duel = 0.0
	m = Mission.new()
	var q = queue.pop_front()
	if q is Array and q[1] == 0: Checklist._draw[q[0].id] = 1          # bots: first the old numbers
	Trials.use([])
	m.def = Checklist.prepare(q[0], q[1]) if q is Array else q
	Trials.use(m.def.get("trial", []))
	if q is Array: print("TEST ", Checklist.words(q[0], q[1]))
	if a.has("walk"):
		Dev.pilot(m.def)
		Game.p.difficulty = a.diff
		Game.slot = 99
	for k in ["module", "crew"]: if a.has(k): Game.p.flags[k] = a[k]
	if a.has("contraband"):
		m.def = m.def.duplicate(true)
		m.def.scan = true
	if a.has("from"):
		m.def = m.def.duplicate(true)
		m.def.events = m.def.events.filter(func(e): return float(e.t) >= float(a.from))
		for e in m.def.events: e.t = float(e.t) - float(a.from)
	looks = []
	m.manual = true
	add_child(m)
	if a.has("crowd"): m.crowd = float(a.crowd)
	m.god = a.has("god")
	m.bot = Bot.new()
	m.bot.skill = float(a.skill)
	m.bot.lag = float(a.get("lag", 0.0))
	next_shot = 0.5
	n = 0
	wall = Time.get_ticks_msec()

func _process(_dt: float) -> void:
	if m == null: return
	for k in int(a.speed):
		var t0 := Time.get_ticks_usec()
		m.bot.think(m)
		m.step(1.0 / 60.0)
		if m.bosses.any(func(b): return b != null and b.hp < b.hp_max and b.dying <= 0.0): duel += 1.0 / 60.0
		if a.has("seed"): trace = hash([trace, m.player.pos, m.player.hull, m.player.shield, m.player.energy, m.tally.money, m.enemies.size(), m.bullets.foe.size(), m.bullets.mine.size(), m.tally.hits, m.state])
		peak = maxf(peak, (Time.get_ticks_usec() - t0) / 1000.0)
		n = maxi(n, m.bullets.foe.size())
		if m.state == "play" and int(m.clock * 10.0) > looks.size(): _look()
		if m.state == "done" or m.clock > float(a.max): break
	m.draw()
	if a.has("shots") and m.clock > next_shot:
		next_shot += float(a.every)
		await RenderingServer.frame_post_draw
		if m: get_viewport().get_texture().get_image().save_png("%s/%s_%s.png" % [a.shots, m.def.id, ("%05.1f" % m.clock) if float(a.every) < 1.0 else ("%03d" % int(m.clock))])
	if m and (m.state == "done" or m.clock > float(a.max)):
		var r: Dictionary = m.get_meta("result", {"win": "TIMEOUT", "money": m.tally.money, "kills": m.tally.kills, "total": m.tally.total})
		var pay := int(r.money) + (int(m.def.get("reward", 0)) if r.win is bool and r.win else 0)
		if r.has("job"): print("  job: %s fee=%s cuts=%s" % [r.job, r.get("fee"), r.get("cuts")])
		print("MISSION %s win=%s t=%.0f kills=%s/%s money=%d (with fee %d) combo=%d elites=%d loot=%d hits=%d close=%d razed=%d low=%d%% cases=%d overtime=%d boss=%.0fs hull=%d%% customs=%s dps=%.0f bullets_peak=%d step_peak=%.1fms wall=%.1fs" % [m.def.id, r.win, m.clock, r.kills, r.total, r.money, pay, m.tally.best_combo, m.spawner.elites, m.tally.loot.size(), m.tally.hits, m.tally.close, m.tally.razed, int(100 * m.tally.low), int(m.tally.feats.get("cases", 0)), m.tally.overtime, duel, int(100 * m.player.hull / m.player.hull_max), m.tally.customs, m.tally.dealt / maxf(1.0, m.clock), n, peak, (Time.get_ticks_msec() - wall) / 1000.0])
		_crowd()
		if a.has("seed"): print("TRACE %s seed=%s %d" % [m.def.id, a.seed, trace])
		next()

func _look() -> void:
	var by := {}
	for b in m.bullets.foe: by[b.by] = int(by.get(b.by, 0)) + 1
	looks.append([m.bullets.foe.size(), not m.bosses.is_empty(), by])

func _crowd() -> void:
	if looks.is_empty(): return
	var q := func(l: Array, share: float) -> int:
		if l.is_empty(): return 0
		var v := l.map(func(x): return x[0])
		v.sort()
		return v[mini(v.size() - 1, int(v.size() * share))]
	var busy: int = q.call(looks, 0.9)
	var who := {}
	var all := 0
	for l in looks: if l[0] >= busy: for k in l[2]:
		who[k] = int(who.get(k, 0)) + l[2][k]
		all += l[2][k]
	var top := who.keys()
	top.sort_custom(func(x, y): return who[x] > who[y])
	print("CROWD %s usual=%d busy=%d worst=%d calm=%d hits=%d t=%d low=%.2f win=%s who=%s" % [m.def.id, q.call(looks, 0.5), busy, q.call(looks, 1.0), q.call(looks.filter(func(l): return not l[1]), 0.9), m.tally.hits, int(m.clock), m.tally.low, m.get_meta("result", {}).get("win", "?"), ",".join(top.slice(0, 6).map(func(k): return "%s:%d%%" % [k, 100 * who[k] / maxi(1, all)]))])
