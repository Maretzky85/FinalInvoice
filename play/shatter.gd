class_name Shatter
extends Node3D
## A boss comes apart: its model is cut into lumps that tear off one by one, fall onto the landscape and flatten what is there.
static var cuts := {}            ## model id -> [[mesh, centre], ...]
var m: Mission
var hold: Node3D                 ## lumps still on the wreck
var loose := []                  ## {n, vel, spin, down}

## Cuts a model into lumps, about n of them. Done while loading.
static func cut(id: String, n := 3) -> Array:
	if cuts.has(id): return cuts[id]
	var root := Kit.model(id)
	var bags := {}               # cell -> {material -> arrays}
	var box := AABB()
	var todo := [[root, Transform3D.IDENTITY]]
	var found := []
	while not todo.is_empty():
		var q: Array = todo.pop_back()
		for c in q[0].get_children():
			if not c is Node3D: continue
			var xf: Transform3D = q[1] * c.transform
			todo.append([c, xf])
			if c is MeshInstance3D and c.mesh is ArrayMesh:
				found.append([c.mesh, xf])
				var b: AABB = xf * c.mesh.get_aabb()
				box = b if found.size() == 1 else box.merge(b)
	for f in found:
		for s in f[0].get_surface_count():
			var a: Array = f[0].surface_get_arrays(s)
			var mat: Material = f[0].surface_get_material(s)
			var v: PackedVector3Array = a[Mesh.ARRAY_VERTEX]
			if a[Mesh.ARRAY_INDEX] != null: continue
			for i in range(0, v.size() - 2, 3):
				var mid: Vector3 = f[1] * ((v[i] + v[i + 1] + v[i + 2]) / 3.0)
				var u := (mid - box.position) / box.size.max(Vector3.ONE * 0.01)
				var cell := Vector2i(clampi(int(u.x * n), 0, n - 1), clampi(int(u.z * n), 0, n - 1))
				if not bags.has(cell): bags[cell] = {}
				if not bags[cell].has(mat): bags[cell][mat] = [PackedVector3Array(), PackedVector3Array(), PackedColorArray(), PackedVector2Array(), PackedVector2Array()]
				var to: Array = bags[cell][mat]
				for j in 3:
					to[0].append(f[1] * v[i + j])
					to[1].append(f[1].basis * a[Mesh.ARRAY_NORMAL][i + j])
					to[2].append(a[Mesh.ARRAY_COLOR][i + j])
					to[3].append(a[Mesh.ARRAY_TEX_UV][i + j])
					to[4].append(a[Mesh.ARRAY_TEX_UV2][i + j])
	root.free()
	var out := []
	for cell in bags:
		var mid := box.position + box.size * Vector3((cell.x + 0.5) / n, 0.5, (cell.y + 0.5) / n)
		var mesh := ArrayMesh.new()
		for mat in bags[cell]:
			var b: Array = bags[cell][mat]
			var a := []
			a.resize(Mesh.ARRAY_MAX)
			var vv: PackedVector3Array = b[0]
			for i in vv.size(): vv[i] -= mid
			a[Mesh.ARRAY_VERTEX] = vv
			a[Mesh.ARRAY_NORMAL] = b[1]
			a[Mesh.ARRAY_COLOR] = b[2]
			a[Mesh.ARRAY_TEX_UV] = b[3]
			a[Mesh.ARRAY_TEX_UV2] = b[4]
			mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, a)
			mesh.surface_set_material(mesh.get_surface_count() - 1, mat)
		out.append([mesh, mid])
	cuts[id] = out
	return out

## The model is swapped for its lumps; it looks the same until they come off.
func begin(mission: Mission, body: Node3D, id: String) -> void:
	m = mission
	hold = Node3D.new()
	add_child(hold)
	for c in cut(id):
		var n := MeshInstance3D.new()
		n.mesh = c[0]
		n.position = c[1]
		hold.add_child(n)
	body.visible = false
	follow(body)

func follow(body: Node3D) -> void: if hold: hold.global_transform = body.global_transform

func left() -> int: return hold.get_child_count() if hold else 0

func drop(push := 1.0) -> void:
	if left() == 0: return
	var n: Node3D = hold.get_children().pick_random()
	var out := (n.global_position - hold.global_position) * Vector3(1, 0, 1)
	n.reparent(self)
	loose.append({"n": n, "vel": out.normalized() * randf_range(2.0, 5.0) * push + Vector3(0, randf_range(1.0, 5.0) * push, 0), "spin": Fx.rnd3() * randf_range(1.5, 4.0), "down": false})
	m.fx.explode(n.global_position, 1.8)

func step(dt: float) -> void:
	for q in loose:
		var n: Node3D = q.n
		if q.down:
			n.position.z += m.terrain.speed * dt
			if n.position.z > 26.0: n.queue_free()
			elif randf() < dt * 6.0: m.fx.p(Fx.SMOKE, n.global_position, Vector3(0.4, 2.0, m.terrain.speed * 0.8), 0.6, 2.0, 1.4, Color(0.07, 0.06, 0.09, 0.6), 0.0, 0.5)
			continue
		q.vel.y -= 13.0 * dt
		n.position += q.vel * dt
		n.rotation += q.spin * dt
		if randf() < dt * 22.0: m.fx.p(Fx.FIRE, n.global_position, Vector3.ZERO, 0.6, 1.3, 0.5, Color(1, 0.5, 0.15), 0.0, 1.0)
		if n.position.y < Terrain.GROUND + 0.6:
			q.down = true
			n.position.y = Terrain.GROUND + 0.4
			m.fx.explode(n.global_position, 2.4, Color(1, 0.45, 0.12), Vector3(0, 0, m.terrain.speed))
			Sfx.play("boom_ground", -2.0, randf_range(0.8, 1.0))
			m.shake(0.25)
			if m.terrain.props: m.terrain.props.blast(m, m.from_ground(Vector2(n.position.x, n.position.z)), 3.2, 400.0)
	if loose.is_empty() and left() == 0: queue_free()
	loose = loose.filter(func(q): return is_instance_valid(q.n) and not q.n.is_queued_for_deletion())
