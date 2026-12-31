class_name RazeJob
extends Job
## Demolish the marked buildings before the permit runs out.
var limit := 0.0
var early := 0.0                ## seconds left when the last one fell
var failed := false

func start() -> void: limit = float(m.def.get("limit", 0.0))
func spawned(e: Enemy, ev: Dictionary) -> void: if ev.get("mark", false): e.set_meta("mark", true)

func step(_dt: float, playing: bool) -> void:
	if not playing or m.t <= limit or failed or early != 0.0: return
	failed = got < quota
	m.wrap_up("PERMIT EXPIRED" if failed else "CONTRACT FULFILLED", Color("ff9a3a") if failed else GREEN)

func killed(e: Enemy) -> void:
	if not e.has_meta("mark"): return
	got += 1
	duty.pulse = 1.0
	m.comic("DEMOLISHED", e.pos, 0.6, GOLD)
	if got >= quota and early == 0.0 and m.state == "play":
		early = maxf(0.001, limit - m.t)
		m.wrap_up("DEMOLISHED ON SCHEDULE", GREEN)

func close(r: Dictionary) -> void:
	r.fee = clampf(share(), 0.0, 1.0)
	r.job = ["Property devalued", "%d of %d" % [got, quota]]
	if early > 1.0: r.cuts.append(["Finished %d s early" % int(early), minf(0.5, early * 0.012)])

func objective() -> Array: return ["DEMOLISHED", "%d / %d" % [got, quota], GREEN if got >= quota else AMBER, share()]

func clock() -> Array:
	if m.state != "play": return []
	var left := int(ceil(maxf(0.0, limit - m.t)))
	return ["%d:%02d" % [left / 60, left % 60], limit - m.t < 15.0, ""]

func paint(_W: float, _blink: bool) -> void:
	for e in m.enemies:
		if e.dead or e.off or not e.has_meta("mark"): continue
		var s := duty.spot(e.position + Vector3.UP)
		var r: float = 34.0 + e.r * 12.0 + 3.0 * sin(m.clock * 8.0)
		for q in [[HudPart.INK, 8.0], [GOLD, 4.0]]:
			for k in 4: duty.draw_arc(s, r, k * TAU / 4 + 0.35, k * TAU / 4 + 1.2, 8, q[0], q[1], true)
