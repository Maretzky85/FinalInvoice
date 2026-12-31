class_name Recipe
## A mission as a short recipe: a system ("world" in the file: players write these), a cast, twists and a list of beats. People and language models can write one (docs/RECIPES.md, Muse.kit()).
## check() says in plain words what is wrong; build() turns it into a mission, scaled to the pilot, so any enemy of any region fits.
## Files: user://missions/*.json
const DIR := "user://missions"
const SCENES := {"hello": "two V waves of small A, a gentle start", "stairs": "three columns walk across the screen", "pincer": "small B closes in from both sides, a medium in the middle", "curtain": "a full-width wall of small A",
	"duo": "two mediums, then an arc", "guard": "a large one with an honour guard", "rush": "fast small ones everywhere", "mixed": "medium, column and arc", "ground_run": "ground targets with light traffic above", "breather": "a gift and three sitting ducks", "crescendo": "everything at once, for the end"}
const MOVES := {"straight": {"type": "straight", "speed": 7}, "weave": {"type": "sine", "speed": 6, "amp": 2.5, "freq": 2.0}, "dive": {"type": "dive", "speed": 9, "turn": 1.6}, "swoop": {"type": "swoop", "speed": 9, "side": 1},
	"hover": {"type": "hover", "y": -6, "speed": 7, "drift": 2.0, "stay": 9}, "chase": {"type": "chase", "speed": 6.5, "turn": 1.6}, "kamikaze": {"type": "kamikaze", "speed": 10, "turn": 1.4}, "orbit": {"type": "orbit", "y": -5, "rad": 4, "speed": 1.6, "stay": 10}}
const FIRE := {"none": {}, "aimed": {"type": "aimed", "every": 2.4, "speed": 9}, "fan": {"type": "fan", "every": 2.8, "count": 5, "spread": 50, "speed": 8}, "ring": {"type": "ring", "every": 3.4, "count": 12, "speed": 7},
	"spiral": {"type": "spiral", "every": 0.3, "count": 2, "speed": 7, "spin": 70}, "rain": {"type": "rain", "every": 1.6, "count": 2, "speed": 8}, "homing": {"type": "homing", "every": 4.0, "speed": 7}, "laser": {"type": "laser", "every": 5.0, "warn": 1.1, "dur": 0.9, "width": 0.8}}
const FORMS := ["line", "v", "col", "arc", "rand", "pair", "wall", "sides"]
const GIFTS := ["repair", "shield", "energy", "overtime"]
const KEYS := ["name", "pitch", "world", "scene", "danger", "speed", "cast", "twists", "beats"]
## Beats that are written as {"key": value}: what the value is.
const BEATS := ["say", "warn", "drop", "wait", "speed", "scene", "gravity", "hole", "rapture", "stop", "ghost", "swarm", "boss"]
const EXTRAS := {"say": ["who"], "drop": ["x"], "hole": ["x", "y", "size"], "swarm": ["n", "form", "x", "side", "move", "fire", "tough"], "ghost": ["lag"], "boss": ["mini"]}
const MOST_BEATS := 40
const MOST := 16                 ## in one swarm
const SHOT := 0.04               ## what a bullet takes from a pilot of the right strength

static func systems() -> Array: return DB.all("pools").map(func(p): return p.id)
static func scenes(system: String) -> Array: return DB.item("pools", system).get("scenes", [])

## Everything wrong with it, as sentences. Empty = it flies.
static func check(r) -> Array:
	if not r is Dictionary: return ["The mission has to be one JSON object."]
	var bad := []
	for k in r: if not k in KEYS: bad.append("Unknown field \"%s\". Known: %s." % [k, ", ".join(KEYS)])
	if not r.get("name") is String or r.name.strip_edges() == "": bad.append("\"name\" is missing.")
	if not r.get("pitch", "") is String: bad.append("\"pitch\" has to be text.")
	var system = r.get("world")
	if not system in systems():
		bad.append(_unknown("world", system, systems()))
		system = "earth"
	if r.has("scene") and not r.scene in scenes(system): bad.append(_unknown("scene of %s" % system, r.scene, scenes(system)))
	for k in ["danger", "speed"]: if r.has(k) and not _number(r[k]): bad.append("\"%s\" has to be a number." % k)
	_check_cast(r.get("cast", {}), bad)
	var tw = r.get("twists", [])
	if not tw is Array or tw.size() > 3: bad.append("\"twists\" is a list of at most 3.")
	else:
		var ids := DB.all("riders").map(func(q): return q.id)
		for t in tw:
			if not t in ids: bad.append(_unknown("twist", t, ids))
			else: for o in tw: if o in DB.item("riders", t).get("not", []): bad.append("The twists \"%s\" and \"%s\" do not go together." % [t, o])
	var b = r.get("beats")
	if not b is Array or b.is_empty(): return bad + ["\"beats\" has to be a list with at least one beat."]
	if b.size() > MOST_BEATS: bad.append("%d beats are too many, %d is the limit." % [b.size(), MOST_BEATS])
	for i in b.size(): _check_beat(b[i], i + 1, system, bad)
	if not b.any(func(q): return q is String and q != "breather" or q is Dictionary and (q.has("swarm") or q.has("boss"))): bad.append("Nobody to shoot at: add scenes, swarms or a boss.")
	return bad

static func _check_cast(c, bad: Array) -> void:
	if not c is Dictionary:
		bad.append("\"cast\" has to be an object.")
		return
	for k in c:
		if not k in ["small", "medium", "large", "ground"]: bad.append(_unknown("part of the cast", k, ["small", "medium", "large", "ground"]))
		elif not c[k] is Array or c[k].is_empty() or c[k].size() > 4: bad.append("\"cast.%s\" is a list of 1 to 4 enemies." % k)
		else:
			for id in c[k]:
				if not DB.has("enemies", id): bad.append(_unknown("enemy", id, enemies()))
				elif bool(DB.item("enemies", id).get("ground", false)) != (k == "ground"): bad.append("\"%s\" %s." % [id, "flies, it cannot be in cast.ground" if k == "ground" else "stays on the ground, it belongs in cast.ground"])

static func _check_beat(q, n: int, system: String, bad: Array) -> void:
	var at := "Beat %d: " % n
	if q is String:
		if not SCENES.has(q): bad.append(at + _unknown("scene", q, SCENES.keys()))
		return
	if not q is Dictionary:
		bad.append(at + "has to be a scene name or an object.")
		return
	var keys: Array = q.keys().filter(func(k): return k in BEATS)
	var main := "swarm" if q.has("swarm") else (str(keys[0]) if not keys.is_empty() else "")
	if main == "" or (keys.size() > 1 and main != "swarm"):
		bad.append(at + "needs exactly one of: %s." % ", ".join(BEATS))
		return
	for k in q: if k != main and not k in EXTRAS.get(main, []): bad.append(at + "\"%s\" does not belong to \"%s\". Allowed: %s." % [k, main, ", ".join(EXTRAS.get(main, ["nothing else"]))])
	for k in ["n", "x", "y", "size", "tough", "lag"]: if q.has(k) and not _number(q[k]): bad.append(at + "\"%s\" has to be a number." % k)
	var v = q[main]
	match main:
		"say", "warn":
			if not v is String: bad.append(at + "\"%s\" has to be text." % main)
			if q.has("who") and not DB.has("characters", q.who): bad.append(at + _unknown("speaker", q.who, DB.all("characters").map(func(c): return c.id)))
		"drop": if not v in GIFTS: bad.append(at + _unknown("gift", v, GIFTS))
		"wait", "speed", "rapture", "stop": if not _number(v): bad.append(at + "\"%s\" has to be a number." % main)
		"scene": if not v in scenes(system): bad.append(at + _unknown("scene of %s" % system, v, scenes(system)))
		"gravity": if not v is Array or v.size() != 2 or not v.all(_number): bad.append(at + "\"gravity\" is [x, y], each -5 to 5.")
		"hole": if not v in ["black", "white"]: bad.append(at + _unknown("hole", v, ["black", "white"]))
		"ghost": if not v in ["friend", "foe", ""]: bad.append(at + _unknown("ghost", v, ["friend", "foe", ""]))
		"boss": if not DB.has("bosses", v): bad.append(at + _unknown("boss", v, bosses()))
		"swarm":
			if not DB.has("enemies", v): bad.append(at + _unknown("enemy", v, enemies()))
			for p in [["form", FORMS], ["side", ["top", "left", "right"]], ["move", MOVES.keys()], ["fire", FIRE.keys()]]:
				if q.has(p[0]) and not q[p[0]] in p[1]: bad.append(at + _unknown(p[0], q[p[0]], p[1]))
			if q.has("move") and DB.has("enemies", v) and DB.item("enemies", v).get("ground", false): bad.append(at + "\"%s\" stays on the ground and cannot get a \"move\"." % v)

static func enemies() -> Array: return DB.all("enemies").map(func(e): return e.id)
static func bosses() -> Array: return DB.all("bosses").map(func(b): return b.id)
static func _number(v) -> bool: return v is float or v is int

static func _unknown(what: String, v, known: Array) -> String:
	var near := known.duplicate()
	near.sort_custom(func(a, b): return str(a).similarity(str(v)) > str(b).similarity(str(v)))
	return "Unknown %s \"%s\". %s: %s." % [what, v, "Known" if known.size() < 14 else "Similar", ", ".join(near.slice(0, 13 if known.size() < 14 else 5))]

# ---------- recipe to mission ----------
## The region whose numbers an enemy or boss was written with.
static func home(id: String, system: String) -> String:
	var who := id.get_slice("_", 0)
	if who in ["rift", "founder"]: return "moon"
	if who == "rival": return {"rival_vivian": "moon", "rival_gus": "mars", "rival_copy": "ledger"}.get(id, "earth")
	if who in ["x", "secret"] or not DB.has("systems", who): who = system
	return DB.item("systems", who).region

static func build(r: Dictionary) -> Dictionary:
	var system: String = r.world
	var region := home(system, system)
	var danger := clampi(int(r.get("danger", 2)), 1, 5)
	var pool: Dictionary = DB.item("pools", system).duplicate()
	pool.merge(r.get("cast", {}), true)
	var rng := RandomNumberGenerator.new()
	rng.seed = hash(JSON.stringify(r))
	var s := Score.new(rng, pool, danger, 1.0)
	s.t = 4.6 if not r.get("twists", []).is_empty() else 1.8
	for q in r.beats:
		if q is String: s.call(q)
		else: _beat(s, q)
	s.ev.sort_custom(func(a, b): return float(a.t) < float(b.t))
	var m := {"id": "my_" + slug(r.name), "kind": "patrol", "region": region, "story": false, "danger": danger, "name": r.name, "text": r.get("pitch", ""), "objective": "Survive it.", "client": "",
		"scene": r.get("scene", scenes(system)[0] if not scenes(system).is_empty() else "default"), "speed": clampf(float(r.get("speed", 7)), 4.0, 22.0), "riders": r.get("twists", []).duplicate(), "events": s.ev,
		"reward": int(Region.of(region).pay * (0.7 + 0.22 * danger) / 10.0) * 10}
	if system != region: m.terrain = system
	_tune(m, system, 0.76 + 0.14 * danger)
	return m

static func _beat(s: Score, q: Dictionary) -> void:
	var x := clampf(float(q.get("x", 0)), -12.0, 12.0)
	if q.has("swarm"):
		var n := clampi(int(q.get("n", 5)), 1, MOST)
		var e := {"t": s.t, "spawn": q.swarm, "n": n, "form": q.get("form", "v"), "x": x, "hp": clampf(float(q.get("tough", 1.0)), 0.3, 4.0)}
		if q.get("side", "top") != "top": e.side = q.side
		if q.has("move"): e.move = MOVES[q.move].duplicate()
		if q.has("fire"): e.fire = q.fire
		s.ev.append(e)
		s.t += 3.2 + n * 0.22
	elif q.has("say"): s.ev.append({"t": s.t, "say": q.say.left(160), "who": q.get("who", "handler")})
	elif q.has("warn"):
		s.ev.append({"t": s.t, "warn": q.warn.left(60)})
		s.t += 1.5
	elif q.has("drop"): s.ev.append({"t": s.t, "drop": q.drop, "x": x})
	elif q.has("wait"): s.t += clampf(float(q.wait), 0.0, 8.0)
	elif q.has("speed"): s.ev.append({"t": s.t, "speed": clampf(float(q.speed), 3.0, 24.0)})
	elif q.has("scene"): s.ev.append({"t": s.t, "scene": q.scene})
	elif q.has("gravity"): s.ev.append({"t": s.t, "rift": {"slope": [clampf(float(q.gravity[0]), -5, 5), clampf(float(q.gravity[1]), -5, 5)]}})
	elif q.has("hole"):
		var black: bool = q.hole == "black"
		s.ev.append({"t": s.t, "well": {"x": x, "r": clampf(float(q.get("size", 7)), 4, 10), "pull": 5 if black else -6}})
	elif q.has("rapture"): s.ev.append({"t": s.t, "rift": {"rapture": clampf(float(q.rapture), 3, 14), "rate": 9}})
	elif q.has("stop"): s.ev.append({"t": s.t, "rift": {"stop": clampf(float(q.stop), 1, 6)}})
	elif q.has("ghost"): s.ev.append({"t": s.t, "rift": {"ghost": q.ghost, "lag": clampf(float(q.get("lag", 3)), 1, 6)}})
	elif q.has("boss"):
		s.ev.append({"t": s.t, "boss": q.boss, "mini": q.get("mini", true) == true, "hp": 1.0})
		s.t += 4.0

## Health and bullets as strong as this pilot needs them. Bullets of the main region (or its boss) through "foe", all others relative to it.
static func _tune(m: Dictionary, system: String, k: float) -> void:
	var s := Pilot.strength()
	var hp := func(reg: String) -> float: return clampf(s.dps / Region.of(reg).dps, 0.28, 11.0) * k
	var dmg := func(reg: String) -> float: return clampf(s.tough / Region.of(reg).tough, 0.62, 3.2)
	var lead: String = m.region
	for e in m.events: if e.has("boss"): lead = home(e.boss, system)
	m.foe = {"dmg": dmg.call(lead)}
	for e in m.events:
		var id: String = e.get("spawn", e.get("boss", ""))
		if id == "": continue
		var from := home(id, system)
		e.hp = float(e.get("hp", 1.0)) * float(hp.call(from))
		if e.has("boss"): continue
		if e.has("fire"):
			var g: Dictionary = FIRE[e.fire].duplicate()
			g.dmg = s.tough * SHOT * (4.0 if e.fire == "laser" else 1.0) / float(m.foe.dmg)
			e.guns = [g] if g.has("type") else []
			e.erase("fire")
		elif from != lead:
			var part: float = float(dmg.call(from)) / float(m.foe.dmg)
			e.guns = DB.item("enemies", id).get("guns", []).map(func(g):
				g = g.duplicate()
				g.dmg = float(g.get("dmg", 8.0)) * part
				return g)

# ---------- without a language model ----------
## A random recipe: a cast from anywhere, an idea or two, a shape with a rise, a rest and an end.
static func surprise(rng: RandomNumberGenerator) -> Dictionary:
	var any := func(a: Array): return a[rng.randi() % a.size()]
	var system: String = any.call(systems())
	var of := func(size: String) -> Array: return DB.item("pools", any.call(systems())).get(size, [])
	var r := {"name": "%s %s" % [any.call(["Unscheduled", "Hostile", "Emotional", "Compulsory", "Refundable", "Lukewarm", "Unlicensed", "Festive"]), any.call(["Picnic", "Audit", "Rehearsal", "Garage Sale", "Reunion", "Fire Drill", "Buffet", "Parade"])],
		"pitch": "Nobody planned this. It shows.", "world": system, "danger": rng.randi_range(2, 4), "speed": rng.randi_range(6, 13), "cast": {"small": [any.call(of.call("small")), any.call(of.call("small"))], "medium": [any.call(of.call("medium"))], "large": [any.call(of.call("large"))]}, "twists": [], "beats": []}
	if rng.randf() < 0.6: r.twists.append(any.call(DB.all("riders")).id)
	var swarm := func() -> Dictionary: return {"swarm": any.call(r.cast.small), "n": rng.randi_range(5, 12), "form": any.call(FORMS), "move": any.call(MOVES.keys()), "fire": any.call(["none", "none", "aimed", "ring", "fan"])}
	var odd := func() -> Dictionary: return any.call([{"gravity": [any.call([-4, 4]), 0]}, {"hole": any.call(["black", "white"]), "x": rng.randi_range(-7, 7)}, {"rapture": 10}, {"stop": 4}, {"ghost": "friend"}, {"speed": 18}])
	r.beats.append("hello")
	for i in 3: r.beats.append_array([swarm.call(), any.call(["stairs", "pincer", "duo", "rush", "mixed", "curtain", "ground_run"])])
	r.beats.append_array([odd.call(), swarm.call(), "breather", odd.call()])
	for i in 3: r.beats.append_array([any.call(["guard", "rush", "curtain", "mixed", "pincer"]), swarm.call()])
	r.beats.append_array([{"gravity": [0, 0]}, "crescendo"])
	if rng.randf() < 0.6: r.beats.append_array([{"warn": "SOMEBODY IS IN CHARGE AFTER ALL"}, {"boss": any.call(DB.item("pools", system).mini)}])
	return r

# ---------- files ----------
static func slug(s: String) -> String:
	var out := ""
	for c in s.to_lower(): out += c if (c >= "a" and c <= "z") or (c >= "0" and c <= "9") else "_"
	return out.left(40)

## All recipes on this computer: [{file, recipe, bad}]
static func mine() -> Array:
	var out := []
	if not DirAccess.dir_exists_absolute(DIR): return out
	for f in DirAccess.get_files_at(DIR):
		if not f.ends_with(".json"): continue
		var r = Migrate.recipe(JSON.parse_string(FileAccess.get_file_as_string(DIR + "/" + f)))
		out.append({"file": f, "recipe": r, "bad": check(r) if r != null else ["This is not valid JSON."]})
	return out

static func keep(r: Dictionary) -> void:
	DirAccess.make_dir_recursive_absolute(DIR)
	var path := "%s/%s.json" % [DIR, slug(r.name)]
	var n := 2
	while FileAccess.file_exists(path):
		path = "%s/%s_%d.json" % [DIR, slug(r.name), n]
		n += 1
	var f := FileAccess.open(path, FileAccess.WRITE)
	if f: f.store_string(JSON.stringify(r, "\t"))

## The JSON object in an answer that may have words, thoughts or code fences around it. null = none.
static func read(text: String):
	var end := text.rfind("</think>")
	if end >= 0: text = text.substr(end + 8)
	var a := text.find("{")
	var b := text.rfind("}")
	return Migrate.recipe(JSON.parse_string(text.substr(a, b - a + 1))) if a >= 0 and b > a else null
