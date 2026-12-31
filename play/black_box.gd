class_name BlackBox
extends Node
## Writes down one flight of the test lab, ten times a second: where the pilot was, how they were doing, what was shot at them and what hit them. For the balance (docs/BALANCE.md); read by tools/flights.py.
## Never the player's own flights: those belong to Recorder. Files have the same form as its parts: events are [clock of the flight, kind, {..}].
## Courier sends them if this computer has the lab's key, and moves them to SENT: a copy always stays here.
const DIR := "user://lab_flights"
const SENT := "sent"
const REFUSED := "refused"       ## the server did not want them
const EVERY := 0.1
const NEAR := 3.0                ## a shot this close is one to think about
const FULL := 2500               ## events in a part
const KEEP := 400                ## files in a folder; the oldest go first
static var last := {}            ## the flight that ended last, for the answers after it: {session, started, part}
var m: Mission
var me := {"session": Notebook.new_id(), "started": Time.get_datetime_string_from_system(), "part": 0}
var events := []
var at := -1.0
var burns := {}                  ## what hurts all the time (lasers, gravity) -> damage since the last look
var closed := false
var rules := ""                  ## the switches that bend the rules, in words

func _init(mission: Mission) -> void: m = mission

func _ready() -> void:
	_add("setup", {"mission": str(m.def.get("id", "")), "kind": str(m.def.get("kind", "story")), "danger": int(m.def.get("danger", 0)), "difficulty": str(Game.p.difficulty), "pilot": str(Dev.setup.pilot), "ship": str(Game.p.ship), "walk": bool(m.def.get("walk", false))})
	var gear := {}
	for sl in Loadout.SLOTS:
		var q = Game.p.loadout[sl]
		if q != null: gear[sl] = "%s:%d%s" % [q.id, int(q.lvl), "".join(q.get("mods", {}).values().map(func(x): return "+" + str(x)))]
	_add("gear", gear)
	var s := Pilot.strength()
	_add("strength", {"dps": float(s.dps), "tough": float(s.tough), "foe_hp": float(m.threat.hp), "foe_dmg": float(m.threat.dmg), "foe_fire": float(m.threat.fire), "foe_shot": float(m.threat.shot)})

func _process(_dt: float) -> void:
	if closed or m.clock - at < EVERY: return
	at = m.clock
	var bent := ", ".join(Dev.rules.bent())
	if bent != rules:
		rules = bent
		_add("rules", {"are": rules})
	var p := m.player
	var near := 0
	for b in m.bullets.foe: if b.pos.distance_to(p.pos) < NEAR: near += 1
	_add("fly", {"v": [snappedf(p.pos.x, 0.1), snappedf(p.pos.y, 0.1), int(100.0 * p.hull / p.hull_max), int(100.0 * p.shield / maxf(1.0, float(p.sh.get("cap", 1.0)))), int(p.energy), m.enemies.size(), m.bullets.foe.size(), near, m.bosses.size()]})
	for by in burns: _add("burn", {"by": by, "dmg": snappedf(burns[by], 0.1)})
	burns.clear()

## Something hurt the ship. by: "needle" = its shot, "ram:needle", "laser:needle", "rule:fuel"; steady: a little in every frame.
func hit(dmg: float, by: String, steady: bool) -> void:
	if steady: burns[by] = float(burns.get(by, 0.0)) + dmg
	else: _add("hit", {"by": by, "dmg": snappedf(dmg, 0.1), "x": snappedf(m.player.pos.x, 0.1), "y": snappedf(m.player.pos.y, 0.1)})

func close(r: Dictionary) -> void:
	if closed: return
	closed = true
	_add("end", {"won": bool(r.get("win", false)), "left": r.is_empty(), "secs": int(m.clock), "hits": int(m.tally.hits), "kills": int(m.tally.kills), "of": int(m.tally.total), "low": snappedf(float(r.get("low", 0.0)), 0.01)})
	_flush()
	last = me

func _exit_tree() -> void: close({})          # walked out, or started again

func _add(kind: String, d: Dictionary) -> void:
	events.append([snappedf(m.clock, 0.01), kind, d])
	if events.size() >= FULL: _flush()

func _flush() -> void:
	_write(me, events)
	events = []

## What the pilot thought of it: a last part of its own, because the rest may be on its way already.
static func rate(d: Dictionary) -> void:
	if last.is_empty(): return
	for k in d: if d[k] is String: d[k] = d[k].left(200)
	_write(last, [[0.0, "rate", d]])
	last = {}

static func _write(who: Dictionary, list: Array) -> void:
	DirAccess.make_dir_recursive_absolute(DIR)
	var f := FileAccess.open("%s/%s_%s_%02d.json" % [DIR, who.started.replace(":", "-"), who.session.left(8), who.part], FileAccess.WRITE)
	if f: f.store_string(JSON.stringify({"session": who.session, "install": Courier.install(), "part": who.part, "version": ProjectSettings.get_setting("application/config/version", "?"), "system": OS.get_name(), "started": who.started, "events": list}))
	who.part += 1
	_tidy(DIR)

## Those that wait to be sent.
static func files(dir := DIR) -> Array:
	var a := Array(DirAccess.get_files_at(dir)) if DirAccess.dir_exists_absolute(dir) else []
	a = a.filter(func(f): return f.ends_with(".json"))
	a.sort()
	return a.map(func(f): return dir + "/" + f)

static func put_away(path: String, where: String) -> void:
	var dir := DIR + "/" + where
	DirAccess.make_dir_recursive_absolute(dir)
	DirAccess.rename_absolute(path, dir + "/" + path.get_file())
	_tidy(dir)

static func _tidy(dir: String) -> void:
	var a := files(dir)
	for i in a.size() - KEEP: DirAccess.remove_absolute(a[i])
