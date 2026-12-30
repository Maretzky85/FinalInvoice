class_name Plague
extends RefCounted
## What shots leave behind on an enemy: fire, frost, charge, poison and viruses. Any gun or modification can bring them (fields below),
## whatever way it shoots: bullets, beams, lightning and blades all go through Guns.deal(), which calls touch() before and chill() after the damage.
## burn, venom: share of the damage that follows over time. volt: share that jumps to neighbours. chill: seconds of freezing.
## virus: spread (jumps on when the host dies), bug (host cannot shoot), turn (host works for you, then falls apart).
## bits: n. A host that dies releases n homing scraps. lucky: a different one of these with every hit.
const LUCKY := [{"burn": 0.6}, {"venom": 0.6}, {"volt": 0.5}, {"chill": 1.0}, {"virus": "bug"}, {"virus": "spread", "venom": 0.4}]
const FIELDS := ["burn", "venom", "volt", "virus", "bits", "lucky"]
const CATCH := 0.12         ## share of its health an enemy has to lose to a virus gun before it is infected
const BEAT := 0.25          ## seconds between two bites
const MUTE := 2.5
const HIRED := 6.0
const HOPS := 3             ## how far a virus travels
const GREEN := Color("7dff4a")
const FIRE := Color("ff8a2e")
const BLUE := Color("8fe0ff")
var m: Mission
var sick: Array[Ill] = []

class Ill:
	var e: Enemy
	var burn := 0.0         ## damage still to come
	var venom := 0.0
	var volt := 0.0
	var virus := ""         ## what it has caught
	var load := 0.0
	var left := 0.0         ## of the virus, seconds
	var bits := 0
	var bite := 0.0         ## damage of the gun, for the scraps
	var hops := 0
	var beat := 0.0
	var gun := 0.0

static func carries(w: Dictionary) -> bool: return FIELDS.any(func(f): return w.has(f))

func _file(e: Enemy) -> Ill:
	if e.ill == null:
		e.ill = Ill.new()
		e.ill.e = e
		sick.append(e.ill)
	return e.ill

## A hit is about to do d damage.
func touch(w: Dictionary, e: Enemy, d: float) -> void:
	if e.dead or e.off or e.hired or e.spared: return
	if w.has("lucky"):
		w = LUCKY.pick_random()
		if w.has("chill"):
			chill(w, e, d)
			return
	var i := _file(e)
	i.burn += d * float(w.get("burn", 0.0))
	i.venom += d * float(w.get("venom", 0.0))
	i.volt += d * float(w.get("volt", 0.0))
	i.bits = maxi(i.bits, int(w.get("bits", 0)))
	i.bite = maxf(i.bite, d)
	if w.has("virus") and i.virus == "":
		i.load += d / e.hp_max
		if i.load >= CATCH: _infect(i, w.virus)

func chill(w: Dictionary, e: Enemy, d: float) -> void:
	if e.dead or not e.lone() or e.hired or e.spared: return
	e.cold += d / e.hp_max
	if e.cold < 0.2: return
	e.cold = -0.6
	e.stun = maxf(e.stun, float(w.chill) * (1.0 if e.size_n() < 3.0 else 0.5))
	m.fx.p(Fx.RING, m.v3(e.pos, 0.6), Vector3.ZERO, e.r * 0.6, e.r * 2.2, 0.4, BLUE)
	Sfx.play("hit_armor", -8.0, 1.9)

## Bosses and their parts only get sick; they keep shooting, and they cannot be hired.
func _infect(i: Ill, kind: String) -> void:
	var e := i.e
	if kind != "spread" and not e.lone(): return
	if kind == "turn" and not _hireable(e): kind = "bug"
	i.virus = kind
	m.fx.p(Fx.RING, m.v3(e.pos, 0.6), Vector3.ZERO, e.r * 0.5, e.r * 2.0, 0.35, GREEN if kind != "turn" else BLUE)
	match kind:
		"bug":
			i.left = MUTE
			e.mute = MUTE
			if randf() < 0.3: m.comic("ERROR 404", e.pos, 0.7, BLUE)
		"turn":
			i.left = HIRED
			e.hired = true
			e.spared = true
			m.comic("HIRED!", e.pos, 0.9, BLUE)
			Sfx.play("ui_equip", -4.0)

func _hireable(e: Enemy) -> bool:
	return not e.ground and e.size_n() < 3.0 and e.elite == null and not e.unplanned and not e.unpaid and not e.has_meta("mark")

func step(dt: float) -> void:
	if sick.is_empty(): return
	for i in sick.duplicate():
		if not is_instance_valid(i.e) or i.e.dead: continue
		if i.virus in ["bug", "turn"]: _work(i, dt)
		i.beat += dt
		if i.beat < BEAT or i.e.dead: continue
		i.beat -= BEAT
		_bite(i)
	sick = sick.filter(func(i): return is_instance_valid(i.e) and not i.e.dead)

func _work(i: Ill, dt: float) -> void:
	var e := i.e
	i.left -= dt
	if i.virus == "turn":
		i.gun -= dt
		if i.gun <= 0.0 and not e.off:
			i.gun = 0.32
			var to := m.nearest(e.pos, 20.0)
			if to: m.player.guns.shot({"id": "hired", "kind": "bullet", "class": "energy", "dmg": e.hp_max * 0.12, "speed": 26.0, "size": 0.26, "skin": "chevron", "life": 1.2}, e.pos, rad_to_deg((to.pos - e.pos).angle()) + 90.0, 1.0, BLUE)
			m.fx.p(Fx.RING, m.v3(e.pos, 0.5), Vector3.ZERO, e.r, e.r * 1.5, 0.3, BLUE)
		if i.left <= 0.0:
			m.comic("LAID OFF!", e.pos, 0.9, BLUE)
			e.hired = false
			e.spared = false
			e.hurt(1e9, e.pos)
	elif i.left <= 0.0:             # cured, and safe for a while
		i.virus = ""
		i.load = -CATCH * 2.0

func _bite(i: Ill) -> void:
	var e := i.e
	if e.off or e.hired: return
	var p := m.v3(e.pos, 0.7)
	if i.volt > 0.0: _spark(i)
	for q in [["burn", FIRE], ["venom", GREEN]]:
		var pool: float = i.get(q[0])
		if pool <= 0.0 or e.dead: continue
		var d := minf(pool, maxf(pool * 0.22, e.hp_max * 0.01))
		i.set(q[0], pool - d)
		for k in 2: m.fx.p(Fx.FIRE if q[0] == "burn" else Fx.VOXEL, p + Fx.rnd3() * e.r * 0.6, Vector3(0, 3, -1), 0.3, 0.1, 0.4, q[1])
		e.hurt(d, e.pos, 0.0, "poison")
	if i.virus == "spread" and not e.dead: m.fx.p(Fx.VOXEL, p, Fx.rnd3() * 4.0, 0.24, 0.05, 0.5, GREEN)

## The charge goes to two neighbours; without any, half of it stays.
func _spark(i: Ill) -> void:
	var d := i.volt
	i.volt = 0.0
	var near := _near(i.e, 6.5)
	if near.is_empty(): i.e.hurt(d * 0.5, i.e.pos, 0.0, "energy")
	for o in near:
		m.arc(i.e.pos, o.pos, Color("9fd8ff"))
		o.hurt(d, o.pos, 0.0, "energy")

func _near(e: Enemy, reach: float) -> Array:
	var a := m.enemies.filter(func(o): return o != e and o.open() and o.pos.distance_to(e.pos) < reach + o.r)
	a.sort_custom(func(x, y): return x.pos.distance_squared_to(e.pos) < y.pos.distance_squared_to(e.pos))
	return a.slice(0, 2)

func killed(e: Enemy) -> void:
	var i := e.ill
	if i == null: return
	if i.virus == "spread" and i.hops < HOPS:
		for o in _near(e, 7.0):
			var j := _file(o)
			if j.virus != "": continue
			j.virus = "spread"
			j.hops = i.hops + 1
			j.venom += maxf(i.venom, e.hp_max * 0.35)
			m.arc(e.pos, o.pos, GREEN)
	for k in i.bits:
		m.player.guns.shot({"id": "bit", "kind": "homing", "class": "energy", "dmg": minf(i.bite * 0.6, e.hp_max * 0.4), "speed": 20.0, "size": 0.2, "life": 1.3, "skin": "digits"}, e.pos, 360.0 / i.bits * k, 1.0, GREEN)
