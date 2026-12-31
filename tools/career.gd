extends Node
## Plays the whole campaign with a real purse: fly, get paid, shop, repeat. Shows whether the economy and the difficulty fit together.
## Arguments: lag=0.35 (reaction time)  diff=normal  jobs=0 (extra jobs flown per region)  seed=1  tries=4  story=HP,DMG,TOUGH | off (Challenge)  wars=0 (stop after so many flights)
var a := {"lag": "0.35", "diff": "normal", "jobs": "0", "seed": "1", "tries": "4", "skill": "0.8"}
func _ready() -> void:
	for s in OS.get_cmdline_user_args():
		var kv := s.split("=", true, 1)
		if kv.size() == 2: a[kv[0]] = kv[1]
	seed(int(a.seed))
	if a.has("story"): Challenge.tune(a.story)
	Game.slot = 90 + int(a.seed)
	Game.p = Game.new_profile(a.diff)
	var fails := 0
	var clock := 0.0
	var flown := 0
	for reg in DB.all("regions"):
		var extra := int(a.jobs)
		while not Game.next_story(reg.id).is_empty():
			shop(reg.id)
			var def := Game.next_story(reg.id)
			var c := extra > 0 and fails == 0 and randf() < 0.5
			if c:
				extra -= 1
				def = Jobs.make(["patrol", "hunt", "raze"].pick_random(), reg.id, randi() % 999, Pilot.power(), 2)
			var r := fly(def)
			clock += r.time
			var before := int(Game.p.credits)
			var hull: int = r.hull
			r = Game.finish_mission(def, r)
			print("%-22s %-4s hull %3d%% hits %3d  %s %3d/%3d  t=%3.0f  pay %6d  purse %6d | %s dps %.0f shield %d" % [def.id, "WIN" if r.win else "DIED", hull, r.hits, r.grade, r.kills, r.total, r.time, r.total_pay, Game.p.credits, Game.p.ship, dps(), shield()])
			if float(r.time) > 470.0: print("TIMEOUT ", def.id, " ", JSON.stringify(Game.p.loadout))
			flown += 1
			if flown == int(a.get("wars", "0")): done(); return
			fails = 0 if r.win else fails + 1
			if fails >= int(a.tries):
				print("STUCK at ", def.id, " with ", JSON.stringify(Game.p.loadout))
				done()
				return
	print("CAREER DONE deaths=%d time=%.0f min earned=%d" % [Game.p.stats.deaths, clock / 60.0, Game.p.stats.earned])
	done()

func done() -> void:
	DirAccess.remove_absolute(Game.save_path(Game.slot))
	get_tree().quit()

func fly(def: Dictionary) -> Dictionary:
	Loadout.takeoff()
	var m := Mission.new()
	m.def = def
	m.manual = true
	add_child(m)
	m.bot = Bot.new()
	m.bot.skill = float(a.skill)
	m.bot.lag = float(a.lag)
	while m.state != "done" and m.clock < 480.0:
		m.bot.think(m)
		m.step(1.0 / 60.0)
	var r: Dictionary = m.get_meta("result", {"win": false, "money": m.tally.money, "kills": m.tally.kills, "total": m.tally.total, "best_combo": 0, "time": m.clock, "hits": m.tally.hits})
	r.hull = int(100 * m.player.hull / m.player.hull_max)
	m.free()
	return r

func gen() -> Dictionary: return Arms.of(Game.p.loadout.generator)
func shield() -> int: return int(Arms.of(Game.p.loadout.shield).cap) if Game.p.loadout.shield != null else 0
func dps() -> float:
	var d := 0.0
	var e := 0.0
	for sl in ["front", "front2", "rear", "left", "right", "missile"]:
		if sl == "missile" and Game.p.loadout[sl] != null:
			var q := Arms.of(Game.p.loadout[sl])
			var tot := 0.0
			for x in q.shots: tot += float(x[2])
			d += float(q.dmg) * tot / float(q.reload) * 0.7
		elif Game.p.loadout[sl] != null:
			d += Arms.dps_of(Game.p.loadout[sl]) * (0.5 if sl == "rear" else (0.35 if sl == "front2" else 1.0))
			e += Arms.drain_of(Game.p.loadout[sl]) if sl != "front2" else 0.0
	var s: Dictionary = DB.item("ships", Game.p.ship)
	var f := float(s.get("fire", 1.0))
	return d * f * minf(1.0, float(gen().power) * float(s.get("energy", 1.0)) * 1.05 / maxf(1.0, e * f))
func worth() -> float: return log(maxf(1.0, dps())) + 0.45 * log(float(DB.item("ships", Game.p.ship).hull) + 1.3 * shield()) + (0.08 if Game.p.loadout.special != null else 0.0)

## Greedy shopper: best gain per credit among upgrades and new parts, at the best shop of the region.
func shop(region: String) -> void:
	var best_station := ""
	for l in DB.all("stations"):
		if l.region == region and (best_station == "" or float(l.tech) > float(DB.item("stations", best_station).tech)): best_station = l.id
	Game.p.station = best_station
	for s in Loadout.ship_stock():
		if not s.id in Game.p.ships and float(s.price) < int(Game.p.credits) * 0.7 and float(s.price) > float(DB.item("ships", Game.p.ship).price): Loadout.buy_ship(s.id)
	for guard in 60:
		var w0 := worth()
		var best := 0.0
		var act := []
		var keep := JSON.stringify(Game.p)
		for sl in Loadout.SLOTS:
			if not Loadout.has_slot(sl): continue
			var opts := [["up", sl]]
			for w in Loadout.stock(sl): opts.append(["buy", sl, w.id])
			for i in Game.p.stash.size():
				if Loadout.fits(Game.p.stash[i].id, sl): opts.append(["fit", sl, i])
			for o in opts:
				var c0 := int(Game.p.credits)
				if do(o):
					var cost := maxf(50.0, c0 - int(Game.p.credits))
					var g := (worth() - w0) / pow(cost, 0.6)
					if g > best and worth() > w0 + 0.005:
						best = g
						act = o
				Game.p = JSON.parse_string(keep)
		if act.is_empty(): break
		do(act)
	for sl in Loadout.SLOTS:
		for t in Arms.open_mods(Game.p.loadout[sl]): Loadout.set_mod(sl, t, Arms.mods_for(Game.p.loadout[sl].id, t)[(int(a.seed) + t) % Arms.mods_for(Game.p.loadout[sl].id, t).size()].id)

func do(o: Array) -> bool:
	match o[0]:
		"up": return Game.p.loadout[o[1]] != null and Loadout.upgrade(o[1])
		"fit": return Loadout.equip_from_stash(o[2], o[1])
		"buy":
			if not Loadout.buy_part(o[2], o[1]): return false
			var i: int = Game.p.stash.size() - 1       # trade the old one in
			if i >= 0 and not Game.p.stash[i].get("found", false): Loadout.sell_stash(i)
			while Loadout.upgrade(o[1]) and float(Game.p.credits) > 0 and int(Game.p.loadout[o[1]].lvl) < 3: pass
			return true
	return false
