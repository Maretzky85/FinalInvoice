class_name Armour
extends RefCounted
## What stands between a shot and the hull of an enemy: a blue shield (ward) and steel plates. Kinds of damage matter only here.
const WARD := {"energy+": 1.5, "kinetic+": 1.0, "energy": 1.5, "kinetic": 0.5, "ion": 3.0}
const PLATE := {"energy+": 1.0, "kinetic+": 1.25, "energy": 0.75, "kinetic": 1.25, "ion": 0.5}
var e: Enemy
var thick := 0.0            ## taken off every hit that is not kinetic
var plate := false          ## kinetic x1.25, energy x0.75
var ward := 0.0             ## shield points, a share of the hp (data: "shield": 0.35)
var ward_max := 0.0
var ward_hit := 0.0

func _init(of: Enemy) -> void: e = of

## Takes its share out of the enemy's health.
func fit(d: Dictionary) -> void:
	thick = float(d.get("armor", 0.0))
	plate = d.get("plate", thick > 0.0)
	var share := float(d.get("shield", 0.0))
	ward_max = e.hp_max * share if share < 1.0 else 0.0        # rivals have shields of their own, in points
	ward = ward_max
	e.hp_max -= ward_max

func strengthen(points: float) -> void:
	ward_max = points
	ward = points

## The part of a hit that reaches the hull.
func absorb(d: float, cls: String) -> float:
	if ward > 0.0:
		d = _shield(d, cls)
		if d <= 0.0: return 0.0
	if not cls.begins_with("kinetic"): d = maxf(d * 0.4, d - thick)
	if plate:
		if cls == "energy": e.m.teach("plate")
		return d * PLATE.get(cls, 1.0)
	return d * (0.6 if cls == "ion" else 1.0)

func _shield(d: float, cls: String) -> float:
	var k: float = WARD.get(cls, 1.0)
	e.m.tally.dealt += minf(ward, d * k)
	ward -= d * k
	if ward_hit <= 0.0: Sfx.play("hit_armor", -16.0, 1.7)
	ward_hit = 0.12
	if cls == "kinetic": e.m.teach("ward")
	if ward > 0.0: return 0.0
	d = -ward / k
	ward = 0.0
	e.m.fx.p(Fx.RING, e.m.v3(e.pos, 0.6), Vector3.ZERO, e.r * 0.8, e.r * 2.0 + 0.6, 0.35, Color("7ab8ff"))
	for i in 8: e.m.fx.p(Fx.VOXEL, e.m.v3(e.pos, 0.6), Fx.rnd3() * 9.0, 0.26, 0.05, 0.5, Color("9accff"), 0.0, 2.5, 0.0, randf_range(-9, 9))
	Sfx.play("hit_armor", -6.0, 0.7)
	return d
