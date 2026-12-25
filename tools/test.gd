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
		ok(int(Game.p.credits) == 100000, "same-day trade is neutral")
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
