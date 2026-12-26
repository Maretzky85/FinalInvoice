class_name Props
extends Node3D
## Buildings and other things on the ground that can be shot to pieces. For the show only: no pay, no combo, and shots fly on through them,
## so they change nothing about the balance. Ground units flatten what stands in their way; a big boom takes its neighbours along.
## The node scrolls with the ground; its instances stay where they were built. Every kind is one MultiMesh.
## Scenery built by a terrain script takes part too: scatter(...).set_meta("break", [radius, height, hit points]).
const CAP := 40
const GROUND := Terrain.GROUND
## Per scene, "region" = every other scene there. kinds, x = strips where they stand (mirrored), n = tries per stretch of 32, tint = colour of the white parts.
const LAND := {
	"earth": {"kinds": ["shed", "gas", "depot", "tower", "crates"], "x": [[6, 17]], "n": 9, "tint": ["d8d0c4", "a8b0b8", "c8a888"]},
	"earth/farms": {"kinds": ["barn", "silo", "hay", "hay", "shed", "gas", "tower"], "x": [[2, 17]], "n": 10, "tint": ["d8c8b0", "b8a898"]},
	"earth/base": {"kinds": ["depot", "drums", "gas", "dish", "crates", "tower"], "x": [[6, 17]], "n": 10, "tint": ["8a9080", "a09888"]},
	"earth/city": {"kinds": ["office", "aircon", "kiosk", "board", "dish", "gas"], "x": [[5.6, 11.4]], "n": 9, "tint": ["5a62a0", "7a5a98", "4a7098"]},
	"earth/blackout": {"kinds": ["office", "aircon", "kiosk", "board", "gas"], "x": [[5.6, 11.4]], "n": 9, "tint": ["4a5a88", "3c5070"]},
	"earth/outskirts": {"kinds": ["shed", "kiosk", "board", "aircon", "gas", "depot"], "x": [[5.6, 11.4]], "n": 9, "tint": ["c8c4bc", "a8b4b8", "c0a898"]},
	"earth/coast": {"kinds": ["boat", "boat", "rig", "buoy", "drums"], "x": [[2.5, 14]], "n": 6, "tint": ["d8d4cc", "a8c0c8", "d0a080"]},
	"earth/storm": {"kinds": ["rig", "buoy", "buoy", "boat"], "x": [[5, 16]], "n": 4, "tint": ["8a88a8"]},
	"moon": {"kinds": ["dome", "solar", "hut", "gas", "dish", "crates"], "x": [[3, 17]], "n": 9, "tint": ["b8bcd0", "9aa0c0", "c0b0a8"]},
	"moon/cemetery": {"kinds": ["crypt", "crypt", "crates", "hut"], "x": [[3, 17]], "n": 5, "tint": ["7ab090", "689880"]},
	"moon/darkside": {"kinds": ["cubes", "pylon", "cell"], "x": [[3, 17]], "n": 7, "tint": ["4a58c8", "7a4ac0"]},
	"moon/void": {"kinds": []},
	"mars": {"kinds": ["derrick", "hut", "pump", "gas", "crates", "drums"], "x": [[3, 17]], "n": 9, "tint": ["c09888", "a88078", "c0a888"]},
	"mars/shrine": {"kinds": ["stall", "hut", "crates", "drums"], "x": [[6, 16]], "n": 7, "tint": ["c090b8", "a880b0"]},
	"mars/payroll": {"kinds": ["rack", "cell", "cubes"], "x": [[3, 17]], "n": 7, "tint": ["4038b0", "2c7a90"]},
	"mars/foundry": {"kinds": ["pump", "gas", "crates", "drums", "depot"], "x": [[2, 17]], "n": 8, "tint": ["a88890", "907880"]},
	"ledger": {"kinds": ["rack", "cubes", "pylon", "cell"], "x": [[3, 17]], "n": 9, "tint": ["2468c0", "2468c0", "8a2a90"]},
	"ledger/vault": {"kinds": ["rack", "cubes", "cell"], "x": [[3, 17]], "n": 9, "tint": ["b06a1c"]},
	"ledger/corrupted": {"kinds": ["cubes", "pylon", "cell"], "x": [[3, 17]], "n": 8, "tint": ["1c8a58", "2a5ac0"]},
	"ledger/audit": {"kinds": ["rack", "cubes", "cell"], "x": [[7, 17]], "n": 7, "tint": ["b02440", "b02440", "8a2a90"]},
	"ledger/core": {"kinds": ["rack", "cubes", "cell"], "x": [[7, 17]], "n": 7, "tint": ["2468c0"]},
	"lost": {"kinds": ["crates", "crates", "stall", "kiosk"], "x": [[4, 17]], "n": 6, "tint": ["b09870", "a07888"]},
	"nofix": {"kinds": ["crates", "drums", "gas", "hut"], "x": [[3, 17]], "n": 6, "tint": ["a08890", "908098"]},
	"queue": {"kinds": ["kiosk", "stall", "aircon"], "x": [[4, 17]], "n": 5, "tint": ["8098c0", "a8a8b8"]},
	"sunset": {"kinds": ["stall", "kiosk", "gas"], "x": [[4, 17]], "n": 5, "tint": ["d090b0", "c0a0c8"]},
	"haven": {"kinds": ["crates", "crates", "kiosk"], "x": [[5, 16]], "n": 6, "tint": ["d8c8a0"]},
	"haven/beach": {"kinds": ["boat", "buoy", "rig"], "x": [[2, 16]], "n": 5, "tint": ["e0dcd0", "c0d8d8"]},
	"beta": {"kinds": ["cubes", "crates", "cell"], "x": [[3, 17]], "n": 6, "tint": ["b040c0", "40a0a0"]}}

class Thing:
	var kind := ""
	var info: Array
	var at: Vector3          ## in this node's space
	var hp := 1.0
	var t := -1.0            ## time since it broke, -1 = standing
	var mms: Array           ## MultiMeshes that show it
	var slot := 0
	var xf: Transform3D
	var chunk: Node3D        ## scenery of a chunk: put back when the chunk returns
	var p: Vector2           ## where it is on the play plane, updated every step
	var r := 1.0
	var tilt := Vector3.ZERO

var land := {}
var tough := 1.0
var things: Array[Thing] = []
var pools := {}              ## kind -> {mms, free}
var shocks := []             ## [centre on the plane, radius now, radius at the end]
var fuses := []              ## [time left, thing's place, radius]
var smokes := []             ## [place, time left]
var maps := {}               ## chunk -> {cell: Vector2(lowest, highest)}
var rng := RandomNumberGenerator.new()
var turn := 0
const STRIP := 2.0
var up: Array[Thing] = []         ## standing and on the screen
var strips := {}                  ## the same by column
var falling: Array[Thing] = []
var fixed := false
var quiet := 0.0

func setup(region: String, scene: String, sd: int) -> void:
	land = LAND.get(region + "/" + scene, LAND.get(region, {}))
	tough = Region.TABLE.get(region, Region.TABLE.moon).scenery          # the small systems are as solid as the Moon
	fixed = region == "ledger" or scene == "payroll"
	rng.seed = sd
	position.y = GROUND
	for k in land.get("kinds", []) + ["rubble"]: if not pools.has(k): _pool(k)

func _pool(k: String) -> void:
	var mesh := PropModels.mesh(k)
	var made := []
	var shade := ArrayMesh.new()           # only the body throws a shadow
	shade.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, mesh.surface_get_arrays(0))
	shade.surface_set_material(0, Kit.body_material())
	for q in ([mesh] if k == "rubble" else [mesh, shade]):
		var mm := MultiMesh.new()
		mm.transform_format = MultiMesh.TRANSFORM_3D
		mm.use_colors = true
		mm.mesh = q
		mm.instance_count = CAP * 2 if k == "rubble" else CAP
		mm.custom_aabb = AABB(Vector3(-60, -5, -20000), Vector3(120, 30, 40000))
		for i in mm.instance_count: mm.set_instance_transform(i, Transform3D(Basis.from_scale(Vector3.ZERO), Vector3.ZERO))
		var n := MultiMeshInstance3D.new()
		n.multimesh = mm
		n.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_SHADOWS_ONLY if q == shade else GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		add_child(n)
		made.append(mm)
	pools[k] = {"mms": made, "free": range(made[0].instance_count)}

## Heights of a chunk in cells of one unit, so that nothing is built into a crater or into a house.
func _survey(c: Node3D) -> Dictionary:
	if maps.has(c): return maps[c]
	var g := {}
	var note := func(x: int, z: int, y0: float, y1: float) -> void:
		var q: Vector2 = g.get(Vector2i(x, z), Vector2(y0, y1))
		g[Vector2i(x, z)] = Vector2(minf(q.x, y0), maxf(q.y, y1))
	var todo := [[c, Transform3D.IDENTITY]]
	while not todo.is_empty():
		var q: Array = todo.pop_back()
		for n in q[0].get_children():
			if not n is Node3D or n.name == "shade": continue
			var xf: Transform3D = q[1] * n.transform
			todo.append([n, xf])
			if n is MeshInstance3D and n.mesh is ArrayMesh:
				for s in n.mesh.get_surface_count():
					if s > 0 and n.mesh.surface_get_material(s) is ShaderMaterial and n.mesh.surface_get_material(s) != Kit.glow_material(): continue
					for v in n.mesh.surface_get_arrays(s)[Mesh.ARRAY_VERTEX]:
						var w: Vector3 = xf * v
						if absf(w.x) < 21.0: note.call(floori(w.x), floori(w.z), w.y, w.y)
			elif n is MultiMeshInstance3D and n.multimesh and n.multimesh.mesh:
				var box: AABB = n.multimesh.mesh.get_aabb()
				for i in n.multimesh.instance_count:
					var b: AABB = xf * n.multimesh.get_instance_transform(i) * box
					if b.size.x > 14.0 or b.size.z > 14.0 or absf(b.get_center().x) > 24.0: continue
					for x in range(floori(b.position.x), floori(b.end.x) + 1):
						for z in range(floori(b.position.z), floori(b.end.z) + 1): note.call(x, z, 0.0, b.end.y)
	maps[c] = g
	return g

## A chunk came in at the top: build on it.
func dress(c: Node3D) -> void:
	var z0 := c.position.z - position.z
	for n in c.get_children():
		if n is MultiMeshInstance3D:
			if not n.has_meta("break"): n.set_meta("break", _judge(n))
			if not n.get_meta("break").is_empty(): _adopt(c, n, z0)
	var kinds: Array = land.get("kinds", [])
	if kinds.is_empty(): return
	var g := _survey(c)
	var taken := []
	var cluster := rng.randf() < 0.4            # sometimes a depot: things that explode, close together
	var hub := Vector2.ZERO
	var keep: Array = c.get_meta("keep", [])
	for i in int(land.n * 2.2) + (4 if cluster else 0):
		var k: String = kinds[rng.randi() % kinds.size()]
		var lane: Array = land.x[rng.randi() % land.x.size()]
		var q := Vector2(rng.randf_range(lane[0], lane[1]) * (1.0 if rng.randf() < 0.5 else -1.0), -rng.randf_range(2.5, Terrain.LEN - 2.5))
		if cluster and i < 7:
			if i == 0: hub = q
			else: q = hub + Vector2.from_angle(rng.randf() * TAU) * rng.randf_range(2.0, 4.6)
			var hot := kinds.filter(func(s): return PropModels.INFO[s].size() > 3)
			if i % 3 != 2 and not hot.is_empty(): k = hot[rng.randi() % hot.size()]
			if absf(q.x) > 18.0 or q.y > -2.0 or q.y < -Terrain.LEN + 2.0: continue
		var info: Array = PropModels.INFO[k]
		var r: float = info[0]
		if taken.any(func(o): return q.distance_to(o[0]) < r + o[1] + 0.15): continue
		if keep.any(func(k0): return k0.has_point(q)): continue
		var lo := 0.0
		var hi := 0.0
		for x in range(floori(q.x - r), floori(q.x + r) + 1):
			for z in range(floori(q.y - r), floori(q.y + r) + 1):
				var v: Vector2 = g.get(Vector2i(x, z), Vector2.ZERO)
				lo = minf(lo, v.x)
				hi = maxf(hi, v.y)
		if hi - lo > 1.0 or hi > 1.2 or lo < -0.8: continue
		if pools[k].free.is_empty(): continue
		taken.append([q, r])
		var th := Thing.new()
		th.kind = k
		th.info = info
		th.r = r
		th.hp = float(info[2]) * tough
		th.mms = pools[k].mms
		th.slot = pools[k].free.pop_back()
		th.at = Vector3(q.x, maxf(0.0, hi) * 0.6 if lo > -0.2 else lo * 0.5, z0 + q.y)
		th.xf = Transform3D(Basis(Vector3.UP, [0.0, PI * 0.5, PI, -PI * 0.5][rng.randi() % 4] + rng.randf_range(-0.12, 0.12)), th.at)
		var tint := Color(land.tint[rng.randi() % land.tint.size()])
		for mm in th.mms:
			mm.set_instance_transform(th.slot, th.xf)
			mm.set_instance_color(th.slot, tint if k in ["rack", "cubes", "pylon", "cell"] else tint.lerp(Color.WHITE, 0.25))
		things.append(th)

## Can this scenery break? Anything solid of a sensible size. [] = no. Ledger blocks are drawn in two halves, so they stay.
func _judge(n: MultiMeshInstance3D) -> Array:
	if fixed or n.multimesh == null or n.multimesh.mesh == null or n.material_override != null or n.multimesh.instance_count == 0 or n.multimesh.instance_count > 60: return []
	var mesh := n.multimesh.mesh
	if mesh.get_surface_count() == 0 or mesh.surface_get_material(0) != Kit.body_material(): return []
	var b: AABB = n.multimesh.get_instance_transform(0) * mesh.get_aabb()
	var w := maxf(b.size.x, b.size.z)
	if w < 0.7 or w > 6.0 or b.size.y < 0.4 or b.size.y > 7.0: return []
	return [clampf((b.size.x + b.size.z) * 0.25, 0.45, 2.2), b.size.y, clampf(b.get_volume() * 4.0, 3.0, 45.0)]

func _adopt(c: Node3D, n: MultiMeshInstance3D, z0: float) -> void:
	var info: Array = n.get_meta("break")
	if not n.has_meta("xf"):
		var a := []
		for i in n.multimesh.instance_count: a.append(n.multimesh.get_instance_transform(i))
		n.set_meta("xf", a)
	var mms := [n.multimesh]
	for s in n.get_children(): if s is MultiMeshInstance3D: mms.append(s.multimesh)
	var all: Array = n.get_meta("xf")
	for i in all.size():
		var xf: Transform3D = all[i]
		for mm in mms: mm.set_instance_transform(i, xf)
		if absf(xf.origin.x) > 21.0: continue
		var th := Thing.new()
		th.kind = "scenery"
		th.info = [info[0], float(info[1]) * xf.basis.get_scale().y, info[2]]
		th.r = info[0]
		th.hp = float(info[2]) * tough
		th.mms = mms
		th.slot = i
		th.xf = xf
		th.chunk = c
		th.at = xf.origin + Vector3(0, 0, z0)
		things.append(th)

## The ground moved.
func scroll(d: float) -> void: position.z += d

## Runs every step, so it is thrifty: places are worked out every third step, and a shot only looks at the strip it flies in.
func step(m: Mission, dt: float) -> void:
	quiet -= dt
	turn = (turn + 1) % 3
	if turn == 0: _sort()
	var shots := m.bullets.mine
	for i in range(turn, shots.size(), 3):
		var b := shots[i]
		for th: Thing in strips.get(floori(b.pos.x / STRIP), []):
			var q := b.pos - th.p
			var r := th.r * 0.8 + b.r
			if absf(q.x) < r and absf(q.y) < r + 0.5: hurt(m, th, b.dmg, b.pos, b.col)
	if turn == 1:
		for e in m.enemies:
			if not e.ground or e.dead: continue
			for th in things:
				if th.t < 0.0 and th.p.distance_squared_to(e.pos) < pow(th.r + e.r * 0.8, 2.0):
					if th.p.y < -13.0: _gone(th)          # not on the screen yet: never was there
					else: wreck(m, th)
	for s in shocks:
		s[1] += dt * 34.0
		for th in up: if th.t < 0.0 and th.p.distance_to(s[0]) < s[1]: wreck(m, th)
	shocks = shocks.filter(func(s): return s[1] < s[2])
	for f in fuses:
		f[0] -= dt
		if f[0] <= 0.0:
			for th in up: if th.t < 0.0 and Vector2(th.at.x - f[1].x, th.at.z - f[1].z).length() < f[2] + th.r: wreck(m, th)
	fuses = fuses.filter(func(f): return f[0] > 0.0)
	for s in smokes:
		s[1] -= dt
		if randf() < dt * 7.0: m.fx.p(Fx.SMOKE, s[0] + position + Vector3(randf_range(-0.4, 0.4), 0.6, 0), Vector3(0.5, 1.6, m.terrain.speed * 0.8), 0.5, 1.7, 1.5, Color(0.07, 0.06, 0.09, 0.55), 0.0, 0.5, -0.6, randf_range(-1, 1))
	smokes = smokes.filter(func(s): return s[1] > 0.0)
	for th in falling:            # it sinks and leans over
		if th.slot < 0: continue
		th.t += dt
		var u := clampf(th.t / 0.4, 0.0, 1.0)
		var b := Basis.from_euler(th.tilt * u) * Basis.from_scale(Vector3(1.0 + 0.1 * u, maxf(0.02, 1.0 - u * u), 1.0 + 0.1 * u)) * th.xf.basis
		_show(th, Transform3D(b if u < 1.0 else Basis.from_scale(Vector3.ZERO), th.xf.origin))
	falling = falling.filter(func(th): return th.slot >= 0 and th.t < 0.4)

## Onto the play plane at half their height, into strips; what left the screen is given back.
func _sort() -> void:
	up.clear()
	strips.clear()
	var keep: Array[Thing] = []
	var ck := Mission.CAM_H
	for th in things:
		if th.slot < 0: continue
		var z := th.at.z + position.z
		if z > 22.0:
			_gone(th)
			continue
		keep.append(th)
		if z < -34.0: 
			th.p = Vector2(th.at.x, -99)
			continue
		var k := ck / (ck - GROUND - th.at.y - float(th.info[1]) * 0.5)
		th.p = Vector2(th.at.x * k, Mission.CAM_Z + (z - Mission.CAM_Z) * k)
		if th.t >= 0.0 or th.p.y < -15.0 or th.p.y > 13.0: continue
		up.append(th)
		for x in range(floori((th.p.x - th.r - 0.4) / STRIP), floori((th.p.x + th.r + 0.4) / STRIP) + 1):
			if not strips.has(x): strips[x] = []
			strips[x].append(th)
	things = keep

func _show(th: Thing, xf: Transform3D) -> void:
	for mm in th.mms: mm.set_instance_transform(th.slot, xf)

func _gone(th: Thing) -> void:
	if th.slot < 0: return
	if th.chunk == null:
		_show(th, Transform3D(Basis.from_scale(Vector3.ZERO), th.xf.origin))
		pools[th.kind].free.append(th.slot)
	elif th.t < 0.0 and th.p.y < -13.0: _show(th, Transform3D(Basis.from_scale(Vector3.ZERO), th.xf.origin))
	th.slot = -1
	th.t = 9.0

func hurt(m: Mission, th: Thing, dmg: float, at: Vector2, col: Color) -> void:
	if th.t >= 0.0: return
	th.hp -= dmg
	if randf() < 0.35: m.fx.sparks(position + th.at + Vector3((at.x - th.p.x) * 0.6, float(th.info[1]) * 0.7, 0), 2, 6.0, col)
	if th.hp <= 0.0: wreck(m, th)

func wreck(m: Mission, th: Thing) -> void:
	if th.t >= 0.0: return
	th.t = 0.0
	th.tilt = Vector3(randf_range(-0.3, 0.3), 0, randf_range(-0.3, 0.3))
	var boom: bool = th.info.size() > 3
	var at := position + th.at + Vector3(0, float(th.info[1]) * 0.4, 0)
	var drift := Vector3(0, 0, m.terrain.speed)
	falling.append(th)
	if th.r < 0.85 and not boom:                  # small stuff only crumbles
		m.fx.debris(at, 0.6, Color("8a7a70"), drift)
		m.fx.p(Fx.SMOKE, at, drift, 0.4, 1.3, 0.8, Color(0.1, 0.09, 0.11, 0.6), 0.0, 1.0)
		if quiet <= 0.0:
			quiet = 0.07
			Sfx.play("part_break", -16.0, 1.3)
		_ruin(th)
		return
	m.fx.explode(at, th.r * (1.35 if boom else 0.8), Color(1, 0.42, 0.12), drift)
	m.fx.debris(at, th.r * 0.8, Color("8a7a70"), drift)
	if quiet <= 0.0:
		quiet = 0.07
		Sfx.play("boom_ground", -5.0 if boom else -10.0, 0.85 if boom else 1.15)
	m.shake(0.12 if boom else 0.05)
	m.tally.razed += 1
	if boom: fuses.append([0.14, th.at, 2.6 + th.r])
	if smokes.size() < 7: smokes.append([th.at, 3.5])
	_ruin(th)

func _ruin(th: Thing) -> void:
	var free: Array = pools.rubble.free
	var slot: int = free.pop_front()              # a ring: the oldest ruin makes room
	free.append(slot)
	var mm: MultiMesh = pools.rubble.mms[0]
	mm.set_instance_transform(slot, Transform3D(Basis(Vector3.UP, randf() * TAU) * Basis.from_scale(Vector3.ONE * th.r * 1.05), th.at))
	mm.set_instance_color(slot, Color.WHITE)

## Splash damage from a shot or a falling wreck.
func blast(m: Mission, p: Vector2, rad: float, dmg: float) -> void:
	for th in up: if th.t < 0.0 and th.p.distance_to(p) < rad + th.r: hurt(m, th, dmg, p, Color("ffb35a"))

## A beam from p along d.
func line(m: Mission, p: Vector2, d: Vector2, hw: float, dmg: float) -> void:
	for th in up:
		if th.t >= 0.0: continue
		var q := th.p - p
		if q.dot(d) > 0.0 and q.dot(d) < 26.0 and absf(q.cross(d)) < hw + th.r * 0.8: hurt(m, th, dmg, p + d * q.dot(d), Color.WHITE)

## A ring that runs outwards and flattens everything.
func shock(p: Vector2, rad: float) -> void: shocks.append([p, 0.0, rad])
