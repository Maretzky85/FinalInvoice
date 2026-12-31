class_name Score
## Writes a timeline out of beats: small composed scenes with their own rhythm, using a cast of a few enemies so that a job has a theme.
## A new kind of job gets its own line in write().
var rng: RandomNumberGenerator
var pool: Dictionary
var ev := []
var t := 2.0
var d := 2
var hp := 1.0
var a := ""          # popcorn A, taught first
var b := ""          # popcorn B, joins later
var med := ""
var med2 := ""
var big := ""
var grd := []
var radio := []
var pace := 1.0
var flip := 1.0
func _init(r: RandomNumberGenerator, p: Dictionary, danger: int, scale: float) -> void:
	rng = r
	pool = p
	d = danger
	hp = scale
	cast()
func cast() -> void:
	var sm := shuffled(pool.small)
	a = sm[0]
	b = sm[1 % sm.size()]
	var me := shuffled(pool.medium)
	med = me[0]
	med2 = me[1 % me.size()]
	big = shuffled(pool.large)[0]
	grd = shuffled(pool.get("ground", []))
	pace = 1.14 - 0.06 * d
	flip = -1.0 if rng.randf() < 0.5 else 1.0
func shuffled(l: Array) -> Array:
	var q := l.duplicate()
	for i in range(q.size() - 1, 0, -1):
		var j := rng.randi() % (i + 1)
		var x = q[i]
		q[i] = q[j]
		q[j] = x
	return q
func sp(dt: float, id: String, n: int, form: String, x := 0.0, o := {}) -> void:
	var e := {"t": t + dt * pace, "spawn": id, "n": n, "form": form, "x": x * flip, "hp": hp}
	e.merge(o)
	ev.append(e)
func go(secs: float) -> void:
	t += secs * pace
	flip = -flip
func talk(dt := 0.0) -> void:
	if radio.is_empty(): return
	var q: Array = radio.pop_front()
	ev.append({"t": t + dt, "say": q[1], "who": q[0]})

# --- beats ---
func hello() -> void:            # teach A
	sp(0, a, 4 + d / 3, "v", 5); sp(2.0, a, 4 + d / 3, "v", -5); go(4.6)
func stairs() -> void:           # three columns walk across the screen
	for i in 3: sp(i * 0.85, a if i != 1 else b, 3 + d / 3, "col", -8.0 + 8.0 * i)
	go(5.0)
func pincer() -> void:           # closes in from both sides, something solid in the middle
	sp(0, b, 4 + d, "sides"); sp(1.6, med, 1, "line"); go(5.6)
func curtain() -> void:
	sp(0, a, 6 + d, "wall"); sp(1.7, b, 4, "col", 7); go(4.8)
func duo() -> void:
	sp(0, med, 2, "pair", 7); sp(2.4, a, 4 + d / 2, "arc"); go(6.2)
func guard() -> void:            # a big one with an honour guard
	sp(0, big, 1, "line", 3); sp(1.8, a, 4, "pair", 9); sp(4.2, b, 3 + d / 2, "v", -6)
	if d >= 4: sp(5.8, med, 1, "line", -7)
	go(8.4)
func rush() -> void:             # fast, thin, everywhere
	for i in 4: sp(i * 0.75, b if i % 2 else a, 3, "v", [-8.0, 6.0, -2.0, 9.0][i])
	go(4.4)
func mixed() -> void:
	sp(0, med2, 1 + d / 3, "line", 5); sp(1.4, b, 4, "col", -8); sp(2.6, a, 4, "arc", 0); go(6.0)
func ground_run(mark := false) -> void:
	if grd.is_empty():
		mixed()
		return
	sp(0, grd[0], 3 + d / 3, "rand", 0, {"mark": true} if mark else {})
	sp(1.2, grd[1 % grd.size()], 2 + d / 3, "rand", 0, {"mark": true} if mark else {})
	sp(1.8, a, 3 + d / 2, "col", 6); go(5.2)
	grd.push_back(grd.pop_front())
func breather() -> void:         # a gift, a joke, three sitting ducks
	ev.append({"t": t + 0.4, "drop": ["energy", "repair", "shield", "overtime"][rng.randi() % 4], "x": rng.randf_range(-7, 7)})
	talk(0.2)
	sp(0.8, a, 3, "line", 4); go(4.6)
func crescendo() -> void:
	sp(0, big, 1, "line", 0); sp(1.6, a, 5, "arc", 0); sp(3.6, med, 2, "pair", 9); sp(5.4, b, 4 + d, "sides"); sp(7.4, a, 5 + d, "wall"); go(9.5)

func play(list: Array, until: float) -> void:
	var i := 0
	while t < until:
		call(list[i % list.size()])
		i += 1

func write(kind: String, len: float, m: Dictionary) -> void:
	var end := t + len
	match kind:
		"raze": _raze(end, m)
		"salvage": _salvage(end, m)
		"chase": _chase(end, m)
		"escort":
			ev.append({"t": 1.0, "duty": "convoy"})
			hello(); stairs(); talk()
			play(shuffled(["pincer", "duo", "rush", "mixed"]), t + 22.0)
			breather()
			play(shuffled(["guard", "curtain", "pincer", "rush"]), end - 14.0)
			talk(); crescendo()
		"duel":
			hello(); talk()
			play(shuffled(["pincer", "stairs", "duo", "rush"]), end - 3.0)
			ev.append({"t": t, "drop": "repair", "x": 0})
			ev.append({"t": t + 2.5, "boss": Region.of(m.region).rival, "mini": true, "hp": hp})
		"courier", "smuggle":
			rush(); hello(); talk()
			play(shuffled(["rush", "stairs", "pincer", "curtain", "rush"]), t + 28.0)
			breather()
			play(shuffled(["rush", "guard", "mixed", "curtain"]), end - 5.0)
			rush()
		"hunt":
			hello(); stairs(); talk()
			play(shuffled(["duo", "ground_run", "pincer", "mixed"]), t + 20.0)
			breather()
			play(shuffled(["guard", "curtain", "rush"]), end - 3.0)
			var mini: Array = pool.get("mini", [])
			if not mini.is_empty():
				ev.append({"t": t + 1.0, "warn": "OVERDUE ACCOUNT DETECTED"})
				ev.append({"t": t + 3.5, "boss": mini[rng.randi() % mini.size()], "mini": true, "hp": hp * 0.95})
		"ambush":
			rush(); hello()
			play(shuffled(["pincer", "duo", "rush", "mixed"]), end)
		"endless":
			hello(); stairs()
			play(shuffled(["duo", "pincer", "ground_run", "rush", "mixed"]), t + 26.0)
			breather()
			cast()
			play(shuffled(["guard", "curtain", "ground_run", "rush", "pincer"]), end - 10.0)
			crescendo()
		_:
			hello(); stairs(); duo(); talk()
			play(shuffled(["ground_run", "pincer", "curtain", "mixed"]), t + 21.0)
			breather()
			play(shuffled(["guard", "rush", "ground_run", "mixed", "curtain"]), end - 12.0)
			talk(); crescendo()

## Marked buildings in blocks, a timer, light traffic above them. Two thirds of the marks are enough.
func _raze(end: float, m: Dictionary) -> void:
	talk(0.5)
	var i := 0
	while t < end - 9.0:
		ground_run(true)
		i += 1
		if i == 4:
			cast()
			breather()
		elif i % 3 == 0: call(["duo", "guard", "mixed"][rng.randi() % 3])
		elif i % 2 == 0:
			talk()
			sp(0, grd[0], 4, "line", 6, {"mark": true}); sp(0.9, grd[0], 3, "line", 6, {"mark": true}); sp(1.0, b, 4, "v", -6); go(3.6)
	var n := 0
	for e in ev: if e.has("mark"): n += int(e.n)
	m.limit = ceilf(t + 9.0)
	m.quota = int(n * (0.5 if d <= 2 else 0.58))

## Hulks full of crates, junk to hide behind, magpies that steal.
func _salvage(end: float, m: Dictionary) -> void:
	var crates := 0
	talk(0.6)
	var i := 0
	while t < end:
		sp(0, "secret_hulk", 1, "line", [6.0, 0.0, 8.0, 3.0][i % 4]); sp(1.0, "secret_junk", 3, "rand")
		crates += 3
		ev.append({"t": t + 2.0, "drop": "secret/salvage", "x": rng.randf_range(-10, 10)})
		crates += 1
		go(3.2)
		match i % 4:
			0: sp(0, a, 5, "v", 5); go(4.0)
			1:
				if i == 1: talk()
				sp(0, "secret_magpie", 2 + d / 3, "sides"); sp(1.5, b, 4, "col", 7); go(4.6)
			2: sp(0, med, 1 + d / 3, "line", 5); sp(1.6, a, 4, "arc"); go(5.4)
			3:
				talk()
				sp(0, big if d > 2 else med2, 1, "line", 4); sp(1.5, "secret_magpie", 2, "sides"); sp(3.0, a, 4, "pair", 9); go(6.4)
		i += 1
	m.quota = int(crates * 0.68)

## Three passes of the bullion train with outriders in between; the last one has the engine.
func _chase(end: float, m: Dictionary) -> void:
	var n := 3 + (1 if d >= 3 else 0)
	talk(0.4)
	rush()
	for k in 3:
		ev.append({"t": t, "duty": "train", "n": n + (1 if k == 2 else 0), "loco": k == 2, "hp": hp, "stay": 17.0})
		t += 3.0
		sp(0.5, a, 3, "pair", 11); sp(5.0, b, 3, "pair", 10)
		if d >= 3: sp(9.0, med, 1, "line", 9)
		if k < 2: sp(10.5, a, 3 + d / 2, "sides")
		t += 17.5
		if k == 0: talk()
		if k < 2:
			call(["rush", "stairs", "duo", "pincer"][rng.randi() % 4])
			if k == 1: breather()
	m.quota = 0
