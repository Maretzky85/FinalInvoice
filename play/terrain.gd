class_name Terrain
extends Node3D
## Endless scrolling ground made of recycled chunks. Region files override look() and build_chunk().
## A chunk's local space: x -WIDTH/2..WIDTH/2, z 0 (bottom edge) .. -LEN (top edge), y 0 = ground level. Edges must tile with any other chunk of the scene.
const GROUND := -8.0
const LEN := 32.0
const WIDTH := 96.0
const VARIANTS := 6      ## different chunks per scene, repeated in random order
const SHOWN := 4
var speed := 7.0
var speed_to := {}          ## a change of speed under way: {to, by}; by = change per second
var scene := ""
var rng := RandomNumberGenerator.new()
var library := []        # built chunk nodes
var live := []           # chunk nodes on screen, bottom to top
var head := 0            # index of the next chunk
var t := 0.0
var props: Props          ## things that break (play/props.gd); null until a scene is built
var far: Far              ## traffic and battles below (play/far.gd)
var layers: Layers        ## clouds, front shapes, the world below (play/layers.gd)

## Override. Colours: sky (background), fog, fog_near/fog_far (distances from the camera, about 38 at the ground's centre), sun, sun_energy, sun_dir(Vector3), ambient, ambient_energy.
func look(_scene: String) -> Dictionary:
	return {"sky": Color("1a2436"), "ambient": Color("8fa8d0"), "ambient_energy": 0.55, "sun": Color("fff0d8"), "sun_energy": 1.25, "sun_dir": Vector3(-0.5, -1.0, -0.35)}

## Override.
func build_chunk(_scene: String, r: RandomNumberGenerator, _index: int) -> Node3D:
	var k := Kit.new()
	k.outline = 0.0
	k.box(Vector3(0, -0.5, -LEN / 2), Vector3(WIDTH, 1, LEN), Color("2f4a3a"))
	k.glow = true
	for x in range(-40, 41, 8): k.box(Vector3(x, 0.02, -LEN / 2), Vector3(0.08, 0.05, LEN), Color("145a55"))
	k.glow = false
	k.outline = 0.06
	for i in 14:
		var h := r.randf_range(0.5, 2.5)
		k.box(Vector3(r.randf_range(-40, 40), h / 2, -r.randf() * LEN), Vector3(r.randf_range(1, 4), h, r.randf_range(1, 4)), Color("44586a"))
	return k.build()

## Override for animation (waves, blinking).
func tick(_dt: float) -> void: pass

func setup(sc: String, sd: int) -> void:
	rng.seed = sd
	change_scene(sc)

func change_scene(sc: String) -> void:
	scene = sc
	for c in live + library: c.queue_free()
	live.clear()
	library.clear()
	for i in VARIANTS: library.append(build_chunk(sc, rng, i))
	for n in [props, layers, far]: if n: n.queue_free()
	var region: String = get_script().resource_path.get_file().get_basename()
	props = Props.new()
	add_child(props)
	props.setup(region, sc, rng.randi())
	if not props.land.get("kinds", []).is_empty():
		for c in library: props._survey(c)      # now, not in flight
	layers = Layers.new()
	add_child(layers)
	layers.setup(region, sc)
	far = Far.new()
	add_child(far)
	far.setup(region, sc)
	for i in SHOWN: _add(16.0 - i * LEN)

func _add(z: float) -> void:
	if library.is_empty(): return
	var c: Node3D = library.pop_at(rng.randi() % library.size())
	c.position = Vector3(0, GROUND, z)
	add_child(c)
	live.append(c)
	if props: props.dress(c)

## The ground and everything on it.
func move(d: float) -> void:
	for c in live: c.position.z += d
	if props: props.scroll(d)
	if layers: layers.scroll(d)
	if far: far.scroll(d)

func scroll(dt: float) -> void:
	t += dt
	if not speed_to.is_empty():
		speed = move_toward(speed, speed_to.to, speed_to.by * dt)
		if speed == speed_to.to: speed_to = {}
	if far: far.step(dt)
	move(speed * dt)
	if not live.is_empty() and live[0].position.z - LEN > 14.0:
		var c: Node3D = live.pop_front()
		remove_child(c)
		_add(live[-1].position.z - LEN)
		library.append(c)
	tick(dt)

func _exit_tree() -> void:
	for c in library: c.queue_free()

## Many copies of a mesh in one draw call. xf: Array of Transform3D; cols: optional Array of Color (multiplied with vertex colours).
static func scatter(parent: Node3D, mesh: Mesh, xf: Array, cols := []) -> MultiMeshInstance3D:
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.use_colors = not cols.is_empty()
	mm.mesh = mesh
	mm.instance_count = xf.size()
	for i in xf.size():
		mm.set_instance_transform(i, xf[i])
		if not cols.is_empty(): mm.set_instance_color(i, cols[i % cols.size()])
	var n := MultiMeshInstance3D.new()
	n.multimesh = mm
	parent.add_child(n)
	return n

## Changes the speed over some seconds of game time.
func ease_speed(to: float, secs: float) -> void: speed_to = {"to": to, "by": absf(to - speed) / secs}
