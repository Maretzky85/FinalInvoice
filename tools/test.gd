extends Node
## Economy rules + validation of every data file. Prints FAIL lines, then TEST OK or TEST FAILED.
var bad := 0
func ok(c: bool, what: String) -> void:
	if not c:
		bad += 1
		print("FAIL ", what)

const MOVES := ["straight","sine","dive","swoop","hover","chase","kamikaze","strafe","orbit","path","ground","ground_drive","hold"]
const GUNS := ["aimed","fan","ring","spiral","rain","homing","laser","mine","wall"]
const BMOVES := ["sway","figure8","charge","hold"]
const FORMS := ["line","v","col","arc","rand","pair","wall","sides"]

func _ready() -> void:
	seed(5)
	Game.slot = 97
	economy()
	clauses()
	content()
	campaign()
	jobs()
	privateer()
	streaks()
	DirAccess.remove_absolute(Game.save_path(97))
	print("TEST OK" if bad == 0 else "TEST FAILED: %d" % bad)
	get_tree().quit(0 if bad == 0 else 1)

func economy() -> void:
	Game.p = Game.new_profile()
	Game.p.credits = 50000
	var c := 50000
	ok(Game.buy_part("spread", "front"), "buy spread")
	ok(Game.p.stash.size() == 1 and Game.p.stash[0].id == "pulse", "old gun goes to the stash")
	for i in 9: Game.upgrade("front")
	ok(int(Game.p.loadout.front.lvl) == Game.max_level("spread"), "upgrade to max")
	ok(Game.equip_from_stash(0, "front"), "swap back")
	Game.sell_stash(0)
	ok(int(Game.p.credits) == c, "full refund, got %d" % Game.p.credits)
	ok(not Game.unequip("front"), "front gun cannot be removed")
	ok(not Game.buy_part("spread", "rear"), "front gun does not fit the rear")
	Game.buy_part("spread", "front")
	var before := int(Game.p.credits)
	Game.upgrade("front"); Game.downgrade("front")
	ok(int(Game.p.credits) == before, "downgrade refunds")
	Game.p.credits = 10
	ok(not Game.upgrade("front"), "no credit, no upgrade")
	var g = Game.goods_here()
	ok(not g.is_empty(), "goods at the start")
	if not g.is_empty():
		Game.p.credits = 100000
		ok(Game.buy_good(g[0].id, 999) == Game.cargo_max(), "hold limits cargo")
		ok(Game.sell_good(g[0].id, 999) == Game.cargo_max() and Game.p.cargo.is_empty(), "sell all")
		ok(int(Game.p.credits) <= 100000 and int(Game.p.credits) > 99000, "same-day trade never earns, got %d" % Game.p.credits)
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
		ok(Game.buy_ship(s.id), "buy ship " + s.id)
		for sl in Game.SLOTS: ok(Game.has_slot(sl) or Game.p.loadout[sl] == null, "%s has a part in a missing slot %s" % [s.id, sl])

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
	for g in DB.all("goods"):
		for l in g.prices: ok(DB.has("locations", l), g.id + ": location " + l)
	for l in DB.all("locations"):
		for q in l.links: ok(DB.has("locations", q) and l.id in DB.item("locations", q).links, "link %s-%s" % [l.id, q])

## The whole story in order: everything unlocks, contracts can be made everywhere.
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
	for l in DB.all("locations"):
		var c := Game.contracts(l.id)
		ok(c.size() >= 2, "contracts at " + l.id)
		for m in c: ok(m.events.size() > 10, "contract content at " + l.id)
	ok(Contracts.make("ambush", "earth", 4, 0.3).events.size() > 5, "ambush")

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
	Game.give_part({"id": "vulcan", "lvl": 3, "clause": "lean", "found": true})
	Game.p.credits = 100000
	Game.equip_from_stash(0, "front")
	Game.upgrade("front")
	ok(not (Game.downgrade("front") and Game.downgrade("front")), "found level is not refundable")
	ok(int(Game.p.credits) == 100000, "found part upgrade refund")

# ---------- encounters, corporations, trade ----------
func _sample(region: String, rich := true) -> void:
	Game.p = Game.new_profile()
	Game.p.regions = ["earth", "moon", "mars", "ledger"]
	Game.p.ship = "mule"
	Game.p.ships = ["sparrow", "mule"]
	Game.p.loc = DB.all("locations").filter(func(l): return l.region == region)[0].id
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
	for l in DB.all("locations"): ok(DB.has("corps", l.get("corp", "")), l.id + ": owner")
	for q in DB.all("corps"): ok(DB.has("characters", q.who) and DB.item("corps", q.rival).rival == q.id, "corp " + q.id)
	for n in DB.all("news"):
		for g in n.goods: ok(DB.has("goods", g) and DB.all("locations").any(func(l): return Trade.hits(n, g, l.id) and DB.item("goods", g).prices.has(l.id)), "news %s moves nothing for %s" % [n.id, g])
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
			for q in DB.all("corps"): Corps.add(q.id, [60, -60][(run / 3) % 2])
		var last := false
		for h in 70:
			hops += 1
			var ns := Game.neighbours()
			Game.p.loc = ns.pick_random()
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
	ok(Encounters.passenger() == "" and Encounters.buffs().is_empty() and Corps.rep("grave") == 0 and Game.price("noodles") > 0, "old save")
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
	# corporations
	var c := {"id": "c_x", "kind": "patrol", "client": "grave", "danger": 3, "reward": 1000, "region": "earth"}
	Game.finish_mission(c, {"win": true, "money": 0, "kills": 1, "total": 1, "best_combo": 1})
	ok(Corps.rep("grave") == 8 and Corps.rep("wellness") == -4, "contract moves reputation")
	Corps.add("grave", 100)
	var before := int(Game.p.credits)
	Game.finish_mission(c, {"win": false, "money": 0, "kills": 1, "total": 1, "best_combo": 1})
	ok(int(Game.p.credits) == before, "loyalty coffin pays the repair bill")
	Game.p.credits = 100000
	Game.p.loc = "earth_yard"
	ok(Game.part_price("spread") < int(DB.part("spread").price), "friends pay less")
	Game.buy_part("spread", "front")
	Game.unequip("front")
	Game.p.stash.append(Game.p.loadout.front)
	Game.sell_stash(Game.p.stash.size() - 1)
	ok(int(Game.p.credits) == 100000, "discounted part refunds what was paid")
	loops()
	trade_rates()

## No money out of nothing: buying and selling at one station on one day never pays, whatever the mood, the news and the order of clicks.
func loops() -> void:
	var worst := -1e9
	for mood in [-100, -40, 0, 45, 100]:
		for l in DB.all("locations"):
			for news in ["", "up", "down"]:
				_sample(l.region)
				Game.p.loc = l.id
				Game.p.cargo = {}
				Game.p.flags.buffs = DB.all("buffs").map(func(b): return b.id)
				for q in DB.all("corps"): Corps.add(q.id, mood)
				for g in Game.goods_here():
					Game.p.flags.news_day = int(Game.p.day)
					Game.p.flags.news = []
					for n in DB.all("news"):
						if news != "" and Trade.hits(n, g.id, l.id) and (float(n.mul) > 1.0) == (news == "up"): Trade.start(n.id)
					Game.p.flags.depth = {l.id + "|" + g.id: [randf_range(-30.0, 30.0), int(Game.p.day)]}
					Game.p.credits = 1000000
					for i in 12:
						if randf() < 0.55: Game.buy_good(g.id, [1, 5, 999].pick_random())
						else: Game.sell_good(g.id, [1, 5, 999].pick_random())
					Game.sell_good(g.id, 999)
					var gain := int(Game.p.credits) - 1000000
					worst = maxf(worst, gain)
					ok(gain <= 0, "money loop: %s at %s, mood %d, news '%s': +%d" % [g.id, l.id, mood, news, gain])
	# parts: bought from friends, sold to enemies
	_sample("earth")
	Game.p.credits = 100000
	Game.p.loc = "earth_yard"
	Corps.add("grave", 100)
	Corps.add("parcel", -100)
	for i in 4:
		Game.p.loc = "earth_yard"
		Game.buy_part("spread", "front")
		Game.upgrade("front")
		Game.p.loc = "earth_port"
		Game.p.stash.append(Game.p.loadout.front)
		Game.p.loadout.front = null
		Game.sell_stash(Game.p.stash.size() - 1)
	ok(int(Game.p.credits) <= 100000, "part loop between stations: %d" % Game.p.credits)

## A perfect trader (knows every neighbour's prices) against a fighter's pay per minute. Fighter pay: contracts and story from tools/career.gd.
func trade_rates() -> void:
	const FIGHT := {"earth": [2900, 125], "moon": [5600, 135], "mars": [12500, 140], "ledger": [19500, 170]}    # pay, seconds in the air
	const SHIP := {"earth": "pickpocket", "moon": "mule", "mars": "mule", "ledger": "mule"}
	const PURSE := {"earth": 3000, "moon": 9000, "mars": 25000, "ledger": 40000}
	var order := ["earth", "moon", "mars", "ledger"]
	for reg in order:
		var profit := 0.0
		var secs := 0.0
		for run in 6:
			_sample(reg)
			Game.p.regions = order.slice(0, order.find(reg) + 1)
			Game.p.ship = SHIP[reg]
			Game.p.seed = run * 77
			Game.p.cargo = {}
			Game.p.credits = PURSE[reg]
			for hop in 30:
				for g in Game.p.cargo.keys():
					if DB.item("goods", g).prices.has(Game.p.loc): Game.sell_good(g, 999)
				var best := ""
				var bv := -1.0
				var basket := {}
				for n in Game.neighbours():
					var b := {}
					var v := 0.0
					var money := int(Game.p.credits)
					for u in Game.cargo_max() - Game.cargo_used():
						var bg := ""
						var bd := 1.0
						for g in Game.goods_here():
							if not g.prices.has(n): continue
							var k := int(b.get(g.id, 0))
							var cost := Game.price(g.id, "", -1, k)
							var m := Game.price(g.id, n, int(Game.p.day) + 1, -k - 1) * (1.0 - Trade.cut(n)) - cost
							if m > bd and cost <= money:
								bd = m
								bg = g.id
						if bg == "": break
						money -= Game.price(bg, "", -1, int(b.get(bg, 0)))
						b[bg] = int(b.get(bg, 0)) + 1
						v += bd
					if v > bv:
						bv = v
						best = n
						basket = b
				for g in basket: Game.buy_good(g, basket[g])
				var c0 := int(Game.p.credits)
				var amb := Game.travel(best)
				secs += 24.0                                             # sell, compare, buy, map, flight, landing
				if amb.is_empty(): secs += 0.37 * 14.0                    # an encounter to read
				else:
					secs += 72.0
					Game.p.credits = c0 + int(FIGHT[reg][0] * 0.3)
			for g in Game.p.cargo.keys(): Game.sell_good(g, 999)
			profit += int(Game.p.credits) - PURSE[reg]
		var trader := profit / secs * 60.0
		var fighter: float = FIGHT[reg][0] / (FIGHT[reg][1] + 45.0) * 60.0
		print("trade %-7s trader %6.0f/min  fighter %6.0f/min  ratio %.2f" % [reg, trader, fighter, trader / fighter])
		ok(trader < fighter * 1.3, "a trader out-earns a fighter in %s" % reg)

## Contracts: every kind, region, danger; riders; fees; the endless job; the Founder.
func jobs() -> void:
	Game.p = Game.new_profile()
	var kinds := Contracts.KINDS.keys()
	for r in DB.all("riders"):
		for k in ["name", "desc", "pay", "fx", "color"]: ok(r.has(k), "rider %s lacks %s" % [r.id, k])
		for n in r.get("not", []): ok(DB.has("riders", n), "rider %s excludes unknown %s" % [r.id, n])
	for reg in DB.all("regions"):
		for k in kinds:
			for d in range(1, 6):
				var m := Contracts.make(k, reg.id, d * 77, 0.5, d, 2, d == 3)
				ok(JSON.stringify(m) == JSON.stringify(Contracts.make(k, reg.id, d * 77, 0.5, d, 2, d == 3)), "%s is not repeatable" % m.id)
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
	# the endless job: nothing is lost, best shifts first
	ok(not Contracts.overtime_open(), "overtime opens after the first region")
	for m in Game.story("earth"): Game.p.done.append(m.id)
	ok(Contracts.specials(DB.item("locations", "earth_port")).size() == 1, "overtime on the board")
	Game.p.cargo = {"noodles": 2}
	for secs in [100.0, 300.0, 200.0]:
		var c := int(Game.p.credits)
		var o := Game.finish_mission(Contracts.overtime(), {"win": false, "money": 500, "kills": 50, "total": 80, "best_combo": 9, "time": secs, "shift": 2, "crates": {"noodles": 1}})
		ok(int(Game.p.credits) == c + 500 and Game.p.cargo.has("noodles") and o.grade == "O", "overtime keeps everything")
	ok(Game.p.flags.overtime.map(func(q): return int(q.time)) == [300, 200, 100] and int(Game.p.flags.overtime_best.runs) == 3, "overtime table")
	ok(int(Game.p.cargo.noodles) == 5, "overtime keeps crates")
	Game.p.regions = ["earth", "moon", "mars", "ledger"]
	var rng := RandomNumberGenerator.new()
	for n in 8:
		var s := Contracts.shift(n, rng, Contracts.strength())
		ok(s.events.size() > 15 and s.events.any(func(e): return e.has("boss")) and float(s.dmg) > 0.0, "shift %d" % n)
	# the Founder
	ok(Contracts.founder_state() == "hint", "founder is hinted at")
	Game.p.stats.contracts = 5
	Game.p.stats.best_combo = 100
	ok(Contracts.founder_state() == "open" and Contracts.specials(DB.item("locations", "moon_casino"))[0].kind == "founder", "founder opens")
	Game.finish_mission(Contracts.founder(), {"win": true, "money": 1, "kills": 5, "total": 5, "best_combo": 1, "time": 9.0, "hits": 1, "fee": 1.0, "cuts": []})
	ok(Contracts.founder_state() == "done", "founder beaten")
	for m in Game.story("ledger"): Game.p.done.append(m.id)
	ok(Contracts.founder_state() == "again", "bonus round after the finale")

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
