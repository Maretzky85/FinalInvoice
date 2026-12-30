class_name Cues
extends RefCounted
## What the timeline of a mission can do: one method per event key (docs/CONTRACT.md). A new kind of event = its key here and a method.
const KEYS := ["spawn", "boss", "say", "warn", "drop", "speed", "scene", "music", "well", "rift"]
var m: Mission

func run(e: Dictionary) -> void: for k in KEYS: if e.has(k): call("_" + k, e)

func _spawn(e: Dictionary) -> void: m.spawn(e)
func _well(e: Dictionary) -> void: m.gravity().add_well(e.well)
func _rift(e: Dictionary) -> void: m.gravity().event(e.rift)
func _say(e: Dictionary) -> void: m.say(e.say, e.get("who", "handler"))
func _warn(e: Dictionary) -> void:
	m.hud.warning(e.warn)
	Sfx.play("warn")
func _drop(e: Dictionary) -> void: m.pickups.add(e.drop, Vector2(float(e.get("x", 0)), -13), 20)
func _speed(e: Dictionary) -> void: m.terrain.ease_speed(float(e.speed), 1.5)
func _music(e: Dictionary) -> void: Sfx.play_music(e.music)
func _scene(e: Dictionary) -> void:
	m.white(1.0, Color.WHITE)
	Sfx.play("glitch")
	if m.lands.has(e.scene):
		var sp := m.terrain.speed
		var change := m.terrain.speed_to
		m.terrain.queue_free()
		m.terrain = m.lands[e.scene]
		m.lands.erase(e.scene)
		m.terrain.speed = sp
		m.terrain.speed_to = change
		m.add_child(m.terrain)
	else: m.terrain.change_scene(e.scene)
	m.stage.look(e.scene)
	Gfx.mission(m)

func _boss(e: Dictionary) -> void:
	var d := DB.item("bosses", e.boss)
	if d.is_empty(): return
	var mini: bool = e.get("mini", false)
	m.hud.warning("%s\n%s" % [["INCOMING INVOICE", "SOMETHING OVERDUE", "A LARGE ITEM"][absi(hash(e.boss)) % 3], "Look at the ground. That shadow is not yours."])
	m.hud.warn_t = 1.4
	if DisplayServer.get_name() != "headless":
		m.omen = Omen.new()
		m.omen.start(m, d.model)
	Sfx.play("boss_warn")
	var reg: Dictionary = DB.item("regions", m.def.get("region", "earth"))
	Sfx.play_music(m.band.styled(d.get("music", "boss_mini" if mini else reg.get("boss_music", "boss_earth"))))
	m.bosses.append(null)
	m.tally.met += 1
	m.pending.append([2.2, func():
		var b := Boss.new()
		m.add_child(b)
		b.start(m, d, mini, float(e.get("hp", 1.0)))
		m.hud.present(str(d.name).to_upper(), str(d.get("title", "")), int(m.tally.pay_of(d, 500)), 1.1)
		m.bosses[-1] = b
		m.enemies.append(b)
		Sfx.play("boss_enter")])
