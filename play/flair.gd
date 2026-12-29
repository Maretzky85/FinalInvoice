class_name Flair
extends RefCounted
## What a gun looks like when it fires, flies and hits: every family of guns has its own flash, trail and impact.
## Only pictures. Own dice (Fx.dice) and nothing here is read by the rules, so tools/same.sh must not notice this file.
## The family comes from the projectile picture (Skins); "fx": "<family>" in the data overrides it. Ammunition that burns, freezes or infects changes the impact.
const FAMILY := {"chevron": "pulse", "twin": "pulse", "trident": "star", "tracer": "tracer", "staple": "tracer", "shard": "prism", "pellet": "scatter", "hex": "scatter", "slug": "cannon", "rocket": "cannon", "bowl": "cannon", "burr": "cannon",
	"boil": "plasma", "ion": "ion", "comet": "star", "moons": "star", "void": "void", "digits": "digital", "bubble": "bubble", "case": "paper", "plane": "paper", "corn": "pop", "banana": "goo", "helix": "rail"}
const KIND := {"lightning": "ion", "wave": "wave", "beam": "beam", "homing": "cannon", "mine": "cannon", "orbit": "blade"}
const AMMO := {"chill": "ice", "burn": "flame", "volt": "ion", "venom": "goo", "virus": "goo"}
const CONFETTI := ["28e6ff", "7dffb0", "c9a8ff", "ffffff", "ffe27a", "6fb0ff"]      ## no pink or orange: those are enemy shots
const GOLD := Color("ffd98a")
const PALE := Color("fff4d0")
const DUST := Color(0.5, 0.52, 0.6, 0.35)
const BUDGET := [44, 28, 14]       ## particles per step at high, medium and low graphics
var m: Mission
var fx: Fx
const GAP := 120                   ## ms between two landing sounds of one kind
var left := 0
var heard := {}                    ## landing sound -> when it was last heard

func _init(mission: Mission) -> void:
	m = mission
	fx = m.fx

func step() -> void: left = BUDGET[Gfx.level()]

static func family(w: Dictionary) -> String:
	if w.has("fx"): return w.fx
	return FAMILY.get(w.get("skin", ""), KIND.get(w.get("kind", ""), "pulse"))

static func landing(w: Dictionary) -> String:
	for a in AMMO: if w.has(a): return AMMO[a]
	return family(w)

## Special guns are heard where they land: audio/land_<family>.wav, or land_<"land" in the data>. Plain guns have no such file; the enemy's own clank is enough.
func _land(w: Dictionary) -> void:
	var n: String = w.get("land", landing(w))
	var now := Time.get_ticks_msec()
	if now - int(heard.get(n, -GAP)) < GAP: return
	heard[n] = now
	Sfx.play("land_" + n, -4.0 if w.has("land") else -9.0)

func _p(kind: int, at: Vector3, vel: Vector3, s0: float, s1: float, life: float, col: Color, delay := 0.0, drag := 3.0, grav := 0.0, spin := 0.0) -> void:
	if left <= 0: return
	left -= 1
	fx.p(kind, at, vel, s0, s1, life, col, delay, drag, grav, spin)

static func _r(a: float, b: float) -> float: return Fx.dice.randf_range(a, b)
static func _dir(deg: float) -> Vector3:
	var v := Vector2.from_angle(deg_to_rad(deg - 90.0))
	return Vector3(v.x, 0, v.y)

## Sparks in a cone around d.
func _spray(at: Vector3, d: Vector3, n: int, speed: float, spread: float, col: Color, size := 0.06, life := 0.25) -> void:
	for i in n: _p(Fx.SPARK, at, d.rotated(Vector3.UP, _r(-spread, spread)) * speed * _r(0.5, 1.0), size, size * 0.4, life * _r(0.6, 1.2), col)

func _bits(kind: int, at: Vector3, n: int, speed: float, size: float, life: float, col: Color, grav := 0.0) -> void:
	for i in n: _p(kind, at, Fx.rnd3() * speed, size * _r(0.7, 1.3), size * 0.4, life * _r(0.7, 1.2), col, 0.0, 3.0, grav, _r(-9, 9))

# ---------- the flash at the barrel. k: 1 = main gun, less for the others ----------
func muzzle(w: Dictionary, from: Vector2, k: float) -> void:
	k *= Growth.flash(w)
	var col := Color(w.color)
	var shots: Array = w.get("shots", [[0, 0, 1]])
	var d := _dir(float(shots[shots.size() / 2][1]) if shots.size() % 2 else (0.0 if shots.size() > 1 else float(shots[0][1])))
	var at := m.v3(from, 0.3) + d * 0.7
	match family(w):
		"tracer":
			_p(Fx.CONE, at, d * 2.0, 0.3 * k, 0.75 * k, 0.05, GOLD)
			_spray(at, d, 1, 24.0, 0.3, PALE, 0.045, 0.12)
		"scatter":
			for a in [-0.35, 0.0, 0.35]: _p(Fx.CONE, at, d.rotated(Vector3.UP, a) * 2.0, 0.4 * k, 1.1 * k, 0.08, GOLD)
			_spray(at, d, 4, 26.0, 0.6, PALE, 0.05, 0.18)
			_p(Fx.SMOKE, at, d * 3.0, 0.3, 1.0 * k, 0.4, DUST, 0.03)
		"cannon":          # a muzzle brake: gas goes out to both sides
			_p(Fx.CONE, at, d * 2.0, 0.6 * k, 1.5 * k, 0.09, Color("ffb45a"))
			for s in [-1.0, 1.0]: _p(Fx.SMOKE, at, d.rotated(Vector3.UP, 1.9 * s) * 9.0, 0.2 * k, 0.8 * k, 0.4, DUST, 0.0, 5.0)
			_p(Fx.RING, at, d * 4.0, 0.2, 0.9 * k, 0.14, Color("ffd9a0"))
		"rail":
			_p(Fx.STAR, at, Vector3.ZERO, 0.6 * k, 2.6 * k, 0.16, PALE)
			for i in 3: _p(Fx.RING, at + d * (1.2 + 1.6 * i), Vector3.ZERO, 0.75 * k - 0.15 * i, 0.15, 0.22, col, i * 0.03)
		"plasma":
			_p(Fx.SPLAT, at, d * 2.0, 0.3 * k, 0.9 * k, 0.14, col)
			_bits(Fx.SPLAT, at, 2, 5.0, 0.16, 0.3, col)
		"ion":
			for i in 3: _p(Fx.BOLT, at, d.rotated(Vector3.UP, _r(-1.3, 1.3)), 0.5 * k, 0.9 * k, 0.12, col)
			_p(Fx.DASH, at, Vector3.ZERO, 0.3, 0.8 * k, 0.14, col, 0.0, 1.0, 0.0, 9.0)
		"ice":
			_p(Fx.SMOKE, at, d * 5.0, 0.3, 1.1 * k, 0.45, Color(0.7, 0.9, 1.0, 0.35))
			_bits(Fx.FLAKE, at + d * 0.5, 2, 5.0, 0.24, 0.35, col)
		"flame": _p(Fx.FLASH, at, d * 3.0, 0.3 * k, 1.0 * k, 0.08, Color("ff9a3a"))
		"prism":
			_p(Fx.STAR, at, Vector3.ZERO, 0.35 * k, 1.1 * k, 0.1, col, 0.0, 1.0, 0.0, 6.0)
			for a in [-0.4, 0.4]: _p(Fx.CONE, at, d.rotated(Vector3.UP, a) * 2.0, 0.3 * k, 0.8 * k, 0.08, col)
		"star": _p(Fx.STAR, at, d * 3.0, 0.4 * k, 1.5 * k, 0.14, col.lerp(Color.WHITE, 0.3))
		"digital":
			for i in 3: _p(Fx.VOXEL, at + d * 0.4 * i, d * _r(4, 9) + Vector3(_r(-2, 2), 0, 0), 0.3 * k, 0.1, 0.16, col)
		"void": _p(Fx.RING, at, Vector3.ZERO, 1.4 * k, 0.1, 0.2, col)
		"bubble": _p(Fx.DASH, at, d * 2.0, 0.2, 0.9 * k, 0.22, col, 0.0, 1.0, 0.0, 3.0)
		"paper": _bits(Fx.PAPER, at, 2, 6.0, 0.16, 0.5, Color("f2ead8"))
		"party":
			_p(Fx.STAR, at, Vector3.ZERO, 0.4, 1.2 * k, 0.12, _party())
			_bits(Fx.PAPER, at, 1, 7.0, 0.13, 0.5, _party())
		"pop": _bits(Fx.SPLAT, at, 3, 6.0, 0.14, 0.25, PALE)
		"goo": _bits(Fx.SPLAT, at, 3, 5.0, 0.2, 0.3, col)
		"wave": _p(Fx.RING, at, d * 6.0, 0.3, 1.5 * k, 0.2, col)
		"beam", "blade": pass
		_:
			_p(Fx.FLASH, at, d * 4.0, 0.3 * k, 0.9 * k, 0.07, col)
			for a in [-0.7, 0.7]: _p(Fx.SPARK, at, d.rotated(Vector3.UP, a) * 13.0, 0.06, 0.02, 0.1, col)

## A beam has no flash but a lens that glows while it burns.
func lens(at: Vector3, col: Color) -> void: _p(Fx.STAR, at, Vector3.ZERO, 0.9, 1.3, 0.09, col, 0.0, 1.0, 0.0, _r(-6, 6))

static func _party() -> Color: return Color(CONFETTI[Fx.dice.randi() % CONFETTI.size()])

# ---------- what a shot leaves behind. On top of the simple trails in Skins.MINE ----------
func trail(b: Bullets.B, dt: float) -> void:
	var f := family(b.w)
	var often: float = {"rail": 60.0, "plasma": 16.0, "ion": 20.0, "ice": 18.0, "star": 22.0, "digital": 22.0, "void": 20.0, "bubble": 6.0, "paper": 7.0, "party": 14.0, "goo": 14.0, "prism": 6.0, "cannon": 9.0}.get(f, 0.0)
	if often == 0.0 or Fx.dice.randf() > dt * often: return
	var back := b.vel.normalized()
	var at := m.v3(b.pos - back * b.len * 0.4, 0.2)
	var side := m.v3(back.orthogonal()) * _r(-1, 1)
	match f:
		"rail":          # the line stays in the air for a moment, with a ring now and then
			_p(Fx.SPARK, at, m.v3(back) * 34.0, 0.05, 0.03, 0.3, b.col, 0.0, 12.0)
			if Fx.dice.randf() < 0.22: _p(Fx.RING, at, Vector3.ZERO, 0.1, 0.5, 0.3, b.col)
		"plasma": _p(Fx.SPLAT, at, side * 2.0, b.wid * 0.22, 0.04, 0.4, b.col)
		"ion": _p(Fx.BOLT, at, side.normalized() if side != Vector3.ZERO else Vector3.RIGHT, 0.3, 0.55, 0.12, b.col)
		"ice": _p(Fx.FLAKE, at, side * 1.5, 0.17, 0.05, 0.5, b.col, 0.0, 1.0, 0.0, 4.0)
		"star": _p(Fx.STAR, at, side * 1.5, 0.28, 0.04, 0.35, b.col.lerp(Color.WHITE, 0.4), 0.0, 1.0, 0.0, 3.0)
		"digital": _p(Fx.VOXEL, at, Vector3.ZERO, 0.17, 0.05, 0.3, b.col)
		"void": _p(Fx.RING, at, Vector3.ZERO, b.wid * 0.6, 0.05, 0.3, b.col)
		"bubble": _p(Fx.RING, at, side * 2.0, 0.08, 0.2, 0.4, b.col)
		"paper": _p(Fx.PAPER, at, side * 3.0, 0.14, 0.1, 0.6, Color("f2ead8"), 0.0, 2.0, 0.0, _r(-6, 6))
		"party": _p(Fx.PAPER, at, side * 3.0, 0.12, 0.08, 0.5, _party(), 0.0, 2.0, 0.0, _r(-8, 8))
		"goo": _p(Fx.SPLAT, at, side, 0.14, 0.04, 0.45, b.col)
		"prism": _p(Fx.VOXEL, at, side, 0.1, 0.02, 0.25, b.col, 0.0, 1.0, 0.0, 8.0)
		"cannon": _p(Fx.SMOKE, at, side, 0.12, 0.4, 0.35, DUST)

# ---------- where it lands. Few particles: fast guns hit thirty times a second ----------
func impact(b: Bullets.B) -> void:
	var d := m.v3(-b.vel.normalized())
	_land(b.w)
	hit(landing(b.w), m.v3(b.pos, 0.6), d, clampf(0.55 + b.r * 1.1, 0.7, 1.8) * Growth.flash(b.w), b.col)
	if b.hit == "splash" and b.w.has("crit"): _p(Fx.STAR, m.v3(b.pos, 0.7), Vector3.ZERO, 0.6, 2.2, 0.2, Color.WHITE)

## at: where, d: away from the target, k: size.
func hit(f: String, at: Vector3, d: Vector3, k: float, col: Color) -> void:
	match f:
		"tracer": _spray(at, d, 2, 17.0, 0.9, PALE, 0.05, 0.2)
		"scatter":
			_spray(at, d, 2, 15.0, 1.2, GOLD, 0.055, 0.24)
			_p(Fx.SMOKE, at, d * 2.0, 0.15, 0.5 * k, 0.3, DUST)
		"cannon":
			_p(Fx.FIRE, at, d * 2.0, 0.3 * k, 0.75 * k, 0.28, Color("ff8a3a"), 0.0, 2.0, 0.0, _r(-2, 2))
			_p(Fx.RING, at, Vector3.ZERO, 0.2, 1.0 * k, 0.18, Color("ffd9a0"))
			_spray(at, d, 3, 15.0, 1.3, GOLD, 0.07, 0.3)
		"rail":
			_p(Fx.STAR, at, Vector3.ZERO, 0.5, 2.0 * k, 0.18, PALE)
			_p(Fx.RING, at, Vector3.ZERO, 0.2, 1.5 * k, 0.25, col)
			_spray(at, -d, 5, 28.0, 0.35, PALE, 0.06, 0.25)          # out of the other side
		"plasma":
			_p(Fx.SPLAT, at, Vector3.ZERO, 0.3 * k, 1.15 * k, 0.32, col)
			_bits(Fx.SPLAT, at, 3, 8.0, 0.2, 0.45, col, 4.0)
		"ion":
			for i in 3: _p(Fx.BOLT, at, Fx.rnd3(0.0), 0.4 * k, 0.9 * k, 0.16, col)
			_p(Fx.DASH, at, Vector3.ZERO, 0.2, 0.9 * k, 0.2, col, 0.0, 1.0, 0.0, 8.0)
		"ice":
			_p(Fx.FLAKE, at, Vector3.ZERO, 0.3 * k, 0.9 * k, 0.35, col, 0.0, 1.0, 0.0, 2.0)
			_bits(Fx.VOXEL, at, 2, 8.0, 0.14, 0.35, Color.WHITE)
		"flame":
			_p(Fx.FIRE, at, d * 2.0, 0.2 * k, 0.55 * k, 0.3, Color("ff8a3a"), 0.0, 2.0, -3.0, _r(-2, 2))
			_spray(at, d, 1, 7.0, 1.4, Color("ffc46a"), 0.05, 0.4)
		"prism":
			_bits(Fx.VOXEL, at, 2, 9.0, 0.18, 0.3, col)
			_p(Fx.STAR, at, Vector3.ZERO, 0.2, 0.7 * k, 0.12, col)
		"star":
			_p(Fx.STAR, at, Vector3.ZERO, 0.3, 1.2 * k, 0.2, col.lerp(Color.WHITE, 0.3), 0.0, 1.0, 0.0, 5.0)
			_bits(Fx.STAR, at, 2, 8.0, 0.2, 0.35, col)
		"digital":
			for i in 3: _p(Fx.VOXEL, at + Vector3(roundf(_r(-2, 2)) * 0.3, 0, roundf(_r(-2, 2)) * 0.3), Vector3.ZERO, 0.28, 0.2, _r(0.12, 0.3), col, i * 0.03)
		"void":
			_p(Fx.RING, at, Vector3.ZERO, 1.9 * k, 0.1, 0.28, col)
			for i in 3:
				var o := Fx.rnd3(0.0) * 1.8
				_p(Fx.SPARK, at + o, -o * 5.0, 0.06, 0.02, 0.2, col, 0.0, 0.5)
		"bubble":
			_p(Fx.DASH, at, Vector3.ZERO, 0.4 * k, 1.1 * k, 0.2, col, 0.0, 1.0, 0.0, 2.0)
			_bits(Fx.RING, at, 3, 7.0, 0.12, 0.3, col)
		"paper":
			_bits(Fx.PAPER, at, 3, 8.0, 0.19, 0.6, Color("f2ead8"))
			_spray(at, d, 1, 9.0, 1.0, col)
		"party":
			for i in 3: _bits(Fx.PAPER, at, 1, 9.0, 0.16, 0.6, _party())
		"pop":
			_bits(Fx.SPLAT, at, 3, 8.0, 0.2, 0.35, PALE, 5.0)
		"goo":
			_p(Fx.SPLAT, at, Vector3.ZERO, 0.25 * k, 0.9 * k, 0.4, col)
			_bits(Fx.SPLAT, at, 2, 6.0, 0.16, 0.5, col, 5.0)
		"wave":
			_p(Fx.RING, at, Vector3.ZERO, 0.3, 1.3 * k, 0.26, col)
			_p(Fx.RING, at, Vector3.ZERO, 0.1, 0.8 * k, 0.26, col, 0.07)
		"beam":          # molten metal
			_p(Fx.FLASH, at, Vector3.ZERO, 0.5 * k, 0.9 * k, 0.07, col)
			_spray(at, d, 1, 16.0, 1.1, col.lerp(PALE, 0.5), 0.06, 0.3)
		"blade": _spray(at, d, 3, 16.0, 0.5, PALE, 0.05, 0.22)
		_:
			_p(Fx.FLASH, at, Vector3.ZERO, 0.2, 0.7 * k, 0.09, col)
			_spray(at, d, 2, 11.0, 0.9, col)
