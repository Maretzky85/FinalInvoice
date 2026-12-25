class_name Streak
extends RefCounted
## Combo levels: wrecks in a row climb through five levels, each adds the bonus the player chose for it (data/streaks).
## A hit on the hull or a pause costs one level, not the whole combo. Longer best combos unlock the alternatives.
const AT := [10, 30, 60, 100, 150]
var m
var level := 0
var guard := false
var since := 0             ## wrecks since the guard was used
var fx := {}
var picks := []             ## the chosen bonuses of the levels reached, for the display

## The three choices for a level (1..5), in order.
static func options(lv: int) -> Array:
	var a := DB.all("streaks").filter(func(s): return int(s.level) == lv)
	a.sort_custom(func(x, y): return int(x.order) < int(y.order))
	return a

static func open(s: Dictionary) -> bool: return int(Game.p.get("stats", {}).get("best_combo", 0)) >= int(s.best)

static func chosen(lv: int) -> Dictionary:
	var id: String = Game.p.get("streak", {}).get(str(lv), "")
	for s in options(lv): if s.id == id and open(s): return s
	return options(lv)[0]

## Picks the next unlocked choice for a level; d = 1 or -1. False if there is no other.
static func cycle(lv: int, d: int) -> bool:
	var a := options(lv).filter(open)
	if a.size() < 2: return false
	var i := 0
	var now := chosen(lv)
	for k in a.size(): if a[k].id == now.id: i = k
	if not Game.p.has("streak"): Game.p.streak = {}
	Game.p.streak[str(lv)] = a[posmod(i + d, a.size())].id
	return true

func v(k: String) -> float: return fx.get(k, 0.0)

func _apply(n: int) -> void:
	level = n
	fx = {}
	picks = range(n).map(func(i): return chosen(i + 1))
	for i in n:
		var f: Dictionary = picks[i].fx
		for k in f: fx[k] = fx.get(k, 0.0) + float(f[k])
	if not fx.has("guard"): guard = false

static func level_of(combo: int) -> int:
	var n := 0
	for a in AT: n += 1 if combo >= a else 0
	return n

## After every wreck.
func wreck(e) -> void:
	var n := level_of(m.tally.combo)
	var pl = m.player
	if n > level:
		var had := fx.has("guard")
		_apply(n)
		if fx.has("guard") and not had: guard = true
		var c := color(n)
		Sfx.play("combo_up", 1.0)
		if n == 1: m.teach("combo")
		m.comic(chosen(n).name + "!", pl.pos + Vector2(0, -4), 1.25 + n * 0.1, c)
		m.fx.p(Fx.RING, m.v3(pl.pos), Vector3.ZERO, 1.0, 6.0 + n * 2.0, 0.45, c)
	elif m.tally.combo > 150 and m.tally.combo % 50 == 0:
		Sfx.play("combo_up", 2.0)
		m.comic("%d! PLEASE SEE A DOCTOR" % m.tally.combo, pl.pos + Vector2(0, -4), 1.5, color(5))
		m.pickups.add("repair", e.pos)
	if fx.is_empty() or pl.dead: return
	if fx.has("leech"): pl.heal(pl.hull_max * v("leech"))
	if fx.has("guard") and not guard:
		since += 1
		if since >= int(v("guard")): guard = true
	if fx.has("gift") and m.tally.combo % int(v("gift")) == 0: m.pickups.add(["shield", "energy", "fury"].pick_random(), e.pos)
	if fx.has("shred") and m.tally.combo % int(v("shred")) == 0:
		m.bullets.clear_foe(true)
		m.fx.p(Fx.RING, m.v3(pl.pos), Vector3.ZERO, 1.0, 26.0, 0.5, Color("e8f0ff"))
		m.comic("SHREDDED!", pl.pos + Vector2(0, -3), 1.0, Color("e8f0ff"))
	if fx.has("burst") and not e.off and e.boss == null and not e is Boss:
		var p: Vector2 = e.pos
		var d: float = e.hp_max * v("burst")
		m.later.append([0.09, func(): m.blast(p, 2.6 + e.size_n(), d, null, Color("ffb040"))])

## True if the guard swallowed this hit.
func block() -> bool:
	if not guard: return false
	guard = false
	since = 0
	Sfx.play("hit_shield", 0.0)
	m.comic("FILED!", m.player.pos + Vector2(0, -3), 1.1, Color("e8f0ff"))
	m.fx.p(Fx.RING, m.v3(m.player.pos), Vector3.ZERO, 1.0, 5.0, 0.35, Color("e8f0ff"))
	return true

## A hit or a pause: returns the combo that is left.
func fall(combo: int) -> int:
	var left: int = AT[level - 2] if level >= 2 else 0
	_apply(level_of(mini(left, combo)))
	return mini(left, combo)

static func color(n: int) -> Color: return [Color("ffd23a"), Color("ffd23a"), Color("ffa52e"), Color("ff7a3a"), Color("ff4f7b"), Color("d06bff")][clampi(n, 0, 5)]
