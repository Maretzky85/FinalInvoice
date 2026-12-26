class_name Contracts
## Makes repeatable jobs from a region's enemy pool (data/pools/<region>.json: small, medium, large, ground, mini = enemy/boss ids).
## A job = kind (KINDS) + danger 1-5 + riders (data/riders) + sometimes a part as payment. Waves are composed from beats (class Score).
## What happens in flight belongs to play/duty.gd. Special jobs: THE ENDLESS SHIFT (kind "overtime") and the Founder.
const EXPECT := {"earth": 0.18, "moon": 0.42, "mars": 0.65, "ledger": 0.85}   # Game.power() a region is balanced for
const PAY := {"earth": 1100, "moon": 2800, "mars": 5500, "ledger": 11000}
const DPS := {"earth": 55.0, "moon": 140.0, "mars": 300.0, "ledger": 600.0}      # what a pilot of that region has, see strength()
const TOUGH := {"earth": 150.0, "moon": 210.0, "mars": 340.0, "ledger": 420.0}
const WAGE := {"earth": 1.0, "moon": 2.7, "mars": 4.6, "ledger": 9.0}            # pay per wreck compared to Earth
const RIVALS := {"earth": "rival_chip", "moon": "rival_vivian", "mars": "rival_gus", "ledger": "rival_copy"}
const KINDS := {
	"patrol": {"len": 100, "fee": 1.0, "names": ["Routine Patrol", "Airspace Hygiene", "Assertive Sightseeing", "Noise Complaint"],
		"texts": ["Fly around. Shoot whatever objects. Then shoot whatever objects to that.", "The sky is full of people who are not paying us. Correct this.", "A quiet shift. That is what the last pilot's file says, too."],
		"goal": "Survive the shift. Leave wrecks.",
		"radio": [["handler", "Quiet out there? I can hear the explosions, but is it quiet?"], ["accounts", "You are being paid per wreck. We mention this in case you were browsing."], ["handler", "Halfway. Your ten percent of excitement has been forwarded to me."]]},
	"hunt": {"len": 62, "fee": 1.1, "names": ["Outstanding Debt", "Final Reminder", "Bounty: One (1) Large Idiot", "Asset Repossession"],
		"texts": ["Somebody big has stopped answering our letters. Deliver one in person.", "The target is worth more dead. So are you, but nobody has filed the paperwork.", "Repossess the vehicle. Pieces are acceptable. Pieces are preferred."],
		"goal": "Get through the staff. Collect from the owner.",
		"radio": [["handler", "The target has cancelled all meetings today. He seems to be expecting one."], ["accounts", "Remember: we need proof of death. A large crater is acceptable."]]},
	"raze": {"len": 96, "fee": 1.0, "speed": 9.0, "names": ["Urban Renewal", "Aggressive Zoning", "Unscheduled Demolition", "Property Devaluation"],
		"texts": ["The permit for this demolition expires in minutes. Flatten the marked targets before it does. Finish early, earn more.", "The client wants to build here. The client wants there to be room. The client is already on the way."],
		"goal": "Destroy the marked targets before the permit runs out.",
		"radio": [["handler", "The residents had thirty days to object. The letter is still in the post."], ["accounts", "The permit is a genuine permit. Do not hold it up to the light."], ["handler", "Clock is ticking. So is one of those buildings."]]},
	"courier": {"len": 84, "fee": 0.95, "speed": 11.0, "names": ["Express Delivery", "Fragile, Allegedly", "No Questions, Extra Fee", "Signature Required"],
		"texts": ["Take the parcel. Do not open the parcel. Do not listen to the parcel.", "Delivery within the hour or your money back. It is not your money."],
		"goal": "Arrive. Everything else is optional.",
		"radio": [["handler", "The parcel is purring? Turn the radio up."], ["handler", "Do not shake it. They have added a paragraph about shaking it."]]},
	"escort": {"len": 100, "fee": 1.3, "names": ["Bodyguard for a Barge", "Slow Boat, Fast Enemies", "Retirement Party", "Mind the Pension"],
		"texts": ["Guard a slow ship full of pension money. Half the enemies want it more than they want you. Take the bullets yourself, or shoot first.", "The convoy pilot retires in three days. Everybody within range has seen that film. Keep the ship alive."],
		"goal": "Keep the convoy ship alive. The more of it arrives, the more you earn.",
		"radio": [["skipper", "Three days to retirement! I bought a boat. Another boat."], ["skipper", "Is that smoke mine? I would like it not to be mine."], ["skipper", "My wife packed me a sandwich. If I explode, it is yours."]]},
	"salvage": {"len": 98, "fee": 1.0, "speed": 5.0, "names": ["Finders, Keepers", "Pre-Owned Everything", "Estate Sale", "Grave Goods"],
		"texts": ["A convoy died here. Its cargo did not. Crack the wrecks open and catch the crates before somebody else does.", "The previous owners will not be needing these crates. Fill the quota. Every extra crate pays extra."],
		"goal": "Shoot the drifting wrecks, catch the crates, fill the quota.",
		"radio": [["handler", "Legally, it is salvage once everybody aboard has stopped complaining."], ["handler", "Magpies! They grab crates and run. Shoot them and they give refunds."], ["accounts", "Please do not read the names on the crates. They are only names."]]},
	"duel": {"len": 34, "fee": 1.35, "names": ["Competitive Tender", "Hostile Bid", "Conflict of Interest", "The Other Applicant"],
		"texts": ["Another freelancer has offered to do your job for less. Change the offer.", "Two contractors, one contract. The client finds this very exciting and has invited friends."],
		"goal": "Beat the rival. They fly what you fly, and they talk more.",
		"radio": [["handler", "It is another mercenary. Same guns, same licence, worse agent."]]},
	"chase": {"len": 88, "fee": 1.05, "speed": 16.0, "names": ["The Bullion Express", "Mind the Gap", "Unscheduled Stop", "Gold Class, One Way"],
		"texts": ["An armoured hover-train full of gold, running late. Make it later. It outruns you if you dawdle, so chew it up from the back.", "The train carries somebody's life savings. Ours, from now on. Every wagon you break is worth something."],
		"goal": "Wreck the bullion wagons before the train gets away.",
		"radio": [["accounts", "Tickets are not required. The conductor may disagree."], ["handler", "Cut a wagon in the middle and everything behind it comes loose. I read that in a brochure."]]},
	"ambush": {"len": 45, "fee": 0.0, "speed": 9.0, "names": ["Ambush!"], "texts": ["Pirates. They would like your cargo, your ship and a five-star review."], "goal": "Survive.", "radio": []},
}
## Which jobs a station has more of.
const LOVES := {"earth_port": ["courier", "escort"], "earth_yard": ["salvage", "raze"], "moon_base": ["salvage", "escort"], "moon_casino": ["duel", "hunt"],
	"mars_dig": ["raze", "chase"], "mars_bazaar": ["chase", "duel"], "ledger_gate": ["hunt", "patrol"], "ledger_core": ["duel", "salvage"]}
const FOUNDER_AT := "moon_casino"

# ---------- the board ----------
static func board(loc: Dictionary, day: int, sd: int, power: float) -> Array:
	var rng := RandomNumberGenerator.new()
	rng.seed = hash("%s|%d|%d" % [loc.id, day, sd])
	var kinds := ["patrol", "hunt", "raze", "courier", "escort", "salvage", "duel", "chase"]
	var open: Array = Game.neighbours(loc.id)
	if open.is_empty(): kinds.erase("courier")
	var bag := kinds.duplicate()
	for k in loc.get("loves", LOVES.get(loc.id, [])): if k in kinds: bag.append_array([k, k])
	var green := int(Game.p.get("stats", {}).get("missions", 9)) < 2      # the first two flights: no fine print
	var out := []
	for i in 4:
		var k: String = bag[rng.randi() % bag.size()]
		while k in bag: bag.erase(k)
		var d: int = [rng.randi_range(1, 2), rng.randi_range(2, 3), 3, rng.randi_range(4, 5)][i]
		if green: d = mini(d, 1 + i)
		var roll := rng.randf()
		var n := 0 if green or roll < [0.65, 0.4, 0.3, 0.25][i] else (1 if roll < 0.84 else 2)
		var m := make(k, loc.get("system", loc.region), rng.randi() % 100000, power, d, n, not green and rng.randf() < 0.22)
		if k == "courier":
			m.deliver = open[rng.randi() % open.size()]
			m.text += " Destination: %s." % str(DB.item("locations", m.deliver).name).capitalize()
		m.reward = int(m.reward * float(Systems.perk("fee", {}, loc.id).get(k, 1.0)) / 10.0) * 10      # house speciality
		out.append(m)
	return out

## riders: how many, or a list of ids.
static func make(kind: String, region: String, sd: int, power: float, danger := 2, riders = 0, in_kind := false) -> Dictionary:
	var place := region                  # an independent system: pay and strength of its parent region, own enemies and scenery if data/pools has them
	if DB.has("systems", place): region = DB.item("systems", place).region
	var own: bool = place != region and DB.has("pools", place)
	var rng := RandomNumberGenerator.new()
	rng.seed = hash("%s%s%d" % [kind, region, sd])
	var pool: Dictionary = DB.item("pools", place if own else region)
	var reg: Dictionary = DB.item("regions", region)
	var scale := clampf(1.0 + (power - EXPECT.get(region, 0.5)) * 1.6, 0.8, 2.2) * (0.76 + 0.14 * danger)
	var scenes: Array = pool.get("scenes", reg.get("scenes", ["default"]))
	var K: Dictionary = KINDS[kind]
	var m := {"id": "c_%s_%s_%d" % [kind, region, sd], "kind": kind, "region": region, "story": false, "danger": danger,
		"name": K.names[rng.randi() % K.names.size()], "text": K.texts[rng.randi() % K.texts.size()], "goal": K.goal,
		"scene": scenes[rng.randi() % scenes.size()], "speed": float(K.get("speed", 7.0)), "hp": scale,
		"reward": int(PAY.get(region, 1000) * float(K.fee) * (0.7 + 0.22 * danger) / 10.0) * 10, "events": []}
	if own: m.terrain = place            # terrain/<system>.gd
	m.riders = riders if riders is Array else pick_riders(rng, kind, int(riders))
	if in_kind:
		m.part = roll_part(rng, region, danger)
		m.reward = int(m.reward * 0.045) * 10
		m.text += " The client is short of cash and pays in kind."
	var s := Score.new(rng, pool, danger, scale)
	s.t = 4.6 if not m.riders.is_empty() else 1.8
	s.radio = K.radio.duplicate()
	s.write(kind, float(K.len) + (6.0 if danger >= 4 else 0.0), m)
	s.ev.sort_custom(func(a, b): return float(a.t) < float(b.t))
	m.events = s.ev
	return m

static func pick_riders(rng: RandomNumberGenerator, kind: String, n: int) -> Array:
	var out := []
	var all := DB.all("riders").filter(func(r): return not kind in r.get("not_in", []))
	while out.size() < n and not all.is_empty():
		var r: Dictionary = all[rng.randi() % all.size()]
		all = all.filter(func(q): return q.id != r.id and not q.id in r.get("not", []) and not r.id in q.get("not", []))
		out.append(r.id)
	return out

## Like Arms.roll, but the same seed gives the same part, and it always has a clause.
static func roll_part(rng: RandomNumberGenerator, region: String, danger: int) -> Dictionary:
	var tier: float = {"earth": 2.0, "moon": 2.0, "mars": 3.0, "ledger": 4.0}.get(region, 2.0) + (1.0 if danger >= 4 and region in ["moon", "mars"] else 0.0)
	var pool: Array = (DB.all("weapons") + DB.all("gear")).filter(func(w):
		return not w.get("unique", false) and not w.get("legend", false) and not w.has("only_at") and not w.slot in ["special", "missile"] and absf(float(w.get("tier", 1)) - tier + 0.5) <= 0.5 and not w.id in ["pulse", "shield_1", "gen_1"])
	pool = pool.filter(func(w): return not Arms.clauses_for(w.id).is_empty())
	if pool.is_empty(): return {"id": "vulcan", "lvl": 2, "clause": "lean", "found": true}
	var w: Dictionary = pool[rng.randi() % pool.size()]
	var cs := Arms.clauses_for(w.id)
	var q := {"id": w.id, "lvl": clampi(1 + danger / 2 + rng.randi() % 2, 1, 4), "clause": cs[rng.randi() % cs.size()].id, "found": true, "rare": clampi(1 + (1 if danger >= 3 else 0) + (1 if danger >= 5 else 0), 1, 3)}
	if int(q.rare) == 3: q.clause2 = Arms.second(q.id, q.clause, sd_of(q))
	return q

## A number that depends on the part only, so that the same job always offers the same thing.
static func sd_of(q: Dictionary) -> int: return absi(hash("%s%s%d" % [q.id, q.clause, int(q.lvl)])) % 99

# ---------- fee ----------
static func rider_pay(m: Dictionary) -> float:
	var k := 0.0
	for r in m.get("riders", []): k += float(DB.item("riders", r).get("pay", 0))
	return k

## Called by Game.finish_mission: invoice lines after the base fee. r.cuts = [[text, fraction of the fee]] from the flight.
static func settle(def: Dictionary, r: Dictionary, base: int) -> Array:
	var out := []
	if not r.win: return out
	for id in def.get("riders", []):
		var q: Dictionary = DB.item("riders", id)
		if base > 0: out.append(["Rider: %s" % q.name, int(base * float(q.get("pay", 0)))])
	for c in r.get("cuts", []): if int(base * float(c[1])) != 0: out.append([c[0], int(base * float(c[1]))])
	if def.has("part") and float(r.get("fee", 1.0)) >= 0.5:
		if not r.has("loot"): r.loot = []
		r.loot.append(def.part)
	var st: Dictionary = Game.p.stats
	if def.has("kind") and not def.kind in ["ambush", "overtime"]:
		var was := founder_state()
		st.contracts = int(st.get("contracts", 0)) + 1
		if def.kind == "founder": Game.p.flags.founder = int(Game.p.flags.get("founder", 0)) + 1
		elif was == "hint" and founder_state() == "open": r.note = "A gold envelope has been opened for you. Lady Variance is holding it."
	return out

## The endless job never costs anything: whatever was earned is kept. Fills in the record table (Game.p.flags.overtime, best first).
static func clock_out(r: Dictionary) -> void:
	var tab: Array = Game.p.flags.get("overtime", [])
	var e := {"time": int(r.time), "kills": int(r.kills), "money": int(r.money), "shift": int(r.get("shift", 1)), "day": int(Game.p.day)}
	var best := {}
	for k in ["time", "kills", "money"]:
		var top := 0
		for q in tab: top = maxi(top, int(q[k]))
		best[k] = int(e[k]) > top
	tab.append(e)
	tab.sort_custom(func(a, b): return int(a.time) > int(b.time))
	r.rank = tab.find(e)
	r.best = best
	Game.p.flags.overtime = tab.slice(0, 5)
	var rec: Dictionary = Game.p.flags.get("overtime_best", {"time": 0, "kills": 0, "money": 0, "runs": 0})
	for k in best: rec[k] = maxi(int(rec[k]), int(e[k]))
	rec.runs = int(rec.runs) + 1
	Game.p.flags.overtime_best = rec

# ---------- special jobs ----------
static func specials(loc: Dictionary) -> Array:
	var out := []
	if loc.id == FOUNDER_AT and founder_state() in ["open", "again"]: out.append(founder(founder_state() == "again"))
	if overtime_open(): out.append(overtime())
	if finished(): out.append({"id": "c_year", "kind": "newyear", "region": "earth", "story": false, "danger": 0, "reward": 0, "name": "Another Year", "goal": "The whole story again, with everything you own.",
		"text": "Personnel has reviewed your file and found you alive. You may sign for another year. The people you fired have been rehired, trained, and told where you live."})
	return out

static func finished() -> bool: return DB.all("missions").any(func(m): return m.get("finale", false) and m.id in Game.p.done)

## New Game+: a region meets the pilot at the strength they really have. {} in the first year and for jobs that scale by themselves.
static func year_scale(def: Dictionary) -> Dictionary:
	var y := Game.year()
	if y == 0 or def.get("kind", "") in ["overtime", "founder", "rift"]: return {}
	var reg: String = def.get("region", "earth")
	var s := strength()
	return {"hp": clampf(s.dps / DPS.get(reg, 55.0) * 0.7 / maxf(1.0, float(def.get("hp", 1.0))), 1.0, 20.0) * pow(1.2, y - 1), "dmg": clampf(s.tough / TOUGH.get(reg, 150.0) * 0.7, 1.0, 4.0) * pow(1.1, y - 1), "pay": year_pay(def)}

static func year_pay(def: Dictionary) -> float:
	return 1.0 if Game.year() == 0 or def.get("kind", "") in ["overtime", "founder", "rift"] else pow(WAGE.ledger / float(WAGE.get(def.get("region", "earth"), 1.0)), 0.8)

static func overtime_open() -> bool: return Game.next_story("earth").is_empty()

static func overtime() -> Dictionary:
	var best: Dictionary = Game.p.flags.get("overtime_best", {})
	return {"id": "c_overtime", "kind": "overtime", "client": "", "region": "earth", "story": false, "danger": 5, "name": "The Endless Shift", "reward": 0, "events": [], "speed": 8.0,
		"scene": "farms", "goal": "Survive as long as you can. It always ends the same way, and you keep every credit.", "records": best,
		"text": "No end time, no fee, no repair bill. The waves get worse, the scenery changes, and somebody large drops in every two minutes. When you die, we call it a shift."}

## "" (nothing to see), "hint" (a sealed envelope), "open", "done" (beaten, story not finished), "again" (bonus round).
static func founder_state() -> String:
	if not "moon" in Game.p.regions: return ""
	if int(Game.p.flags.get("founder", 0)) > 0:
		return "again" if DB.all("missions").any(func(m): return m.get("finale", false) and m.id in Game.p.done) else "done"
	return "open" if founder_needs().all(func(n): return n[1] >= n[2]) else "hint"

static func founder_needs() -> Array:
	return [["signed contracts", int(Game.p.stats.get("contracts", 0)), 5], ["wrecks without a pause", int(Game.p.stats.get("best_combo", 0)), 100]]

## Scaled to the pilot, so that it is a fight whenever it is found.
static func founder(again := false) -> Dictionary:
	var s := strength()
	var hp := clampf(s.dps / DPS.moon, 0.75, 7.0) * (1.25 if again else 1.0)
	var top := 0
	for r in Game.p.regions: top = maxi(top, int(PAY[r]))
	var m := {"id": "c_founder2" if again else "c_founder", "kind": "founder", "client": "", "region": "moon", "terrain": "secret", "scene": "gala" if again else "offshore", "story": false, "danger": 5,
		"name": "Extraordinary General Meeting" if again else "The Founder's Regatta", "speed": 9.0, "music": "mars", "reward": top * (3 if again else 2), "riders": ["gilded", "deposit"] if again else [],
		"goal": "Board the golden yacht. Not literally.", "tune": {"dmg": clampf(s.tough / TOUGH.moon, 0.85, 3.0), "pay": top / float(PAY.moon)}, "hp": hp,
		"text": "He is back, with a bigger boat and worse lawyers. The shareholders demand a second dividend, and they will be watching." if again else "The envelope holds a gold-edged invitation. THE FOUNDER, the man who sold everybody the first war, is retiring to sea in a golden yacht. He never paid his invoices. Any of them.",
		"events": []}
	var e: Array = m.events
	var w := func(t: float, id: String, n: int, form: String, x := 0.0, o := {}):
		var q := {"t": t, "spawn": id, "n": n, "form": form, "x": x, "hp": hp}
		q.merge(o)
		e.append(q)
	e.append({"t": 1.5, "say": "Welcome offshore. No tax, no law, no lifeguard.", "who": "handler"})
	w.call(2.0, "secret_intern", 5, "v")
	w.call(5.0, "secret_intern", 4, "sides")
	w.call(8.0, "secret_lawyer", 2, "pair", 7.0)
	e.append({"t": 9.0, "say": "This is a private ocean. You will be hearing from my lawyers. They are the ones with wings.", "who": "founder"})
	w.call(13.0, "secret_intern", 7, "wall")
	w.call(16.0, "secret_lawyer", 1, "line", 0.0)
	w.call(17.0, "secret_intern", 6, "arc")
	w.call(21.0, "secret_buoy", 5, "rand")
	w.call(22.0, "secret_intern", 4, "col", -8.0)
	w.call(23.0, "secret_intern", 4, "col", 8.0)
	w.call(27.0, "secret_lawyer", 3, "line", 0.0)
	e.append({"t": 28.0, "drop": "shield", "x": 0})
	e.append({"t": 30.0, "say": "Darling, the entertainment has arrived. No, the other kind. Fetch the cannons.", "who": "founder"})
	w.call(31.5, "secret_intern", 8, "sides")
	e.append({"t": 39.0, "warn": "PRIVATE PROPERTY\nTrespassers will be acquired"})
	e.append({"t": 42.0, "boss": "founder", "hp": hp})
	return m

## Real strength of the pilot: damage per second and staying power. Used where the enemy has to match the pilot.
static func strength() -> Dictionary:
	var ship: Dictionary = DB.item("ships", Game.p.ship)
	var dps := 0.0
	var f2 = Game.p.loadout.front2
	var better: bool = f2 != null and (Game.p.loadout.front == null or Arms.dps_of(f2) > Arms.dps_of(Game.p.loadout.front))
	for sl in ["front2" if better else "front", "rear", "left", "right"]:
		var it = Game.p.loadout[sl]
		if it != null: dps += Arms.dps_of(it) * float(ship.get("fire", 1.0)) * (0.4 if sl == "rear" else 1.0)
	var sh = Game.p.loadout.shield
	var tough := float(ship.hull)
	if sh != null:
		var q := Arms.of(sh)
		tough += float(q.cap) * 1.5 + float(q.regen) * 6.0
	return {"dps": maxf(20.0, dps), "tough": tough}

# ---------- the endless job ----------
## One shift of about two minutes, ending with a mini-boss. n counts from 0. Returns {region, scene, events, dmg, fire, pay}.
static func shift(n: int, rng: RandomNumberGenerator, st: Dictionary) -> Dictionary:
	var regs: Array = DB.all("regions").filter(func(r): return r.id in Game.p.regions).map(func(r): return r.id)
	var reg: String = regs[n % regs.size()]
	var pool: Dictionary = DB.item("pools", reg)
	var hp: float = clampf(st.dps / DPS[reg], 0.5, 11.0) * 0.85 * pow(1.36, n)
	var s := Score.new(rng, pool, clampi(1 + n, 1, 5), hp)
	s.t = 2.0
	s.radio = OVERTIME_RADIO.duplicate()
	s.write("overtime", 82.0, {})
	var mini: String = pool.mini[(n / regs.size() + n) % pool.mini.size()]
	s.ev.append({"t": s.t + 1.0, "warn": "UNSCHEDULED MEETING"})
	s.ev.append({"t": s.t + 3.0, "boss": mini, "mini": true, "hp": hp * 0.8})
	s.ev.sort_custom(func(a, b): return float(a.t) < float(b.t))
	var top: float = WAGE[regs[-1]]
	return {"region": reg, "scene": pool.scenes[rng.randi() % pool.scenes.size()], "events": s.ev, "fire": pow(1.07, n), "pay": pow(top / WAGE[reg], 0.8) * 0.6,
		"dmg": clampf(st.tough / TOUGH[reg], 0.6, 4.0) * 0.95 * pow(1.27, n)}
const OVERTIME_RADIO := [["handler", "You can go home any time. That is a joke. You cannot."], ["accounts", "Your shift has been extended. Your life expectancy has not."], ["handler", "Coffee is on the left. The left is on fire."],
	["accounts", "Statistically you should be dead. Statistics is looking into it."], ["handler", "I have started taking bets. I have bet against you, for morale."], ["accounts", "Breaks are permitted after death."]]

# ---------- waves ----------
## Writes a timeline out of beats: small composed scenes with their own rhythm, using a cast of a few enemies so that a job has a theme.
class Score:
	var rng: RandomNumberGenerator
	var pool: Dictionary
	var ev := []
	var t := 2.0
	var d := 2
	var hp := 1.0
	var a := ""          # popcorn A, taught first
	var b := ""          # popcorn B, joins later
	var med := ""
	var med2 := ""
	var big := ""
	var grd := []
	var radio := []
	var pace := 1.0
	var flip := 1.0
	func _init(r: RandomNumberGenerator, p: Dictionary, danger: int, scale: float) -> void:
		rng = r
		pool = p
		d = danger
		hp = scale
		cast()
	func cast() -> void:
		var sm := shuffled(pool.small)
		a = sm[0]
		b = sm[1 % sm.size()]
		var me := shuffled(pool.medium)
		med = me[0]
		med2 = me[1 % me.size()]
		big = shuffled(pool.large)[0]
		grd = shuffled(pool.get("ground", []))
		pace = 1.14 - 0.06 * d
		flip = -1.0 if rng.randf() < 0.5 else 1.0
	func shuffled(l: Array) -> Array:
		var q := l.duplicate()
		for i in range(q.size() - 1, 0, -1):
			var j := rng.randi() % (i + 1)
			var x = q[i]
			q[i] = q[j]
			q[j] = x
		return q
	func sp(dt: float, id: String, n: int, form: String, x := 0.0, o := {}) -> void:
		var e := {"t": t + dt * pace, "spawn": id, "n": n, "form": form, "x": x * flip, "hp": hp}
		e.merge(o)
		ev.append(e)
	func go(secs: float) -> void:
		t += secs * pace
		flip = -flip
	func talk(dt := 0.0) -> void:
		if radio.is_empty(): return
		var q: Array = radio.pop_front()
		ev.append({"t": t + dt, "say": q[1], "who": q[0]})

	# --- beats ---
	func hello() -> void:            # teach A
		sp(0, a, 4 + d / 3, "v", 5); sp(2.0, a, 4 + d / 3, "v", -5); go(4.6)
	func stairs() -> void:           # three columns walk across the screen
		for i in 3: sp(i * 0.85, a if i != 1 else b, 3 + d / 3, "col", -8.0 + 8.0 * i)
		go(5.0)
	func pincer() -> void:           # closes in from both sides, something solid in the middle
		sp(0, b, 4 + d, "sides"); sp(1.6, med, 1, "line"); go(5.6)
	func curtain() -> void:
		sp(0, a, 6 + d, "wall"); sp(1.7, b, 4, "col", 7); go(4.8)
	func duo() -> void:
		sp(0, med, 2, "pair", 7); sp(2.4, a, 4 + d / 2, "arc"); go(6.2)
	func guard() -> void:            # a big one with an honour guard
		sp(0, big, 1, "line", 3); sp(1.8, a, 4, "pair", 9); sp(4.2, b, 3 + d / 2, "v", -6)
		if d >= 4: sp(5.8, med, 1, "line", -7)
		go(8.4)
	func rush() -> void:             # fast, thin, everywhere
		for i in 4: sp(i * 0.75, b if i % 2 else a, 3, "v", [-8.0, 6.0, -2.0, 9.0][i])
		go(4.4)
	func mixed() -> void:
		sp(0, med2, 1 + d / 3, "line", 5); sp(1.4, b, 4, "col", -8); sp(2.6, a, 4, "arc", 0); go(6.0)
	func ground_run(mark := false) -> void:
		if grd.is_empty():
			mixed()
			return
		sp(0, grd[0], 3 + d / 3, "rand", 0, {"mark": true} if mark else {})
		sp(1.2, grd[1 % grd.size()], 2 + d / 3, "rand", 0, {"mark": true} if mark else {})
		sp(1.8, a, 3 + d / 2, "col", 6); go(5.2)
		grd.push_back(grd.pop_front())
	func breather() -> void:         # a gift, a joke, three sitting ducks
		ev.append({"t": t + 0.4, "drop": ["energy", "repair", "shield", "fury"][rng.randi() % 4], "x": rng.randf_range(-7, 7)})
		talk(0.2)
		sp(0.8, a, 3, "line", 4); go(4.6)
	func crescendo() -> void:
		sp(0, big, 1, "line", 0); sp(1.6, a, 5, "arc", 0); sp(3.6, med, 2, "pair", 9); sp(5.4, b, 4 + d, "sides"); sp(7.4, a, 5 + d, "wall"); go(9.5)

	func play(list: Array, until: float) -> void:
		var i := 0
		while t < until:
			call(list[i % list.size()])
			i += 1

	func write(kind: String, len: float, m: Dictionary) -> void:
		var end := t + len
		match kind:
			"raze": _raze(end, m)
			"salvage": _salvage(end, m)
			"chase": _chase(end, m)
			"escort":
				ev.append({"t": 1.0, "duty": "convoy"})
				hello(); stairs(); talk()
				play(shuffled(["pincer", "duo", "rush", "mixed"]), t + 22.0)
				breather()
				play(shuffled(["guard", "curtain", "pincer", "rush"]), end - 14.0)
				talk(); crescendo()
			"duel":
				hello(); talk()
				play(shuffled(["pincer", "stairs", "duo", "rush"]), end - 3.0)
				ev.append({"t": t, "drop": "repair", "x": 0})
				ev.append({"t": t + 2.5, "boss": RIVALS[m.region], "mini": true, "hp": hp})
			"courier":
				rush(); hello(); talk()
				play(shuffled(["rush", "stairs", "pincer", "curtain", "rush"]), t + 28.0)
				breather()
				play(shuffled(["rush", "guard", "mixed", "curtain"]), end - 5.0)
				rush()
			"hunt":
				hello(); stairs(); talk()
				play(shuffled(["duo", "ground_run", "pincer", "mixed"]), t + 20.0)
				breather()
				play(shuffled(["guard", "curtain", "rush"]), end - 3.0)
				var mini: Array = pool.get("mini", [])
				if not mini.is_empty():
					ev.append({"t": t + 1.0, "warn": "OVERDUE ACCOUNT DETECTED"})
					ev.append({"t": t + 3.5, "boss": mini[rng.randi() % mini.size()], "mini": true, "hp": hp * 0.95})
			"ambush":
				rush(); hello()
				play(shuffled(["pincer", "duo", "rush", "mixed"]), end)
			"overtime":
				hello(); stairs()
				play(shuffled(["duo", "pincer", "ground_run", "rush", "mixed"]), t + 26.0)
				breather()
				cast()
				play(shuffled(["guard", "curtain", "ground_run", "rush", "pincer"]), end - 10.0)
				crescendo()
			_:
				hello(); stairs(); duo(); talk()
				play(shuffled(["ground_run", "pincer", "curtain", "mixed"]), t + 21.0)
				breather()
				play(shuffled(["guard", "rush", "ground_run", "mixed", "curtain"]), end - 12.0)
				talk(); crescendo()

	## Marked buildings in blocks, a timer, light traffic above them. Two thirds of the marks are enough.
	func _raze(end: float, m: Dictionary) -> void:
		talk(0.5)
		var i := 0
		while t < end - 9.0:
			ground_run(true)
			i += 1
			if i == 4:
				cast()
				breather()
			elif i % 3 == 0: call(["duo", "guard", "mixed"][rng.randi() % 3])
			elif i % 2 == 0:
				talk()
				sp(0, grd[0], 4, "line", 6, {"mark": true}); sp(0.9, grd[0], 3, "line", 6, {"mark": true}); sp(1.0, b, 4, "v", -6); go(3.6)
		var n := 0
		for e in ev: if e.has("mark"): n += int(e.n)
		m.limit = ceilf(t + 9.0)
		m.quota = int(n * (0.5 if d <= 2 else 0.58))

	## Hulks full of crates, junk to hide behind, magpies that steal.
	func _salvage(end: float, m: Dictionary) -> void:
		var crates := 0
		talk(0.6)
		var i := 0
		while t < end:
			sp(0, "secret_hulk", 1, "line", [6.0, 0.0, 8.0, 3.0][i % 4]); sp(1.0, "secret_junk", 3, "rand")
			crates += 3
			ev.append({"t": t + 2.0, "drop": "secret/salvage", "x": rng.randf_range(-10, 10)})
			crates += 1
			go(3.2)
			match i % 4:
				0: sp(0, a, 5, "v", 5); go(4.0)
				1:
					if i == 1: talk()
					sp(0, "secret_magpie", 2 + d / 3, "sides"); sp(1.5, b, 4, "col", 7); go(4.6)
				2: sp(0, med, 1 + d / 3, "line", 5); sp(1.6, a, 4, "arc"); go(5.4)
				3:
					talk()
					sp(0, big if d > 2 else med2, 1, "line", 4); sp(1.5, "secret_magpie", 2, "sides"); sp(3.0, a, 4, "pair", 9); go(6.4)
			i += 1
		m.quota = int(crates * 0.68)

	## Three passes of the bullion train with outriders in between; the last one has the engine.
	func _chase(end: float, m: Dictionary) -> void:
		var n := 3 + (1 if d >= 3 else 0)
		talk(0.4)
		rush()
		for k in 3:
			ev.append({"t": t, "duty": "train", "n": n + (1 if k == 2 else 0), "loco": k == 2, "hp": hp, "stay": 17.0})
			t += 3.0
			sp(0.5, a, 3, "pair", 11); sp(5.0, b, 3, "pair", 10)
			if d >= 3: sp(9.0, med, 1, "line", 9)
			if k < 2: sp(10.5, a, 3 + d / 2, "sides")
			t += 17.5
			if k == 0: talk()
			if k < 2:
				call(["rush", "stairs", "duo", "pincer"][rng.randi() % 4])
				if k == 1: breather()
		m.quota = 0
