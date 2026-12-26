class_name Copilot
extends RefCounted
## The co-pilot at work (core/crew.gd). Acts alone, never needs a button. One method per person, called every step while the pilot is in control.
const LOW := 0.35                ## Nanny Darn: hull at which she starts, and what she mends
const PATCH := 0.30
const GUN := 0.35                ## Grandma Vortex: seconds between shots, her part of the pilot's firepower, how far she sees
const SHARE := 0.2
const SIGHT := 16.0
const HONK := 15.0               ## the Goose: rest between honks, reach, how many bullets make it angry
const REACH := 5.0
const MANY := 5
var m: Mission
var d := {}
var cd := 0.0
var quiet := 0.0                 ## no words until then
var did := 0                     ## times something was done
var gun := {}
var hit := 0.0

static func of(mission: Mission) -> Copilot:
	if mission.preview or not DB.has("crew", Crew.aboard()): return null
	var c := Copilot.new()
	c.m = mission
	c.d = DB.item("crew", Crew.aboard())
	if c.d.id == "gran":
		c.gun = Arms.of({"id": "pulse", "lvl": 1})
		c.hit = float(Contracts.strength().dps) * SHARE * GUN
	return c

func step(dt: float) -> void:
	cd -= dt
	quiet -= dt
	if m.player.dead or not m.player.control: return
	call(d.id)

func _did(rest: float) -> void:
	cd = rest
	did += 1
	if quiet > 0.0: return
	quiet = 25.0
	m.say(d.says[did % d.says.size()], d.who)

func darn() -> void:
	var p := m.player
	if did > 0 or p.hull > p.hull_max * LOW: return
	p.heal(p.hull_max * PATCH)
	m.comic("PATCHED!", p.pos + Vector2(0, -3), 1.2, Color(d.col))
	_did(0.0)

func gran() -> void:
	if cd > 0.0: return
	var p := m.player.pos
	var best: Enemy = null
	var near := SIGHT
	for e in m.enemies:
		if e.dead or e.off or e.pos.y < p.y + 0.8 or e.pos.distance_to(p) >= near: continue
		best = e
		near = e.pos.distance_to(p)
	if best == null: return
	var deg := rad_to_deg((best.pos - p).angle()) + 90.0
	m.player.guns.shot(gun, p + Vector2(0, 0.8), deg, hit / float(gun.dmg), Color(d.col))          # adds itself to the bullets
	_did(GUN)

func goose() -> void:
	if cd > 0.0: return
	var p := m.player.pos
	if m.bullets.foe.filter(func(b): return b.pos.distance_to(p) < REACH).size() < MANY: return
	m.bullets.clear_near(p, REACH)
	m.fx.p(Fx.RING, m.v3(p), Vector3.ZERO, 1.0, REACH * 2.0, 0.35, Color(d.col))
	m.comic("HONK!", p + Vector2(0, -3), 1.6, Color(d.col))
	_did(HONK)
