class_name Recorder
extends Node
## Writes down how the game is played, so that the maker can see where people are stuck: only if the player said yes (Game.settings.track), only with a server (core/courier.gd), never in the test lab.
## An event is [seconds since the start, kind, {..}]. A part per minute goes to user://recordings; Courier sends it and deletes the file. Read by tools/sessions.py.
## What is recorded has to be named in terms(). Never anything the player typed.
const DIR := "user://recordings"
const PART := 60.0
const FULL := 2500               ## events in a part
const KEEP := 240                ## parts that wait for the internet; the oldest go first
const USED := ["swap", "missile", "special", "fury", "mode"]
static var me: Recorder
var session := Notebook.new_id()
var started := Time.get_datetime_string_from_system()
var part := 0
var events := []
var age := 0.0
var sec := 0.0                   ## until the next look at the flight
var frames := []
var idle := 0.0
var held := 0.0                  ## how long the focus has been on `on`
var on: Control
var place := ""
var device := false
var state := ""
var ended := false

static func allowed() -> bool: return Courier.ready() and Game.settings.get("track", "ask") == "yes"
static func terms() -> String:
	return "This is a test version. May the game record how you play? It shows the maker what is boring, too hard or confusing.\n\nRecorded: the screens and buttons you use and for how long, what you buy, your flights (path, hits, weapons, results), breaks, how smoothly the game runs, gamepad or keyboard, window size, a few game settings, version, Windows or Linux, and a random number for this installation, the same as on your notes.\n\nNever: what you type, your name, anything outside the game.\n\nIt goes over the internet to %s and is deleted after 90 days. The server sees your internet address, like every website does. OPTIONS turns it off, and can delete it all." % Courier.host()

static func note(kind: String, d := {}) -> void:
	if me and allowed() and not Dev.on(): me._add(kind, d)

## The player said no: nothing stays here, and if they like, nothing stays there.
static func stop(everywhere: bool) -> void:
	if me: me.events.clear()
	for f in files(): DirAccess.remove_absolute(ProjectSettings.globalize_path(f))
	if everywhere: Game.settings.wipe = true
	Game.save_settings()

static func files() -> Array:
	var a := Array(DirAccess.get_files_at(DIR)) if DirAccess.dir_exists_absolute(DIR) else []
	a = a.filter(func(f): return f.ends_with(".json"))
	a.sort()
	return a.map(func(f): return DIR + "/" + f)

func _ready() -> void:
	me = self
	Game.receipt.connect(func(n: int, what: String): note("money", {"n": n, "what": what, "left": int(Game.p.get("credits", 0))}))

func _notification(what: int) -> void:
	if what == NOTIFICATION_WM_CLOSE_REQUEST: _end()

func _end() -> void:
	if ended or not allowed() or Dev.on(): return
	ended = true
	_add("quit", {"at": place})
	_flush()

func _exit_tree() -> void:
	_end()
	if me == self: me = null

func _add(kind: String, d: Dictionary) -> void:
	if events.is_empty() and part == 0:
		var v := DisplayServer.window_get_size()
		events.append([0.0, "start", {"screen": "%dx%d" % [v.x, v.y], "quality": str(Game.settings.quality), "hud": str(Game.settings.get("hud", "")), "dolores": str(Game.settings.get("dolores", ""))}])
	for k in d: if d[k] is String: d[k] = d[k].left(200)
	events.append([snappedf(Time.get_ticks_msec() / 1000.0, 0.01), kind, d])
	if events.size() >= FULL: _flush()

func _flush() -> void:
	age = 0.0
	if events.is_empty(): return
	DirAccess.make_dir_recursive_absolute(DIR)
	var f := FileAccess.open("%s/%s_%s_%04d.json" % [DIR, started.replace(":", "-"), session.left(8), part], FileAccess.WRITE)
	if f: f.store_string(JSON.stringify({"session": session, "install": Courier.install(), "part": part, "version": ProjectSettings.get_setting("application/config/version", "?"), "system": OS.get_name(), "started": started, "events": events}))
	part += 1
	events = []
	var old := files()
	for i in old.size() - KEEP: DirAccess.remove_absolute(ProjectSettings.globalize_path(old[i]))

func _input(e: InputEvent) -> void:
	if e is InputEventMouseMotion or (e is InputEventJoypadMotion and absf(e.axis_value) < 0.4): return
	if idle > 20.0: note("back", {"after": int(idle)})
	idle = 0.0

func _process(dt: float) -> void:
	if not allowed() or Dev.on() or not is_instance_valid(Game.screen): return
	age += dt
	if age > PART: _flush()
	idle += dt
	if idle > 20.0 and idle - dt <= 20.0: note("idle", {"at": place})
	frames.append(dt)
	if Pad.using_pad != device:
		device = Pad.using_pad
		note("device", {"pad": device})
	if Game.screen is Mission: _flight(Game.screen)
	else: _menu(dt)
	sec -= dt
	if sec > 0.0: return
	sec = 1.0
	if frames.size() > 0 and age > 9.0 and int(age) % 10 == 0:
		note("speed", {"fps": int(frames.size() / maxf(0.01, frames.reduce(func(a, b): return a + b))), "worst_ms": int(1000.0 * frames.max())})
		frames.clear()
	var now := "flight" if Game.screen is Mission else str(Notebook.place().place)
	if now != place:
		place = now
		var m: Dictionary = Game.args.get("mission", {}) if Game.args.get("mission") is Dictionary else {}
		var d := {"to": _own(place)}
		if place.begins_with("results") and Game.args.get("result") is Dictionary:
			var r: Dictionary = Game.args.result
			d.merge({"won": bool(r.win), "secs": int(r.get("time", 0)), "wrecks": int(r.kills), "of": int(r.total), "hits": int(r.get("hits", 0)), "low": snappedf(float(r.get("low", 1.0)), 0.01), "pay": int(r.money)})
		elif place == "flight":
			d.merge({"mission": _own(str(m.get("id", ""))), "kind": str(m.get("kind", "story")), "danger": int(m.get("danger", 0)), "ship": str(Game.p.ship), "dps": int(Contracts.strength().dps), "difficulty": str(Game.p.difficulty), "tries": int(Game.p.flags.get("tries", {}).get(m.get("id", ""), 0))})
			state = ""
		note("screen", d)

## Missions made from the player's own words carry them in their name.
static func _own(s: String) -> String: return s.get_slice("my_", 0) + "own mission" if "my_" in s else s

## What the eyes rest on: a button that keeps the focus for a while.
func _menu(dt: float) -> void:
	var f := get_viewport().gui_get_focus_owner()
	if f != on:
		if held > 3.0 and is_instance_valid(on) and on is UiBtn: note("look", {"at": place, "what": label(on), "secs": snappedf(held, 0.1)})
		on = f
		held = 0.0
	held += dt

func _flight(m: Mission) -> void:
	var now := "pause" if m.pause_ui else m.state
	if now != state:
		state = now
		note("flight", {"is": now, "at": snappedf(m.clock, 0.1)})
	if m.pause_ui or get_tree().paused: return
	for a in USED: if Input.is_action_just_pressed(a): note("use", {"what": a, "at": snappedf(m.clock, 0.1)})
	if sec - get_process_delta_time() > 0.0: return
	var pl := m.player
	var cap := maxf(1.0, float(pl.sh.get("cap", 1.0)))
	note("fly", {"v": [snappedf(m.clock, 0.1), snappedf(pl.pos.x, 0.1), snappedf(pl.pos.y, 0.1), int(100.0 * pl.hull / pl.hull_max), int(100.0 * pl.shield / cap), int(pl.energy), m.tally.combo, m.tally.kills, m.enemies.size(), 0 if m.bosses.is_empty() else 1]})

## Name of a button. Never the words of the player's own notes.
static func label(b: UiBtn) -> String:
	if b.plain: return "(own words)"
	if b.title != "": return b.title
	var a := b.get_parent().get_children().filter(func(c): return c is UiBtn) if b.get_parent() else []
	return "#%d" % a.find(b)

static func press(b: UiBtn) -> void:
	if me and allowed(): note("press", {"what": label(b), "at": me.place})
