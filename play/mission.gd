class_name Mission
extends Node3D
## One flight. Everything runs in step(dt), so tools can run it faster than real time.
## Game.args.mission = definition (docs/CONTRACT.md). New event types: add a method ev_<key>(event) here.
const CAM_H := 30.0
const CAM_Z := 11.5
var weather: Weather
var wrecks: Array[Shatter] = []      ## bosses falling to bits
var wide := 0.0                     ## 0..1: the camera steps back for a boss. For the eye only: aiming uses the constants above
var omen := {}                      ## the shadow of a boss that is about to arrive: {n, t}
var snap := Snap.new()              ## the photo for the invoice
var melody := 0.0
var pows: Pow                       ## null without a display
var def := {}
var t := 0.0                ## timeline; stands still during bosses
var clock := 0.0
var idx := 0
var player: Player
var enemies: Array = []
var bullets: Bullets
var fx: Fx
var pickups: Pickups
var terrain: Terrain
var lands := {}             ## scene -> terrain built before the flight, for scene events
var cam: Camera3D
var hud: Hud
var env: Environment
var sun: DirectionalLight3D
var diff := {}
var ground_k := CAM_H / (CAM_H - Terrain.GROUND)
var state := "intro"        ## intro, play, outro, dead, done
var st := 0.0
var bosses: Array = []
var graves := []             ## [when to free, enemy]
var pending := []           ## delayed spawns: [time left, callable]
var god := false
var shooting_allowed := true
var collect_all := false
# results
var money := 0.0
var kills := 0
var total := 0
var combo := 0
var combo_t := 0.0
var streak := Streak.new()    ## bonuses for combo levels
var best_combo := 0
var hits := 0
var razed := 0              ## buildings, see Props
var boss_kills := 0
var stats_fury := 0
var dealt := 0.0
var loot := []             ## parts {id, lvl, clause, found}
var elites := 0
var duty: Duty              ## contract kinds and riders; null in story missions
var wage := 1.0             ## pay per wreck multiplier
var crates := {}
var blades := []            ## drawn this frame: [pos, size, colour, age]
# feel
var trauma := 0.0
var slow_t := 0.0
var slow_k := 1.0
var preview := false
var bot = null              ## tools: object with think(mission)
var manual := false         ## tools call step() themselves
var pause_ui: Control
var grav: Gravity = null      ## wells, slopes, frozen time (play/gravity.gd); see gravity()

func _ready() -> void:
	if def.is_empty(): def = Game.args.get("mission", {})
	if not preview and not def.get("events", []).is_empty() and def.get("flanks", true):
		var story: bool = def.get("story", false)
		var nr := int(def.get("order", 9)) if def.get("region", "") == "earth" and story else 9
		def = def.duplicate()                # the first mission is all from the front, the second adds the sides, then from behind too
		def.events = Flanks.mix(def.events, str(def.get("id", "")), 0.0 if nr < 2 else 0.2, 0.0 if nr < 3 else (0.0 if def.get("kind", "") == "escort" else 0.12))
	diff = (Game.diff() if not Game.p.is_empty() else Game.DIFF.normal).duplicate()
	var tries := Game.mercy(def)          # each lost try at a story mission makes the next a little easier
	diff.dmg = float(diff.dmg) * (1.0 - 0.12 * tries)
	diff.hp = float(diff.hp) * (1.0 - 0.08 * tries)
	if Duty.wanted(def) and not preview:
		duty = Duty.new()
		duty.start(self)
	_scene()
	bullets = Bullets.new()
	fx = Fx.new()
	pickups = Pickups.new()
	player = Player.new()
	for n in [bullets, pickups]: n.m = self
	for n in [fx, bullets, pickups, player]: add_child(n)
	streak.m = self
	if not preview and DisplayServer.get_name() != "headless":
		pows = Pow.new()
		pows.m = self
		add_child(pows)
	if preview: return
	Input.joy_connection_changed.connect(_pad_changed)
	player.setup(self, Game.p.ship, duty.loadout(Game.p.loadout) if duty else Game.p.loadout)
	if duty: duty.begin()
	if def.get("kind", "") == "rift": gravity()
	_preload()
	if pows: pows.add("m", Vector2(0, 4), 0.06, -1.6, "ABCDEFGHIKLMNOPRSTUVWYZ!-")      # too small to see: shader and letters are ready before the first wreck
	total = 0
	for e in def.get("events", []):
		if e.has("spawn"): total += int(e.get("n", 1))
	hud = Hud.new()
	hud.m = self
	var layer := CanvasLayer.new()
	add_child(layer)
	layer.add_child(hud)
	if duty: layer.add_child(duty)
	Sfx.play_music(tune())
	Sfx.play("go")
	if not manual and int(Game.p.stats.missions) == 0: hud.hints = ["MOVE: " + ("STICK" if Pad.using_pad else "ARROWS OR WASD") + "      FIRE: HOLD " + Pad.glyph("fire"), "GRAB COINS. KEEP THE COMBO ALIVE: MORE PAY, AND A BONUS AT 10, 30, 60, 100 AND 150 WRECKS", "MISSILE: %s. WAIT FOR THE RED BRACKETS: A FULL LOCK HITS HARDER" % Pad.glyph("missile"), "SHOOT THE FUEL. THE NEIGHBOURS WILL UNDERSTAND"]
	if not manual and not Game.p.flags.get("taught_swap", false) and not player.gun("front").is_empty() and not player.gun("front2").is_empty():
		Game.p.flags["taught_swap"] = true
		hud.hints.append("TWO MAIN GUNS: %s SWAPS THEM. THE SPARE ONE RELOADS BY ITSELF" % Pad.glyph("swap"))
	hud.banner(str(def.get("name", "")).to_upper(), 2.4, Color("28e6ff"))

## Flight music: the mission's own, else that of the small system it is flown in (data/systems), else the region's.
func tune() -> String:
	if def.has("music"): return def.music
	var place: String = def.get("terrain", "")
	if DB.has("systems", place) and DB.item("systems", place).has("music"): return DB.item("systems", place).music
	return DB.item("regions", def.get("region", "earth")).get("music", "earth")

## Builds every model and landscape of this mission now, so nothing stutters in flight.
func _preload() -> void:
	var foes := {}
	for e in def.get("events", []):
		if e.has("spawn"): foes[e.spawn] = true
		if e.has("scene") and not lands.has(e.scene):
			lands[e.scene] = terrain.get_script().new()
			lands[e.scene].setup(e.scene, hash(e.scene))
		if e.has("boss") and DB.has("bosses", e.boss):
			var b := DB.item("bosses", e.boss)
			for q in [b] + b.get("parts", []):
				if q.has("model"): Kit.model(q.model).free()
			Shatter.cut(b.model)
			for ph in b.phases:
				if ph.has("adds"): foes[ph.adds.enemy] = true
	for id in foes:
		if not DB.has("enemies", id): continue
		var d := DB.item("enemies", id)
		Kit.model(d.model).free()
		if d.has("turret"): Kit.model(d.turret).free()
	for k in ["coin", "repair", "shield", "energy", "fury", "crate", "case"]: Kit.model("pickups/" + k).free()

func _scene() -> void:
	var reg: String = def.get("region", "earth")
	if def.has("terrain"): reg = def.terrain
	var path := "res://terrain/%s.gd" % (DB.item("regions", reg).get("terrain", reg) if DB.has("regions", reg) else reg)
	terrain = load(path).new() if ResourceLoader.exists(path) and not preview else Terrain.new()
	add_child(terrain)
	terrain.speed = float(def.get("speed", 7.0))
	if not preview: terrain.setup(def.get("scene", "default"), hash(def.get("id", "x")))
	cam = Camera3D.new()
	cam.keep_aspect = Camera3D.KEEP_WIDTH
	cam.fov = 64.0
	cam.near = 1.0
	cam.far = 150.0
	add_child(cam)
	cam.current = true
	_camera(0.0)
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
	sun.shadow_enabled = not preview
	sun.directional_shadow_mode = DirectionalLight3D.SHADOW_ORTHOGONAL
	sun.directional_shadow_max_distance = 75.0
	sun.shadow_opacity = 0.75
	add_child(sun)
	if not preview:
		weather = Weather.new()
		add_child(weather)
	_look(def.get("scene", "default"))
	Gfx.mission(self)

func _look(sc: String) -> void:
	var l := terrain.look(sc)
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
	if weather: weather.start(self, sc, l)

func _exit_tree() -> void:
	for k in lands:
		for c in lands[k].library: c.free()      # its _exit_tree never runs: it was never in the tree
		lands[k].free()
	lands.clear()

func _camera(dt: float) -> void:
	trauma = maxf(0.0, trauma - dt * 1.6)
	var s := trauma * trauma * float(Game.settings.get("shake", 1.0)) * 0.9
	var sway: float = player.pos.x * 0.14 if player else 0.0
	wide = move_toward(wide, 1.0 if bosses.any(func(b): return b == null or b.entering or b.dying > 0.0) else 0.0, dt * 0.7)
	var far := smoothstep(0.0, 1.0, wide)
	cam.position = Vector3(sway + randf_range(-s, s), CAM_H * (1.0 + 0.13 * far), CAM_Z + 2.2 * far + randf_range(-s, s))
	cam.look_at(Vector3(sway * 0.85 + randf_range(-s, s) * 0.3, 0, -1.8))
	cam.rotation.z += randf_range(-s, s) * 0.02
	if grav: grav.cam()

# ---------- main loop ----------
func _process(dt: float) -> void:
	if manual: return
	dt = minf(dt, 0.05)
	if slow_t > 0.0:
		slow_t -= dt
		dt *= slow_k
	if bot: bot.think(self)
	elif not preview: _read_input()
	if dt > 0.024:
		step(dt * 0.5)
		step(dt * 0.5)
	else: step(dt)
	draw()

func draw() -> void:
	bullets.draw()
	_draw_blades()
	if hud: hud.queue_redraw()

func _read_input() -> void:
	var i := player.input
	i.move = Input.get_vector("left", "right", "up", "down")
	i.fire = Input.is_action_pressed("fire") != bool(Game.settings.get("autofire", false))
	i.special = Input.is_action_just_pressed("special")
	i.fury = Input.is_action_just_pressed("fury")
	i.swap = Input.is_action_just_pressed("swap")
	i.missile = Input.is_action_just_pressed("missile")

func _unhandled_input(e: InputEvent) -> void:
	if preview or manual: return
	if e.is_action_pressed("pause") and pause_ui == null and state in ["play", "intro"]: pause()

func _notification(what: int) -> void:
	if what == NOTIFICATION_APPLICATION_FOCUS_OUT and not preview and not manual and state in ["play", "intro"] and pause_ui == null and is_inside_tree(): pause()

func pause() -> void:
	get_tree().paused = true
	pause_ui = load("res://ui/pause.gd").new()
	pause_ui.process_mode = Node.PROCESS_MODE_ALWAYS
	hud.get_parent().add_child(pause_ui)
	pause_ui.resume.connect(func():
		pause_ui.queue_free()
		pause_ui = null
		get_tree().paused = false)
	pause_ui.abandon.connect(func():
		get_tree().paused = false
		finish(false))

func step(dt: float) -> void:
	clock += dt
	st += dt
	blades.clear()
	bullets.beams.clear()      # here, not in Bullets.step: the player adds them before that runs
	fx.step(dt)
	terrain.scroll(dt)
	match state:
		"intro":
			player.pos = Vector2(0, lerpf(15.0, 4.0, ease(minf(1.0, st / 1.3), 0.3)))
			if st > 1.3:
				state = "play"
				player.control = true
		"play":
			if bosses.is_empty(): t += dt
			_timeline()
		"outro":
			collect_all = true
			if st > 2.2:
				player.control = false
				player.vel = player.vel.lerp(Vector2(0, -40), dt * 2.0)
				player.pos += player.vel * dt
			if st > 3.7: finish(true)
		"dead":
			if st > 2.6: finish(false)
	if state == "done": return
	for q in alerts: q.t += dt
	alerts = alerts.filter(func(q): return q.t < Flanks.WARN)
	for q in pending: q[0] -= dt
	for q in pending.filter(func(q): return q[0] <= 0.0): q[1].call()
	pending = pending.filter(func(q): return q[0] > 0.0)
	player.step(dt)
	if duty: duty.step(dt)
	if grav: grav.step(dt)
	for e in enemies:
		if not e.dead and e.boss == null: e.step(dt * e.tempo)
	bullets.step(dt)
	if terrain.props: terrain.props.step(self, dt)
	_ram(dt)
	for w in wrecks: w.step(dt)
	wrecks = wrecks.filter(func(w): return is_instance_valid(w) and not w.is_queued_for_deletion())
	if weather: weather.step(dt)
	snap.step(self, dt)
	if pows: pows.step(dt)
	if not omen.is_empty():
		omen.t += dt
		omen.n.position = Vector3(lerpf(-9.0, 2.0, omen.t / 2.2), -2.6, lerpf(24.0, -36.0, omen.t / 2.2))
		if omen.t > 2.2:
			omen.n.queue_free()
			omen = {}
	if not preview: _music(dt)
	enemies = enemies.filter(func(e): return not e.dead)
	while not graves.is_empty() and graves[0][0] < clock: graves.pop_front()[1].queue_free()
	pickups.step(dt)
	if combo > 0:
		combo_t -= dt * (0.0 if state != "play" else (0.35 if not bosses.is_empty() else 1.0))
		if combo_t <= 0.0: break_combo(true)
	_camera(dt)
	if hud: hud.step(dt)

func _timeline() -> void:
	var ev: Array = def.get("events", [])
	while idx < ev.size() and float(ev[idx].t) <= t:
		var e: Dictionary = ev[idx]
		idx += 1
		for k in ["spawn", "boss", "say", "warn", "drop", "speed", "scene", "music", "well", "rift"]:
			if e.has(k): call("ev_" + k, e)
		if duty and e.has("duty"): duty.event(e)
		if e.has("boss"): break
	if state == "play" and idx >= ev.size() and bosses.is_empty() and pending.is_empty():
		if duty and duty.hold(): return
		var busy := enemies.any(func(e): return not e.dead)
		if not busy or t > float(ev[-1].t if ev.size() else 0) + 14.0:
			wrap_up()

## Ends the flight: no more shooting, collect everything, fly off.
func wrap_up(text := "CONTRACT FULFILLED", col := Color("7dffb0"), music := "win") -> void:
	if state != "play": return
	idx = def.get("events", []).size()
	pending.clear()
	state = "outro"
	st = 0.0
	shooting_allowed = false
	bullets.clear_foe(true)
	Sfx.play_music(music)
	hud.banner(text, 2.4, col)
	if not wrecks.is_empty(): hud.ban.t = -0.9            # first the boss comes down

# ---------- events ----------
func ev_spawn(e: Dictionary) -> void: spawn(e)
func ev_well(e: Dictionary) -> void: gravity().add_well(e.well)
func ev_rift(e: Dictionary) -> void: gravity().event(e.rift)
func ev_say(e: Dictionary) -> void: say(e.say, e.get("who", "handler"))
func ev_warn(e: Dictionary) -> void:
	hud.warning(e.warn)
	Sfx.play("warn")
func ev_drop(e: Dictionary) -> void: pickups.add(e.drop, Vector2(float(e.get("x", 0)), -13), 20)
func ev_speed(e: Dictionary) -> void: terrain.ease_speed(float(e.speed), 1.5)
func ev_music(e: Dictionary) -> void: Sfx.play_music(e.music)
func ev_scene(e: Dictionary) -> void:
	white(1.0, Color.WHITE)
	Sfx.play("glitch")
	if lands.has(e.scene):
		var sp := terrain.speed
		var change := terrain.speed_to
		terrain.queue_free()
		terrain = lands[e.scene]
		lands.erase(e.scene)
		terrain.speed = sp
		terrain.speed_to = change
		add_child(terrain)
	else: terrain.change_scene(e.scene)
	_look(e.scene)

func ev_boss(e: Dictionary) -> void:
	var d := DB.item("bosses", e.boss)
	if d.is_empty(): return
	var mini: bool = e.get("mini", false)
	hud.warning("%s\n%s" % [["INCOMING INVOICE", "SOMETHING OVERDUE", "A LARGE ITEM"][absi(hash(e.boss)) % 3], "Look at the ground. That shadow is not yours."])
	hud.warn_t = 1.4
	_omen(d)
	Sfx.play("boss_warn")
	var reg: Dictionary = DB.item("regions", def.get("region", "earth"))
	Sfx.play_music(d.get("music", "boss_mini" if mini else reg.get("boss_music", "boss_earth")))
	bosses.append(null)
	pending.append([2.2, func():
		var b: Boss = Rival.new() if d.get("rival", false) else Boss.new()
		add_child(b)
		b.start(self, d, mini, float(e.get("hp", 1.0)))
		hud.present(str(d.name).to_upper(), str(d.get("title", "")), int(float(d.get("pay", 500)) * wage), 1.1)
		bosses[-1] = b
		enemies.append(b)
		if duty: duty.spawned_boss(b)
		Sfx.play("boss_enter")])

## {"spawn": id, n, form, x, gap, y, side, move{}, guns[], hp}
func spawn(e: Dictionary) -> void:
	var d: Dictionary = DB.item("enemies", e.spawn)
	if d.is_empty(): return
	if e.has("move") or e.has("guns"):
		d = d.duplicate()
		if e.has("move"):
			var mv: Dictionary = d.get("move", {}).duplicate() if not e.move.has("type") else {}
			mv.merge(e.move, true)
			d.move = mv
		if e.has("guns"): d.guns = e.guns
	var n := int(e.get("n", 1))
	var cx := float(e.get("x", 0.0))
	var gap := float(e.get("gap", 0.0))
	var r := float(d.get("r", 1.0))
	var w := maxf(r * 2.4, 2.4)
	var side: String = e.get("side", "")
	var lead := 0.0
	if e.get("flank", false):
		lead = Flanks.WARN
		for s in (["left", "right"] if side == "cross" else [side]): alerts.append({"side": s, "at": cx if s == "back" else float(e.get("y", -6.0)), "t": 0.0})
		Sfx.play("flank_warn", -7.0, 0.84 if side == "back" else 1.0)
		if side == "back": teach("back")
	for i in n:
		var u := i - (n - 1) / 2.0
		var p := Vector2(cx + u * w, -20.0)
		var delay := i * gap
		match e.get("form", "line"):
			"v": p.y -= absf(u) * w * 0.7
			"arc": p.y -= (n * n / 4.0 - u * u) * 0.5
			"col":
				p.x = cx
				delay = i * (gap if gap > 0.0 else 0.45)
			"rand": p = Vector2(randf_range(-12.5, 12.5), -20.0 - randf() * (8.0 if gap == 0.0 else 0.0))
			"pair": p = Vector2((-1.0 if i % 2 else 1.0) * maxf(3.0, absf(cx) if cx != 0.0 else 8.0), -20.0 - (i / 2) * w)
			"sides": p = Vector2((-1.0 if i % 2 else 1.0) * (12.5 - (i / 2) * w), -20.0 - (i / 2) * 1.5)
			"wall": p.x = lerpf(-13.0, 13.0, 0.5 if n == 1 else float(i) / (n - 1))
		if d.get("move", {}).get("type", "") == "strafe" and side == "": side = "left" if cx <= 0.0 else "right"
		var from := side
		if side == "cross": from = "left" if i % 2 else "right"
		if e.get("flank", false): delay = lead + i * 0.42
		if side == "back": p = Vector2(clampf(cx + (0.9 if i % 2 else -0.9), -13.5, 13.5), 13.0 + r)
		elif from in ["left", "right"]:
			p = Vector2(-20.0 if from == "left" else 20.0, float(e.get("y", d.get("move", {}).get("y", -7))))
			if delay == 0.0: delay = i * 0.5
		elif not (d.get("ground", false) and e.get("form", "") == "rand"): p.x = clampf(p.x, -14.0, 14.0)
		var make := func():
			var en := Enemy.new()
			add_child(en)
			en.setup(self, d, p, float(e.get("hp", 1.0)))
			enemies.append(en)
			en.unpaid = e.get("unpaid", false)
			if duty: duty.spawned(en, e)
			if e.get("elite", false) or (not en.unpaid and elites < 2 and clock > 20.0 and not d.get("ground", false) and d.get("size", "s") == "m" and randf() < 0.05): en.make_elite()
		if delay <= 0.0: make.call()
		else: pending.append([delay, make])

# ---------- combat events ----------
func killed(e: Enemy) -> void:
	if e.boss == null and not (e is Boss):
		kills += 1
	else: boss_kills += 0
	combo += 1
	snap.wreck(self, e)
	if pows and e.size_n() < 2.0 and combo % 9 == 0: pows.add("m", e.pos, 2.6)
	if pows and snap.burst > 6.0 and pows.big_gap <= 0.0 and bosses.is_empty():
		pows.big_gap = 5.0
		pows.gap = 0.0
		pows.add("xl", e.pos.lerp(Vector2(0, -3), 0.5), 6.2)
	combo_t = 3.6
	best_combo = maxi(best_combo, combo)
	streak.wreck(e)
	if duty: duty.killed(e)
	if terrain.props: terrain.props.blast(self, e.pos, 1.0 + e.size_n(), 9.0 * e.size_n() * terrain.props.tough)      # the wreck comes down on something
	if grav: grav.killed(e)
	var pay := 0.0 if e.unpaid else float(e.def.get("pay", 10)) * wage
	earn(pay * multiplier())
	player.add_fury(1.2 + e.size_n() * 1.1)
	var s := e.size_n()
	var coins := int(s * 1.6) if s > 1.0 else (1 if randf() < 0.3 else 0)
	if e.unpaid: coins = 0
	for i in coins: pickups.add("coin", e.pos + Vector2(randf_range(-1, 1), randf_range(-1, 1)) * e.r, maxi(2, int(pay * 0.35 / maxf(1.0, s))))
	if e.elite: pickups.add("case", e.pos)
	for k in ({} if e.unpaid else e.def.get("drop", {})):
		if randf() < float(e.def.drop[k]): pickups.add(k, e.pos, int(pay))
	if randf() < 0.012 * s:
		var need: String = "repair" if player.hull < player.hull_max * 0.5 else ["shield", "energy", "fury"].pick_random()
		pickups.add(need, e.pos)

func multiplier() -> float: return 1.0 + minf(1.0, combo / 100.0)
func earn(n: float) -> void: money += n

func break_combo(timeout := false) -> void:
	if not timeout and (player.perk == "combo_keep" or streak.v("tenure") > 0.0): return
	if combo >= 15:
		Sfx.play("combo_lost", -4.0)
		if not timeout: comic("STREAK CUT", player.pos + Vector2(0, 3), 0.8, Color("ff5a6a"))
	combo = streak.fall(combo)
	combo_t = 3.6

## Splash damage around a point.
func blast(p: Vector2, rad: float, dmg: float, skip: Enemy, col: Color, cls := "explosive") -> void:
	fx.p(Fx.RING, v3(p, 0.3), Vector3.ZERO, rad * 0.3, rad, 0.3, col)
	fx.p(Fx.FIRE, v3(p, 0.3), Vector3.ZERO, rad * 0.4, rad * 0.75, 0.35, col)
	for e in enemies:
		if e != skip and not e.dead and not e.off and e.pos.distance_to(p) < rad + e.r: e.hurt(dmg, p, 0.0, cls)
	if terrain and terrain.props: terrain.props.blast(self, p, rad, dmg)

## Chain reactions: neighbours explode a moment later.
func chain(src: Enemy, p: Vector2, rad: float, dmg: float) -> void:
	fx.p(Fx.RING, v3(p, 0.3) if not src.ground else src.position + Vector3.UP, Vector3.ZERO, 0.5, rad * 1.3, 0.45, Color("ff9a3a"))
	pending.append([0.13, func():
		for e in enemies:
			if not e.dead and not e.off and e.pos.distance_to(p) < rad + e.r: e.hurt(dmg, p)])

## An unplugged controller pauses the flight.
func _pad_changed(_device: int, on: bool) -> void:
	if not on and Pad.using_pad and state in ["play", "intro"] and pause_ui == null and not manual and is_inside_tree(): pause()

func _ram(dt: float) -> void:
	if player.dead or not player.control: return
	for e in enemies:
		if e.dead or e.off or e.ground or (e is Boss and e.dying > 0.0) or not e.touches(player.pos, player.r + 0.15): continue
		if player.perk == "ram":
			e.hurt((540.0 if e is Boss or e.boss else (60.0 + player.hull_max * 0.3) * 60.0) * dt, player.pos)
			if player.iframe <= 0.0:
				player.iframe = 0.15
				shake(0.3)
		elif player.iframe <= 0.0:
			player.hurt(float(e.def.get("collide", 22.0)) * float(diff.dmg), e.pos)
			player.iframe = 0.6
			if not (e is Boss) and e.boss == null: e.hurt(40.0 + e.hp_max * 0.3, player.pos)

## Its shadow slides over the landscape first: a silhouette of the model, seen from above, on a sheet between the roofs and the ships.
func _omen(d: Dictionary) -> void:
	if DisplayServer.get_name() == "headless": return
	var v := SubViewport.new()
	v.size = Vector2i(192, 192)
	v.own_world_3d = true
	v.transparent_bg = true
	v.render_target_update_mode = SubViewport.UPDATE_ONCE
	var n := Kit.model(d.model)
	var box := AABB()
	for q in n.find_children("*", "MeshInstance3D", true, false): box = box.merge(q.transform * q.mesh.get_aabb())
	var wide_as := maxf(box.size.x, box.size.z) * 1.25
	v.add_child(n)
	var c := Camera3D.new()
	c.projection = Camera3D.PROJECTION_ORTHOGONAL
	c.size = wide_as
	c.position = box.get_center() + Vector3(0, 40, 0)
	c.rotation.x = -PI / 2
	v.add_child(c)
	add_child(v)
	var mat := ShaderMaterial.new()
	mat.shader = load("res://play/omen.gdshader")
	mat.render_priority = 1
	mat.set_shader_parameter("shape", v.get_texture())
	var pm := PlaneMesh.new()
	pm.size = Vector2.ONE * wide_as * 1.9
	pm.material = mat
	var sheet := MeshInstance3D.new()
	sheet.mesh = pm
	sheet.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	sheet.position = Vector3(0, 0, 60)
	sheet.rotation.y = -0.16
	v.add_sibling(sheet)
	v.reparent(sheet)
	omen = {"n": sheet, "t": 0.0}

func boss_dying(b: Boss) -> void:
	snap.take(self, b.pos, 500.0 if b.mini else 1000.0, 0.55 if b.mini else 1.3)      # half of it is still there
	slow(0.2, 0.9)
	shake(0.8)
	white(0.6, Color.WHITE)

func boss_dead(b: Boss) -> void:
	boss_kills += 1
	bosses.erase(b)
	slow(0.35, 0.5)
	white(0.9, Color.WHITE)
	if pows: pows.add("xl", b.pos + Vector2(0, 2.0), 6.0 if b.mini else 9.5, 2.0, "PAID IN FULL!" if not b.mini else "SETTLED!")
	if duty: duty.boss_dead(b)
	if terrain.props: terrain.props.shock(b.pos, 16.0 if b.mini else 40.0)
	var pay := float(b.def.get("pay", 500)) * wage
	for i in (14 if b.mini else 34): pickups.add("coin", b.pos + Vector2(randf_range(-1, 1), randf_range(-1, 1)) * b.reach, int(pay / (18.0 if b.mini else 40.0)))
	pickups.add("repair", b.pos)
	if b.def.has("loot") and not Game.p.is_empty():
		var id: String = b.def.loot
		var have: bool = Game.p.stash.any(func(x): return x.id == id) or Game.p.loadout.values().any(func(x): return x != null and x.id == id)
		if not have and not loot.any(func(x): return x.id == id):
			loot.append({"id": id, "lvl": 1})
			hud.banner("SALVAGED: " + str(DB.part(id).name).to_upper(), 3.0, Color("ffd23a"))
	if idx < def.get("events", []).size(): Sfx.play_music(tune())

func player_dead() -> void:
	snap.take(self, player.pos, 2000.0, 0.1)
	state = "dead"
	st = 0.0
	slow(0.25, 1.0)
	Sfx.play_music("lose")

func finish(win: bool) -> void:
	if state == "done": return
	state = "done"
	var r := {"win": win, "money": int(money), "kills": kills, "total": maxi(total, kills), "best_combo": best_combo, "time": clock,
		"loot": loot, "crates": crates, "bosses": boss_kills, "hits": hits, "razed": razed}
	if duty: duty.close(r)
	if manual:
		set_meta("result", r)
		return
	Game.photo = snap.develop()
	r = Game.finish_mission(def, r)
	Game.goto("results", {"mission": def, "result": r})

# ---------- helpers ----------
func v3(p: Vector2, h := 0.0) -> Vector3: return Vector3(p.x, h, p.y)
func from_ground(g: Vector2) -> Vector2: return Vector2(g.x * ground_k, CAM_Z + (g.y - CAM_Z) * ground_k)
func to_ground(p: Vector2) -> Vector2: return Vector2(p.x / ground_k, CAM_Z + (p.y - CAM_Z) / ground_k)

func nearest(p: Vector2, maxd: float) -> Enemy:
	var best: Enemy = null
	for e in enemies:
		if e.dead or e.off or (e is Boss and e.shielded()): continue
		var d: float = e.pos.distance_to(p) - e.r
		if d < maxd:
			maxd = d
			best = e
	return best

func arc(a: Vector2, b: Vector2, col: Color) -> void: bullets.arcs.append([a, b, col, 0.0])
## Drums and bass at first; the melody comes in with the combo and stays a while. Bosses get all of it. Overtime and a boss on its last legs add the top layer.
func _music(dt: float) -> void:
	var goal := clampf(float(combo - 3) / 14.0, 0.0, 1.0)
	var boss := bosses.any(func(b): return b != null and not b.entering)
	if boss or state in ["outro", "dead"]: goal = 1.0
	melody = maxf(goal, melody - dt * 0.05)
	var last := bosses.any(func(b): return b != null and not b.entering and b.def.phases.size() > 1 and b.phase == b.def.phases.size() - 1)
	Sfx.drive(melody, 1.0 if player.fury_t > 0.0 else (0.6 if last or combo >= 100 else 0.0))

## Gravity is made on first use, so missions without it pay nothing.
func gravity() -> Gravity:
	if grav == null:
		grav = Gravity.new()
		grav.m = self
		add_child(grav)
	return grav
func shake(n: float) -> void: trauma = minf(1.25, trauma + n)
func slow(k: float, secs: float) -> void:
	if not manual and secs >= slow_t:
		slow_k = k
		slow_t = secs
func white(a: float, c: Color) -> void:
	if hud: hud.flash(a, c)
func hurt_flash(a: float) -> void:
	if hud: hud.hurt = maxf(hud.hurt, a)
## Explains shields and armour once per career, the first time the wrong kind of gun hits them.
var alerts := []           ## warning arrows at the edge: {side, at, t}
const LESSONS := {"shield": "Shield gone. Keep away from bullets for a moment and it comes back. The hull does not.", "energy": "Your generator cannot keep up. Every gun you add drinks from it. The outfitter upgrades it.", "power": "Your generator is empty. Swap to the other gun, that one runs on bullets.", "back": "Somebody is coming up behind you. This is what rear guns are for.", "ward": "Blue bubble means a shield. Your slugs hate those. Energy weapons eat them for breakfast.", "plate": "Steel corners mean armour. Energy just warms it up. Bring something kinetic."}
var taught := {}
func teach(what: String) -> void:
	if taught.has(what): return
	taught[what] = true
	if preview or state != "play" or Game.p.get("flags", {}).get("taught_" + what, false): return
	Game.p.flags["taught_" + what] = true
	say(LESSONS[what])

func say(text: String, who := "handler", nm := "") -> void:
	if hud: hud.say(text, who, nm)
func comic(text: String, p: Vector2, size := 1.0, col := Color.WHITE) -> void:
	if hud: hud.comic(text, p, size, col)
## Big comic words for wrecks: the larger the wreck, the larger the word. Many wrecks at once get the largest.
func pow_text(p: Vector2, s: float) -> void:
	if pows and randf() < 0.75: pows.add("m" if s < 3.0 else "l", p, 3.1 if s < 3.0 else 5.4)

var _bm: MultiMesh
func _draw_blades() -> void:
	if _bm == null: _bm = bullets._pool(7)
	bullets._n = 0
	for q in blades: bullets._put(_bm, q[0], 0.0, q[1], q[1], 5, q[2], q[3])
	_bm.visible_instance_count = bullets._n
