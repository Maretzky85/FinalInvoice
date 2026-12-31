class_name Wreckage
extends RefCounted
## What flies out of an enemy when it dies: a fuel truck burns, a letter turns into scraps, a file loses its bits.
## Played on top of the ordinary explosion. Only for eye and ear: own dice (Fx.dice), so tools/same.sh must not notice this file.
## "wreck": "<kind>" in data/enemies chooses; without it the region decides (HOME), and plain metal is the rest.
const KINDS := ["metal", "fuel", "lava", "ammo", "paper", "cloth", "bit", "gas", "glass", "spark", "feather", "coin", "void"]
const HOME := {"ledger": "bit", "beta": "bit", "rift": "void"}
## [size of the ordinary explosion, its colour ("" = as always), share of fire in it].
const BLAST := {"fuel": [1.25, "", 1.0], "lava": [1.0, "ff6a1a", 0.6], "ammo": [1.0, "", 0.8], "paper": [0.85, "", 0.35], "cloth": [0.85, "", 0.3], "bit": [0.9, "3ab8ff", 0.0], "gas": [0.9, "a8d8ff", 0.15], "glass": [0.9, "8fe0ff", 0.15],
	"spark": [0.9, "6ab0ff", 0.3], "feather": [0.85, "", 0.25], "coin": [0.9, "ffc23a", 0.4], "void": [0.8, "8a6aff", 0.0]}
const SHARE := [1.0, 0.65, 0.35]       ## of the particles, at high, medium and low graphics
const BUDGET := 90                     ## particles per step: a chain of wrecks must not eat the pool
const GAP := 90                        ## ms between two sounds of one kind
const GOLD := Color("ffd23a")
const SOOT := Color(0.05, 0.04, 0.07, 0.85)
var m: Mission
var fx: Fx
var left := 0
var heard := {}

func _init(mission: Mission) -> void:
	m = mission
	fx = m.fx

func step() -> void: left = BUDGET

static func kind(d: Dictionary) -> String: return d.get("wreck", HOME.get(str(d.get("id", "")).get_slice("_", 0), "metal"))

## The whole death of an enemy. at: where, s: size (1 = small, 3.6 = large), drift: how the ground or the wreck moves on.
func burst(d: Dictionary, at: Vector3, s: float, drift: Vector3) -> void:
	var k := kind(d)
	var b: Array = BLAST.get(k, [1.0, "", 1.0])
	var col := Color(d.get("color", "6a5560"))
	fx.explode(at, s * float(b[0]), Color(1, 0.45, 0.15) if b[1] == "" else Color(b[1]), drift, float(b[2]))
	fx.debris(at, s, col, drift)
	call("_" + k, at, s, drift, col)
	var now := Time.get_ticks_msec()
	if k == "metal" or now - int(heard.get(k, -GAP)) < GAP: return
	heard[k] = now
	Sfx.play("die_" + k, -7.0 + minf(s, 4.0), 1.12 - 0.07 * minf(s, 4.0))

static func _r(a: float, b: float) -> float: return Fx.dice.randf_range(a, b)

func _n(count: float, s: float) -> int: return maxi(1, int(count * (0.6 + 0.4 * s) * SHARE[Gfx.level()]))

func _p(shape: int, at: Vector3, vel: Vector3, s0: float, s1: float, life: float, col: Color, delay := 0.0, drag := 2.0, grav := 0.0, spin := 0.0) -> void:
	if left <= 0: return
	left -= 1
	fx.p(shape, at, vel, s0, s1, life, col, delay, drag, grav, spin)

# ---------- one method per kind ----------
## Hot plates: a few long streaks and one glint.
func _metal(at: Vector3, s: float, c: Vector3, _col: Color) -> void:
	for i in _n(3, s): _p(Fx.SPARK, at, Fx.rnd3() * (16.0 + 5.0 * s) + c, 0.08 + 0.02 * s, 0.03, _r(0.35, 0.7), Color("ffe0a0"), 0.0, 1.6, 9.0)

## A ball that climbs, and black smoke that stays.
func _fuel(at: Vector3, s: float, c: Vector3, _col: Color) -> void:
	for i in _n(6, s):
		var o := Fx.rnd3() * s * 0.5
		_p(Fx.FIRE, at + o, o * 2.0 + c + Vector3(0, _r(3, 7), 0), 0.5 * s, 1.15 * s, _r(0.7, 1.1), Color(1, 0.5, 0.12), i * 0.035, 1.6, -3.0, _r(-2, 2))
	for i in _n(4, s): _p(Fx.SMOKE, at + Fx.rnd3() * s * 0.4, c + Vector3(_r(-1, 1), _r(2, 4), _r(-1, 1)), 0.6 * s, 1.7 * s, _r(1.5, 2.3), SOOT, 0.25 + i * 0.09, 0.8, -1.0, _r(-1, 1))

## Molten drops that arc and stick.
func _lava(at: Vector3, s: float, c: Vector3, _col: Color) -> void:
	for i in _n(7, s): _p(Fx.SPLAT, at, Fx.rnd3(0.9) * (5.0 + 3.0 * s) + c + Vector3(0, 4, 0), 0.2 * s + 0.2, 0.12, _r(0.6, 1.1), Color("ff7a1a").lerp(Color("ffd060"), Fx.dice.randf()), 0.0, 1.2, 12.0)
	_p(Fx.SPLAT, at, c, 0.4 * s, 1.3 * s, 0.5, Color("ff5a14"), 0.04)

## Rounds that go off one after the other, in all directions.
func _ammo(at: Vector3, s: float, c: Vector3, _col: Color) -> void:
	for i in _n(8, s):
		var d := Fx.rnd3(0.3).normalized()
		var wait := 0.05 + i * 0.05
		_p(Fx.SPARK, at + d * 0.4, d * _r(22, 34), 0.09, 0.05, _r(0.25, 0.45), Color("fff0b0"), wait, 0.8)
		if i % 2 == 0: _p(Fx.FLASH, at + d * s * _r(0.4, 1.2) + c * wait, c, 0.3, 1.1, 0.12, Color("ffd080"), wait)

func _paper(at: Vector3, s: float, c: Vector3, _col: Color) -> void:
	for i in _n(10, s): _p(Fx.PAPER, at, Fx.rnd3() * (6.0 + 3.0 * s) + c, _r(0.28, 0.46), 0.26, _r(0.9, 1.7), Color("f2ead8") if i % 4 else Color("c8d4e8"), 0.0, 2.4, 1.0, _r(-7, 7))

## Rags in the colour of the thing, and a puff of dust.
func _cloth(at: Vector3, s: float, c: Vector3, col: Color) -> void:
	for i in _n(8, s): _p(Fx.PAPER, at, Fx.rnd3() * (5.0 + 2.5 * s) + c, _r(0.4, 0.75), 0.4, _r(0.8, 1.4), col.lerp(Color.WHITE, _r(0.0, 0.4)), 0.0, 2.6, 1.5, _r(-5, 5))
	_p(Fx.SMOKE, at, c, 0.5 * s, 1.5 * s, 0.8, Color(0.75, 0.72, 0.68, 0.4))

## Rows of squares that go out one by one.
func _bit(at: Vector3, s: float, c: Vector3, _col: Color) -> void:
	for i in _n(12, s):
		var g := Vector3(roundf(_r(-3, 3)), 0, roundf(_r(-3, 3))) * 0.42 * (0.6 + 0.4 * s)
		_p(Fx.VOXEL, at + g, c + g * 1.5, 0.42, 0.34, _r(0.25, 0.8), Color("5ad0ff") if i % 3 else Color("c8f4ff"), Fx.dice.randf() * 0.15)
	_p(Fx.DASH, at, c, 0.3 * s, 1.9 * s, 0.4, Color("5ad0ff"), 0.0, 1.0, 0.0, 5.0)

## White jets to both sides, then a cold cloud.
func _gas(at: Vector3, s: float, c: Vector3, _col: Color) -> void:
	var a := _r(0, TAU)
	for i in _n(8, s):
		var d := Vector3(cos(a), 0.2, sin(a)) * (1.0 if i % 2 else -1.0)
		_p(Fx.SMOKE, at, (d + Fx.rnd3() * 0.25) * _r(9, 16) + c, 0.4 * s, 1.5 * s, _r(0.7, 1.2), Color(0.88, 0.96, 1.0, 0.9), i * 0.03, 2.4, -0.5, _r(-1, 1))
	_p(Fx.RING, at, c, 0.3 * s, 2.6 * s, 0.5, Color("c8ecff"))

func _glass(at: Vector3, s: float, c: Vector3, _col: Color) -> void:
	for i in _n(9, s):
		var v := Fx.rnd3() * (8.0 + 4.0 * s) + c
		if i % 3: fx.chunk(at, v + Vector3(0, 3, 0), 0.24 + 0.05 * s, _r(0.6, 1.1), Color("c8f0ff"), 9.0)
		else: _p(Fx.STAR, at, v * 0.7, 0.9, 0.4, _r(0.35, 0.8), Color("dff6ff"), Fx.dice.randf() * 0.2, 2.0, 0.0, _r(-8, 8))

func _spark(at: Vector3, s: float, c: Vector3, _col: Color) -> void:
	for i in _n(7, s): _p(Fx.BOLT, at + Fx.rnd3(0.1) * 0.3 * s, Fx.rnd3(0.0), 0.7 * s, 1.3 * s, 0.16, Color("9fd8ff"), i * 0.045)
	_p(Fx.FLASH, at, c, 0.6 * s, 2.0 * s, 0.14, Color("b8e4ff"), 0.12)

func _feather(at: Vector3, s: float, c: Vector3, col: Color) -> void:
	for i in _n(10, s): _p(Fx.PAPER, at, Fx.rnd3() * (4.0 + 3.0 * s) + c, 0.38, 0.28, _r(1.0, 1.9), col.lerp(Color.WHITE, 0.35 if i % 2 else 0.75), 0.0, 3.0, 0.8, _r(-3, 3))

## Small change. Smaller and quicker than real coins, which stay.
func _coin(at: Vector3, s: float, c: Vector3, _col: Color) -> void:
	for i in _n(12, s): _p(Fx.VOXEL if i % 2 else Fx.STAR, at, Fx.rnd3(0.9) * (7.0 + 3.0 * s) + c + Vector3(0, 3, 0), 0.3, 0.16, _r(0.4, 0.7), GOLD, 0.0, 1.6, 10.0, _r(-9, 9))

## In, not out.
func _void(at: Vector3, s: float, c: Vector3, _col: Color) -> void:
	for i in _n(14, s):
		var o := Fx.rnd3(0.1).normalized() * s * _r(1.6, 2.6)
		_p(Fx.SPARK, at + o, -o * 4.2 + c, 0.08, 0.05, 0.24, Color("b8a0ff"), Fx.dice.randf() * 0.1, 0.4)
	_p(Fx.RING, at, c, 2.6 * s, 0.1, 0.32, Color("a08aff"))
	_p(Fx.STAR, at, c, 0.3 * s, 1.7 * s, 0.25, Color("e0d8ff"), 0.3)
