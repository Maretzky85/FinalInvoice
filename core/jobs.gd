class_name Jobs
## Makes repeatable jobs from a region's enemy pool (data/pools/<region>.json: small, medium, large, ground, mini = enemy/boss ids).
## A job = kind (KINDS) + danger 1-5 + riders (data/riders) + sometimes a part as payment. Waves are composed from beats (core/score.gd).
## What happens in flight belongs to play/duty.gd. Special jobs: THE ENDLESS SHIFT (kind "endless") and the Founder.
const KINDS := {
	"patrol": {"len": 100, "fee": 1.0, "names": ["Routine Patrol", "Airspace Hygiene", "Assertive Sightseeing", "Noise Complaint"],
		"texts": ["Fly around. Shoot whatever objects. Then shoot whatever objects to that.", "The sky is full of people who are not paying us. Correct this.", "A quiet shift. That is what the last pilot's file says, too."],
		"objective": "Survive the shift. Leave wrecks.",
		"radio": [["handler", "Quiet out there? I can hear the explosions, but is it quiet?"], ["accounts", "You are being paid per wreck. We mention this in case you were browsing."], ["handler", "Halfway. Your ten percent of excitement has been forwarded to me."]]},
	"hunt": {"len": 62, "fee": 1.1, "names": ["Outstanding Debt", "Final Reminder", "Bounty: One (1) Large Idiot", "Asset Repossession"],
		"texts": ["Somebody big has stopped answering our letters. Deliver one in person.", "The target is worth more dead. So are you, but nobody has filed the paperwork.", "Repossess the vehicle. Pieces are acceptable. Pieces are preferred."],
		"objective": "Get through the staff. Collect from the owner.",
		"radio": [["handler", "The target has cancelled all meetings today. He seems to be expecting one."], ["accounts", "Remember: we need proof of death. A large crater is acceptable."]]},
	"raze": {"len": 96, "fee": 1.0, "speed": 9.0, "names": ["Urban Renewal", "Aggressive Zoning", "Unscheduled Demolition", "Property Devaluation"],
		"texts": ["The permit for this demolition expires in minutes. Flatten the marked targets before it does. Finish early, earn more.", "The client wants to build here. The client wants there to be room. The client is already on the way."],
		"objective": "Destroy the marked targets before the permit runs out.",
		"radio": [["handler", "The residents had thirty days to object. The letter is still in the post."], ["accounts", "The permit is a genuine permit. Do not hold it up to the light."], ["handler", "Clock is ticking. So is one of those buildings."]]},
	"courier": {"len": 84, "fee": 0.95, "speed": 11.0, "names": ["Express Delivery", "Fragile, Allegedly", "No Questions, Extra Fee", "Signature Required"],
		"texts": ["Take the parcel. Do not open the parcel. Do not listen to the parcel.", "Delivery within the hour or your money back. It is not your money."],
		"objective": "Arrive. Everything else is optional.",
		"radio": [["handler", "The parcel is purring? Turn the radio up."], ["handler", "Do not shake it. They have added a paragraph about shaking it."]]},
	"smuggle": {"len": 84, "fee": 1.1, "speed": 9.0, "names": ["Nothing to Declare", "A Box of Nothing", "Personal Use Only", "Officially, a Fridge"],
		"texts": ["Carry a box past a customs patrol. It is not heavy. It is not legal. It is not, we stress, giggling.", "The client needs something moved and would rather not say what. Customs would rather he did."],
		"objective": "Get the box past the patrol. No box, no fee.",
		"radio": [["handler", "If anybody asks, it is soup. If they ask again, it is their soup."], ["accounts", "This job is not in our books. Please make sure that you are not either."], ["handler", "The box has stopped giggling. I liked it better when it giggled."]]},
	"escort": {"len": 100, "fee": 1.3, "names": ["Bodyguard for a Barge", "Slow Boat, Fast Enemies", "Retirement Party", "Mind the Pension"],
		"texts": ["Guard a slow ship full of pension money. Half the enemies want it more than they want you. Take the bullets yourself, or shoot first.", "The convoy pilot retires in three days. Everybody within range has seen that film. Keep the ship alive."],
		"objective": "Keep the convoy ship alive. The more of it arrives, the more you earn.",
		"radio": [["skipper", "Three days to retirement! I bought a boat. Another boat."], ["skipper", "Is that smoke mine? I would like it not to be mine."], ["skipper", "My wife packed me a sandwich. If I explode, it is yours."]]},
	"salvage": {"len": 98, "fee": 1.0, "speed": 5.0, "names": ["Finders, Keepers", "Pre-Owned Everything", "Estate Sale", "Grave Goods"],
		"texts": ["A convoy died here. Its cargo did not. Crack the wrecks open and catch the crates before somebody else does.", "The previous owners will not be needing these crates. Fill the quota. Every extra crate pays extra."],
		"objective": "Shoot the drifting wrecks, catch the crates, fill the quota.",
		"radio": [["handler", "Legally, it is salvage once everybody aboard has stopped complaining."], ["handler", "Magpies! They grab crates and run. Shoot them and they give refunds."], ["accounts", "Please do not read the names on the crates. They are only names."]]},
	"duel": {"len": 34, "fee": 1.35, "names": ["Competitive Tender", "Hostile Bid", "Conflict of Interest", "The Other Applicant"],
		"texts": ["Another freelancer has offered to do your job for less. Change the offer.", "Two contractors, one contract. The client finds this very exciting and has invited friends."],
		"objective": "Beat the rival. They fly what you fly, and they talk more.",
		"radio": [["handler", "It is another mercenary. Same guns, same licence, worse agent."]]},
	"chase": {"len": 88, "fee": 1.05, "speed": 16.0, "names": ["The Bullion Express", "Mind the Gap", "Unscheduled Stop", "Gold Class, One Way"],
		"texts": ["An armoured hover-train full of gold, running late. Make it later. It outruns you if you dawdle, so chew it up from the back.", "The train carries somebody's life savings. Ours, from now on. Every wagon you break is worth something."],
		"objective": "Wreck the bullion wagons before the train gets away.",
		"radio": [["accounts", "Tickets are not required. The conductor may disagree."], ["handler", "Cut a wagon in the middle and everything behind it comes loose. I read that in a brochure."]]},
	"ambush": {"len": 45, "fee": 0.0, "speed": 9.0, "names": ["Ambush!"], "texts": ["Pirates. They would like your cargo, your ship and a five-star review."], "objective": "Survive.", "radio": []},
}
## Which jobs a station has more of.
const LOVES := {"earth_port": ["courier", "escort"], "earth_yard": ["salvage", "raze"], "moon_base": ["salvage", "escort"], "moon_casino": ["duel", "hunt", "smuggle"],
	"mars_dig": ["raze", "chase"], "mars_bazaar": ["chase", "duel"], "ledger_gate": ["hunt", "patrol"], "ledger_core": ["duel", "salvage"]}
const FOUNDER_AT := "moon_casino"

# ---------- the board ----------
static func board(station: Dictionary, day: int, sd: int, power: float) -> Array:
	var rng := RandomNumberGenerator.new()
	rng.seed = hash("%s|%d|%d" % [station.id, day, sd])
	var kinds := ["patrol", "hunt", "raze", "courier", "escort", "salvage", "duel", "chase", "smuggle"]
	var open: Array = Game.neighbours(station.id)
	if open.is_empty(): kinds.erase("courier")
	if Systems.house_rule("no_police", false, station.id): kinds.erase("smuggle")          # nobody to smuggle it past
	var bag := kinds.duplicate()
	for k in station.get("loves", LOVES.get(station.id, [])): if k in kinds: bag.append_array([k, k])
	var green := int(Game.p.get("stats", {}).get("missions", 9)) < 2      # the first two flights: no small print
	var out := []
	for i in 4:
		var k: String = bag[rng.randi() % bag.size()]
		while k in bag: bag.erase(k)
		var d: int = [rng.randi_range(1, 2), rng.randi_range(2, 3), 3, rng.randi_range(4, 5)][i]
		if green: d = mini(d, 1 + i)
		var roll := rng.randf()
		var n := 0 if green or roll < [0.65, 0.4, 0.3, 0.25][i] else (1 if roll < 0.84 else 2)
		var m := make(k, station.get("system", station.region), rng.randi() % 100000, power, d, n, not green and rng.randf() < 0.22)
		if k == "courier":
			m.deliver = open[rng.randi() % open.size()]
			m.text += " Destination: %s." % str(DB.item("stations", m.deliver).name).capitalize()
		m.reward = int(m.reward * float(Systems.house_rule("fee", {}, station.id).get(k, 1.0)) / 10.0) * 10      # house rule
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
	var scale := clampf(1.0 + (power - Region.of(region).expect) * 1.6, 0.8, 2.2) * (0.76 + 0.14 * danger)
	var scenes: Array = pool.get("scenes", reg.get("scenes", ["default"]))
	var K: Dictionary = KINDS[kind]
	var m := {"id": "c_%s_%s_%d" % [kind, region, sd], "kind": kind, "region": region, "story": false, "danger": danger,
		"name": K.names[rng.randi() % K.names.size()], "text": K.texts[rng.randi() % K.texts.size()], "objective": K.objective,
		"scene": scenes[rng.randi() % scenes.size()], "speed": float(K.get("speed", 7.0)), "hp": scale,
		"reward": int(Region.of(region).pay * float(K.fee) * (0.7 + 0.22 * danger) / 10.0) * 10, "events": []}
	if own: m.terrain = place            # terrain/<system>.gd
	m.riders = riders if riders is Array else pick_riders(rng, kind, int(riders))
	if in_kind:
		m.part = roll_part(rng, region, danger)
		m.reward = int(m.reward * 0.045) * 10
		m.text += " The client is short of cash and pays in kind."
	if own:                              # a small system has one big shot of its own; the neighbours help out
		pool = pool.duplicate()
		pool.mini = pool.get("mini", []) + DB.item("pools", region).mini
	if pool.get("mini", []).size() > 1:  # never the same one twice in a row
		pool = pool.duplicate()
		pool.mini = pool.mini.filter(func(x): return x != Game.p.get("flags", {}).get("last_mini", ""))
	var s := Score.new(rng, pool, danger, scale)
	s.t = 4.6 if not m.riders.is_empty() else 1.8
	s.radio = K.radio.duplicate()
	s.write(kind, float(K.len) + (6.0 if danger >= 4 else 0.0), m)
	s.ev.sort_custom(func(a, b): return float(a.t) < float(b.t))
	m.events = s.ev
	return m

## What the small print of a flight does, all riders together: the "fx" of data/riders.
static func effects(def: Dictionary) -> Dictionary:
	var out := {}
	for id in def.get("riders", []): out.merge(DB.item("riders", id).get("fx", {}))
	return out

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
	var tier: float = Region.of(region).tier + (1.0 if danger >= 4 and region in ["moon", "mars"] else 0.0)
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
## The fee before small print, for a job done in full. Whatever was flown before pays less.
static func base_fee(def: Dictionary) -> int:
	var v := int(float(def.get("reward", 0)) * float(Game.diff().pay) * year_pay(def))
	return int(v * 0.4) if def.get("id", "") in Game.p.done else v

## What the player is told a job pays: fee and small print as the invoice will have them if everything goes well. Wrecks, tips and grades come on top.
static func quote(def: Dictionary) -> int:
	var base := base_fee(def)
	var sum := base
	for id in def.get("riders", []): sum += int(base * float(DB.item("riders", id).get("pay", 0)))
	return sum + int(base * bulk(def))

## A delivery pays for the room in the hold: this share of the fee on top. Small ships get the plain fee.
const ROOM := 12             ## the hold a plain fee is for
const BULK := 0.018          ## for every unit above that: +59% in the Tax Mule (45), +7 to +22% in the other large ones
static func bulk(def: Dictionary) -> float: return maxi(0, Game.cargo_max() - ROOM) * BULK if def.get("kind", "") == "courier" else 0.0

## Called by Settlement: invoice lines after the base fee. r.cuts = [[text, fraction of the fee]] from the flight.
static func settle(def: Dictionary, r: Dictionary, base: int) -> Array:
	var out := []
	if not r.win: return out
	for id in def.get("riders", []):
		var q: Dictionary = DB.item("riders", id)
		if base > 0: out.append(["Rider: %s" % q.name, int(base * float(q.get("pay", 0)))])
	if int(base * bulk(def)) > 0: out.append(["Freight, a hold of %d" % Game.cargo_max(), int(base * bulk(def))])
	for c in r.get("cuts", []): if int(base * float(c[1])) != 0: out.append([c[0], int(base * float(c[1]))])
	if def.has("part") and float(r.get("fee", 1.0)) >= 0.5:
		r.loot.append(def.part)
	var st: Dictionary = Game.p.stats
	if Flight.of(def).counts_as_job:
		var was := founder_state()
		st.jobs = int(st.get("jobs", 0)) + 1
		if def.kind == "founder": Game.p.flags.founder = int(Game.p.flags.get("founder", 0)) + 1
		elif was == "hint" and founder_state() == "open": r.note = "A gold envelope has been opened for you. Lady Variance is holding it."
	return out

## The Endless Shift never costs anything: whatever was earned is kept. Fills in the record table (Game.p.flags.endless, best first).
static func clock_out(r: Dictionary) -> void:
	var tab: Array = Game.p.flags.get("endless", [])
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
	Game.p.flags.endless = tab.slice(0, 5)
	var rec: Dictionary = Game.p.flags.get("endless_best", {"time": 0, "kills": 0, "money": 0, "runs": 0})
	for k in best: rec[k] = maxi(int(rec[k]), int(e[k]))
	rec.runs = int(rec.runs) + 1
	Game.p.flags.endless_best = rec

# ---------- special jobs ----------
static func specials(station: Dictionary) -> Array:
	var out := []
	if station.id == FOUNDER_AT and founder_state() in ["open", "again"]: out.append(founder(founder_state() == "again"))
	if endless_open(): out.append(endless())
	if finished(): out.append({"id": "c_year", "kind": "newyear", "region": "earth", "story": false, "danger": 0, "reward": 0, "name": "Another Year", "objective": "The whole story again, with everything you own.",
		"text": "Personnel has reviewed your file and found you alive. You may sign for another year. The people you fired have been rehired, trained, and told where you live."})
	return out

static func finished() -> bool: return DB.all("missions").any(func(m): return m.get("finale", false) and m.id in Game.p.done)

## New Game+: what a region pays then. Its strength: Challenge.
static func year_pay(def: Dictionary) -> float:
	return 1.0 if Game.year() == 0 or Flight.of(def).sets_own_strength else pow(Region.of("ledger").wage / Region.of(def.get("region", "earth")).wage, 0.8)

static func endless_open() -> bool: return Game.next_story("earth").is_empty()

static func endless() -> Dictionary:
	var best: Dictionary = Game.p.flags.get("endless_best", {})
	return {"id": "c_endless", "kind": "endless", "client": "", "region": "earth", "story": false, "danger": 5, "name": "The Endless Shift", "reward": 0, "events": [], "speed": 8.0,
		"scene": "farms", "objective": "Survive as long as you can. It always ends the same way, and you keep every credit.", "records": best,
		"text": "No end time, no fee, no repair bill. The waves get worse, the scenery changes, and somebody large drops in every two minutes. When you die, we call it a shift."}

## "" (nothing to see), "hint" (a sealed envelope), "open", "done" (beaten, story not finished), "again" (bonus round).
static func founder_state() -> String:
	if not "moon" in Game.p.regions: return ""
	if int(Game.p.flags.get("founder", 0)) > 0:
		return "again" if DB.all("missions").any(func(m): return m.get("finale", false) and m.id in Game.p.done) else "done"
	return "open" if founder_needs().all(func(n): return n[1] >= n[2]) else "hint"

static func founder_needs() -> Array:
	return [["signed contracts", int(Game.p.stats.get("jobs", 0)), 5], ["wrecks without a pause", int(Game.p.stats.get("best_combo", 0)), 100]]

## Scaled to the pilot, so that it is a fight whenever it is found.
static func founder(again := false) -> Dictionary:
	var s := Pilot.strength()
	var hp := clampf(s.dps / Region.of("moon").dps, 0.75, 7.0) * (1.25 if again else 1.0)
	var top := 0
	for r in Game.p.regions: top = maxi(top, int(Region.of(r).pay))
	var m := {"id": "c_founder2" if again else "c_founder", "kind": "founder", "client": "", "region": "moon", "terrain": "secret", "scene": "gala" if again else "offshore", "story": false, "danger": 5,
		"name": "Extraordinary General Meeting" if again else "The Founder's Regatta", "speed": 9.0, "music": "mars", "reward": top * (3 if again else 2), "riders": ["gilded", "deposit"] if again else [],
		"objective": "Board the golden yacht. Not literally.", "tune": {"dmg": clampf(s.tough / Region.of("moon").tough, 0.85, 3.0), "pay": top / float(Region.of("moon").pay)}, "hp": hp,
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

# ---------- The Endless Shift ----------
## One shift of about two minutes, ending with a mini-boss. n counts from 0. Returns {region, scene, events, dmg, fire, pay}.
static func shift(n: int, rng: RandomNumberGenerator, st: Dictionary) -> Dictionary:
	var regs: Array = DB.all("regions").filter(func(r): return r.id in Game.p.regions).map(func(r): return r.id)
	var reg: String = regs[n % regs.size()]
	var pool: Dictionary = DB.item("pools", reg)
	var hp: float = clampf(st.dps / Region.of(reg).dps, 0.5, 11.0) * 0.85 * pow(1.36, n)
	var s := Score.new(rng, pool, clampi(1 + n, 1, 5), hp)
	s.t = 2.0
	s.radio = ENDLESS_RADIO.duplicate()
	s.write("endless", 82.0, {})
	var mini: String = pool.mini[(n / regs.size() + n) % pool.mini.size()]
	s.ev.append({"t": s.t + 1.0, "warn": "UNSCHEDULED MEETING"})
	s.ev.append({"t": s.t + 3.0, "boss": mini, "mini": true, "hp": hp * 0.8})
	s.ev.sort_custom(func(a, b): return float(a.t) < float(b.t))
	var top: float = Region.of(regs[-1]).wage
	return {"region": reg, "scene": pool.scenes[rng.randi() % pool.scenes.size()], "events": s.ev, "fire": pow(1.07, n), "pay": pow(top / Region.of(reg).wage, 0.8) * 0.6,
		"dmg": clampf(st.tough / Region.of(reg).tough, 0.6, 4.0) * 0.95 * pow(1.27, n)}
const ENDLESS_RADIO := [["handler", "You can go home any time. That is a joke. You cannot."], ["accounts", "Your shift has been extended. Your life expectancy has not."], ["handler", "Coffee is on the left. The left is on fire."],
	["accounts", "Statistically you should be dead. Statistics is looking into it."], ["handler", "I have started taking bets. I have bet against you, for morale."], ["accounts", "Breaks are permitted after death."]]
