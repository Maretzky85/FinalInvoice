extends Node
## Photographs what is hard to catch in flight. Needs a display (xvfb-run). tools/show_shots.tscn -- DIR wrecks | edges | card | boss=ID | far=REGION:SCENE | real=BOSS (times a boss death in real time, with slow motion and music)
var m: Mission
var out := ""

func _ready() -> void:
	var a := OS.get_cmdline_user_args()
	out = a[0]
	DirAccess.make_dir_recursive_absolute(out)
	Game.slot = 99
	Game.host = self
	Game.p = Game.new_profile("normal")
	var what := a[1].split("=")
	var place: PackedStringArray = what[1].split(":") if what[0] == "far" else PackedStringArray(["earth" if what[0] in ["wrecks", "edges", "card"] else DB.item("bosses", what[1]).id.get_slice("_", 0), "default"])
	m = Mission.new()
	m.manual = true
	m.def = {"id": "show", "name": "", "region": place[0] if DB.has("regions", place[0]) else "earth", "terrain": place[0], "scene": place[1], "events": [{"t": 9999, "say": ""}]}
	if what[0] == "card": m.def.merge({"objective": "Survive the shift. Leave wrecks.", "riders": Array(what[1].split(","))})
	add_child(m)
	await call("_" + what[0], what)
	get_tree().quit()

func run(secs: float) -> void: for i in int(secs * 60.0): m.step(1.0 / 60.0)

func snap(n: String) -> void:
	m.draw()
	await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_png("%s/%s.png" % [out, n])

## The bars at the edges: all well, shield gone, both in trouble.
func _edges(_a) -> void:
	run(3.0)
	await snap("edges_ok")
	var p := m.player
	for hull in [1.0, 0.2]:
		p.hull = p.hull_max * hull
		p.shield = 1.0
		p.iframe = 0.0
		p.hurt(1.5, p.pos + Vector2(0, -2))
		run(0.75)
		await snap("edges_shield" if hull == 1.0 else "edges_both")
	run(3.0)
	print("later: shield %.0f of %.0f" % [p.shield, float(p.sh.cap)])
	await snap("edges_later")

## card=RIDER,RIDER: the small print at the start, with a hint and the picture of the pad.
func _card(_a) -> void:
	run(4.5)
	m.hud.hints = ["WAIT UNTIL THE RED BRACKETS CLOSE, THEN PRESS R"]
	m.hud.hint_t = 1.0
	Pad.using_pad = true
	m.manual = false
	await snap("card")
	m.manual = true
	run(7.0)
	m.manual = false
	await snap("card_later")

func _wrecks(_a) -> void:
	run(2.0)
	var x := 0
	for k in Wreckage.KINDS:
		m.wreckage.step()
		m.wreckage.burst({"id": "x", "wreck": k, "color": "9a6a5a"}, Vector3(-13.5 + (x % 5) * 6.7, 0.5, -9.0 + x / 5 * 7.0), 2.0, Vector3.ZERO)
		x += 1
	for i in 4:
		run([0.09, 0.14, 0.25, 0.4][i])
		await snap("wrecks_%d" % i)

func _boss(a: PackedStringArray) -> void:
	run(2.0)
	m.cues.run({"boss": a[1]})
	run(7.0)
	var b: Boss = m.bosses[0]
	b.die()
	var last := 0.0
	for t in [0.6, 1.9, 2.45, 2.7, 2.86, 3.0, 3.25, 3.7]:
		run(t - last)
		last = t
		await snap("%s_%d" % [a[1], int(t * 100)])

func _far(a: PackedStringArray) -> void:
	run(6.0)
	await snap("far_%s_a" % a[1].replace(":", "_"))
	run(3.0)
	await snap("far_%s_b" % a[1].replace(":", "_"))

func _real(a: PackedStringArray) -> void:
	run(2.0)
	m.cues.run({"boss": a[1]})
	run(7.0)
	m.manual = false
	m.player.iframe = 99.0
	var b: Boss = m.bosses[0]
	b.die()
	var t0 := Time.get_ticks_msec()
	var end := 0
	var low := 0.0
	while Time.get_ticks_msec() - t0 < 14000:
		await get_tree().process_frame
		low = maxf(low, Sfx.quiet)
		if end == 0 and b.dead: end = Time.get_ticks_msec() - t0
	print("REAL %s: blast after %.1f s, music stepped back %.2f, now %.2f, slow left %.1f, state %s" % [a[1], end / 1000.0, low, Sfx.quiet, maxf(0.0, m.slow_t), m.state])
