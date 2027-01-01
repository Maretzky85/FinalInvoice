class_name DevFlight
extends CanvasLayer
## The test lab in flight: keeps the switches of Dev applied and shows the damage done per second.
const WINDOW := 5.0
var m: Mission
var log := []               ## [clock, damage so far]
var best := 0.0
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
	m.crowd = float(Dev.rules.now.shots)          # BULLET HELL of the options does not count here
	log.append([m.clock, m.tally.dealt])
	while m.clock - log[0][0] > WINDOW: log.pop_front()
	best = maxf(best, now())
	view.queue_redraw()

func now() -> float:
	if log.is_empty(): return 0.0
	var t: float = m.clock - log[0][0]
	return (m.tally.dealt - log[0][1]) / t if t > 1.0 else 0.0

func refill() -> void:
	var p := m.player
	p.energy = p.store
	p.special.ammo = maxi(p.special.ammo, 1)
	if p.rack: p.rack.tubes = int(p.rack.w.rack)
	if p.overtime_t <= 0.0: p.overtime = 100.0

func clear() -> void:
	for e in m.enemies.duplicate(): if not e.dead and not e.off: e.hurt(1e9, e.pos)

func _paint() -> void:
	var at := Vector2(view.get_viewport_rect().size.x * 0.5 - 330.0, 8)
	var s := "TEST LAB"
	var meter: bool = Dev.rules.now.meter and not m.def.get("test", {}).get("blind", false)          # it would tell which flight has the other numbers
	if meter: s += "   %d DPS, best %d, paper %d" % [int(now()), int(best), int(Pilot.budget().dps)]
	if meter: s += "   %d SHOTS" % m.bullets.foe.size()
	for q in Dev.rules.bent(): s += "   " + q.to_upper()
	Ui.text(view, at, s, 26, Ui.GREEN, {"title": true, "w": 660.0, "al": 1})
