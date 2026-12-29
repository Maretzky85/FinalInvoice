extends Node
## Profile, economy, save files and screen flow. No rendering here: every rule is a plain function so tools can test it.

const SCREENS := {
	"title": "res://ui/title.gd",
	"map": "res://ui/starmap.gd",
	"base": "res://ui/base.gd",
	"brief": "res://ui/briefing.gd",
	"mission": "res://play/mission.gd",
	"results": "res://ui/results.gd",
	"encounter": "res://ui/encounter.gd",
	"tale": "res://ui/tale.gd",
	"loot": "res://ui/loot.gd",
}
const SLOTS := ["front", "front2", "rear", "left", "right", "missile", "special", "shield", "generator"]
const MAX_LEVEL := 7
const DIFF := {
	"easy": {"name": "UNPAID INTERN", "hp": 0.88, "dmg": 0.65, "pay": 0.9, "fire": 0.8},
	"normal": {"name": "FREELANCER", "hp": 1.34, "dmg": 1.32, "pay": 1.0, "fire": 1.0},
	"hard": {"name": "SENIOR PARTNER", "hp": 1.7, "dmg": 1.6, "pay": 1.25, "fire": 1.25},
}

signal changed              ## profile changed (credits, loadout, cargo...)
signal receipt(n: int, what: String)      ## money moved: how much and what for. Shown by ui/receipt.gd
var host: Node
var screen: Node
var photo: Texture2D         ## the best wreck of the last flight, for the invoice
var args := {}              ## arguments given to the current screen
var p := {}                 ## the profile, see new_profile()
var slot := 0
var settings := {"music": 0.7, "sfx": 0.8, "voice": 0.0, "shake": 1.0, "autofire": false, "rumble": true, "fullscreen": true, "quality": "auto", "fps": false, "band": "mixed", "hud": "large", "dolores": "explains", "pad_map": true}

func _enter_tree() -> void:
	var s = _read("user://settings.json")
	if s is Dictionary: settings.merge(s, true)

# ---------- screens ----------
func goto(name: String, a := {}) -> void:
	if screen is Mission and screen.school: screen.school.restore()          # before the next screen looks at the pilot
	args = a
	get_tree().paused = false
	Engine.time_scale = 1.0
	if screen: screen.queue_free()
	screen = load(SCREENS[name]).new()
	screen.name = "Screen"
	host.add_child(screen)

# ---------- profile ----------
func new_profile(difficulty := "normal") -> Dictionary:
	return {
		"version": 1, "difficulty": difficulty, "credits": 1000, "day": 1, "seed": randi() % 1000000,
		"loc": "earth_port", "ship": "sparrow", "ships": ["sparrow"],
		"loadout": {"front": {"id": "pulse", "lvl": 1}, "front2": null, "rear": null, "left": null, "right": null, "missile": {"id": "ms_dumb", "lvl": 1}, "special": null,
			"shield": {"id": "shield_1", "lvl": 1}, "generator": {"id": "gen_1", "lvl": 1}},
		"stash": [],         # spare parts: [{id, lvl}]
		"cargo": {},         # good id -> quantity
		"done": [],          # finished story mission ids
		"regions": ["earth"],# unlocked regions
		"streak": {},        # streak level -> chosen bonus id (core/streak.gd)
		"flags": {},         # free for new systems (factions, reputation...)
		"stats": {"kills": 0, "missions": 0, "deaths": 0, "earned": 0, "best_combo": 0, "bosses": 0},
	}

## Years signed after the first one: 0 = first playthrough.
func year() -> int: return int(p.get("flags", {}).get("year", 0)) if not p.is_empty() else 0

## New Game+: the story starts over; ships, parts, money and friends stay.
func new_year() -> void:
	p.flags.year = year() + 1
	p.done = []
	p.regions = ["earth"]
	p.loc = "earth_port"
	p.flags.tries = {}
	changed.emit()
	save()

func save_path(i: int) -> String: return "user://save_%d.json" % i

func start_new(i: int, difficulty: String) -> void:
	slot = i
	p = new_profile(difficulty)
	save()

func load_slot(i: int) -> bool:
	var d = _read(save_path(i))
	if not d is Dictionary: return false
	slot = i
	p = new_profile()
	for k in p: if p[k] is Dictionary and d.get(k) is Dictionary: d[k].merge(p[k])
	p.merge(d, true)
	return true

func peek_slot(i: int) -> Dictionary:
	var d = _read(save_path(i))
	return d if d is Dictionary else {}

func save() -> void:
	_write(save_path(slot), p)

func save_settings() -> void:
	_write("user://settings.json", settings)
	Sfx.apply_volumes()

func _read(path: String):
	return JSON.parse_string(FileAccess.get_file_as_string(path)) if FileAccess.file_exists(path) else null

func _write(path: String, d: Dictionary) -> void:
	var f := FileAccess.open(path + ".tmp", FileAccess.WRITE)
	if f == null: return
	f.store_string(JSON.stringify(d))
	f.close()
	DirAccess.rename_absolute(path + ".tmp", path)

func _exit_tree() -> void: Caches.clear()          # the game is closing

func diff() -> Dictionary: return DIFF[p.get("difficulty", "normal")]

## Moves money: negative = the player pays. "what" is told to the player.
func pay(n: int, what := "") -> void:
	_book(n, what)
	changed.emit()

## The same without telling the screens that the profile changed: for deals that are not complete yet.
func _book(n: int, what: String) -> void:
	p.credits = int(p.credits) + n
	if n > 0: p.stats.earned = int(p.stats.earned) + n
	if n != 0 and what != "": receipt.emit(n, what)

# ---------- parts: weapons and gear ----------
## Which part slot-kind goes in a loadout slot: weapons have slot front/rear/side/special, gear has shield/generator.
func fits(id: String, sl: String) -> bool:
	var k: String = DB.part(id).slot
	return k == sl or (k == "side" and sl in ["left", "right"]) or (k == "front" and sl == "front2")

func has_slot(sl: String, ship := "") -> bool:
	var s: Dictionary = DB.item("ships", ship if ship != "" else p.ship)
	return not ("front" if sl == "front2" else sl) in s.get("no_slots", [])

## Cost of going from lvl to lvl + 1.
func upgrade_cost(id: String, lvl: int) -> int:
	return int(round(float(DB.part(id).price) * 0.35 * lvl / 10.0) * 10)

func max_level(id: String) -> int:
	return mini(MAX_LEVEL, DB.part(id).levels.size()) if DB.part(id).has("levels") else 1

## What the shop gives for a part (core/refund.gd).
func value(part) -> int: return Refund.value(part)

## Price of a new part here: friends of the station's owner pay less, enemies more.
func part_price(id: String) -> int:
	return int(round(float(DB.part(id).price) * Corps.part_factor() / 10.0)) * 10

func buy_part(id: String, sl: String) -> bool:
	var price := part_price(id)
	if int(p.credits) < price or not fits(id, sl) or not has_slot(sl): return false
	_book(-price, str(DB.part(id).name))
	if p.loadout[sl] != null: p.stash.append(p.loadout[sl])
	p.loadout[sl] = {"id": id, "lvl": 1}
	if price != int(DB.part(id).price): p.loadout[sl].off = int(DB.part(id).price) - price
	changed.emit()
	return true

func upgrade(sl: String) -> bool: return p.loadout[sl] != null and set_level(sl, int(p.loadout[sl].lvl) + 1)
func downgrade(sl: String) -> bool: return p.loadout[sl] != null and set_level(sl, int(p.loadout[sl].lvl) - 1)

## Buys levels or gives them back, all in one deal.
func set_level(sl: String, to: int) -> bool:
	var it = p.loadout[sl]
	if it == null or to == int(it.lvl) or to < Refund.lowest(it) or to > max_level(it.id): return false
	var money := Refund.step(it, to)
	if int(p.credits) + money < 0: return false
	var up := to > int(it.lvl)
	it.lvl = to
	if Refund.used(it): it.flown = mini(int(it.flown), to)      # a level bought again is new again
	_book(money, "%s, %s level %d" % [DB.part(it.id).name, "now" if up else "back to", to])
	changed.emit()
	return true

## Modifications: one free choice at gun levels 3, 5 and 7, changeable at any outfitter.
func set_mod(sl: String, tier: int, id: String) -> bool:
	var it = p.loadout[sl]
	if it == null or int(it.lvl) < tier or not Arms.mods_for(it.id, tier).any(func(q): return q.id == id): return false
	if not it.has("mods"): it.mods = {}
	it.mods[str(tier)] = id
	changed.emit()
	return true

## Slots of this ship that take the part, empty ones first.
func homes(part) -> Array:
	if part == null: return []
	var a := SLOTS.filter(func(sl): return has_slot(sl) and fits(part.id, sl))
	return a.filter(func(sl): return p.loadout[sl] == null) + a.filter(func(sl): return p.loadout[sl] != null)

func equip_from_stash(i: int, sl: String) -> bool:
	var it = p.stash[i]
	if not fits(it.id, sl) or not has_slot(sl): return false
	p.stash.remove_at(i)
	it.erase("junk")
	if p.loadout[sl] != null: p.stash.append(p.loadout[sl])
	p.loadout[sl] = it
	changed.emit()
	return true

func unequip(sl: String) -> bool:
	if p.loadout[sl] == null or sl in ["front", "shield", "generator"]: return false
	p.stash.append(p.loadout[sl])
	p.loadout[sl] = null
	changed.emit()
	return true

func sell_stash(i: int) -> void: sell_parts([p.stash[i]])

## Sells stored parts in one deal. Until takeoff they can be bought back for the same money.
func sell_parts(parts: Array) -> void:
	var total := 0
	if not p.has("sold"): p.sold = []
	for it in parts:
		var v := value(it)
		p.stash.remove_at(p.stash.find_custom(func(q): return is_same(q, it)))
		it.erase("junk")
		p.sold.push_front({"part": it, "paid": v})
		total += v
	p.credits = int(p.credits) + total
	if total > 0: receipt.emit(total, "%s, sold" % DB.part(parts[0].id).name if parts.size() == 1 else "%d parts, sold" % parts.size())
	changed.emit()

func buy_back(i: int) -> bool:
	var deal: Dictionary = p.sold[i]
	if int(p.credits) < int(deal.paid): return false
	p.sold.remove_at(i)
	p.stash.append(deal.part)
	p.credits = int(p.credits) - int(deal.paid)
	if int(deal.paid) > 0: receipt.emit(-int(deal.paid), "%s, bought back" % DB.part(deal.part.id).name)
	changed.emit()
	return true

func junk() -> Array: return p.stash.filter(func(q): return q.get("junk", false))

func mark_junk(i: int) -> void:
	if not p.stash[i].erase("junk"): p.stash[i].junk = true
	changed.emit()

## part: {id, lvl, clause, found}. lvl0 = level it was found at: only upgrades above it are refunded.
func give_part(part: Dictionary) -> void:
	var q := part.duplicate()
	if q.get("found", false): q.lvl0 = int(q.lvl)
	p.stash.append(q)
	changed.emit()

## Parts on sale here: tier within the location's tech level, not "unique".
func stock(sl: String, loc := "") -> Array:
	var l: Dictionary = DB.item("locations", loc if loc != "" else p.loc)
	var kind := "side" if sl in ["left", "right"] else ("front" if sl == "front2" else sl)
	return Shelf.today((DB.all("weapons") + DB.all("gear")).filter(func(w): return w.slot == kind and _sold_at(w, l)), l.id)

func _sold_at(w: Dictionary, l: Dictionary) -> bool:
	if w.get("unique", false) or w.get("legend", false) or float(w.get("tier", 1)) > float(l.tech): return false
	return not w.has("only_at") or l.id in w.only_at

# ---------- ships ----------
func ship_stock(loc := "") -> Array:
	var l: Dictionary = DB.item("locations", loc if loc != "" else p.loc)
	return DB.all("ships").filter(func(s): return float(s.get("tier", 1)) <= float(l.tech) or s.id in p.ships)

## Ships are kept once bought; switching is free in any hangar. Parts that do not fit move to the stash.
func buy_ship(id: String) -> bool:
	if id in p.ships: return use_ship(id)
	var price := int(DB.item("ships", id).price)
	if int(p.credits) < price: return false
	_book(-price, "%s, a ship" % DB.item("ships", id).name)
	p.ships.append(id)
	if not use_ship(id): changed.emit()          # bought, but the cargo does not fit
	return true

func use_ship(id: String) -> bool:
	if not id in p.ships or cargo_used() > int(DB.item("ships", id).cargo): return false
	p.ship = id
	for sl in SLOTS:
		if p.loadout[sl] != null and not has_slot(sl):
			p.stash.append(p.loadout[sl])
			p.loadout[sl] = null
	for sl in ["front", "shield", "generator"]:    # never leave a hangar without the essentials
		if p.loadout[sl] != null or not has_slot(sl): continue
		var best := -1
		for i in p.stash.size():
			if fits(p.stash[i].id, sl) and (best < 0 or value(p.stash[i]) > value(p.stash[best])): best = i
		if best >= 0: p.loadout[sl] = p.stash.pop_at(best)
	changed.emit()
	return true

# ---------- market ----------
func cargo_used() -> int:
	var n := 0
	for g in p.cargo: n += int(p.cargo[g])
	return n

func cargo_max() -> int: return int(DB.item("ships", p.ship).cargo)

func goods_here(loc := "") -> Array:
	var l: String = loc if loc != "" else p.loc
	return DB.all("goods").filter(func(g): return g.prices.has(l))

## Unit price: base for that location, moved up to +-25% by day, then by news and your own orders (core/trade.gd).
func price(good: String, loc := "", day := -1, extra := 0.0) -> int:
	var l: String = loc if loc != "" else p.loc
	var g: Dictionary = DB.item("goods", good)
	if not g.prices.has(l): return 0
	var d: int = day if day >= 0 else int(p.day)
	var h := hash("%s|%s|%d|%d" % [good, l, d / 2, int(p.seed)])
	return Trade.adjust(float(g.prices[l]) * (1.0 + (float(h % 1000) / 1000.0 - 0.5) * 0.5 * float(g.get("swing", 1.0))), good, l, extra)

func buy_good(good: String, n := 1) -> int:
	n = mini(n, cargo_max() - cargo_used())
	n = Trade.affordable(good, n)
	if n <= 0: return 0
	_book(-Trade.buy_cost(good, n), "%d x %s" % [n, DB.item("goods", good).name])
	Trade.moved(good, n)
	p.cargo[good] = int(p.cargo.get(good, 0)) + n
	changed.emit()
	return n

func sell_good(good: String, n := 1) -> int:
	n = mini(n, int(p.cargo.get(good, 0)))
	if n <= 0: return 0
	p.cargo[good] = int(p.cargo[good]) - n
	if p.cargo[good] <= 0: p.cargo.erase(good)
	var got := Trade.sell_value(good, n)
	Trade.moved(good, -n)
	pay(got, "%d x %s, sold" % [n, DB.item("goods", good).name])
	return n

func cargo_value() -> int:
	var v := 0
	for g in p.cargo: v += int(p.cargo[g]) * int(DB.item("goods", g).get("base", 50))
	return v

# ---------- travel ----------
func loc_open(id: String) -> bool:
	return Systems.loc_open(id)

func neighbours(id := "") -> Array:
	return Systems.neighbours(id)

## Moves one hop (inside a system or through one gate, core/systems.gd). Returns an ambush mission definition if pirates smelled the cargo, else {}.
func travel(to: String) -> Dictionary:
	var took := Systems.days(p.loc, to)
	Refund.takeoff(p)
	p.loc = to
	if took == 0:                      # a local flight with an empty hold: no day, no trouble
		changed.emit()
		save()
		return {}
	p.day = int(p.day) + took
	var risk := clampf(0.08 + cargo_value() / 25000.0, 0.0, 0.55)
	for g in p.cargo:
		if DB.item("goods", g).get("illegal", false) and not Systems.perk("no_police", false, to): risk = minf(0.7, risk + 0.15)
	risk = Corps.ambush_risk(risk, to)
	changed.emit()
	save()
	if int(p.stats.missions) > 0 and randf() < risk:
		return Contracts.make("ambush", DB.item("locations", to).get("system", DB.item("locations", to).region), int(p.day), power())
	return {}

# ---------- missions ----------
func story(region: String) -> Array:
	return DB.all("missions").filter(func(m): return m.region == region and m.get("story", true))

## Next unfinished story mission of a region, or {} when it is cleared.
func next_story(region: String) -> Dictionary:
	for m in story(region):
		if not m.id in p.done: return m
	return {}

## Three or four contracts at each location, new ones each day.
func contracts(loc := "") -> Array:
	var l: Dictionary = DB.item("locations", loc if loc != "" else p.loc)
	var b := Contracts.board(l, int(p.day), int(p.seed), power())
	for m in b: m.client = Corps.client_for(m)
	return b

## Rough strength of the pilot: 0 at the start to about 1 with top gear. Scales contracts and ambushes.
func power() -> float:
	var v := float(DB.item("ships", p.ship).price)
	for sl in SLOTS: v += 0 if sl in ["front", "front2"] else value(p.loadout[sl])
	v += maxi(value(p.loadout.front), value(p.loadout.front2))      # only one main gun fires at a time
	return clampf(log(1.0 + v / 4000.0) / log(1.0 + 600000.0 / 4000.0), 0.0, 1.0)

func start_mission(def: Dictionary) -> void:
	Refund.takeoff(p)
	save()
	def = Encounters.prepare(Pact.sign_job(def))
	goto("brief" if def.has("brief") else "mission", {"mission": def})

## Lost tries in a row at this story mission, 0 to 4.
func mercy(def: Dictionary) -> int:
	return mini(4, int(p.get("flags", {}).get("tries", {}).get(def.get("id", ""), 0))) if def.get("story", false) else 0

## Called by the mission when it ends. r: Tally.result(), plus what the duty adds (play/duty.gd: fee, job, cuts).
## Fills in r.lines ([text, amount]) and r.total_pay, applies everything to the profile and saves.
func finish_mission(def: Dictionary, r: Dictionary) -> Dictionary:
	_statistics(r)
	var had: int = p.stash.size()
	p.day = int(p.day) + 1
	Logbook.write(def, r)
	r.first = false
	r.unlocked = ""
	r.lines = [["Wrecks, itemised", int(r.money * diff().pay)]]
	if r.win: _won(def, r)
	elif def.get("kind", "") == "overtime":      # ends in death by design: everything earned and found is kept
		r.grade = "O"
		_stow(r)
		Contracts.clock_out(r)
	else: _lost(def, r)
	for e in def.get("events", []): if e.has("boss") and e.get("mini", false): p.flags.last_mini = e.boss
	p.flags.last_job = {"win": r.win, "grade": r.grade, "kind": def.get("kind", "story"), "name": def.get("name", ""), "day": int(p.day), "hits": int(r.get("hits", 1))}      # the bartender reads this
	Corps.on_mission(def, r)
	Encounters.settle(def, r)
	Customs.settle(r)
	Rifts.settle(def, r)
	r.bounties = Bounties.settle(def, r)
	var paint := Paint.find(r)
	if paint != "": r.paint = paint
	_luck(def, r)
	Crew.settle(r)
	r.got = p.stash.slice(had)                    # the very parts that came aboard, for the loot screen
	r.total_pay = 0
	for l in r.lines: r.total_pay += int(l[1])
	p.credits = maxi(0, int(p.credits) + r.total_pay)
	if r.total_pay > 0: p.stats.earned = int(p.stats.earned) + r.total_pay
	changed.emit()
	save()
	return r

## Briefcases since the last orange one. An orange one that did not come home does not count, so the next is as near as before.
func _luck(def: Dictionary, r: Dictionary) -> void:
	if not r.has("dry"): return
	var before := int(p.flags.get("dry", 0))
	var home: bool = (r.win or def.get("kind", "") == "overtime") and r.get("loot", []).any(func(q): return DB.part(q.id).get("legend", false))
	p.flags.dry = int(r.dry) if home else maxi(before, int(r.dry))

func _statistics(r: Dictionary) -> void:
	var st: Dictionary = p.stats
	st.kills = int(st.kills) + int(r.kills)
	st.best_combo = maxi(int(st.best_combo), int(r.best_combo))
	st.bosses = int(st.bosses) + int(r.get("bosses", 0))
	st.missions = int(st.missions) + 1

## Fee, grade and bonus; the story moves on; loot comes aboard.
func _won(def: Dictionary, r: Dictionary) -> void:
	var base := int(def.get("reward", 0) * diff().pay * Contracts.year_pay(def))
	if def.id in p.done: base = int(base * 0.4)
	var frac := float(r.kills) / maxf(1.0, r.total)
	var part := 1.0 if def.get("kind", "") == "courier" else minf(1.0, 0.3 + frac * 1.3)   # full fee from 54% of the wrecks
	if r.has("fee"): part = float(r.fee)                                  # jobs with their own goal (play/duty.gd)
	base = int(base * part)
	if base > 0: r.lines.append(["Contract fee" if part >= 1.0 else "Contract fee, partial service", base])
	r.grade = "S" if frac >= 0.97 and r.get("hits", 1) == 0 else ("A" if frac >= 0.9 else ("B" if frac >= 0.7 else "C"))
	var bonus: int = {"S": 60, "A": 35, "B": 15, "C": 0}[r.grade] * base / 100
	if bonus > 0: r.lines.append(["Thoroughness bonus (%s)" % r.grade, bonus])
	if part < 0.5 and def.has("kind"): r.grade = "D"
	r.lines.append_array(Contracts.settle(def, r, base))
	p.flags.get("tries", {}).erase(def.id)
	if def.get("story", false) and not def.id in p.done:
		p.done.append(def.id)
		r.first = true
		if def.has("unlocks") and not def.unlocks in p.regions:
			p.regions.append(def.unlocks)
			r.unlocked = def.unlocks
	if def.has("deliver"): p.loc = def.deliver
	Goals.settle(def, r)
	Pact.settle(def, r)
	_stow(r)

## Repair bill, cargo gone, and the next try at a story mission gets a little easier.
func _lost(def: Dictionary, r: Dictionary) -> void:
	p.stats.deaths = int(p.stats.deaths) + 1
	if def.get("story", false):
		if not p.flags.has("tries"): p.flags.tries = {}
		p.flags.tries[def.id] = int(p.flags.tries.get(def.id, 0)) + 1
		r.mercy = mercy(def)
	r.grade = "F"
	if UiCoach.gun_advice() > 0: r.told = UiCoach.gun_advice()          # the invoice says "I told you so"
	var repair := mini(int(float(DB.item("ships", p.ship).price) * 0.04) + 150, int(p.credits / 4.0) + 100)
	repair = int(repair * float(Systems.perk("repair", 1.0)))
	r.lines.append(["Scraping you off the scenery", -repair])
	if not p.cargo.is_empty() and not Corps.perk("parcel"):
		r.lines.append(["Cargo lost: %d units" % cargo_used(), 0])
		p.cargo.clear()

## Found parts go to the locker, crates to the hold as far as there is room.
func _stow(r: Dictionary) -> void:
	for q in r.get("loot", []): give_part(q)
	for g in r.get("crates", {}):
		var n := mini(int(r.crates[g]), cargo_max() - cargo_used())
		if n > 0: p.cargo[g] = int(p.cargo.get(g, 0)) + n
