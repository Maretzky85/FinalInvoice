class_name Contracts
## Makes repeatable missions from a region's enemy pool (data/pools/<region>.json: small, medium, large, ground, mini = enemy/boss ids).
const EXPECT := {"earth": 0.18, "moon": 0.42, "mars": 0.65, "ledger": 0.85}   # Game.power() a region is balanced for
const PAY := {"earth": 1100, "moon": 2800, "mars": 5500, "ledger": 11000}
const KINDS := {
	"patrol": {"names": ["Routine Patrol", "Airspace Hygiene", "Assertive Sightseeing", "Noise Complaint"],
		"texts": ["Fly around. Shoot whatever objects. Then shoot whatever objects to that.", "The sky is full of people who are not paying us. Correct this.", "A quiet shift. That is what the last pilot's file says, too."]},
	"hunt": {"names": ["Outstanding Debt", "Final Reminder", "Bounty: One (1) Large Idiot", "Asset Repossession"],
		"texts": ["Somebody big has stopped answering our letters. Deliver one in person.", "The target is worth more dead. So are you, but nobody has filed the paperwork.", "Repossess the vehicle. Pieces are acceptable. Pieces are preferred."]},
	"raze": {"names": ["Urban Renewal", "Aggressive Zoning", "Unscheduled Demolition", "Property Devaluation"],
		"texts": ["The client wants to build here. The client wants there to be room.", "Flatten the ground targets. Call it landscaping, it is taxed lower."]},
	"courier": {"names": ["Express Delivery", "Fragile, Allegedly", "No Questions, Extra Fee", "Signature Required"],
		"texts": ["Take the parcel. Do not open the parcel. Do not listen to the parcel.", "Delivery within the hour or your money back. It is not your money."]},
	"ambush": {"names": ["Ambush!"], "texts": ["Pirates. They would like your cargo, your ship and a five-star review."]},
}

static func board(loc: Dictionary, day: int, sd: int, power: float) -> Array:
	var rng := RandomNumberGenerator.new()
	rng.seed = hash("%s|%d|%d" % [loc.id, day, sd])
	var kinds := ["patrol", "hunt", "raze", "courier"]
	var out := []
	for i in 3:
		var k: String = kinds.pop_at(rng.randi() % kinds.size())
		var m := make(k, loc.region, rng.randi() % 100000, power, rng.randi_range(1, 3) + (1 if i == 2 else 0))
		if k == "courier":
			var open: Array = loc.links.filter(func(l): return Game.loc_open(l))
			if open.is_empty(): continue
			m.deliver = open[rng.randi() % open.size()]
			m.text += " Destination: %s." % DB.item("locations", m.deliver).name
		out.append(m)
	return out

static func make(kind: String, region: String, sd: int, power: float, danger := 2) -> Dictionary:
	var rng := RandomNumberGenerator.new()
	rng.seed = hash("%s%s%d" % [kind, region, sd])
	var pool: Dictionary = DB.item("pools", region)
	var reg: Dictionary = DB.item("regions", region)
	var scale := clampf(1.0 + (power - EXPECT.get(region, 0.5)) * 1.6, 0.8, 2.2) * (0.8 + 0.14 * danger)
	var scenes: Array = pool.get("scenes", reg.get("scenes", ["default"]))
	var K: Dictionary = KINDS[kind]
	var m := {"id": "c_%s_%s_%d" % [kind, region, sd], "kind": kind, "region": region, "story": false, "danger": danger,
		"name": K.names[rng.randi() % K.names.size()], "text": K.texts[rng.randi() % K.texts.size()],
		"scene": scenes[rng.randi() % scenes.size()], "speed": 9.0 if kind in ["courier", "ambush"] else 7.0,
		"reward": int(PAY.get(region, 1000) * (0.7 + 0.22 * danger) / 10.0) * 10, "events": []}
	if kind == "ambush": m.reward = 0
	var len: float = {"ambush": 45.0, "courier": 90.0, "hunt": 75.0}.get(kind, 110.0)
	var ev: Array = m.events
	var t := 1.5
	var forms := ["line", "v", "col", "arc", "rand", "pair", "sides"]
	while t < len:
		var u := t / len
		var x := rng.randf_range(-9, 9)
		var f: String = forms[rng.randi() % forms.size()]
		var roll := rng.randf()
		if not pool.get("ground", []).is_empty() and rng.randf() < (0.75 if kind == "raze" else 0.25):
			ev.append(_ev(rng, t + 0.5, pool.ground, rng.randi_range(3, 6) if kind == "raze" else 2, "rand", 0.0, scale))
		if roll < 0.12 + 0.12 * u and not pool.get("large", []).is_empty():
			ev.append(_ev(rng, t, pool.large, 1, "line", x * 0.5, scale))
			t += 6.5
		elif roll < 0.5 and not pool.get("medium", []).is_empty():
			ev.append(_ev(rng, t, pool.medium, rng.randi_range(1, 2 + danger / 2), "line", x * 0.6, scale))
			ev.append(_ev(rng, t + 1.5, pool.small, 4, f, -x, scale))
			t += 5.0
		else:
			ev.append(_ev(rng, t, pool.small, rng.randi_range(4, 6 + danger), f, x, scale))
			t += rng.randf_range(2.6, 3.8) - 0.25 * danger
	if kind == "hunt" and not pool.get("mini", []).is_empty():
		ev.append({"t": len + 1.0, "warn": "OVERDUE ACCOUNT DETECTED"})
		ev.append({"t": len + 3.5, "boss": pool.mini[rng.randi() % pool.mini.size()], "mini": true, "hp": scale})
	return m

static func _ev(rng: RandomNumberGenerator, t: float, ids: Array, n: int, form: String, x: float, hp: float) -> Dictionary:
	return {"t": t, "spawn": ids[rng.randi() % ids.size()], "n": n, "form": form, "x": x, "hp": hp}
