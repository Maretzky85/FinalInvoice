class_name Encounters
## Things that happen between stations. Data: data/encounters (situations), data/passengers, data/buffs.
## {id, name, art{model, sign, bg}, text(what you see), who + say(speaker), once, weight, rest(hops before it may repeat), if{}, choices[]}
## if: regions[], credits_min(units), cargo_min, illegal(bool), good, room, rep{company: min}, rep_max{company: max}, flag, no_flag, passenger, pass_hops, missions_min, deaths_min, done, not_done
## choice: {t(label), hint, cost{cr(units), any(units of cargo), goods{id: n}}, if{}, out[{w, text, who, fx{}}]}
## fx: cr(units), goods{id: n}, lose(share of the cargo), lose_illegal, part(tier above the region's), rep{company: n}, buff[ids], news(id: a headline, core/news.gd), flag[names], unflag[names],
##     passenger(id or ""), days, intel(one true rumour, core/people.gd), fight{pay(units), hp, name, text, win{fx}}
## Goods a choice costs come out of the hold; what is missing is bought on the spot at its fixed price, so an empty hold closes no door.
## A money unit (cr) is worth unit(region): the same joke costs more on Mars.
const CHANCE := 0.6          ## per hop, never twice in a row: about 4 hops in 10

static func unit(region := "") -> int:
	return Region.of(region if region != "" else DB.item("stations", Game.p.station).region).unit

static func money(units: float) -> int:
	return int(round(units * unit() / 10.0)) * 10

static func flag(n: String) -> bool: return Game.p.flags.get("enc_flags", {}).has(n)

# ---------- choosing ----------
## Called after each hop without an ambush: an encounter id, or "".
static func pick() -> String:
	var f: Dictionary = Game.p.flags
	f.hops = int(f.get("hops", 0)) + 1
	if passenger() != "": f.pass_hops = int(f.get("pass_hops", 0)) + 1
	if int(f.hops) < 3 or int(Game.p.stats.missions) < 1: return ""
	if int(f.get("enc_last", -9)) >= int(f.hops) - 1 or randf() > CHANCE: return ""
	return draw()

static func draw() -> String:
	var pool := []
	var sum := 0.0
	for e in DB.all("encounters"):
		if not ready(e): continue
		pool.append(e)
		sum += float(e.get("weight", 1.0))
	var x := randf() * sum
	for e in pool:
		x -= float(e.get("weight", 1.0))
		if x <= 0.0: return e.id
	return ""

static func ready(e: Dictionary) -> bool:
	var seen: Dictionary = Game.p.flags.get("enc_seen", {})
	if seen.has(e.id):
		if e.get("once", false): return false
		if int(Game.p.flags.get("hops", 0)) - int(seen[e.id]) < int(e.get("rest", 12)): return false
	return meets(e.get("if", {}))

static func meets(c: Dictionary) -> bool: return missing(c) == ""

## "" when the conditions hold, else a short reason for the player.
static func missing(c: Dictionary) -> String:
	for k in c:
		var v = c[k]
		match k:
			"regions":
				if not DB.item("stations", Game.p.station).region in v: return "Not here"
			"credits_min":
				if int(Game.p.credits) < money(v): return "Not enough credits"
			"cargo_min":
				if Game.cargo_used() < int(v): return "Needs cargo"
			"room":
				if Cargo.room() < int(v): return "The hold is full"
			"illegal":
				if illegal() != bool(v): return "Needs contraband" if v else "Not with contraband aboard"
			"good":
				if not Game.p.cargo.has(v): return "Needs %s" % DB.item("goods", v).name
			"rep":
				for q in v:
					if Companies.rep(q) < int(v[q]): return "%s does not trust you" % str(DB.item("companies", q).short).capitalize()
			"rep_max":
				for q in v:
					if Companies.rep(q) > int(v[q]): return "%s likes you too much" % str(DB.item("companies", q).short).capitalize()
			"flag":
				if not flag(v): return "Not yet"
			"done":                    # a story mission is behind you
				if not v in Game.p.done: return "Not yet"
			"not_done":
				if v in Game.p.done: return "Too late"
			"no_flag":
				if flag(v): return "Already done"
			"passenger":
				if passenger() != v: return "No such passenger" if v != "" else "The spare seat is taken"
			"pass_hops":
				if int(Game.p.flags.get("pass_hops", 0)) < int(v): return "Too early"
			"missions_min":
				if int(Game.p.stats.missions) < int(v): return "Too early"
			"deaths_min":
				if int(Game.p.stats.deaths) < int(v): return "You have not died enough"
			"done":
				if not v in Game.p.done: return "Too early"
			"not_done":
				if v in Game.p.done: return "Too late"
			_: push_error("Encounters: unknown condition " + str(k))
	return ""

static func illegal() -> bool: return not Cargo.illegal().is_empty()

## Why a choice cannot be taken, or "".
static func blocked(c: Dictionary) -> String:
	var why := missing(c.get("if", {}))
	if why != "": return why
	var k: Dictionary = c.get("cost", {})
	return "Not enough credits" if int(Game.p.credits) < money(k.get("cr", 0)) + extra(k) else ""

## Credits for the goods of a cost that are not aboard.
const ANY := 50              ## for a unit of just anything
static func extra(k: Dictionary) -> int:
	var v := maxi(0, int(k.get("any", 0)) - Game.cargo_used()) * ANY
	for g in k.get("goods", {}): v += maxi(0, int(k.goods[g]) - Cargo.have(g)) * int(DB.item("goods", g).base)
	return v

## Pays the goods of a cost, from the hold as far as they are there.
static func hand_over(k: Dictionary, chips: Array) -> void:
	var v := extra(k)
	if v > 0:
		Game.book(-v, "goods for others")
		chips.append(["Paid " + Ui.cr(v), -1])
	if k.has("any"): _take(int(k.any), chips)
	for g in k.get("goods", {}):
		var n := Cargo.remove(g, int(k.goods[g]))
		if n > 0: chips.append(["-%d %s" % [n, DB.item("goods", g).name], -1])

## Look of a cost on a button: a price tag for plain credits, text when goods are part of it.
static func cost_look(c: Dictionary) -> Dictionary:
	var k: Dictionary = c.get("cost", {})
	if extra(k) > 0: return {"price": -money(k.get("cr", 0)) - extra(k)}
	if k.size() == 1 and k.has("cr") and money(k.cr) > 0: return {"price": -money(k.cr)}
	return {"right": cost_text(c), "right_col": Ui.RED}

static func cost_text(c: Dictionary) -> String:
	var k: Dictionary = c.get("cost", {})
	var a := PackedStringArray()
	if k.has("cr"): a.append(Ui.cr(money(k.cr)))
	if k.has("any"): a.append("%d cargo" % int(k.any))
	for g in k.get("goods", {}): a.append("%d %s" % [int(k.goods[g]), str(DB.item("goods", g).name).get_slice(" ", str(DB.item("goods", g).name).get_slice_count(" ") - 1)])
	return ", ".join(a)

# ---------- consequences ----------
## Takes choice i. Returns {text, who, chips: [[text, good/bad/neutral 1/-1/0]], fight: mission or {}}. pick_out >= 0 forces an outcome (tests).
static func choose(e: Dictionary, i: int, pick_out := -1) -> Dictionary:
	var c: Dictionary = e.choices[i]
	var f: Dictionary = Game.p.flags
	f.enc_last = int(f.get("hops", 0))
	if not f.has("enc_seen"): f.enc_seen = {}
	f.enc_seen[e.id] = int(f.get("hops", 0))
	var chips := []
	var k: Dictionary = c.get("cost", {})
	if k.has("cr"):
		apply({"cr": -float(k.cr)}, chips)
		Game.receipt.emit(-money(k.cr), str(c.t).to_lower())
	hand_over(k, chips)
	var o: Dictionary = c.out[pick_out] if pick_out >= 0 else _roll(c.out)
	var fight := apply(o.get("fx", {}), chips)
	Game.changed.emit()
	Game.save()
	return {"text": o.text, "who": o.get("who", e.get("who", "")), "chips": chips, "fight": fight}

static func _roll(outs: Array) -> Dictionary:
	var sum := 0.0
	for o in outs: sum += float(o.get("w", 1.0))
	var x := randf() * sum
	for o in outs:
		x -= float(o.get("w", 1.0))
		if x <= 0.0: return o
	return outs[-1]

## Removes n units, cheapest goods first.
static func _take(n: int, chips: Array) -> void:
	var gs: Array = Game.p.cargo.keys()
	gs.sort_custom(func(a, b): return DB.item("goods", a).base < DB.item("goods", b).base)
	for g in gs:
		var m := Cargo.remove(g, n)
		if m <= 0: continue
		n -= m
		chips.append(["-%d %s" % [m, DB.item("goods", g).name], -1])

static func apply(fx: Dictionary, chips: Array) -> Dictionary:
	var f: Dictionary = Game.p.flags
	var fight := {}
	for k in fx:
		var v = fx[k]
		match k:
			"cr":
				var n := maxi(money(v), -int(Game.p.credits))
				Game.book(n, "")
				if n != 0: chips.append([("Received " if n > 0 else "Paid ") + Ui.cr(n), signi(n)])
			"goods":
				for g in v:
					var n := Cargo.add(g, int(v[g])) if int(v[g]) > 0 else -Cargo.remove(g, -int(v[g]))
					if n != 0: chips.append(["%s%d %s" % ["+" if n > 0 else "", n, DB.item("goods", g).name], signi(n)])
					elif int(v[g]) > 0: chips.append(["No room for %s" % DB.item("goods", g).name, 0])
			"lose": _take(ceili(Game.cargo_used() * float(v)), chips)
			"lose_illegal":
				for g in Cargo.illegal(): chips.append(["-%d %s" % [Cargo.remove(g, Cargo.have(g)), DB.item("goods", g).name], -1])
			"part":
				var tier: float = clampf(1.0 + Region.ORDER.find(DB.item("stations", Game.p.station).region) + float(v), 1.0, 4.0)
				var q := Arms.roll(tier)
				Loadout.give_part(q)
				chips.append([Arms.title(q), 1])
			"rep":
				for q in v:
					var n := Companies.add(q, int(v[q]))
					if n != 0: chips.append(["%s %s%d" % [DB.item("companies", q).short, "+" if n > 0 else "", n], signi(n)])
			"buff":
				if not f.has("buffs"): f.buffs = []
				for b in v:
					if not b in f.buffs: f.buffs.append(b)
					chips.append(["Next mission: %s" % DB.item("buffs", b).name, 1 if DB.item("buffs", b).good else -1])
			"news":
				News.start(v)
				chips.append(["News: %s" % str(DB.item("news", v).head).capitalize(), 0])
			"flag", "unflag":
				if not f.has("enc_flags"): f.enc_flags = {}
				for q in v:
					if k == "flag": f.enc_flags[q] = int(f.get("hops", 0))
					else: f.enc_flags.erase(q)
			"passenger":
				f.passenger = v
				f.pass_hops = 0
				chips.append(["%s comes aboard" % DB.item("passengers", v).name if v != "" else "The seat is free again", 0])
			"days":
				Game.p.day = int(Game.p.day) + int(v)
				chips.append(["%d day%s lost" % [int(v), "" if int(v) == 1 else "s"], -1])
			"intel":
				People.fact("any", People.rngless("intel", int(Game.p.day) + int(f.get("hops", 0))), chips)
			"fight":
				fight = Jobs.make("ambush", DB.item("stations", Game.p.station).get("system", DB.item("stations", Game.p.station).region), int(Game.p.day) + int(f.get("hops", 0)) * 7, Pilot.power())
				for q in ["name", "text"]:
					if v.has(q): fight[q] = v[q]
				fight.reward = money(v.get("pay", 0))
				if v.has("win"): fight.enc_win = v.win
				for ev in fight.events:
					if ev.has("hp"): ev.hp = float(ev.hp) * float(v.get("hp", 1.0))
			_: push_error("Encounters: unknown effect " + str(k))
	return fight

# ---------- into the next mission ----------
static func passenger() -> String: return Game.p.get("flags", {}).get("passenger", "")
static func buffs() -> Array: return Game.p.get("flags", {}).get("buffs", [])

## Called by Game.start_mission: uses up the waiting buffs and lets the passenger talk. Ambushes do not use buffs.
static func prepare(def: Dictionary) -> Dictionary:
	var fight: bool = Flight.of(def).type == Flight.Type.AMBUSH
	if passenger() == "" and (buffs().is_empty() or fight): return def
	def = def.duplicate()
	var ev: Array = def.get("events", []).duplicate()
	if ev.is_empty(): return def
	var end := float(ev[-1].t)
	if not fight:
		def.buffs = buffs().duplicate()
		Game.p.flags.buffs = []
		if "kit" in def.buffs: for u in [0.35, 0.7]: ev.append({"t": end * u, "drop": "repair", "x": 0})
	if DB.has("passengers", passenger()):
		var q := DB.item("passengers", passenger())
		var said: Array = q.lines.duplicate()
		said.shuffle()
		for i in 1 if fight else 2: ev.append({"t": end * (0.22 + 0.4 * i) + randf() * 4.0, "say": said[i], "who": q.who})
	ev.sort_custom(func(a, b): return float(a.t) < float(b.t))
	def.events = ev
	return def

## Called at the end of Player.setup.
static func boost(pl: Player) -> void:
	if Game.p.is_empty(): return
	var b: Array = pl.m.def.get("buffs", [])
	if Companies.perk("wellness"): pl.overtime = 50.0
	if "tonic" in b: pl.overtime = maxf(pl.overtime, 60.0)
	if "plating" in b: pl.hull_max *= 1.35
	if "dented" in b: pl.hull_max *= 0.8
	pl.hull = pl.hull_max
	if "leak" in b: pl.power *= 0.8
	if "overcharge" in b and not pl.sh.is_empty():
		pl.sh = pl.sh.duplicate()
		pl.sh.cap = float(pl.sh.cap) * 1.5
		pl.shield = pl.sh.cap
	if "coffee" in b:
		pl.ship = pl.ship.duplicate()
		pl.ship.fire = float(pl.ship.get("fire", 1.0)) * 1.15

## Called by Settlement: the prize of a fight you picked.
static func settle(def: Dictionary, r: Dictionary) -> void:
	if not r.win or not def.has("enc_win"): return
	var fx: Dictionary = def.enc_win.duplicate()
	if fx.has("part"):
		var n: int = Game.p.stash.size()
		apply({"part": fx.part}, [])
		if Game.p.stash.size() > n: r.loot.append(Game.p.stash[-1])
		fx.erase("part")
	apply(fx, [])
