class_name DevFlight
extends CanvasLayer
## The test lab in flight: keeps the switches of Dev applied and shows the damage done per second.
const WINDOW := 5.0
var m: Mission
var log := []               ## [clock, damage so far]
var best := 0.0
var shots := 1.0           ## how many times more the enemies shoot now
var view: Control

func _init(mission: Mission) -> void:
	m = mission
	layer = 5
	view = Control.new()
	view.mouse_filter = Control.MOUSE_FILTER_IGNORE
	view.draw.connect(_paint)
	add_child(view)

func _process(_dt: float) -> void:
	m.god = Dev.rules.now.god
	if m.pause_ui == null: Engine.time_scale = Dev.rules.now.pace
	if Dev.rules.now.fuel: refill()
	if Dev.rules.now.shots != shots: crowd(Dev.rules.now.shots)
	log.append([m.clock, m.tally.dealt])
	while m.clock - log[0][0] > WINDOW: log.pop_front()
	best = maxf(best, now())
	view.queue_redraw()

func now() -> float:
	if log.is_empty(): return 0.0
	var t: float = m.clock - log[0][0]
	return (m.tally.dealt - log[0][1]) / t if t > 1.0 else 0.0

## More enemy shots, each of them weaker: as much harm in all, in more pieces.
func crowd(to: float) -> void:
	m.diff.fire = float(m.diff.fire) * to / shots
	m.diff.dmg = float(m.diff.dmg) * shots / to
	shots = to

func refill() -> void:
	var p := m.player
	p.energy = p.store
	p.special.ammo = maxi(p.special.ammo, 1)
	if p.rack: p.rack.tubes = int(p.rack.w.rack)
	if p.fury_t <= 0.0: p.fury = 100.0

func clear() -> void:
	for e in m.enemies.duplicate(): if not e.dead and not e.off: e.hurt(1e9, e.pos)

func _paint() -> void:
	var at := Vector2(view.get_viewport_rect().size.x * 0.5 - 330.0, 8)
	var s := "TEST LAB"
	if Dev.rules.now.meter: s += "   %d DPS, best %d, paper %d" % [int(now()), int(best), int(UiEcon.budget().dps)]
	if Dev.rules.now.meter: s += "   %d SHOTS" % m.bullets.foe.size()
	for q in Dev.rules.bent(): s += "   " + q.to_upper()
	Ui.text(view, at, s, 26, Ui.GREEN, {"title": true, "w": 660.0, "al": 1})
