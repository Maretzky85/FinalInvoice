class_name BlackBox
extends Node
## Writes down one flight of the test lab, ten times a second: where the pilot was, how they were doing, what was shot at them and what hit them. For the balance (docs/BALANCE.md); read by tools/flights.py.
## Never the player's own flights: those belong to Recorder. The files: Tape. The seconds of an event are the clock of the flight.
## Courier sends them if this computer has the lab's key, and moves them to SENT: a copy always stays here.
const DIR := "user://lab_flights"
const SENT := "sent"
const REFUSED := "refused"       ## the server did not want them
const EVERY := 0.1
const NEAR := 3.0                ## a shot this close is one to think about
const KEEP := 400                ## files in a folder; the oldest go first
static var last: Tape            ## the flight that ended last, for the answers after it
var m: Mission
var tape := Tape.new(DIR, KEEP)
var at := -1.0
var burns := {}                  ## what hurts all the time (lasers, gravity) -> damage since the last look
var closed := false
var rules := ""                  ## the switches that bend the rules, in words

func _init(mission: Mission) -> void: m = mission

func _ready() -> void:
	_add("setup", {"mission": str(m.def.get("id", "")), "kind": str(m.def.get("kind", "story")), "danger": int(m.def.get("danger", 0)), "difficulty": str(Game.p.difficulty), "pilot": str(Dev.setup.pilot), "ship": str(Game.p.ship), "walk": bool(m.def.get("walk", false)), "test": str(m.def.get("test", {}).get("id", "")), "list": Checklist.rev if m.def.has("test") else 0})
	if m.def.has("trial"): _add("trial", Trials.record(m.def.trial))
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
	tape.flush()
	last = tape

func _exit_tree() -> void: close({})          # walked out, or started again

func _add(kind: String, d: Dictionary) -> void: tape.add(m.clock, kind, d)

## What the pilot thought of it: a last part of its own, because the rest may be on its way already.
static func rate(d: Dictionary) -> void:
	if last == null: return
	last.add(0.0, "rate", Tape.short(d))
	last.flush()
	last = null

## Those that wait to be sent.
static func files(dir := DIR) -> Array: return Tape.files(dir)

static func put_away(path: String, where: String) -> void:
	var dir := DIR + "/" + where
	DirAccess.make_dir_recursive_absolute(dir)
	DirAccess.rename_absolute(path, dir + "/" + path.get_file())
	Tape.tidy(dir, KEEP)
