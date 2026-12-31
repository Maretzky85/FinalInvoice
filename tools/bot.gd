class_name Bot
extends RefCounted
## Plays a mission: dodges, lines up with targets, uses special and overtime. skill 0..1
var skill := 0.8
var lag := 0.0           ## seconds between decisions; 0.3 is roughly a person
var wait := 0.0
func think(m: Mission) -> void:
	var p := m.player
	var i := p.input
	i.fire = true
	i.overtime = false
	i.special = false
	wait -= 1.0 / 60.0
	if wait > 0.0: return
	wait = lag * randf_range(0.6, 1.4)
	i.overtime = p.overtime >= 100.0 and m.enemies.size() > 4 or not m.bosses.is_empty()
	i.special = (p.hull < p.hull_max * 0.5 and m.bullets.foe.size() > 12) or (not m.bosses.is_empty() and m.bosses[0] != null and p.hull < p.hull_max * 0.8)
	i.swap = false
	i.missile = p.rack != null and p.rack.tubes > 0 and (p.rack.lock_t >= 1.0 or (not p.rack.w.has("lock") and p.rack.cd < -1.0 and m.enemies.size() > 2))
	var near: Enemy = null
	for e in m.enemies: if not e.dead and not e.off and e.pos.y < p.pos.y and absf(e.pos.x - p.pos.x) < 4.0 and (near == null or e.size_n() > near.size_n()): near = e
	var spare := p.guns.at("front2" if p.guns.active == "front" else "front")
	if p.starved < 0.4 and not spare.is_empty() and spare.w.has("mag") and not p.guns.at().w.has("mag"): i.swap = true       # out of power: the gun with bullets
	elif near and not spare.is_empty() and not p.guns.at().is_empty() and not (spare.w.has("mag") == false and p.energy < p.store * 0.3):       # shield: energy, armour: kinetic, empty magazine: the other one
		var now := Arms.cls_raw(p.guns.at().w)
		if near.armour.ward > 0.0 and now == "kinetic" or near.armour.ward <= 0.0 and near.armour.plate and now == "energy" or p.guns.at().rl > 0.3 and p.guns.at().w.has("mag"): i.swap = true
	var tx := 0.0
	var best := -1e9
	for e in m.enemies:
		if e.dead or e.off or e.pos.y > p.pos.y - 1.0: continue
		var s: float = -absf(e.pos.x - p.pos.x) * 0.6 + e.pos.y * 0.3 + (4.0 if e.boss else 0.0) - (8.0 if e is Boss and e.shielded() else 0.0)
		if s > best:
			best = s
			tx = e.pos.x + e.vel.x * 0.4
	for c in m.pickups.list:
		if c.pos.distance_to(p.pos) < 7.0 and best < 2.0: tx = c.pos.x
	var gw: Dictionary = p.guns.at().get("w", {})        # short-range guns: fly closer
	var home_y := 4.5 if gw.is_empty() or not gw.has("life") or gw.get("return", false) or float(gw.life) * float(gw.get("speed", 30.0)) > 20.0 else -0.5
	var bd := 1e9
	var dir := Vector2.ZERO
	for k in 9:
		var d := Vector2.ZERO if k == 8 else Vector2.from_angle(k * TAU / 8)
		var cost := absf(p.pos.x + d.x * 3.0 - tx) * 0.5 + absf(p.pos.y + d.y * 3.0 - home_y) * 0.35
		for h in [0.12, 0.28, 0.5]:
			var q: Vector2 = p.pos + d * float(p.ship.speed) * h * 0.8
			if absf(q.x) > 14.4 or q.y > 7.6: cost += 2.0
			for b in m.bullets.foe:
				var l: float = (b.pos + b.vel * h).distance_to(q)
				if l < b.r + p.r + 0.9: cost += (14.0 if l < b.r + p.r + 0.3 else 5.0) * skill
			for e in m.enemies:
				if not e.ground and not e.dead and (e.pos + e.vel * h).distance_to(q) < e.reach + 1.4: cost += 12.0 * skill
		for l in m.bullets.lasers:
			var o: Vector2 = l.owner.pos + l.at
			var ld := Vector2.from_angle(deg_to_rad(l.ang))
			if absf((p.pos + d * 4.0 - o).cross(ld)) < l.width * 0.5 + 1.2: cost += 9.0 * skill
		if m.grav:
			for w in m.grav.wells: if w.h > 0.0 and (p.pos + d * 2.5).distance_to(w.pos) < w.h + 2.2: cost += 16.0 * skill
		if cost < bd:
			bd = cost
			dir = d
	i.move = dir
