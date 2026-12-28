class_name Mission
extends Node3D
## One flight. Everything runs in step(dt), so tools can run it faster than real time.
## Game.args.mission = definition (docs/CONTRACT.md). The parts: Cues (timeline), Spawner, Tally (bill), Spoils (what wrecks leave), Surprise, Scan (customs), Graze (close calls), Plague (fire, frost, viruses), Duty (contracts), Warmup (loading).
const CAM_H := 30.0
const CAM_Z := 11.5
var wrecks: Array[Shatter] = []      ## bosses falling to bits
var omen: Omen                      ## the shadow of a boss that is about to arrive
var snap := Snap.new()              ## the photo for the invoice
var band := Band.new()
var pows: Pow                       ## null without a display
var def := {}
var t := 0.0                ## timeline; stands still during bosses
var clock := 0.0
var idx := 0
var player: Player
var enemies: Array = []
var bullets: Bullets
var fx: Fx
var flair: Flair            ## how guns look: flash, trail, impact
var wreckage: Wreckage      ## what flies out of a dead enemy
var pickups: Pickups
var terrain: Terrain
var stage: Stage             ## camera, light, weather
var lands := {}             ## scene -> terrain built before the flight, for scene events
var hud: Hud
var diff := {}
var ground_k := CAM_H / (CAM_H - Terrain.GROUND)
var state := "intro"        ## intro, play, outro, dead, done
var st := 0.0
var bosses: Array = []
var graves := []             ## [when to free, enemy]
var pending := []           ## delayed spawns: [time left, callable]
var later := []             ## the same for small things that the end of the mission does not wait for
var god := false
var shooting_allowed := true
var collect_all := false
var streak := Streak.new()    ## bonuses for combo levels
var tally := Tally.new()      ## wrecks, pay, combo
var spawner := Spawner.new()
var cues := Cues.new()
var spoils := Spoils.new()
var surprise := Surprise.new()
var scan := Scan.new()        ## the customs patrol, if there is something to find
var plague := Plague.new()    ## fire, frost, viruses on enemies
var graze := Graze.new()      ## close calls
var year := {}               ## strength and pay on top: New Game+ (Contracts.year_scale) or a strong pilot on a side job (match_scale)
var duty: Duty              ## contract kinds and riders; null in story missions
var blades := []            ## drawn this frame: [pos, size, colour, age]
var slow_t := 0.0
var slow_k := 1.0
var preview := false
var bot = null              ## tools: object with think(mission)
var manual := false         ## tools call step() themselves
var pause_ui: Control
var lessons := Lessons.new()
var mate: Copilot              ## null = the seat is empty
var lab: DevFlight            ## only in the test lab
var resumed := -9           ## frame in which the pause menu was closed
var grav: Gravity = null      ## wells, slopes, frozen time (play/gravity.gd); see gravity()

func _ready() -> void:
	lessons.m = self
	if def.is_empty(): def = Game.args.get("mission", {})
	_mix_flanks()
	_set_strength()
	_scene()
	bullets = Bullets.new()
	fx = Fx.new()
	flair = Flair.new(self)
	wreckage = Wreckage.new(self)
	pickups = Pickups.new()
	player = Player.new()
	for n in [bullets, pickups]: n.m = self
	for n in [fx, bullets, pickups, player]: add_child(n)
	streak.m = self
	band.m = self
	for q in [spawner, cues, spoils, graze, plague]: q.m = self
	if not preview:
		surprise.plan(self)
		scan.plan(self)
	tally.m = self
	if not preview and DisplayServer.get_name() != "headless":
		pows = Pow.new()
		pows.m = self
		add_child(pows)
	if preview: return
	Input.joy_connection_changed.connect(_pad_changed)
	player.setup(self, Game.p.ship, duty.loadout(Game.p.loadout) if duty else Game.p.loadout)
	if duty: duty.begin()
	mate = Copilot.of(self)
	if def.get("kind", "") == "rift": gravity()
	Warmup.mission(self)
	if pows: pows.add("m", Vector2(0, 4), 0.06, -1.6, "ABCDEFGHIKLMNOPRSTUVWYZ!-")      # too small to see: shader and letters are ready before the first wreck
	for e in def.get("events", []):
		if e.has("spawn"): tally.total += int(e.get("n", 1))
	hud = Hud.new()
	hud.m = self
	var layer := CanvasLayer.new()
	add_child(layer)
	layer.add_child(hud)
	if duty: layer.add_child(duty)
	if Dev.on() and not manual:
		lab = DevFlight.new(self)
		add_child(lab)
	Sfx.play_music(band.tune())
	Sfx.play("go")
	hud.banner(str(def.get("name", "")).to_upper(), 2.4, Color("28e6ff"))

## Some waves come from the sides and from behind: not in the first mission, only the sides in the second.
func _mix_flanks() -> void:
	if preview or def.get("events", []).is_empty() or not def.get("flanks", true): return
	var story: bool = def.get("story", false)
	var nr := int(def.get("order", 9)) if def.get("region", "") == "earth" and story else 9
	def = def.duplicate()
	def.events = Flanks.mix(def.events, str(def.get("id", "")), 0.0 if nr < 2 else 0.2, 0.0 if nr < 3 else (0.0 if def.get("kind", "") == "escort" else 0.12))

## How hard they hit and how much they take: chosen difficulty, lost tries, the mission itself, small print, New Game+.
func _set_strength() -> void:
	diff = (Game.diff() if not Game.p.is_empty() else Game.DIFF.normal).duplicate()
	var tries := Game.mercy(def)          # each lost try at a story mission makes the next a little easier
	diff.dmg = float(diff.dmg) * (1.0 - 0.12 * tries)
	diff.hp = float(diff.hp) * (1.0 - 0.08 * tries)
	for k in def.get("foe", {}): diff[k] = float(diff[k]) * float(def.foe[k])          # this mission's own strength
	Tuning.apply(diff, def)
	if Duty.wanted(def) and not preview:
		duty = Duty.new()
		duty.start(self)
	year = Contracts.year_scale(def) if not preview and not Game.p.is_empty() else {}
	if year.is_empty() and not preview and not Game.p.is_empty(): year = Contracts.match_scale(def)
	if not year.is_empty():
		diff.hp = float(diff.hp) * year.hp
		diff.dmg = float(diff.dmg) * year.dmg
		tally.wage *= year.pay

func _scene() -> void:
	var reg: String = def.get("region", "earth")
	if def.has("terrain"): reg = def.terrain
	var path := "res://terrain/%s.gd" % (DB.item("regions", reg).get("terrain", reg) if DB.has("regions", reg) else reg)
	terrain = load(path).new() if ResourceLoader.exists(path) and not preview else Terrain.new()
	add_child(terrain)
	terrain.speed = float(def.get("speed", 7.0))
	if not preview: terrain.setup(def.get("scene", "default"), hash(def.get("id", "x")))
	stage = Stage.new()
	stage.start(self)
	stage.look(def.get("scene", "default"))
	Gfx.mission(self)

func _exit_tree() -> void:
	for k in lands:
		for c in lands[k].library: c.free()      # its _exit_tree never runs: it was never in the tree
		lands[k].free()
	lands.clear()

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
	if player.trail: player.trail.draw()
	_draw_blades()
	if hud: hud.queue_redraw()

func _read_input() -> void:
	var i := player.input
	i.move = Input.get_vector("left", "right", "up", "down")
	i.fire = Input.is_action_pressed("fire") != bool(Game.settings.get("autofire", false))
	if Engine.get_process_frames() <= resumed + 1:          # the button that closed the pause menu is not meant for the ship
		for k in ["special", "fury", "swap", "missile", "mode"]: i[k] = false
		return
	i.special = Input.is_action_just_pressed("special")
	i.fury = Input.is_action_just_pressed("fury")
	i.swap = Input.is_action_just_pressed("swap")
	i.dump = Input.is_action_pressed("swap")
	i.missile = Input.is_action_just_pressed("missile")
	i.mode = Input.is_action_just_pressed("mode")
	if i.mode: Game.p.flags["used_mode"] = true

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
		resumed = Engine.get_process_frames()
		get_tree().paused = false)
	pause_ui.abandon.connect(func():
		get_tree().paused = false
		finish(false))

## Stops the flight until a card has been read. If it was closed with the button it explains, that button works at once.
func hold(card: UiLesson) -> void:
	get_tree().paused = true
	card.done.connect(func(a: String):
		Recorder.note("card", {"what": card.what, "secs": snappedf(card.t, 0.1), "closed_with": a})
		card.queue_free()
		resumed = Engine.get_process_frames()
		get_tree().paused = false
		if a == "pause":          # enough of that
			Game.settings.dolores = "chats"
			Game.save_settings()
			lessons.queue.clear()
			hud.hints = ["SHE WILL NOT EXPLAIN ANY MORE. SEE OPTIONS"]
			hud.hint_t = 0.0
		elif a == "fury": player.use_fury()
		elif a == "special": player.special.use()
		elif a == "swap": player.guns.swap())

func step(dt: float) -> void:
	lessons.step()
	clock += dt
	st += dt
	blades.clear()
	bullets.beams.clear()      # here, not in Bullets.step: the player adds them before that runs
	fx.step(dt)
	flair.step()
	wreckage.step()
	terrain.scroll(dt)
	match state:
		"intro":
			player.pos = Vector2(0, lerpf(15.0, 4.0, ease(minf(1.0, st / 1.3), 0.3)))
			if st > 1.3:
				state = "play"
				player.control = true
				if not manual and int(Game.p.stats.missions) == 0: teach("start")
				if not manual and not player.guns.at("front").is_empty() and not player.guns.at("front2").is_empty(): teach("swap")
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
	pending = _run_due(pending, dt)
	later = _run_due(later, dt)
	player.step(dt)
	if mate: mate.step(dt)
	if duty: duty.step(dt)
	surprise.step(dt)
	scan.step(dt)
	graze.step(dt)
	plague.step(dt)
	if grav: grav.step(dt)
	for e in enemies:
		if not e.dead and e.boss == null: e.step(dt * e.tempo)
	bullets.step(dt)
	if terrain.props: terrain.props.step(self, dt)
	_ram(dt)
	for w in wrecks: w.step(dt)
	wrecks = wrecks.filter(func(w): return is_instance_valid(w) and not w.is_queued_for_deletion())
	if stage.weather: stage.weather.step(dt)
	snap.step(self, dt)
	if pows: pows.step(dt)
	if is_instance_valid(omen): omen.step(dt)
	if not preview: band.step(dt)
	enemies = enemies.filter(func(e): return not e.dead)
	while not graves.is_empty() and graves[0][0] < clock: graves.pop_front()[1].queue_free()
	pickups.step(dt)
	tally.step(dt)
	stage.step(dt)
	if hud: hud.step(dt)

## Counts down [time left, callable] entries and calls those that are due. Returns the rest.
static func _run_due(list: Array, dt: float) -> Array:
	for q in list: q[0] -= dt
	for q in list.filter(func(q): return q[0] <= 0.0): q[1].call()
	return list.filter(func(q): return q[0] > 0.0)

func _timeline() -> void:
	var ev: Array = def.get("events", [])
	while idx < ev.size() and float(ev[idx].t) <= t:
		var e: Dictionary = ev[idx]
		idx += 1
		cues.run(e)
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
	later.clear()
	shooting_allowed = false
	bullets.clear_foe(true)
	Sfx.play_music(music)
	hud.banner(text, 2.4, col)
	if not wrecks.is_empty(): hud.ban.t = -0.9            # first the boss comes down

func spawn(e: Dictionary) -> void: spawner.spawn(e)

# ---------- combat events ----------
func killed(e: Enemy) -> void:
	if e.lone():
		tally.kills += 1
		if e.unplanned: tally.total += 1
	tally.wreck()
	snap.wreck(self, e)
	if pows and e.size_n() < 2.0 and tally.combo % 9 == 0: pows.add("m", e.pos, 2.6)
	if pows and snap.burst > 6.0 and pows.big_gap <= 0.0 and bosses.is_empty():
		pows.big_gap = 5.0
		pows.gap = 0.0
		pows.add("xl", e.pos.lerp(Vector2(0, -3), 0.5), 6.2)
	streak.wreck(e)
	player.guns.quirks.killed(e)
	surprise.killed(e)
	scan.killed(e)
	plague.killed(e)
	if e.lone():
		if e.ground: tally.feat("ground")
		if e.size_n() > 3.0: tally.feat("large")
	if duty: duty.killed(e)
	if terrain.props: terrain.props.blast(self, e.pos, 1.0 + e.size_n(), 9.0 * e.size_n() * terrain.props.tough)      # the wreck comes down on something
	if grav: grav.killed(e)
	spoils.wreck(e)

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
		if e.dead or e.off or e.ground or e.hired or (e is Boss and e.dying > 0.0) or not e.touches(player.pos, player.r + 0.15): continue
		if player.can("ram"):
			e.hurt(((60.0 + player.hull_max * 0.3) * 60.0 if e.lone() else 540.0) * dt, player.pos)
			if player.iframe <= 0.0:
				player.iframe = 0.15
				shake(0.3)
		elif player.iframe <= 0.0:
			player.hurt(float(e.def.get("collide", 22.0)) * float(diff.dmg), e.pos)
			player.iframe = 0.6
			if e.lone(): e.hurt(40.0 + e.hp_max * 0.3, player.pos)

func boss_dying(b: Boss) -> void:
	snap.take(self, b.pos, 500.0 if b.mini else 1000.0, 0.55 if b.mini else 1.3)      # half of it is still there
	slow(0.2, 0.9)
	shake(0.8)
	white(0.6, Color.WHITE)

func boss_dead(b: Boss) -> void:
	tally.bosses += 1
	bosses.erase(b)
	if b.mini: slow(0.35, 0.5)          # a big one: Finale
	white(0.9, Color.WHITE)
	if pows: pows.add("xl", b.pos + Vector2(0, 2.0), 6.0 if b.mini else 9.5, 2.0, "PAID IN FULL!" if not b.mini else "SETTLED!")
	if duty: duty.boss_dead(b)
	if terrain.props: terrain.props.shock(b.pos, 16.0 if b.mini else 40.0)
	spoils.boss(b)
	if state != "play": return            # you died first: the sad music goes on
	if idx < def.get("events", []).size(): Sfx.play_music(band.tune())

func player_dead() -> void:
	snap.take(self, player.pos, 2000.0, 0.1)
	state = "dead"
	st = 0.0
	slow(0.25, 1.0)
	Sfx.play_music("lose")

func finish(win: bool) -> void:
	if state == "done": return
	state = "done"
	var r := tally.result(win)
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
		if not e.open(): continue
		var d: float = e.pos.distance_to(p) - e.r
		if d < maxd:
			maxd = d
			best = e
	return best

func arc(a: Vector2, b: Vector2, col: Color) -> void: bullets.arcs.append([a, b, col, 0.0])
## Gravity is made on first use, so missions without it pay nothing.
func gravity() -> Gravity:
	if grav == null:
		grav = Gravity.new()
		grav.m = self
		add_child(grav)
	return grav
func shake(n: float) -> void: stage.shake(n)
func slow(k: float, secs: float) -> void:
	if not manual and secs >= slow_t:
		slow_k = k
		slow_t = secs
func white(a: float, c: Color) -> void:
	if hud: hud.flash(a, c)
func hurt_flash(a: float) -> void:
	if hud: hud.hurt = maxf(hud.hurt, a)
var alerts := []           ## warning arrows at the edge: {side, at, t}
func teach(what: String) -> void: lessons.teach(what)

func say(text: String, who := "handler", nm := "") -> void:
	if who == "handler" and Game.settings.get("dolores", "") == "silent": return
	if hud: hud.radio.say(text, who, nm)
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
