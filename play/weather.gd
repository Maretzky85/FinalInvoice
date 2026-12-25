class_name Weather
extends Node3D
## Weather and the time of day: the light moves on during a flight, and it can rain, storm, snow or blow sand. For the eye and ear only.
## Which one a mission gets depends on its id, so a story mission always looks the same and contracts vary.
## late = the light at the end of the flight (keys as in Terrain.look, plus turn = degrees the sun wanders). fall: [kind, colour, alpha]. bolt = lightning.
const DAYS := {
	"earth/coast": [{"late": {"sun": "ffb070", "sun_energy": 1.05, "ambient": "b088a0", "turn": 40}}, {"late": {"sun": "c8d8e8", "sun_energy": 0.7}, "fall": ["rain", "d8ecf4", 0.30]}],
	"earth/farms": [{"late": {"sun": "b08ad0", "sun_energy": 0.8, "ambient": "6a62a8", "ambient_energy": 0.55, "turn": 45}}, {"late": {"sun": "a890a0", "sun_energy": 0.6, "ambient": "68608a"}, "fall": ["rain", "e8d0c8", 0.26], "bolt": true}],
	"earth/city": [{"fall": ["rain", "a8b8ff", 0.34], "bolt": true}, {"fall": ["rain", "a8b8ff", 0.34]}, {"late": {"sun": "ff9ad0", "sun_energy": 0.9, "ambient": "8a68b0"}}],
	"earth/blackout": [{"fall": ["rain", "a0c0e0", 0.36], "bolt": true}, {}],
	"earth/outskirts": [{"late": {"sun": "98a0b8", "sun_energy": 0.5, "ambient": "687090"}, "fall": ["rain", "dce8f0", 0.28]}, {"late": {"sun": "ffb888", "sun_energy": 0.95, "ambient": "a08898", "turn": 45}}],
	"earth/base": [{"late": {"sun": "fff0d0", "sun_energy": 1.35, "ambient": "a0a8c0", "turn": -40}}, {"fall": ["snow", "f0f4ff", 0.5]}],
	"earth/storm": [{"fall": ["rain", "a8a8e0", 0.36], "bolt": true}],
	"moon": [{"late": {"sun": "b8c8ff", "sun_energy": 0.8, "turn": 55}}, {"late": {"sun": "ffe0b0", "turn": -50}}],
	"moon/cemetery": [{"fall": ["snow", "a0ffd0", 0.30]}],
	"mars": [{"late": {"sun": "ff8a5a", "sun_energy": 0.8, "ambient": "80508a", "turn": 50}}, {"fall": ["sand", "e8a880", 0.30]}],
	"mars/storm": [{"fall": ["sand", "f0b890", 0.28], "bolt": true}],
	"mars/foundry": [{"fall": ["ash", "ff9a4a", 0.7]}],
	"mars/payroll": [{}],
	"mars/shrine": [{"fall": ["ash", "ffd080", 0.6]}, {"late": {"sun": "ffa0d0", "sun_energy": 0.8, "turn": 40}}],
	"ledger/corrupted": [{"bolt": true}],
	"nofix": [{"fall": ["rain", "c0a8c0", 0.22]}, {}],
	"queue": [{"fall": ["snow", "e0e8ff", 0.4]}, {}],
	"sunset/lawn": [{"late": {"sun": "ff7a90", "sun_energy": 0.9, "turn": 45}}],
	"haven/beach": [{"late": {"sun": "ffb070", "sun_energy": 1.0, "turn": 45}}, {}]}
const KIND := {"rain": 0, "snow": 1, "sand": 2, "ash": 3}
const CODE := """shader_type spatial;
render_mode unshaded, blend_mix, depth_draw_never, depth_test_disabled, shadows_disabled, fog_disabled;
uniform vec3 tint : source_color;
uniform float alpha = 0.3;
uniform int kind = 0;
uniform float clock = 0.0;
varying vec3 w;
float h(vec2 p) { p = fract(p * vec2(0.1031, 0.1030)); p += dot(p, p.yx + 33.33); return fract((p.x + p.y) * p.x); }
void vertex() { w = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz; }
void fragment() {
	float a = 0.0;
	for (int i = 0; i < 3; i++) {
		float k = float(i); vec2 p = w.xz * (1.0 + 0.35 * k) + k * 17.3;
		if (kind == 0) {
			p.x += p.y * 0.12; vec2 c = vec2(0.55, 5.5); p.y -= clock * (46.0 + 9.0 * k); vec2 id = floor(p / c); p.y += h(vec2(id.x, k)) * 5.5; id = floor(p / c); vec2 f = fract(p / c);
			a = max(a, step(0.72, h(id + k)) * (1.0 - smoothstep(0.02, 0.10, abs(f.x - 0.5))) * smoothstep(0.0, 0.3, f.y) * (1.0 - smoothstep(0.36, 0.42, f.y)));
		} else if (kind == 2) {
			p.y += p.x * 0.25; vec2 c = vec2(9.0, 0.6); p.x -= clock * (24.0 + 8.0 * k); vec2 id = floor(p / c); p.x += h(vec2(id.y, k)) * 9.0; id = floor(p / c); vec2 f = fract(p / c);
			a = max(a, step(0.6, h(id + k)) * (1.0 - smoothstep(0.0, 0.35, abs(f.y - 0.5))) * smoothstep(0.0, 0.4, f.x) * (1.0 - smoothstep(0.5, 0.9, f.x)) * 0.7);
		} else {
			float up = kind == 3 ? -1.0 : 1.0; p.y -= clock * (7.0 + 2.0 * k) * up; p.x += sin(clock * 0.8 + p.y * 0.5 + k) * 0.5; vec2 id = floor(p / 2.2); vec2 f = fract(p / 2.2) - 0.5; vec2 o = (vec2(h(id + k), h(id + k + 7.0)) - 0.5) * 0.7;
			float r = kind == 3 ? 0.035 : 0.055; a = max(a, step(0.55, h(id + 3.0)) * (1.0 - smoothstep(r * 0.5, r, length(f - o))) * (kind == 3 ? 0.5 + 0.5 * sin(clock * 5.0 + h(id) * 40.0) : 1.0));
		}
	}
	ALBEDO = tint * (kind == 3 ? 1.4 : 1.0); ALPHA = a * alpha;
}"""
static var shader: Shader
var m: Mission
var from := {}
var day := {}
var mat: ShaderMaterial
var sheet: MeshInstance3D
var noise: AudioStreamPlayer
var clock := 0.0
var next_bolt := 6.0
var flash := 0.0
var thunder := -1.0
var turned := Quaternion.IDENTITY

func start(mission: Mission, scene: String, look: Dictionary) -> void:
	m = mission
	from = look
	var region: String = m.terrain.get_script().resource_path.get_file().get_basename()
	var all: Array = DAYS.get(region + "/" + scene, DAYS.get(region, [{}]))
	day = all[0] if m.def.get("story", false) else all[posmod(hash(str(m.def.get("id", "")) + scene), all.size())]
	turned = m.stage.sun.quaternion
	if sheet: sheet.queue_free()
	if noise: noise.queue_free()
	sheet = null
	noise = null
	if day.has("fall"):
		if shader == null:
			shader = Shader.new()
			shader.code = CODE
		mat = ShaderMaterial.new()
		mat.shader = shader
		mat.render_priority = 3                    # under every shot
		mat.set_shader_parameter("kind", KIND[day.fall[0]])
		mat.set_shader_parameter("tint", Color(day.fall[1]))
		mat.set_shader_parameter("alpha", day.fall[2])
		var pm := PlaneMesh.new()
		pm.size = Vector2(56, 60)
		pm.material = mat
		sheet = MeshInstance3D.new()
		sheet.mesh = pm
		sheet.position = Vector3(0, 3, -6)
		sheet.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		sheet.visible = Gfx.level() < 2
		add_child(sheet)
		if day.fall[0] == "rain" and not Sfx.muted and not m.preview:
			noise = AudioStreamPlayer.new()
			noise.stream = Sfx._stream("res://audio/rain.wav")
			noise.bus = "Effects"
			noise.volume_db = -13.0
			noise.finished.connect(noise.play)
			add_child(noise)
			noise.play()

func step(dt: float) -> void:
	clock += dt
	if sheet: mat.set_shader_parameter("clock", fmod(clock, 600.0))
	var ev: Array = m.def.get("events", [])
	var u := smoothstep(0.1, 0.95, m.t / maxf(1.0, float(ev[-1].t))) if not ev.is_empty() else 0.0
	var late: Dictionary = day.get("late", {})
	var energy := lerpf(float(from.get("sun_energy", 1.25)), float(late.get("sun_energy", from.get("sun_energy", 1.25))), u)
	var amb := lerpf(float(from.get("ambient_energy", 0.55)), float(late.get("ambient_energy", from.get("ambient_energy", 0.55))), u)
	if late.has("sun"): m.stage.sun.light_color = Color(from.get("sun", Color.WHITE)).lerp(Color(late.sun), u)
	if late.has("ambient"): m.stage.env.ambient_light_color = Color(from.get("ambient", Color("8fa8d0"))).lerp(Color(late.ambient), u)
	if late.has("turn"): m.stage.sun.quaternion = Quaternion(Vector3.UP, deg_to_rad(float(late.turn)) * u) * turned
	if day.get("bolt", false) and m.state == "play":
		next_bolt -= dt
		if next_bolt <= 0.0:
			next_bolt = randf_range(9.0, 20.0)
			flash = 1.0
			thunder = randf_range(0.35, 1.1)
		if thunder > 0.0:
			thunder -= dt
			if thunder <= 0.0: Sfx.play("thunder", -5.0, randf_range(0.85, 1.1))
	flash = maxf(0.0, flash - dt * 2.4)
	var f := flash * flash * (1.0 if fmod(flash, 0.36) > 0.14 else 0.35)          # one stutter, no strobe
	m.stage.sun.light_energy = energy + 1.3 * f
	m.stage.env.ambient_light_energy = amb + 0.7 * f
