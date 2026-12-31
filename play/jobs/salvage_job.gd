class_name SalvageJob
extends Job
## Collect crates from wrecks before the magpies do.
var thieves := {}               ## magpie -> crates in its claws

func begin() -> void: Kit.model("secret/salvage").free()
func spawned(e: Enemy, _ev: Dictionary) -> void: if e.def.get("thief", false): thieves[e] = 0

func killed(e: Enemy) -> void:
	if e.def.has("salvage"):
		for i in int(e.def.salvage): m.pickups.add("secret/salvage", e.pos + Vector2(randf_range(-1, 1), randf_range(-1, 1)))
	if thieves.has(e):
		for i in int(thieves[e]): m.pickups.add("secret/salvage", e.pos)
		if thieves[e] > 0: m.comic("REFUND!", e.pos, 0.9, GREEN)
		thieves.erase(e)

func take(c: Dictionary) -> bool:
	if c.kind != "secret/salvage": return false
	got += 1
	duty.pulse = 1.0
	m.tally.earn(6.0 * float(Region.of(duty.region).wage))
	m.comic("%d / %d" % [got, quota] if got <= quota else "BONUS CRATE", c.pos, 0.8, GREEN if got >= quota else AMBER)
	if got == quota: m.hud.banner("QUOTA FILLED. KEEP GOING.", 2.2, GREEN)
	Sfx.play("crate", 0.0, 1.0 + minf(0.4, got * 0.02))
	return true

func close(r: Dictionary) -> void:
	r.fee = clampf(share(), 0.0, 1.0)
	r.job = ["Crates recovered", "%d of %d" % [got, quota]]
	if got > quota: r.cuts.append(["%d surplus crates" % (got - quota), minf(0.4, 0.025 * (got - quota))])

func objective() -> Array: return ["CRATES", "%d / %d" % [got, quota], GREEN if got >= quota else AMBER, share()]

func step(dt: float, _playing: bool) -> void:
	for e in thieves.keys():
		if e.dead:
			thieves.erase(e)
			continue
		var want := Vector2(e.pos.x + e.side * 6.0, -30.0)
		if int(thieves[e]) == 0 and e.t < 14.0:
			var bd := 1e9
			for c in m.pickups.list:
				if c.kind == "secret/salvage" and c.pos.distance_to(e.pos) < bd:
					bd = c.pos.distance_to(e.pos)
					want = c.pos
			if bd > 1e8: want = Vector2(e.home.x * 0.5 + sin(e.t * 1.3 + e.seed_t) * 5.0, -5.0)
			elif bd < 1.4:
				for c in m.pickups.list:
					if c.kind == "secret/salvage" and c.pos.distance_to(e.pos) < 1.4:
						c.node.queue_free()
						m.pickups.list.erase(c)
						thieves[e] = 1
						m.comic("MINE!", e.pos, 0.8, Color("ff9a3a"))
						break
		var v: Vector2 = (want - e.pos).limit_length(1.0) * (10.5 if int(thieves[e]) == 0 else 7.0)
		e.at = e.at.lerp(v, 1.0 - exp(-dt * 4.0))
		e.pos += e.at * dt
		if e.body: e.body.rotation.y = lerp_angle(e.body.rotation.y, PI / 2.0 - e.at.angle(), dt * 7.0)
		if e.pos.y < -18.0 and e.t > 3.0: e.leave()
