extends Node
## Bot plays missions. Arguments after --:
##  mission=ID | contract=KIND:REGION:DANGER[:RIDER+RIDER] (n=how many) | contract=founder[::again] | contract=overtime:LAST_REGION | all=REGION     kit=0..5 (loadout strength)  speed=N (steps per frame; headless)  skill=0.8
##  shots=DIR every=SECS (needs a display, e.g. xvfb-run)  god=1  diff=easy|normal|hard  from=SECS (skip the timeline ahead)  max=SECS  ship=ID
##  seed=N  flies the same mission every time and prints a fingerprint of the flight (tools/same.sh compares two versions of the code with it)
##  or an explicit loadout: front=ID:LVL rear=ID:LVL left=.. right=.. special=.. shield=.. generator=..
var a := {"kit": "0", "speed": "1", "skill": "0.8", "every": "5", "max": "420", "diff": "normal"}
var m: Mission
var queue := []
var next_shot := 0.5
var n := 0
var wall := 0
var peak := 0.0
var trace := 0              ## fingerprint of everything that happened so far, with seed=N
## Typical purchases by region progress.
const KITS := [
	{"ship": "sparrow", "front": ["pulse", 1], "shield": ["shield_1", 1], "generator": ["gen_1", 1]},
	{"ship": "sparrow", "front": ["spread", 3], "front2": ["vulcan", 2], "missile": ["ms_dumb", 2], "left": ["side_drone", 2], "right": ["side_drone", 2], "special": ["sp_bomb", 1], "shield": ["shield_1", 3], "generator": ["gen_2", 2]},
	{"ship": "pickpocket", "front": ["wave", 3], "front2": ["scatter", 3], "missile": ["ms_heat", 2], "rear": ["rear_flank", 2], "left": ["side_missile", 3], "right": ["side_missile", 3], "special": ["sp_bomb", 2], "shield": ["shield_3", 2], "generator": ["gen_3", 2]},
	{"ship": "mule", "front": ["plasma", 3], "front2": ["autocannon", 2], "missile": ["ms_swarm", 3], "rear": ["rear_flak", 3], "left": ["side_gatling", 4], "right": ["side_gatling", 4], "special": ["sp_emp", 2], "shield": ["shield_3", 4], "generator": ["gen_4", 3]},
	{"ship": "stiletto", "front": ["lightning", 5], "front2": ["autocannon", 4], "missile": ["ms_torp", 3], "rear": ["rear_swarm", 3], "left": ["side_rocket", 4], "right": ["side_rocket", 4], "special": ["sp_beam", 2], "shield": ["shield_4", 5], "generator": ["gen_5", 3]},
	{"ship": "bottomline", "front": ["beam", 6], "front2": ["splitter", 5], "missile": ["ms_board", 4], "rear": ["rear_halo", 5], "left": ["side_lance", 5], "right": ["side_lance", 5], "special": ["sp_hole", 4], "shield": ["shield_5", 5], "generator": ["gen_5", 7]}]

func _ready() -> void:
	for s in OS.get_cmdline_user_args():
		var kv := s.split("=", true, 1)
		if kv.size() == 2: a[kv[0]] = kv[1]
	if a.has("seed"): seed(int(a.seed))
	Game.slot = 99
	Game.host = self
	Game.p = Game.new_profile(a.diff)
	if a.has("year"): Game.p.flags.year = int(a.year)          # New Game+
	var k: Dictionary = KITS[int(a.kit)]
	Game.p.ship = a.get("ship", k.ship)
	for sl in Game.SLOTS:
		var it = k.get(sl)
		if a.has(sl):
			var q: PackedStringArray = str(a[sl]).split(":")
			it = null if q[0] == "none" else [q[0], int(q[1]) if q.size() > 1 else 1]
		Game.p.loadout[sl] = {"id": it[0], "lvl": it[1]} if it != null and Game.has_slot(sl) else null
		if a.has(sl) and Game.p.loadout[sl] != null:          # front=ID:LVL:CLAUSE:MOD3:MOD5:MOD7
			var q: PackedStringArray = str(a[sl]).split(":")
			if q.size() > 2 and q[2] != "": Game.p.loadout[sl].clause = q[2]
			for i in range(3, q.size()):
				if not Game.p.loadout[sl].has("mods"): Game.p.loadout[sl].mods = {}
				Game.p.loadout[sl].mods[str(i * 2 - 3)] = q[i]
	if a.has("contraband"): Game.p.cargo = {"fun": int(a.contraband)}          # customs will want a look
	if a.has("contract"):
		var c: PackedStringArray = a.contract.split(":")
		match c[0]:
			"overtime":      # contract=overtime:<last unlocked region>
				Game.p.regions = ["earth", "moon", "mars", "ledger"].slice(0, 1 + ["earth", "moon", "mars", "ledger"].find(c[1]))
				queue.append(Contracts.overtime())
			"founder": queue.append(Contracts.founder(c.size() > 2 and c[2] == "again"))
			_:
				for i in int(a.get("n", 1)): queue.append(Contracts.make(c[0], c[1], randi() % 9999, Game.power(), int(c[2]) if c.size() > 2 else 2, Array(c[3].split("+")) if c.size() > 3 else []))
	elif a.has("rift"):      # rift=1..5[:times cleared before]  (n=how many)
		var c: PackedStringArray = a.rift.split(":")
		Game.p.regions = ["earth", "moon", "mars", "ledger"].slice(0, clampi(int(a.kit), 1, 4))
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
	m = Mission.new()
	m.def = queue.pop_front()
	if a.has("contraband"):
		m.def = m.def.duplicate(true)
		m.def.scan = true
	if a.has("from"):
		m.def = m.def.duplicate(true)
		m.def.events = m.def.events.filter(func(e): return float(e.t) >= float(a.from))
		for e in m.def.events: e.t = float(e.t) - float(a.from)
	m.manual = true
	add_child(m)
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
		if a.has("seed"): trace = hash([trace, m.player.pos, m.player.hull, m.player.shield, m.player.energy, m.tally.money, m.enemies.size(), m.bullets.foe.size(), m.bullets.mine.size(), m.tally.hits, m.state])
		peak = maxf(peak, (Time.get_ticks_usec() - t0) / 1000.0)
		n = maxi(n, m.bullets.foe.size())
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
		print("MISSION %s win=%s t=%.0f kills=%s/%s money=%d (with fee %d) combo=%d elites=%d loot=%d hits=%d close=%d razed=%d low=%d%% cases=%d fury=%d hull=%d%% customs=%s dps=%.0f bullets_peak=%d step_peak=%.1fms wall=%.1fs" % [m.def.id, r.win, m.clock, r.kills, r.total, r.money, pay, m.tally.best_combo, m.spawner.elites, m.tally.loot.size(), m.tally.hits, m.tally.close, m.tally.razed, int(100 * m.tally.low), int(m.tally.feats.get("cases", 0)), m.tally.fury, int(100 * m.player.hull / m.player.hull_max), m.tally.customs, m.tally.dealt / maxf(1.0, m.clock), n, peak, (Time.get_ticks_msec() - wall) / 1000.0])
		if a.has("seed"): print("TRACE %s seed=%s %d" % [m.def.id, a.seed, trace])
		next()
