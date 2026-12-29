class_name Quirks
extends RefCounted
## The rules that legendary parts and odd guns break (legends.json, odd.json in data/weapons, legends.json in data/gear).
## Guns, Bullets, Player and Mission call in here. What stays on an enemy after a hit is in Plague.
const LUCK := [[0.5, 0.4], [1.0, 0.3], [2.0, 0.2], [5.0, 0.1]]       ## "gamble": [factor, chance]
var pl: Player
var m: Mission
var turn := 0.0             ## "dance": angle of the next salvo
var score := 0              ## "payer": kills in a row
var score_t := 0.0
var prey: Enemy = null      ## "leash": what the stream holds

func step(dt: float) -> void:
	score_t -= dt
	if score_t <= 0.0: score = 0

func _has(field: String) -> Dictionary:
	for g in pl.guns.list: if g.w.has(field): return g.w
	return {}

func dance(w: Dictionary) -> float:
	if not w.has("dance"): return 0.0
	turn = fmod(turn + float(w.dance), 360.0)
	return turn

# ---------- shots ----------
func shot(b: Bullets.B) -> void:
	if b.w.has("payer"):
		var k := 1.0 + 0.1 * score
		b.dmg *= k
		b.col = b.col.lerp(Color.WHITE, 0.06 * score)
	if b.w.has("lucky"): b.col = Color.from_hsv(randf(), 0.55, 1.0)
	if b.w.has("gamble"):
		var x := randf()
		for l in LUCK:
			x -= float(l[1])
			if x > 0.0: continue
			b.dmg *= float(l[0])
			var big := [0.7, 1.0, 1.35, 1.9][LUCK.find(l)] as float
			b.wid *= big
			b.len *= big
			b.r *= big
			if l[0] == 5.0:
				b.col = Color("ffd23a")
				b.hit = "splash"
				m.shake(0.25)
				m.comic("LUCKY!", pl.pos + Vector2(2.5, -2.5), 0.8, b.col)
			break

func hit(b: Bullets.B, en: Enemy) -> void:
	if b.w.has("fee") and randf() < float(b.w.fee) and not en.unpaid: m.pickups.add("coin", en.pos, int(3.0 * float(Region.of(m.def.get("region", "earth")).wage)))
	if b.w.has("chill"): m.plague.chill(b.w, en, b.dmg)

# ---------- odd guns: in every shop (data/weapons/odd.json) ----------
## "soak": the shot swallows up to n enemy bullets and gets stronger with each.
func soak(b: Bullets.B) -> void:
	var keep: Array[Bullets.B] = []
	for f in m.bullets.foe:
		if b.gen >= int(b.w.soak) or f.pos.distance_squared_to(b.pos) > (b.r + f.r + 0.25) * (b.r + f.r + 0.25): keep.append(f)
		else:
			b.gen += 1
			b.dmg *= 1.25
			b.wid *= 1.1
			b.len *= 1.1
			b.r *= 1.1
			m.fx.sparks(m.v3(f.pos, 0.4), 2, 5.0, b.col)
	m.bullets.foe = keep

## "pop": the shot ends in a ring of n small ones.
func pop(b: Bullets.B) -> void:
	var n := int(b.w.pop)
	m.fx.p(Fx.FLASH, m.v3(b.pos, 0.4), Vector3.ZERO, 0.3, 1.3, 0.1, b.col)
	Sfx.play("shot_scatter", -14.0, 1.5)
	for k in n:
		var c := pl.guns.shot(_small(b.w, 0.45, 0.55), b.pos, 360.0 / n * k + b.sd * 90.0, 1.0, b.col)
		c.hits = b.hits.duplicate()

## "pyramid": every hit recruits two more, n times over.
func recruit(b: Bullets.B, en: Enemy) -> void:
	if b.gen >= int(b.w.pyramid): return
	for a in [-28.0, 28.0]:
		var c := pl.guns.shot(b.w, b.pos, rad_to_deg(b.ang) + 90.0 + a, 1.0, b.col)
		c.gen = b.gen + 1
		c.dmg = b.dmg * 0.7
		c.life = 0.8
		c.wid = b.wid * 0.85
		c.len = b.len * 0.85
		c.hits[en] = m.clock

## "strike": grows with everything it knocks over.
func strike(b: Bullets.B) -> void:
	b.dmg *= 1.0 + float(b.w.strike)
	b.wid *= 1.08
	b.len *= 1.08
	b.r *= 1.08
	if b.hits.size() == 5: m.comic("STRIKE!", b.pos, 1.0, b.col)

## A plain little shot made from a gun, without its tricks.
func _small(w: Dictionary, dmg: float, life: float) -> Dictionary:
	var q := {"id": "crumb", "kind": "bullet", "class": Arms.cls_raw(w), "dmg": float(w.dmg) * dmg, "speed": 22.0, "size": 0.2, "life": life, "skin": "corn" if w.has("pop") else "pellet"}
	for f in Plague.FIELDS: if w.has(f): q[f] = w[f]
	return q

## The same shot once more; both turn a little away from each other.
func copy(b: Bullets.B) -> Bullets.B:
	b.gen += 1
	var c := Bullets.B.new()
	for f in ["pos", "r", "len", "wid", "dmg", "t", "life", "shape", "skin", "trail", "cls", "hit", "col", "pierce", "splash", "knock", "spd", "w", "gen", "sd"]: c.set(f, b.get(f))
	c.hits = b.hits.duplicate()
	var a := deg_to_rad(5.0 / b.gen)
	c.ang = b.ang + a
	b.ang -= a
	b.vel = Vector2.from_angle(b.ang) * b.spd
	c.vel = Vector2.from_angle(c.ang) * c.spd
	m.fx.p(Fx.FLASH, m.v3(b.pos, 0.2), Vector3.ZERO, 0.3, 0.9, 0.08, b.col)
	return c

func wrap(b: Bullets.B) -> void:
	b.bounces -= 1
	b.pos.y = 12.5
	b.dmg *= 1.5
	b.wid *= 1.15
	b.len *= 1.15
	b.t = 0.0
	b.hits.clear()
	m.fx.p(Fx.RING, m.v3(Vector2(b.pos.x, 11.0)), Vector3.ZERO, 0.3, 1.4, 0.25, b.col)

func reflect(w: Dictionary, b: Bullets.B) -> void:
	var e := m.nearest(b.pos, 24.0)
	var a := (e.pos - b.pos).angle() if e else -PI / 2.0
	pl.guns.shot({"id": "reflect", "kind": "bullet", "class": "kinetic", "dmg": float(w.dmg) * 1.5, "speed": 34.0, "size": 0.3, "skin": "comet"}, b.pos, rad_to_deg(a) + 90.0, 1.0, Color(w.color))

## A stream that bends to its target and jumps on from there.
func leash(w: Dictionary, o: Vector2, n: int, col: Color) -> void:
	if prey == null or not is_instance_valid(prey) or prey.dead or prey.off or prey.pos.distance_to(o) > 20.0: prey = m.nearest(o + Vector2(0, -4), 17.0)
	var to := prey.pos if prey else o + Vector2(sin(m.clock * 7.0) * 1.5, -9.0)
	var mid := o + Vector2(sin(m.clock * 11.0) * 1.6, -minf(7.0, o.distance_to(to) * 0.6))
	var last := o
	for i in range(1, 9):
		var u := i / 8.0
		var p := o.lerp(mid, u).lerp(mid.lerp(to, u), u) + (Vector2(randf_range(-0.22, 0.22), 0) if i < 8 else Vector2.ZERO)
		m.bullets.beams.append([last, p, float(w.size) * 1.1, col, Growth.of(w)])
		last = p
	if n <= 0 or prey == null: return
	var d := float(w.dmg) * n * pl.guns.dmg_mul()
	var hit_list := [[prey, d]]
	for e in m.enemies:
		if e == prey or e.dead or e.off or hit_list.size() > 2 or e.pos.distance_to(prey.pos) > 6.0 + e.r: continue
		hit_list.append([e, d * 0.5])
		m.arc(prey.pos, e.pos, Color("6fc8ff"))
	m.fx.sparks(m.v3(to, 0.6), 2, 9.0, col)
	if Plague.carries(w): m.plague.touch(w, prey, d)
	for q in hit_list: q[0].hurt(q[1], q[0].pos, 0.0, Arms.cls(w))
	Sfx.play(w.get("sfx", "shot_laser"), -13.0)

# ---------- kills and gear ----------
func killed(e: Enemy) -> void:
	var w := _has("payer")
	if not w.is_empty():
		score_t = 6.0
		score = mini(int(w.payer), score + 1)
		if score == int(w.payer) and not pl.dead and randf() < 0.15: m.comic("THE QUICKENING FEE!", pl.pos + Vector2(0, -3), 0.9, Color(w.color))
	w = _has("shatter")
	if w.is_empty() or e.stun <= 0.0: return
	var n := int(w.shatter)
	for i in n:
		var b := pl.guns.shot({"id": "ice", "kind": "bullet", "class": "kinetic", "dmg": float(w.dmg) * 1.5, "speed": 24.0, "size": 0.24, "life": 0.45, "skin": "shard"}, e.pos, 360.0 * i / n, 1.0, Color(w.color))
		b.hits[e] = m.clock

func surge() -> void:
	pl.energy = pl.store
	m.comic("1.21 GIGABUCKS!", pl.pos + Vector2(0, -3), 1.0, Color("6fe8ff"))
	Sfx.play("fury_ready", 0.0, 1.3)
	for i in 5: m.arc(pl.pos, pl.pos + Vector2.from_angle(randf() * TAU) * 4.0, Color("6fe8ff"))

func nova() -> void:
	pl.shield = float(pl.sh.cap) * 0.5
	pl.iframe = 0.5
	m.comic("YO, AUDIT!", pl.pos + Vector2(0, -3), 1.4, Color("ff6a5a"))
	m.bullets.clear_foe()
	m.blast(pl.pos, 9.0, float(pl.sh.cap) * 1.5, null, Color("ff6a5a"))
	m.shake(0.6)
	for k in 3: m.fx.p(Fx.RING, m.v3(pl.pos), Vector3.ZERO, 1.0, 9.0 + k * 3.0, 0.5, Color("ff6a5a"), k * 0.07)
