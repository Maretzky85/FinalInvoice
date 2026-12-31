class_name Duty
extends HudPart
## The small print of a job: riders (data/riders) and their display. What has to be done is a Job (play/jobs).
## The mission calls the hooks below; anything a story mission needs does not depend on this. New rider effect: add a key to "fx" and use fx() here.
var kind := ""
var job: Job
var riders := []
var effects := {}
var region := "earth"
var rng := RandomNumberGenerator.new()
var hits := 0
var goal_t := 0.0               ## seconds since the start, for the opening card
var pulse := 0.0
# riders
var fuel := 0.0
var tank := 0.0
var ammo_cost := 0.0
var home_t := 0.0
var dark: ColorRect

static func wanted(d: Dictionary) -> bool: return (d.has("kind") and not d.get("story", false)) or not d.get("riders", []).is_empty()

func start(mission: Mission) -> void:
	m = mission
	m.def = m.def.duplicate(true)
	kind = m.def.get("kind", "")          # "" = a story mission with small print of the pilot's own
	region = m.def.get("region", "earth")
	riders = m.def.get("riders", []).map(func(id): return DB.item("riders", id)).filter(func(r): return not r.is_empty())
	for r in riders: effects.merge(r.fx)
	rng.seed = randi()
	var tune: Dictionary = m.def.get("tune", {})
	m.diff.dmg = float(m.diff.dmg) * float(tune.get("dmg", 1.0))
	m.tally.wage = float(tune.get("pay", 1.0))
	m.diff.hp = float(m.diff.hp) * fx("foe_hp", 1.0)
	m.diff.fire = float(m.diff.fire) * fx("foe_fire", 1.0)
	job = Job.make(self)
	job.start()

func fx(k: String, def = 0.0): return effects.get(k, def)
func has(k: String) -> bool: return effects.has(k)
func small() -> float: return float(Region.of(region).shot) * float(m.diff.dmg)

# ---------- set-up hooks ----------
func loadout(lo: Dictionary) -> Dictionary:
	if not has("union"): return lo
	lo = lo.duplicate()
	for sl in ["left", "right"]:
		if lo.get(sl) == null: lo[sl] = {"id": Region.of(region).loan[0], "lvl": Region.of(region).loan[1]}
	return lo

func begin() -> void:
	var p := m.player
	if has("no_shield"):
		p.sh = {}
		p.shield = 0.0
	if has("power"): p.power *= float(fx("power"))
	if has("union"):
		var sides := p.guns.list.filter(func(g): return g.sl in ["left", "right"])
		if sides.is_empty():      # a ship without sidekick mounts: the front gun crosses the picket line
			for g in p.guns.list: g.w.rate = float(g.w.rate) * 0.7
		else:
			p.guns.list = sides
			for g in p.guns.list:
				g.w.rate = float(g.w.rate) * float(fx("union"))
				g.w.energy = float(g.w.energy) / float(fx("union")) * 1.3
	if has("fuel"):
		tank = float(fx("fuel"))
		fuel = tank
	if has("dark"): _dark()
	job.begin()

## Everything but a torch beam and whatever glows by itself disappears.
func _dark() -> void:
	dark = ColorRect.new()
	dark.set_anchors_and_offsets_preset(PRESET_FULL_RECT)
	dark.mouse_filter = MOUSE_FILTER_IGNORE
	var s := Shader.new()
	s.code = "shader_type canvas_item;
uniform sampler2D scr : hint_screen_texture, filter_nearest;
uniform vec2 at = vec2(0.5, 0.8); uniform float aspect = 1.78; uniform float on = 0.0; uniform float flash = 0.0;
void fragment() {
	vec3 c = texture(scr, SCREEN_UV).rgb;
	vec2 d = (SCREEN_UV - at) * vec2(aspect, 1.0);
	float lamp = smoothstep(0.24, 0.05, length(d));
	float up = -d.y; float beam = smoothstep(0.0, 0.08, up) * smoothstep(0.95, 0.25, up) * smoothstep(0.20 * up + 0.07, 0.10 * up, abs(d.x));
	float hi = max(c.r, max(c.g, c.b)); float lo = min(c.r, min(c.g, c.b));
	float lit = smoothstep(0.62, 0.9, hi) * smoothstep(0.12, 0.45, hi - lo + step(0.92, lo));
	float k = clamp(max(max(lamp, beam * 0.95), lit) + flash, 0.0, 1.0);
	COLOR = vec4(c * mix(1.0, mix(0.085, 1.0, k), on), 1.0);
}"
	var sm := ShaderMaterial.new()
	sm.shader = s
	dark.material = sm

# ---------- in flight ----------
func step(dt: float) -> void:
	fit()
	goal_t += dt
	pulse = maxf(0.0, pulse - dt * 3.0)
	var p := m.player
	var playing: bool = m.state == "play" and not p.dead
	if has("fuel") and playing:
		fuel = maxf(0.0, fuel - dt * (0.45 if not m.bosses.is_empty() else 1.0))
		if fuel <= 0.0: p.hurt(p.hull_max * 0.05 * dt + p.shield * dt, p.pos, true, 0.0, "rule:fuel")
	if has("ammo") and playing and p.input.fire and p.overtime_t <= 0.0: ammo_cost = minf(1.0, ammo_cost + dt * float(fx("ammo")))
	if has("overtime") and playing and p.overtime >= 100.0: p.use_overtime()
	home_t -= dt
	if dark: _light()
	job.step(dt, playing)
	modulate.a = move_toward(modulate.a, 0.3 if _under() else 1.0, dt * 5.0)
	queue_redraw()

func _under() -> bool:
	return (Rect2(0, 120, EDGE + 24 + CARD_W, size.y - 500.0) if _card_on() else Rect2(0, 230, 380, 330)).has_point(spot(m.v3(m.player.pos))) and not m.player.dead

func spot(q: Vector3) -> Vector2:
	return m.stage.cam.unproject_position(q) * size / Vector2(get_viewport().get_visible_rect().size)

func _light() -> void:
	if dark.get_parent() == null:       # below the displays, above the world
		m.hud.get_parent().add_child(dark)
		m.hud.get_parent().move_child(dark, 0)
	var s := spot(m.v3(m.player.pos)) / size
	dark.material.set_shader_parameter("at", s)
	dark.material.set_shader_parameter("aspect", size.x / maxf(1.0, size.y))
	dark.material.set_shader_parameter("on", clampf((goal_t - 1.6) * 1.5, 0.0, 1.0))
	dark.material.set_shader_parameter("flash", clampf(m.stage.trauma * 0.5 - 0.12, 0.0, 0.5) + m.hud.fl)

func event(e: Dictionary) -> void: job.event(e)
func bait() -> Vector2: return job.bait()

## Every ordinary enemy passes here once.
func spawned(e: Enemy, ev: Dictionary) -> void:
	if e.def.get("scaled", false):
		var q := float(Region.of(region).scaled)
		e.hp_max *= q
		e.hp = e.hp_max
		e.def = e.def.duplicate(true)
		e.def.pay = float(e.def.pay) * float(Region.of(region).wage)
		for g in e.def.get("guns", []): g.dmg = float(g.get("dmg", 6)) * float(Region.of(region).shot) / 6.0
		e.battery.list = e.def.get("guns", [])
	job.spawned(e, ev)
	if has("gild") and not (e.def.get("scaled", false) and e.battery.list.is_empty()): e.gilded = true      # not the scenery
	if has("tempo") and not e.ground: e.tempo = float(fx("tempo"))
	if has("big"):
		var k := float(fx("big"))
		e.scale *= k
		e.r *= sqrt(k) if k > 1.0 else k * 1.15
		e.reach *= k
		e.extra = e.extra.map(func(c): return [c[0] * k, c[1] * k, c[2] * k])
		e.battery.list = e.battery.list.map(func(g):
			var h: Dictionary = g.duplicate()
			h.size = float(g.get("size", 0.36)) * (1.35 if k > 1.0 else 0.85)
			return h)

func killed(e: Enemy) -> void:
	var part := not e.lone()
	if has("fuel"): fuel = minf(tank, fuel + (4.0 if part else [0.9, 2.4, 5.0][clampi(int(e.size_n()) - 1, 0, 2)]))
	if has("overtime"): m.player.add_overtime((1.2 + e.size_n() * 1.1) * float(fx("overtime")))
	if part: return
	if e.gilded: m.pickups.add("coin", e.pos, int(float(e.def.get("pay", 10)) * m.tally.wage * 0.8))
	if has("boom") and not e.def.has("blast"):
		var rad := float(fx("boom"))
		m.chain(e, e.pos, rad, maxf(e.hp_max, small() * 2.0))
		m.fx.p(Fx.FIRE, m.v3(e.pos, 0.3), Vector3.ZERO, rad * 0.4, rad * 0.9, 0.35, Color("ffb35a"))
		if e.pos.distance_to(m.player.pos) < rad * 0.85: m.player.hurt(small() * 1.6, e.pos, false, 0.0, "rule:boom")
	if has("revenge") and not e.off and e.pos.distance_to(m.player.pos) > 6.0 and e.pos.y < m.player.pos.y:
		var at := e.pos
		m.pending.append([0.22, func():
			if m.state == "play": m.bullets.shoot(at, (m.player.pos - at).angle(), 7.5, small(), 0.42, Color("ff7ad0"), 1, 0.0, 0, "rule:revenge")])
	job.killed(e)

## The player was hit (not by a steady beam).
func hit() -> void:
	hits += 1
	if has("deposit") and hits * float(fx("deposit")) <= 0.81: m.comic("-%d%% DEPOSIT" % int(float(fx("deposit")) * 100), m.player.pos + Vector2(0, 2.5), 0.7, Color("ff5a6a"))

## One of the player's shots left through the top of the screen.
func missed(b) -> void:
	if not has("boomerang") or home_t > 0.0 or absf(b.pos.x) > 15.0 or m.state != "play": return
	home_t = randf_range(0.35, 0.8)
	var from := Vector2(b.pos.x, -14.0)
	m.bullets.shoot(from, (m.player.pos + Vector2(randf_range(-4, 4), 0) - from).angle(), 9.5, small(), 0.38, Color("ffd23a"), 10, 0.0, 0, "rule:duty")

func take(c: Dictionary) -> bool: return job.take(c)
func boss_dead(b: Boss) -> void: job.boss_dead(b)
func hold() -> bool: return job.hold()

func close(r: Dictionary) -> void:
	r.cuts = []
	job.close(r)
	if has("deposit") and hits > 0: r.cuts.append(["Deposit withheld (%d hit%s)" % [hits, "" if hits == 1 else "s"], -minf(0.8, hits * float(fx("deposit")))])
	if ammo_cost > 0.0: r.cuts.append(["Ammunition, itemised", -ammo_cost])

# ---------- display ----------
func paint(p: Player, W: float, H: float, blink: bool) -> void:
	if m.state == "dead" or m.state == "done": return
	var warn := m.hud.warn_t > 0.0
	job.paint(W, blink)
	if _card_on(): return _card(H)          # they stand where the goal and the names are later
	var y := 456.0                  # below the streak levels of the normal HUD
	var g := job.goal()
	if not g.is_empty():
		_goal(g, y)
		y += 104.0
	_riders(y, blink)
	if not warn: _clock(W, blink)

func _goal(g: Array, y: float) -> void:
	var col: Color = g[2]
	panel(Rect2(EDGE + 24, y, 300, 92), col)
	txt(Vector2(EDGE + 48, y + 32), g[0], 24, col)
	var k := 1.0 + 0.18 * pulse
	draw_set_transform(Vector2(EDGE + 48, y + 76), 0.0, Vector2(k, k))
	txt(Vector2.ZERO, g[1], 40, Color.WHITE)
	draw_set_transform(Vector2.ZERO)
	if g[3] >= 0.0: bar(Rect2(EDGE + 176, y + 54, 124, 14), g[3], col)

func _riders(y: float, blink: bool) -> void:
	for r in riders:
		var c := Color(r.color)
		var note := ""
		var u := -1.0
		if r.fx.has("fuel"):
			u = fuel / tank
			note = "EMPTY!" if fuel <= 0.0 else ""
			if u < 0.25 and blink: c = Color("ff4a4a")
		elif r.fx.has("deposit"): note = "+%d%%" % int(round(100.0 * maxf(0.0, float(r.pay) - hits * float(r.fx.deposit))))
		elif r.fx.has("ammo"): note = "+%d%%" % int(round(100.0 * (float(r.pay) - ammo_cost)))
		draw_rect(Rect2(EDGE + 24, y, 6, 28), c)
		txt(Vector2(EDGE + 40, y + 24), str(r.name).to_upper(), 22, c, F, HORIZONTAL_ALIGNMENT_LEFT, -1, 8)
		var w := F.get_string_size(str(r.name).to_upper(), 0, -1, 22).x
		if note != "": txt(Vector2(EDGE + 54 + w, y + 24), note, 22, Color.WHITE, F, HORIZONTAL_ALIGNMENT_LEFT, -1, 8)
		if u >= 0.0: bar(Rect2(EDGE + 44, y + 34, 200, 12), u, c)
		y += 54.0 if u >= 0.0 else 36.0

func _clock(W: float, blink: bool) -> void:
	var q := job.clock()
	if q.is_empty(): return
	var y := 74.0 if m.bosses.is_empty() else 176.0
	txt(Vector2(0, y), q[0], 68, Color("ff4a4a") if q[1] and blink else Color("ffd23a"), F, HORIZONTAL_ALIGNMENT_CENTER, W, 16)
	if q[2] != "": txt(Vector2(0, y + 32), q[2], 26, Color.WHITE, F, HORIZONTAL_ALIGNMENT_CENTER, W)

## The small print, one card each, in the left column: the middle belongs to the ship, the first enemies are already there. Afterwards the names stay (_riders).
const CARD_T := 1.7              ## s after the start
const CARD_W := 440.0
func _reading() -> float: return 3.0 + 1.6 * riders.size()
func _card_on() -> bool: return goal_t > CARD_T and goal_t < CARD_T + _reading() and m.state in ["play", "intro"]

func _card(H: float) -> void:
	var t0 := goal_t - CARD_T
	var a := clampf(minf(t0 * 5.0, (_reading() - t0) * 4.0), 0.0, 1.0)
	var rows := [["YOUR JOB", str(m.def.goal), Color("28e6ff"), ""]] if m.def.has("goal") else []
	for r in riders: rows.append([str(r.name).to_upper(), str(r.desc), Color(r.color), "+%d%%" % int(round(float(r.pay) * 100))])
	var tall := rows.map(func(q): return 58.0 + T.get_multiline_string_size(q[1], HORIZONTAL_ALIGNMENT_LEFT, CARD_W - 52, 24).y)
	var all := 0.0
	for h in tall: all += h + 12.0
	var y := maxf(120.0, H - 396.0 - all)       # ends above the radio
	for i in rows.size():
		var q: Array = rows[i]
		var u := ease(clampf((t0 - 0.16 * i) * 4.0, 0.0, 1.0), 0.25)
		draw_set_transform(Vector2(EDGE + 24 - (1.0 - u) * (CARD_W + EDGE + 40), y), 0.0, Vector2.ONE)
		panel(Rect2(0, 0, CARD_W, tall[i]), Color(q[2], a))
		txt(Vector2(28, 36), q[0], 28, Color(q[2], a), F, HORIZONTAL_ALIGNMENT_LEFT, -1, int(8 * a))
		if q[3] != "": txt(Vector2(CARD_W - 124, 36), q[3], 28, Color(Color("ffd23a"), a), F, HORIZONTAL_ALIGNMENT_RIGHT, 100, int(8 * a))
		draw_multiline_string(T, Vector2(28, 74), q[1], HORIZONTAL_ALIGNMENT_LEFT, CARD_W - 52, 24, -1, Color(1, 1, 1, a))
		y += tall[i] + 12.0
	draw_set_transform(Vector2.ZERO)
