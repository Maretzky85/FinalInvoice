class_name Bounties
## Three standing goals (data/bounties) that count in every job and pay with a part you can see beforehand.
## State: Game.p.flags.bounties = [{id, have, part}], bounty_day = day of the last swap, bounties_paid.
const OPEN := 3

static func board() -> Array:
	var f: Dictionary = Game.p.flags
	if not f.has("bounties"): f.bounties = []
	f.bounties = f.bounties.filter(func(b): return DB.has("bounties", b.id))
	while f.bounties.size() < OPEN: f.bounties.append(_fresh(f.bounties.map(func(b): return b.id)))
	return f.bounties

static func _fresh(busy: Array) -> Dictionary:
	var pool := DB.all("bounties").filter(func(b): return not b.id in busy and b.id != Game.p.flags.get("bounty_last", ""))
	var paid := int(Game.p.flags.get("bounties_paid", 0))
	var tier: float = {"earth": 2.0, "moon": 2.0, "mars": 3.0, "ledger": 4.0}.get(Game.p.regions[-1], 2.0) if Game.year() == 0 else 4.0
	var part: Dictionary = Arms.legend(tier) if paid % 5 == 4 and not Game.p.flags.get("bounties", []).any(func(b): return Rarity.of(b.part) == 4) else Arms.roll(tier, 0.7)
	if int(part.rare) < 2:
		part.rare = 2
		if part.clause == "" and not Arms.clauses_for(part.id).is_empty(): part.clause = Arms.clauses_for(part.id)[0].id
	return {"id": pool.pick_random().id, "have": 0, "part": part}

## Shown on the job board like a job.
static func as_job(b: Dictionary) -> Dictionary:
	var d: Dictionary = DB.item("bounties", b.id)
	return {"id": "b_" + str(b.id), "kind": "bounty", "region": "earth", "name": d.name, "text": d.text, "goal": d.goal, "part": b.part, "reward": 0, "danger": 0, "bounty": b}

static func can_swap() -> bool: return int(Game.p.flags.get("bounty_day", -1)) != int(Game.p.day)

static func swap(id: String) -> bool:
	if not can_swap(): return false
	Game.p.flags.bounty_day = int(Game.p.day)
	_replace(id)
	return true

static func _replace(id: String) -> void:
	var b := board()
	Game.p.flags.bounty_last = id
	for i in b.size():
		if b[i].id == id:
			b[i] = _fresh(b.map(func(q): return q.id))
			return

## After a flight. Only those who come home are paid. Returns [name, part] of every bounty that is complete; the parts are in the stash.
static func settle(def: Dictionary, r: Dictionary) -> Array:
	var out := []
	if not r.win and def.get("kind", "") != "overtime": return out
	var feats: Dictionary = r.get("feats", {}).duplicate()
	feats.merge({"kills": r.kills, "razed": r.get("razed", 0), "bosses": r.get("bosses", 0), "best_combo": r.best_combo, "win": 1 if r.win else 0,
		"cases": r.get("loot", []).size(), "fury": r.get("fury", 0), "grade_a": 1 if r.get("grade", "") in ["A", "S"] else 0}, true)
	for b in board().duplicate():
		var d: Dictionary = DB.item("bounties", b.id)
		if d.has("max_hits") and int(r.get("hits", 0)) > int(d.max_hits): continue
		var now := int(feats.get(d.feat, 0))
		b.have = (now if now >= int(d.n) else maxi(int(b.have), now)) if d.get("once", false) else int(b.have) + now
		if int(b.have) < int(d.n): continue
		Game.p.flags.bounties_paid = int(Game.p.flags.get("bounties_paid", 0)) + 1
		out.append([d.name, b.part])
		Game.give_part(b.part)
		_replace(b.id)
	return out

## In flight: the name of a bounty that is complete with this count of a feat, or "".
static func reached(feat: String, count: int) -> String:
	for b in board():
		var d: Dictionary = DB.item("bounties", b.id)
		if d.feat == feat and not d.has("max_hits") and int(d.n) == count + (0 if d.get("once", false) else int(b.have)): return d.name
	return ""
