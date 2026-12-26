class_name People
## Who sits in the bar today. Data: data/people. The same seed, station and day give the same guests.
## {id, kind, who(character), weight, if{} (conditions of core/encounters.gd), stations[], wait(days before they come back, 5), say, ...}
## kind rumour: rumour(news|price|lane|rift|shop|any), ask + hint (button), tell (sentence before the fact), cost{}
##      fixer: job{kind, danger, bonus(fee factor), riders, part(pays in kind), name, text}   dealer: danger, price(share of the shop price), ask, tell
##      chat: acts[] = choices like in data/encounters; fx may also hold "tell": rumour kind   story: chapters[{say, acts}], one per meeting, in order
##      tender: what the bartender says: last{win, grade, kind, clean} must fit the last job, the most exact one wins; lines[] with {name}
## State in Game.p.flags: bar {station: {day, g: [[id, used]]}}, met {id: [day, chapter]}, last_job, drink_at.
const FACTS := ["news", "price", "lane", "rift", "shop"]

# ---------- today's guests ----------
## [{p: person, used: bool, i: index}]
static func guests(loc := "") -> Array:
	var l: String = loc if loc != "" else str(Game.p.loc)
	var f: Dictionary = Game.p.flags
	var day := int(Game.p.day)
	if not f.has("bar"): f.bar = {}
	for k in f.bar.keys():
		if int(f.bar[k].day) != day: f.bar.erase(k)
	if not f.bar.has(l): f.bar[l] = {"day": day, "g": _draw(l, day)}
	var out := []
	for i in f.bar[l].g.size():
		var g: Array = f.bar[l].g[i]
		if DB.has("people", g[0]): out.append({"p": DB.item("people", g[0]), "used": bool(g[1]), "i": i})
	return out

static func _rng(what: String, loc: String, day: int) -> RandomNumberGenerator:
	var r := RandomNumberGenerator.new()
	r.seed = hash("%s|%s|%d|%d" % [what, loc, day, int(Game.p.seed)])
	return r

static func _draw(loc: String, day: int) -> Array:
	var rng := _rng("bar", loc, day)
	var kinds := ["rumour"]
	if rng.randf() < 0.75: kinds.append(["fixer", "fixer", "dealer", "story", "story", "chat"][rng.randi() % 6])
	if rng.randf() < 0.5: kinds.append(["story", "chat", "chat", "fixer"][rng.randi() % 4])
	var out := []
	var faces := [DB.item("locations", loc).keeper.id]
	for k in kinds:
		var pool := DB.all("people").filter(func(p): return p.kind == k and not p.who in faces and comes(p, loc, day))
		if pool.is_empty(): continue
		var sum := 0.0
		for p in pool: sum += float(p.get("weight", 1.0))
		var x := rng.randf() * sum
		for p in pool:
			x -= float(p.get("weight", 1.0))
			if x <= 0.0 or p == pool[-1]:
				out.append([p.id, false])
				faces.append(p.who)
				break
	if out.size() > 1 and rng.randf() < 0.5: out.push_back(out.pop_front())
	return out

## May this person be here today?
static func comes(p: Dictionary, loc: String, day: int) -> bool:
	if p.has("stations") and not loc in p.stations: return false
	for l in Game.p.flags.get("bar", {}):                                   # nobody drinks in two places at once
		if l != loc and Game.p.flags.bar[l].g.any(func(g): return g[0] == p.id): return false
	var m: Array = Game.p.flags.get("met", {}).get(p.id, [])
	if not m.is_empty() and day - int(m[0]) < int(p.get("wait", 5)): return false
	if p.kind == "story" and chapter(p) >= p.chapters.size(): return false
	if p.get("rumour", "") == "rift" and Systems.rifts().is_empty() and rngless(p.id, day) % 3 > 0: return false
	return Encounters.meets(p.get("if", {}))

static func rngless(what: String, day: int) -> int: return absi(hash("%s%d%d" % [what, day, int(Game.p.seed)]))

static func chapter(p: Dictionary) -> int:
	var m: Array = Game.p.flags.get("met", {}).get(p.id, [])
	return int(m[1]) if m.size() > 1 else 0

static func say(p: Dictionary) -> String:
	return p.chapters[mini(chapter(p), p.chapters.size() - 1)].say if p.kind == "story" else p.say

# ---------- what they offer ----------
## Buttons for a guest, in the shape of an encounter choice; plus "job": mission, "part": {id...}, "price": credits.
static func acts(g: Dictionary, loc := "") -> Array:
	var p: Dictionary = g.p
	match str(p.kind):
		"rumour": return [{"t": p.ask, "hint": p.hint, "cost": p.get("cost", {}), "out": [{"text": p.tell, "fx": {"tell": p.rumour}}]}]
		"fixer":
			var m := job(p, loc)
			return [{"t": "TAKE THE JOB", "hint": "You fly at once", "job": m}]
		"dealer":
			var q := part(p, loc)
			return [{"t": p.ask, "hint": "Found parts cannot be bought twice", "part": q, "price": part_cost(p, q), "out": [{"text": p.tell}]}]
		"story": return p.chapters[mini(chapter(p), p.chapters.size() - 1)].acts
	return p.acts

## The fixer's contract: a normal one of this region with a better fee, or a part on top.
static func job(p: Dictionary, loc := "") -> Dictionary:
	var l: String = loc if loc != "" else str(Game.p.loc)
	var j: Dictionary = p.job
	var m := Contracts.make(j.kind, DB.item("locations", l).get("system", DB.item("locations", l).region), _rng("job" + str(p.id), l, int(Game.p.day)).randi() % 90000, Game.power(), int(j.danger), int(j.get("riders", 0)), j.get("part", false))
	m.id = "bar_" + str(m.id)
	m.name = j.name
	m.text = j.text
	m.reward = int(m.reward * float(j.get("bonus", 1.0)) / 10.0) * 10
	if j.kind == "courier":
		var n := Game.neighbours(l)
		m.deliver = n[_rng("to", l, int(Game.p.day)).randi() % n.size()]
	m.client = Corps.client_for(m)
	return m

static func part(p: Dictionary, loc := "") -> Dictionary:
	var l: String = loc if loc != "" else str(Game.p.loc)
	return Contracts.roll_part(_rng("part" + str(p.id), l, int(Game.p.day)), DB.item("locations", l).region, int(p.get("danger", 2)))

## A share of what the shop would want for it; always more than its scrap value.
static func part_cost(p: Dictionary, q: Dictionary) -> int:
	var v := float(DB.part(q.id).price)
	for l in range(1, int(q.lvl)): v += Game.upgrade_cost(q.id, l) * 0.5
	return int(v * maxf(0.5, float(p.get("price", 0.7))) / 10.0) * 10

## Why a button cannot be pressed, or "".
static func blocked(a: Dictionary) -> String:
	if int(a.get("price", 0)) > int(Game.p.credits): return "Not enough credits"
	return Encounters.blocked(a)

## Does it. Returns {text, who, chips, fight, job}: job = a mission to start now. pick_out >= 0 forces an outcome (tests).
static func act(g: Dictionary, i: int, pick_out := -1) -> Dictionary:
	var a: Dictionary = acts(g)[i]
	var p: Dictionary = g.p
	var seed_of := rngless(p.id, int(Game.p.day))
	_done(g)
	if a.has("job"):
		Game.save()
		return {"text": "", "who": p.who, "chips": [], "fight": {}, "job": a.job}
	var chips := []
	if a.has("part"):
		Game.pay(-int(a.price), DB.part(a.part.id).name)
		Game.give_part(a.part)
		chips = [["Paid " + Ui.cr(int(a.price)), -1], [Arms.title(a.part), 1]]
	var k: Dictionary = a.get("cost", {})
	if k.has("cr"):
		Encounters.apply({"cr": -float(k.cr)}, chips)
		Game.receipt.emit(-Encounters.money(k.cr), str(a.t).to_lower())
	for q in k.get("goods", {}): Encounters.apply({"goods": {q: -int(k.goods[q])}}, chips)
	var o: Dictionary = a.out[pick_out] if pick_out >= 0 else Encounters._roll(a.out)
	var fx: Dictionary = o.get("fx", {}).duplicate()
	var text: String = o.text
	if fx.has("tell"):
		text += "\n" + fact(fx.tell, seed_of, chips)
		fx.erase("tell")
	var fight := Encounters.apply(fx, chips)
	Game.changed.emit()
	Game.save()
	return {"text": text, "who": p.who, "chips": chips, "fight": fight, "job": {}}

static func _done(g: Dictionary) -> void:
	var f: Dictionary = Game.p.flags
	if not f.has("met"): f.met = {}
	f.met[g.p.id] = [int(Game.p.day), chapter(g.p) + 1]
	g.used = true
	var b: Dictionary = f.get("bar", {}).get(Game.p.loc, {})
	if not b.is_empty() and int(g.i) < b.g.size(): b.g[g.i][1] = true

# ---------- rumours: always true ----------
## One fact, told in a sentence; notes prices, opens lanes, books news. Falls back to a price.
static func fact(kind: String, sd: int, chips: Array) -> String:
	var order := FACTS.duplicate()
	if kind == "any":
		for i in sd % FACTS.size(): order.push_back(order.pop_front())
	else:
		order.erase(kind)
		order.push_front(kind)
	for k in order:
		var s: String = {"news": _news, "price": _price, "lane": _lane, "rift": _rift, "shop": _shop}[k].call(sd, chips)
		if s != "": return s
	return "Nothing happened anywhere. He seems disappointed as well."

## The next news event, found by running the days ahead; booked, so that it really comes.
static func coming() -> Dictionary:
	Trade.news()
	var f: Dictionary = Game.p.flags
	var keep: Array = f.news.duplicate(true)
	var out := {}
	var day := int(Game.p.day)
	for d in range(day + 1, day + 6):
		var had: Array = f.news.map(func(n): return n.id + str(n.until))
		Trade._roll(f, d)
		var fresh: Array = f.news.filter(func(n): return not n.id + str(n.until) in had)
		if not fresh.is_empty():
			out = {"e": DB.item("news", fresh[0].id), "id": fresh[0].id, "day": d}
			break
	f.news = keep
	return out

static func _news(_sd: int, chips: Array) -> String:
	var n := coming()
	if n.is_empty(): return ""
	Game.p.flags.news_next = [n.id, n.day]
	var left: int = n.day - int(Game.p.day)
	var up: bool = float(n.e.mul) > 1.0
	chips.append(["%s: %s in %d day%s" % [UiCorp.goods_of({"goods": n.e.goods}), "dearer" if up else "cheaper", left, "" if left == 1 else "s"], 0])
	return "\"%s\" In print %s. %s will cost %s%s." % [str(n.e.head).capitalize() + ".", "tomorrow" if left == 1 else "in %d days" % left, UiCorp.goods_of(n.e), "more" if up else "less", ", by about %d%%" % absi(int(round((float(n.e.mul) - 1.0) * 100.0)))]

static func _price(sd: int, chips: Array) -> String:
	var here: String = Game.p.loc
	var all := []
	for l in DB.all("locations"):
		if l.id == here or not Systems.loc_open(l.id): continue
		var d := maxi(1, Systems.days_total(here, l.id))
		if d > 2: continue
		for g in Game.goods_here(here):
			if not g.prices.has(l.id): continue
			var now := Game.price(g.id)
			var then := Game.price(g.id, l.id, int(Game.p.day) + d)
			if then > now * 1.1: all.append([float(then - now), g, l.id, now, then])
	if all.is_empty(): return ""
	all.sort_custom(func(a, b): return a[0] > b[0])
	var x: Array = all[sd % mini(3, all.size())]
	if not Game.p.flags.has("prices"): Game.p.flags.prices = {}
	var m := {}
	for g in Game.goods_here(x[2]): m[g.id] = [Game.price(g.id, x[2]), int(Game.p.day)]
	Game.p.flags.prices[x[2]] = m
	chips.append(["Prices of %s noted" % str(DB.item("locations", x[2]).name).capitalize(), 1])
	return "%s costs %d here and about %d at %s when you get there." % [x[1].name, x[3], x[4], str(DB.item("locations", x[2]).name).capitalize()]

static func _lane(sd: int, chips: Array) -> String:
	var a := Systems.hidden(Systems.of(), "rumour")
	if a.is_empty(): a = Systems.hidden(Systems.of(), "rumour", false)
	if a.is_empty(): return ""
	var l: Dictionary = a[sd % a.size()]
	Systems.reveal(l.id)
	chips.append(["New lane: %s to %s" % [str(Systems.info(l.a).name).capitalize(), str(Systems.info(l.b).name).capitalize()], 1])
	return "There is a jump lane that is not on your map. It runs from %s to %s. It is on your map now." % [str(Systems.info(l.a).name).capitalize(), str(Systems.info(l.b).name).capitalize()]

static func _rift(sd: int, chips: Array) -> String:
	var a := Systems.rifts().filter(func(r): return Systems.reach().has(r.system))
	if a.is_empty(): return ""
	var r: Dictionary = a[sd % a.size()]
	chips.append(["Black hole: %s" % str(Systems.info(r.system).name).capitalize(), 0])
	return "There is a black hole called %s near %s. It closes in %d day%s." % [str(r.name).capitalize(), str(Systems.info(r.system).name).capitalize(), int(r.days_left), "" if int(r.days_left) == 1 else "s"]

static func _shop(sd: int, chips: Array) -> String:
	var a := (DB.all("weapons") + DB.all("gear")).filter(func(w): return w.has("only_at") and w.only_at[0] != Game.p.loc and Systems.loc_open(w.only_at[0]))
	if a.is_empty(): return ""
	var w: Dictionary = a[sd % a.size()]
	chips.append(["%s: %s" % [w.name, Ui.cr(int(w.price))], 0])
	return "There is one place that sells the %s: %s, for about %s." % [w.name, str(DB.item("locations", w.only_at[0]).name).capitalize(), Ui.cr(int(w.price))]

# ---------- the bartender ----------
static func tender(loc := "") -> String:
	return DB.item("locations", loc if loc != "" else Game.p.loc).get("bar", {}).get("tender", "gerald")

## His comment on your last job; the most exact entry wins, the same one all day.
static func comment(loc := "") -> String:
	var j: Dictionary = Game.p.flags.get("last_job", {})
	if not j.is_empty() and int(Game.p.day) - int(j.day) > 3: j = {}
	var who := tender(loc)
	var top := -1
	var pool := []
	for p in DB.all("people"):
		if p.kind != "tender" or p.get("tender", "gerald") != who: continue
		var fits := true
		for k in p.last:
			var v = int(j.get("hits", 1)) == 0 if k == "clean" else j.get(k)
			fits = fits and not j.is_empty() and v == p.last[k]
		if not fits or p.last.size() < top - (1 if top > 1 else 0): continue
		top = maxi(top, p.last.size())
		pool.append(p)
	pool = pool.filter(func(p): return p.last.size() >= maxi(top - 1, mini(top, 1)))
	var lines := []
	for p in pool: lines.append_array(p.lines)
	if lines.is_empty(): return "What will it be?"
	return str(lines[rngless(who + str(j.get("name", "")), int(Game.p.day)) % lines.size()]).replace("{name}", str(j.get("name", "")).capitalize())

static func drink(loc := "") -> Dictionary: return DB.item("locations", loc if loc != "" else Game.p.loc).bar.drink

## "" when you may have one. Only one drink that does anything per job: house rule in every bar.
static func drink_blocked(loc := "") -> String:
	var d := drink(loc)
	if int(Game.p.credits) < Encounters.money(d.cr): return "Not enough credits"
	if d.has("buff") and (d.buff in Encounters.buffs() or int(Game.p.flags.get("drink_at", -1)) == int(Game.p.stats.missions)): return "One per job. House rule."
	return ""

static func buy_drink() -> Array:
	var chips := []
	if drink_blocked() != "": return chips
	var d := drink()
	Encounters.apply({"cr": -float(d.cr)}, chips)
	Game.receipt.emit(-Encounters.money(d.cr), "a drink")
	if d.has("buff"):
		Encounters.apply({"buff": [d.buff]}, chips)
		Game.p.flags.drink_at = int(Game.p.stats.missions)
	Game.changed.emit()
	Game.save()
	return chips

# ---------- charts: hidden lanes for sale next to them ----------
static func charts() -> Array: return Systems.hidden(Systems.of(), "chart")

static func buy_chart(l: Dictionary) -> bool:
	if Systems.found(l) or int(Game.p.credits) < int(l.open.chart): return false
	Game.pay(-int(l.open.chart), "a secret map")
	Systems.reveal(l.id)
	Game.save()
	return true
