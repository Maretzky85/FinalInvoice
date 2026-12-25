class_name Stage
extends Node3D
## Camera, light and weather of a flight: everything between the battlefield and the eye.
var m: Mission
var cam: Camera3D
var env: Environment
var sun: DirectionalLight3D
var weather: Weather            ## null in the shop preview
var trauma := 0.0               ## shaking, 0..1.25
var wide := 0.0                 ## 0..1: the camera steps back for a boss. For the eye only: aiming uses Mission.CAM_H and CAM_Z

func start(mission: Mission) -> void:
	m = mission
	m.add_child(self)
	cam = Camera3D.new()
	cam.keep_aspect = Camera3D.KEEP_WIDTH
	cam.fov = 64.0
	cam.near = 1.0
	cam.far = 150.0
	add_child(cam)
	cam.current = true
	step(0.0)
	env = Environment.new()
	env.background_mode = Environment.BG_COLOR
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.glow_enabled = true
	env.glow_intensity = 0.55
	env.glow_bloom = 0.05
	env.glow_hdr_threshold = 1.05
	env.glow_blend_mode = Environment.GLOW_BLEND_MODE_ADDITIVE
	var we := WorldEnvironment.new()
	we.environment = env
	add_child(we)
	sun = DirectionalLight3D.new()
	sun.shadow_enabled = not m.preview
	sun.directional_shadow_mode = DirectionalLight3D.SHADOW_ORTHOGONAL
	sun.directional_shadow_max_distance = 75.0
	sun.shadow_opacity = 0.75
	add_child(sun)
	if not m.preview:
		weather = Weather.new()
		add_child(weather)

func shake(n: float) -> void: trauma = minf(1.25, trauma + n)

## Colours, fog and weather of a scene (Terrain.look).
func look(sc: String) -> void:
	var l := m.terrain.look(sc)
	env.background_color = l.get("sky", Color("10141f"))
	env.ambient_light_color = l.get("ambient", Color("8fa8d0"))
	env.ambient_light_energy = float(l.get("ambient_energy", 0.55))
	sun.light_color = l.get("sun", Color.WHITE)
	sun.light_energy = float(l.get("sun_energy", 1.25))
	var d: Vector3 = l.get("sun_dir", Vector3(-0.5, -1, -0.35))
	sun.look_at_from_position(Vector3.ZERO, d, Vector3.UP if absf(d.normalized().y) < 0.99 else Vector3.RIGHT)
	env.fog_enabled = l.has("fog")
	if l.has("fog"):
		env.fog_mode = Environment.FOG_MODE_DEPTH
		env.fog_light_color = l.fog
		env.fog_light_energy = 1.0
		env.fog_density = float(l.get("fog_density", 0.7))
		env.fog_depth_begin = float(l.get("fog_near", 38.0))
		env.fog_depth_end = float(l.get("fog_far", 75.0))
	if weather: weather.start(m, sc, l)

func step(dt: float) -> void:
	trauma = maxf(0.0, trauma - dt * 1.6)
	var s := trauma * trauma * float(Game.settings.get("shake", 1.0)) * 0.9
	var sway: float = m.player.pos.x * 0.14 if m.player else 0.0
	wide = move_toward(wide, 1.0 if m.bosses.any(func(b): return b == null or b.entering or b.dying > 0.0) else 0.0, dt * 0.7)
	var far := smoothstep(0.0, 1.0, wide)
	cam.position = Vector3(sway + randf_range(-s, s), Mission.CAM_H * (1.0 + 0.13 * far), Mission.CAM_Z + 2.2 * far + randf_range(-s, s))
	cam.look_at(Vector3(sway * 0.85 + randf_range(-s, s) * 0.3, 0, -1.8))
	cam.rotation.z += randf_range(-s, s) * 0.02
	if m.grav: m.grav.cam()
