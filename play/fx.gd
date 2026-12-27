class_name Fx
extends Node3D
## All particles. A particle costs one write when it is born; the shader does the rest.
const FIRE := 0
const SPARK := 1
const SMOKE := 2
const RING := 3
const FLASH := 4
const VOXEL := 5
const STAR := 6            ## four-pointed glint
const BOLT := 7            ## a short crackle along the velocity
const FLAKE := 8
const SPLAT := 9
const PAPER := 10          ## a scrap that flutters
const CONE := 11           ## muzzle flame, starts at pos and points along the velocity
const DASH := 12           ## broken ring
const MAX := 3200
const MAX_DEBRIS := 500
static var dice := RandomNumberGenerator.new()      ## own dice: how a flight looks must not change how it goes
var now := 0.0
var mm: MultiMesh
var dm: MultiMesh
var mat: ShaderMaterial
var dmat: ShaderMaterial
var i := 0
var di := 0
var wind := Vector3.ZERO      ## world drift for ground effects

func _init() -> void:
	var q := QuadMesh.new()
	mat = ShaderMaterial.new()
	mat.shader = load("res://play/fx.gdshader")
	mat.render_priority = 5
	mm = _pool(q, mat, MAX)
	var b := BoxMesh.new()
	dmat = ShaderMaterial.new()
	dmat.shader = load("res://play/debris.gdshader")
	dm = _pool(b, dmat, MAX_DEBRIS)

func _pool(mesh: PrimitiveMesh, m: Material, n: int) -> MultiMesh:
	mesh.material = m
	var r := MultiMesh.new()
	r.transform_format = MultiMesh.TRANSFORM_3D
	r.use_colors = true
	r.use_custom_data = true
	r.mesh = mesh
	r.instance_count = n
	for k in n: r.set_instance_transform(k, Transform3D(Vector3.ZERO, Vector3.ZERO, Vector3(-99, 0.01, 0), Vector3.ZERO))
	r.custom_aabb = AABB(Vector3(-100, -60, -100), Vector3(200, 120, 200))
	var n3 := MultiMeshInstance3D.new()
	n3.multimesh = r
	n3.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(n3)
	return r

func step(dt: float) -> void:
	now += dt
	mat.set_shader_parameter("now", now)
	dmat.set_shader_parameter("now", now)

func p(kind: int, pos: Vector3, vel: Vector3, s0: float, s1: float, life: float, col: Color, delay := 0.0, drag := 2.0, grav := 0.0, spin := 0.0) -> void:
	mm.set_instance_transform(i, Transform3D(vel, Vector3(s0, s1, spin), Vector3(now + delay, life, grav), pos))
	mm.set_instance_color(i, col)
	mm.set_instance_custom_data(i, Color(kind, dice.randf(), drag, 0))
	i = (i + 1) % MAX

func chunk(pos: Vector3, vel: Vector3, size: float, life: float, col: Color, grav := 6.0) -> void:
	dm.set_instance_transform(di, Transform3D(vel, Vector3(size * dice.randf_range(0.6, 1.4), size, dice.randf_range(4, 14)), Vector3(now, life, grav), pos))
	dm.set_instance_color(di, col)
	dm.set_instance_custom_data(di, Color(0, dice.randf(), dice.randf(), dice.randf()))
	di = (di + 1) % MAX_DEBRIS

static func rnd3(flat := 0.6) -> Vector3:
	var a := dice.randf() * TAU
	return Vector3(cos(a), dice.randf_range(-flat, flat), sin(a)) * dice.randf_range(0.3, 1.0)

func sparks(pos: Vector3, n: int, speed: float, col: Color, dir := Vector3.ZERO, size := 0.07) -> void:
	for k in n: p(SPARK, pos, (rnd3() + dir) * speed, size, size * 0.5, dice.randf_range(0.2, 0.5), col, 0.0, 3.0)

## The heart of the game. size: 1 = popcorn, 2 = medium, 4 = large, 8+ = boss.
## fire: share of the fireballs and the smoke, for things that do not burn well.
func explode(pos: Vector3, size: float, col := Color(1, 0.5, 0.1), drift := Vector3.ZERO, fire := 1.0) -> void:
	p(FLASH, pos + Vector3(0, 0.5, 0), drift, size * 1.2, size * 3.2, 0.16, Color(1, 0.85, 0.5))
	p(RING, pos, drift, size * 0.4, size * 2.3, 0.4, col)
	var n := int(clampf(4 + size * 3.0, 5, 26) * fire)
	for k in n:
		var d := rnd3() * size * 0.75
		var dl := dice.randf() * 0.05 * size
		var s := size * dice.randf_range(0.35, 0.8)
		p(FIRE, pos + d * 0.6, d * 2.4 + drift, s * 0.45, s, dice.randf_range(0.4, 0.75) + size * 0.05, col, dl, 2.5, -1.5, dice.randf_range(-2, 2))
	for k in int((2 + size) * fire / (1 + Gfx.level())):          # smoke is large and see-through: the dearest part of an explosion
		var d := rnd3() * size
		p(SMOKE, pos + d * 0.5 - Vector3(0, 0.4, 0), d + drift, size * 0.4, size * 1.1, dice.randf_range(0.7, 1.4), Color(0.06, 0.05, 0.09, 0.8), 0.15, 1.5, -1.0, dice.randf_range(-1, 1))
	sparks(pos, int(clampf(6 + size * 6, 6, 50)), 9.0 + size * 4.0, Color(1, 0.75, 0.3), Vector3.ZERO, 0.06 + size * 0.015)
	for k in int(clampf(2 + size * 2, 2, 14)):
		p(VOXEL, pos, rnd3() * (4 + size * 3) + drift, 0.12 + size * 0.03, 0.04, dice.randf_range(0.4, 0.9), col, 0.0, 2.0, 0.0, dice.randf_range(-6, 6))

func debris(pos: Vector3, size: float, col: Color, drift := Vector3.ZERO) -> void:
	for k in int(clampf(3 + size * 4.0, 4, 30)):
		chunk(pos + rnd3() * size * 0.4, rnd3() * (4.0 + size * 3.0) + Vector3(0, dice.randf_range(1, 6), 0) + drift, 0.16 + size * dice.randf_range(0.05, 0.16), dice.randf_range(0.7, 1.5), col.lerp(Color(0.1, 0.1, 0.14), dice.randf() * 0.7))
