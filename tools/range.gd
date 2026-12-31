extends SceneTree
## Firing range: measures every weapon in the real combat code with unlimited energy, against (a) one large boss-sized target,
## (b) a stream of small ones while the ship lines up with them. Compares with the money curve of tools/balance.py.
##   timeout 300 godot --headless --path . -s tools/range.gd [-- weapon ids]
var G; var DBx; var M; var E
var own := 0.0           ## own shots on the screen, mean of the last run
func _initialize() -> void: _go()

func _go() -> void:
	await process_frame
	G = root.get_node("Game"); DBx = root.get_node("DB")
	M = load("res://play/mission.gd"); E = load("res://play/enemy.gd")
	G.slot = 98
	G.p = G.new_profile()
	var pick := OS.get_cmdline_user_args()
	print("%-13s %3s %9s | %6s %6s | %6s %6s | index boss/crowd/mean (1.0 = fair) | own shots on the screen" % ["id", "lvl", "credits", "paper", "curve", "boss", "crowd"])
	for sl in ["front", "rear", "side"]:
		for w in DBx.all("weapons"):
			if w.slot != sl or (pick.size() and not w.id in pick): continue
			for l in [1, 4, 7]:
				var v: float = load("res://core/loadout.gd").value({"id": w.id, "lvl": l})
				var cur: float = 48.0 * pow(v / 4000.0, 0.57) * {"front": 1.0, "rear": 0.95, "side": 0.7}[sl]
				var a := await run(w.id, sl, l, false)
				var b := await run(w.id, sl, l, true)
				print("%-13s %3d %9d | %6.0f %6.0f | %6.0f %6.0f | %5.2f %5.2f %5.2f | %4.0f" % [w.id if l == 1 else "", l, v, load("res://play/arms.gd").dps(w.id, l), cur, a, b, a / cur, b / cur, (a + b) / 2 / cur, own])
	quit()

func run(id: String, sl: String, lvl: int, crowd: bool) -> float:
	seed(7)
	var lo := {"front": null, "rear": null, "left": null, "right": null, "special": null, "shield": null, "generator": {"id": "gen_5", "lvl": 5}}
	lo["left" if sl == "side" else sl] = {"id": id, "lvl": lvl}
	G.p.loadout = lo
	G.p.ship = "sparrow"
	var m = M.new()
	m.def = {"id": "range", "name": "", "events": [{"t": 9999.0, "say": "", "who": "handler"}]}
	m.manual = true
	root.add_child(m)
	m.god = true
	var secs := 24.0 if crowd else 10.0
	var next := 0.0
	var x := 0.0
	var start := 0.0
	var big: Object = null
	own = 0.0
	for i in int((secs + 4.0) * 60):
		var t := i / 60.0
		if crowd and t >= next:
			next += 0.7
			_enemy(m, 1.0, {"type": "sine", "speed": 6.0, "amp": 2.0, "freq": 2.0}, Vector2(randf_range(-11, 11), -15))
		elif not crowd and big == null: big = _enemy(m, 3.0, {"type": "hover", "y": -6.0, "speed": 30.0, "drift": 0.0, "stay": 999.0}, Vector2(0, -15))
		var p = m.player
		p.store = 1e6; p.energy = 1e6
		p.input.fire = true
		if crowd:
			var bd := 1e9
			for e in m.enemies:
				if e.dead or e.off or e.pos.y > 0.0: continue
				var d: float = absf(e.pos.x - p.pos.x) - e.pos.y * 0.3
				if d < bd: bd = d; x = e.pos.x
		p.input.move = Vector2(clampf((x - p.pos.x) * 0.8, -1, 1), clampf(3.5 - p.pos.y, -1, 1))
		if absf(t - 4.0) < 0.001: start = m.tally.dealt
		for e in m.enemies:
			if crowd and not e.dead and e.pos.distance_to(m.player.pos) < 2.2: e.leave()   # just before it rams the ship
		m.step(1.0 / 60.0)
		if t >= 4.0: own += m.bullets.mine.size() / (secs * 60.0)
	var r: float = (m.tally.dealt - start) / secs
	m.queue_free()
	await process_frame
	return r

func _enemy(m, r: float, mv: Dictionary, at: Vector2) -> Object:
	var e = E.new()
	m.add_child(e)
	e.setup(m, {"id": "dummy", "hp": 1e9, "r": r, "move": mv, "model": "pods/mine", "size": "l" if r > 2 else "s"}, at)
	m.enemies.append(e)
	return e
