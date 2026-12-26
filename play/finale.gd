class_name Finale
extends RefCounted
## How a big boss ends: the music steps back, light leaks out, everything is pulled in, time almost stops, and then the last blast.
## Boss counts the seconds and decides when it is dead; this is only the show. Slow motion stretches real time, not game time, so the flight is the same without it.
const HOLD := 0.25             ## game seconds before the blast when time almost stops: 0.25 / 0.2 = 1.25 s, as long as boss_charge.wav
const PULL := 1.1              ## game seconds before the blast when the light starts to flow in
const WORLD := {"earth": "ffc46a", "moon": "bfe8ff", "mars": "ff9a4a", "ledger": "4ae0ff", "rift": "b8a0ff", "haven": "ffe07a", "beta": "e8a0ff"}
var m: Mission
var b: Boss
var col: Color
var held := false

func _init(boss: Boss) -> void:
	b = boss
	m = b.m
	col = Color(WORLD.get(str(b.def.get("id", "")).get_slice("_", 0), "ffe0a0"))
	if not b.mini and m.bosses.size() < 2: Sfx.calm(6.0)

static func _r(x: float, y: float) -> float: return Fx.dice.randf_range(x, y)

## Every step while it falls apart. to_go = game seconds until the blast.
func step(dt: float, to_go: float) -> void:
	var at := b.position + Vector3(0, 1.2, 0)
	var size := minf(b.reach, 4.0)
	if Fx.dice.randf() < dt * (3.0 if b.mini else 7.0):         # light through the cracks
		var a := _r(0, TAU)
		m.fx.p(Fx.CONE, at, Vector3(cos(a), 0, sin(a)), 0.2 * size, _r(0.6, 1.1) * size, 0.2, col)
	if to_go < PULL:
		var u := 1.0 - to_go / PULL
		for i in 1 + int(u * 2.0):
			if Fx.dice.randf() > dt * 60.0: continue
			var o := Fx.rnd3(0.1).normalized() * size * _r(1.8, 3.2)
			m.fx.p(Fx.SPARK, at + o, -o * 3.4, 0.09, 0.05, 0.28, col, 0.0, 0.3)
		if Fx.dice.randf() < dt * 12.0: m.fx.p(Fx.STAR, at, Vector3.ZERO, size * (0.5 + u), size * 0.3, 0.2, col.lerp(Color.WHITE, 0.4), 0.0, 1.0, 0.0, 3.0)
	if not b.mini and not held and to_go < HOLD:
		held = true
		m.slow(0.2, HOLD / 0.2)
		if m.state == "play": Sfx.alert("boss_charge", -2.0, false)

## Beams, rings, a rain of embers, and a second and third blast behind the first.
func blast() -> void:
	var at := b.position + Vector3(0, 1.2, 0)
	var size := minf(b.reach, 4.0)
	var n := 6 if b.mini else 9
	var turn := _r(0, TAU)
	for i in n:
		var a := turn + TAU * i / n + _r(-0.12, 0.12)
		m.fx.p(Fx.CONE, at, Vector3(cos(a), 0, sin(a)), size * 0.6, size * _r(1.6, 2.8), 0.24, col, _r(0.0, 0.05))
	m.fx.p(Fx.STAR, at, Vector3.ZERO, size, size * 3.2, 0.22, Color.WHITE, 0.0, 1.0, 0.0, 1.5)
	for i in (18 if b.mini else 60) / (1 + Gfx.level()):
		m.fx.p(Fx.SPARK, at, Fx.rnd3(0.8) * _r(14, 38), 0.12, 0.05, _r(0.9, 2.0), col.lerp(Color.WHITE, _r(0, 0.5)), _r(0, 0.1), 1.3, 5.0)
	if b.mini:
		Sfx.play("boom_huge", 2.0)
		return
	for i in 7:
		var o := Fx.rnd3(0.1) * size * 1.5
		var wait := 0.15 + i * 0.11
		m.fx.p(Fx.FLASH, at + o, Vector3.ZERO, 1.5, 5.5, 0.18, Color(1, 0.88, 0.6), wait)
		m.fx.p(Fx.RING, at + o, Vector3.ZERO, 0.6, 5.0, 0.45, col, wait)
		for k in 3: m.fx.p(Fx.FIRE, at + o + Fx.rnd3() * 1.2, o * 0.8 + Fx.rnd3() * 2.0, 0.9, 2.4, _r(0.6, 1.0), Color(1, 0.5, 0.15), wait + k * 0.03, 1.8, -1.5, _r(-2, 2))
	m.slow(0.3, 1.3)
	Sfx.play("boss_final")
	Sfx.calm(1.6)
