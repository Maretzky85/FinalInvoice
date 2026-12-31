class_name Spoils
extends RefCounted
## What is left of a wreck: pay, coins, and sometimes something useful.
var m: Mission

func wreck(e: Enemy) -> void:
	var pay := 0.0 if e.unpaid else m.tally.pay_of(e.def, 10)
	var s := e.size_n()
	m.tally.earn(pay * m.tally.multiplier())
	m.player.add_overtime(1.2 + s * 1.1)
	var coins := int(s * 1.6) if s > 1.0 else (1 if randf() < 0.3 else 0)
	if e.unpaid: coins = 0
	for i in coins: m.pickups.add("coin", _near(e.pos, e.r), maxi(2, int(pay * 0.35 / maxf(1.0, s))))
	if e.elite: e.elite.died()
	for k in ({} if e.unpaid else e.def.get("drop", {})):
		if randf() < float(e.def.drop[k]): m.pickups.add(k, e.pos, int(pay))
	if randf() < 0.012 * s: m.pickups.add("repair" if m.player.hull < m.player.hull_max * 0.5 else ["shield", "energy", "overtime"].pick_random(), e.pos)

func boss(b: Boss) -> void:
	var pay := m.tally.pay_of(b.def, 500)
	for i in (14 if b.mini else 34): m.pickups.add("coin", _near(b.pos, b.reach), int(pay / (18.0 if b.mini else 40.0)))
	m.pickups.add("repair", b.pos)
	if m.state != "play" or not b.def.has("loot") or Game.p.is_empty(): return            # you died first: no trophy
	var nm := m.tally.trophy(b.def.loot)
	if nm != "": m.hud.banner("SALVAGED: " + nm.to_upper(), 3.0, Color("ffd23a"))

func _near(p: Vector2, r: float) -> Vector2: return p + Vector2(randf_range(-1, 1), randf_range(-1, 1)) * r
