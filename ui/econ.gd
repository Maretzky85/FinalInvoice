class_name UiEcon
extends RefCounted
## Numbers the menus show: energy budget, comparisons, price memory, what to tempt the player with.

## Everything the current (or a changed) loadout does. swap = {slot: part or null}.
static func budget(swap := {}, ship_id := "") -> Dictionary:
	var ship: Dictionary = DB.item("ships", ship_id if ship_id != "" else Game.p.ship)
	var out := {"power": 0.0, "draw": 0.0, "dps": 0.0, "store": 0.0}
	for sl in Game.SLOTS:
		var it = swap[sl] if swap.has(sl) else Game.p.loadout[sl]
		if it == null or sl in ship.get("no_slots", []): continue
		if sl == "generator":
			var g := Arms.stats(it.id, int(it.lvl))
			out.power = float(g.get("power", 0)) * float(ship.get("energy", 1.0))
			out.store = float(g.get("store", 0))
		elif sl in ["front", "rear", "left", "right"]:
			var k := float(ship.get("fire", 1.0))
			if ship.get("perk", "") == "drone_boost" and sl in ["left", "right"]: k *= 1.4
			out.dps += Arms.dps(it.id, int(it.lvl)) * k
			out.draw += Arms.drain(it.id, int(it.lvl)) * k
	return out

## Stats worth comparing: [label, value, better_up]
static func stats(id: String, lvl: int) -> Array:
	var s := Arms.stats(id, lvl)
	match str(s.slot):
		"shield": return [["CAPACITY", float(s.cap), true], ["RECHARGE", float(s.regen), true], ["WAIT AFTER HIT", float(s.delay), false]]
		"generator": return [["POWER", float(s.power), true], ["BATTERY", float(s.store), true]]
		"special":
			var m := 0.0
			for sh in s.get("shots", [[0, 0, 1]]): m += float(sh[2]) if sh.size() > 2 else 1.0
			var hit := float(s.dmg) * m
			if s.kind in ["beam", "orbit"] or s.has("gravity"): hit = float(s.dmg) * float(s.rate) * float(s.get("life", 1.0))
			return [["DAMAGE PER USE", hit, true], ["USES PER JOB", float(s.get("ammo", 1)), true], ["COOLDOWN", float(s.get("cooldown", 3)), false]]
	return [["DAMAGE / S", Arms.dps(id, lvl), true], ["ENERGY / S", Arms.drain(id, lvl), false], ["SHOTS / S", float(s.rate), true]]

## Short traits of a weapon, for the detail panel.
static func traits(id: String, lvl: int) -> String:
	var s := Arms.stats(id, lvl)
	var a := PackedStringArray()
	if s.has("kind"): a.append({"bullet": "Projectile", "homing": "Homing", "beam": "Beam", "lightning": "Chain lightning", "wave": "Wave", "mine": "Mines", "orbit": "Orbiting blade", "bomb": "Bomb"}.get(s.kind, str(s.kind).capitalize()))
	if int(s.get("pierce", 0)) > 0 and s.kind != "lightning": a.append("pierces %d" % int(s.pierce) if int(s.pierce) < 20 else "pierces everything")
	elif s.get("kind", "") == "lightning": a.append("%d jumps" % int(s.get("pierce", 0)))
	if float(s.get("splash", 0)) >= 30.0: a.append("hits the whole screen")
	elif float(s.get("splash", 0)) > 0.0: a.append("explodes")
	if s.has("bounce"): a.append("bounces")
	if s.has("split"): a.append("splits into %d" % int(s.split))
	if s.get("return", false): a.append("comes back")
	if s.get("block", false): a.append("eats bullets")
	if s.has("stun"): a.append("stuns %s s" % Ui.dec(float(s.stun)))
	if s.get("unique", false): a.append("ONE OF A KIND")
	return ", ".join(a)

## Cheapest wish: [name, cost, slot] just above the player's credits; and how many upgrades are affordable now.
static func temptation() -> Dictionary:
	var money := int(Game.p.credits)
	var best := {}
	var can := 0
	var cands := []
	for sl in Game.SLOTS:
		if not Game.has_slot(sl): continue
		var it = Game.p.loadout[sl]
		if it != null and int(it.lvl) < Game.max_level(it.id):
			cands.append([Game.upgrade_cost(it.id, int(it.lvl)), "%s level %d" % [DB.part(it.id).name, int(it.lvl) + 1], sl, true])
		for w in Game.stock(sl):
			if (it == null or int(w.price) > int(DB.part(it.id).price)) and not (sl == "right" and Game.p.loadout.left == null): cands.append([int(w.price), w.name, sl, false])
	for s in Game.ship_stock():
		if not s.id in Game.p.ships: cands.append([int(s.price), s.name, "ship", false])
	for c in cands:
		if c[0] <= money: can += 1 if c[3] else 0
		elif best.is_empty() or c[0] < best.cost: best = {"cost": c[0], "name": c[1], "slot": c[2], "short": c[0] - money}
	return {"next": best, "can": can}

# ---------- price memory: Game.p.flags.prices[loc][good] = [price, day] ----------
static func memory() -> Dictionary:
	if not Game.p.flags.has("prices"): Game.p.flags.prices = {}
	return Game.p.flags.prices

static func remember_here() -> void:
	var m := {}
	for g in Game.goods_here(): m[g.id] = [Game.price(g.id), int(Game.p.day)]
	memory()[Game.p.loc] = m

## Known prices of a good at other stations: [[loc id, price, day], ...], best first.
static func known(good: String) -> Array:
	var out := []
	var mem := memory()
	for l in mem:
		if l != Game.p.loc and mem[l].has(good) and DB.has("locations", l): out.append([l, int(mem[l][good][0]), int(mem[l][good][1])])
	out.sort_custom(func(a, b): return a[1] > b[1])
	return out

static func average(good: String) -> int:
	var k := known(good)
	if k.is_empty(): return 0
	var s := 0
	for x in k: s += x[1]
	return s / k.size()

## Gossip about a place not visited yet; the same all day.
static func rumour(loc: String) -> String:
	var gs := Game.goods_here(loc)
	if gs.is_empty(): return ""
	var h := hash("%s%d%d" % [loc, int(Game.p.day) / 3, int(Game.p.seed)])
	var g: Dictionary = gs[h % gs.size()]
	return "Rumour has it %s goes for about %d here." % [g.name, int(round(float(g.prices[loc]) / 10.0)) * 10]

static func story_target() -> Dictionary:
	for r in DB.all("regions"):
		if r.id in Game.p.regions:
			var m := Game.next_story(r.id)
			if not m.is_empty(): return m
	return {}
