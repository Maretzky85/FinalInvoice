class_name School
extends RefCounted
## ORIENTATION: a flight that teaches by doing, one thing after the other. Nobody dies, nothing is paid, nothing is saved: it is flown by a pilot of its own, and the real one is put back afterwards.
## A mission with "training": true gets one. Afterwards: Game.args.back = [screen, args], else the port. New lesson = an entry in LESSONS, plus what is special about it in _begin() and _done().
## say = Dolores on the radio, hint = what to press, stays at the bottom until it is done, foes = spawn events, sent again when nobody is left.
const LESSONS := [
	{"id": "move", "say": "Welcome to orientation. It is unpaid, like the rest. That is your ship. Take it for a walk.", "hint": "FLY AROUND WITH {move}"},
	{"id": "shoot", "say": "Drones. They are on a monthly plan. Cancel it.", "hint": "HOLD {fire} TO SHOOT", "need": 6,
		"foes": [{"spawn": "earth_drone", "n": 7, "form": "v", "move": {"speed": 5.0, "amp": 0.5}}]},
	{"id": "dodge", "say": "These shoot back. Your blue bar grows again. The orange one does not, and neither do you.", "hint": "DODGE AND SHOOT: ONLY THE MIDDLE OF YOUR SHIP CAN BE HIT", "need": 4,
		"foes": [{"spawn": "earth_wasp", "n": 3, "form": "v"}]},
	{"id": "missile", "say": "A blimp, full of hydrogen and slogans. You have missiles. They refill for free, so stop saving them.", "hint": "GET BELOW IT AND PRESS {missile} FOR A MISSILE",
		"foes": [{"spawn": "earth_blimp", "hp": 0.3, "move": {"speed": 8, "y": -6.0, "stay": 60, "drift": 1}, "guns": []}]},
	{"id": "plate", "say": "Steel corners mean armour. Your energy gun only warms it up. The other one throws small change, very fast.", "hint": "PRESS {swap} FOR THE OTHER GUN: KINETIC BREAKS STEEL",
		"foes": [{"spawn": "earth_bomber", "hp": 0.5, "move": {"speed": 8, "y": -7.0, "stay": 60, "drift": 1}, "guns": []}]},
	{"id": "ward", "say": "A blue bubble is a shield. Now it is the other way round. Nobody said this would be fair.", "hint": "PRESS {swap} AGAIN: ENERGY EATS BLUE SHIELDS",
		"foes": [{"spawn": "earth_heli", "move": {"speed": 8, "y": -6.5, "stay": 60, "drift": 1}, "guns": []}]},
	{"id": "overtime", "say": "Wrecks fill the yellow bar. When it is full, you may work overtime. All their bullets vanish. So does your weekend.", "hint": "PRESS {overtime} FOR OVERTIME",
		"foes": [{"spawn": "earth_wasp", "n": 5, "form": "arc"}, {"spawn": "earth_drone", "n": 7, "form": "wall"}]}]
const PRAISE := ["ACCEPTABLE!", "NOTED!", "BILLABLE!", "ADEQUATE!", "FILED!", "ALMOST PAID!"]
const TAUGHT := ["start", "swap", "overtime", "shield", "plate", "ward"]        ## what Dolores need not explain again (play/lessons.gd)
const KIT := {"front": ["pulse", 3], "front2": ["vulcan", 3], "missile": ["ms_dumb", 2], "shield": ["shield_1", 2], "generator": ["gen_1", 3]}
var m: Mission
var home := {}             ## the real pilot
var mine := {}             ## the one who flies here
var i := -1
var t := 0.0               ## seconds in this lesson
var rest := 1.0            ## a breath between two lessons
var kills := 0             ## counters when the lesson began
var overtimes := 0
var walked := 0.0
var last := Vector2.ZERO
var fired := false
var tubes := 0

static func def() -> Dictionary: return {"id": "orientation", "name": "Orientation", "region": "earth", "scene": "coast", "speed": 6, "training": true, "events": []}

static func of(mission: Mission) -> School:
	if not mission.def.get("training", false) or mission.preview: return null
	var s := School.new()
	s.m = mission
	s.home = Game.p
	s.mine = Game.new_profile()
	Game.p = s.mine
	for sl in KIT: Game.p.loadout[sl] = {"id": KIT[sl][0], "lvl": KIT[sl][1]}
	return s

func lesson() -> String: return str(LESSONS[i].id) if i >= 0 and i < LESSONS.size() else ""

func step(dt: float) -> void:
	if m.state != "play": return
	var p := m.player
	p.hull = p.hull_max
	if rest > 0.0:
		rest -= dt
		if rest <= 0.0: _next()
		return
	t += dt
	walked += p.pos.distance_to(last)
	last = p.pos
	if p.rack.tubes < tubes: fired = true
	tubes = p.rack.tubes
	for e in m.enemies:          # blue shields belong to their own lesson
		if lesson() != "ward": e.armour.ward = 0.0
		elif not e.has_meta("ward"):
			e.set_meta("ward", true)
			e.armour.strengthen(e.hp_max * 1.6)
	if lesson() == "overtime" and m.tally.overtime == overtimes: p.overtime = 100.0
	if m.hud:
		m.hud.hints = [words(LESSONS[i].hint)]
		m.hud.hint_t = 1.0          # it neither fades nor ends
	if _done():
		Recorder.note("card", {"what": "orientation_" + lesson(), "secs": snappedf(t, 0.1)})
		m.comic(PRAISE.pick_random(), p.pos + Vector2(0, -3), 1.3, Color("7dffb0"))
		if m.hud: m.hud.hints = []
		rest = 1.6
	elif t > 1.0 and m.pending.is_empty() and not m.enemies.any(func(e): return not e.dead): _send()

func _next() -> void:
	i += 1
	t = 0.0
	if i >= LESSONS.size():
		m.say("That was all. You are now qualified, in the sense that nobody can sue us.")
		m.wrap_up("ORIENTATION PASSED")
		return
	kills = m.tally.kills
	overtimes = m.tally.overtime
	walked = 0.0
	last = m.player.pos
	fired = false
	tubes = m.player.rack.tubes
	m.say(LESSONS[i].say)
	_send()

func _send() -> void: for e in LESSONS[i].get("foes", []): m.spawn(e)

func _done() -> bool:
	var hit := m.tally.kills - kills
	match lesson():
		"move": return walked > 22.0 and t > 3.0
		"missile": return fired and hit > 0
		"plate": return hit > 0 and m.player.guns.active == "front2"
		"ward": return hit > 0 and m.player.guns.active == "front"
		"overtime": return m.tally.overtime > overtimes and m.player.overtime_t < 2.0
	return hit >= int(LESSONS[i].get("need", 1))

static func words(s: String) -> String: return UiHandbook.words(s.replace("{move}", "THE LEFT STICK" if Pad.using_pad else "THE ARROW KEYS"))

## The real pilot again. Only if nobody else was loaded in the meantime (the test lab).
func restore() -> void: if is_same(Game.p, mine): Game.p = home

func leave(win: bool) -> void:
	restore()
	if win:
		Game.settings.trained = true
		for k in TAUGHT: if not k in Lessons.known(): Lessons.known().append(k)
		Game.save_settings()
	if m.manual: return
	var back: Array = Game.args.get("back", ["base", {}])
	Game.goto(back[0], back[1])
