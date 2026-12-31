class_name Systems
## The galaxy: jump systems (data/systems) with stations (data/stations, field "system", default = its region) joined by lanes.
## A main system is a region of the story. An independent one borrows the enemies and scenes of its field "region" and opens with it.
## system: id, name, region, main, order, color, pos[0..1] on the galaxy map, star (drawing), tagline, desc, only (what you get nowhere else), lanes[{to, open{}, hint}]
## A lane without "open" is on every map. A hidden one opens for good by any ONE of: rumour (bar talk), chart (price in a bar next to it),
## rep{company: min} or done (region whose story is finished). Found lanes: Game.p.flags.lanes = [lane id].
## Days: a jump takes one. Inside a system an empty hold flies free, cargo goes through customs and costs the day: so nothing can be sold on the day it was bought.
const NONE := {}
static var _lanes := []

static func of(station := "") -> String:
	var l := DB.item("stations", station if station != "" else Game.p.station)
	return l.get("system", l.get("region", "earth"))

static func info(sys: String) -> Dictionary: return DB.item("systems", sys)

static func stations(sys: String) -> Array:
	return DB.all("stations").filter(func(l): return l.get("system", l.region) == sys)

## A house rule of a station: house_rules {repair, cut, no_police, fee{kind: factor}} or the default.
static func house_rule(key: String, def, station := ""):
	return DB.item("stations", station if station != "" else Game.p.station).get("house_rules", NONE).get(key, def)

# ---------- lanes ----------
## Every lane once: {id: "a>b", a, b, open{}, hint}.
static func lanes() -> Array:
	if _lanes.is_empty():
		for s in DB.all("systems"):
			for l in s.lanes: _lanes.append({"id": "%s>%s" % [s.id, l.to], "a": s.id, "b": l.to, "open": l.get("open", NONE), "hint": l.get("hint", "")})
	return _lanes

static func region_open(sys: String) -> bool: return info(sys).region in Game.p.regions

static func found(l: Dictionary) -> bool: return l.open.is_empty() or l.id in Game.p.flags.get("lanes", [])
static func lane_open(l: Dictionary) -> bool: return region_open(l.a) and region_open(l.b) and found(l)
static func other(l: Dictionary, sys: String) -> String: return l.b if l.a == sys else l.a

static func lanes_of(sys: String) -> Array: return lanes().filter(func(l): return l.a == sys or l.b == sys)
static func next_to(sys: String) -> Array:
	return lanes_of(sys).filter(func(l): return lane_open(l)).map(func(l): return other(l, sys))

static func lane(id: String) -> Dictionary:
	for l in lanes(): if l.id == id: return l
	return {}

static func reveal(id: String) -> void:
	if not Game.p.flags.has("lanes"): Game.p.flags.lanes = []
	if not id in Game.p.flags.lanes: Game.p.flags.lanes.append(id)

## Opens the lanes that reputation or a finished region earned. Returns the new ones.
static func update() -> Array:
	var out := []
	for l in lanes():
		if found(l) or not (region_open(l.a) and region_open(l.b)): continue
		var ok := false
		for c in l.open.get("rep", {}): ok = ok or Companies.rep(c) >= int(l.open.rep[c])
		if l.open.has("done"): ok = ok or Game.next_story(l.open.done).is_empty()
		if ok:
			reveal(l.id)
			out.append(l)
	return out

## Hidden lanes that start here (or, with near = false, anywhere the player can go).
static func hidden(sys: String, how := "", near := true) -> Array:
	var r := reach() if not near else {sys: true}
	return lanes().filter(func(l):
		return not found(l) and region_open(l.a) and region_open(l.b) and (r.has(l.a) or r.has(l.b)) and (how == "" or l.open.has(how)))

# ---------- where can I go ----------
## Systems connected to where you are: {id: true}.
static func reach() -> Dictionary:
	var out := {of(): true}
	var q := [of()]
	while not q.is_empty():
		for n in next_to(q.pop_front()):
			if not out.has(n):
				out[n] = true
				q.append(n)
	return out

static func station_open(id: String) -> bool: return reach().has(of(id))

## One flight away: the other stations here and those behind each gate.
static func neighbours(station := "") -> Array:
	var here := station if station != "" else str(Game.p.station)
	var out := stations(of(here)).filter(func(l): return l.id != here).map(func(l): return l.id)
	for s in next_to(of(here)): out.append_array(stations(s).map(func(l): return l.id))
	return out

## Shortest way in systems, both ends included; [] without one.
static func path(a: String, b: String) -> Array:
	var from := {a: ""}
	var q := [a]
	while not q.is_empty() and not from.has(b):
		var x: String = q.pop_front()
		for n in next_to(x):
			if not from.has(n):
				from[n] = x
				q.append(n)
	if not from.has(b): return []
	var out := [b]
	while from[out[0]] != "": out.push_front(from[out[0]])
	return out

## Stations to land at on the way, the destination last; [] when there is no way (or nothing to do).
static func route(from: String, to: String) -> Array:
	if from == to: return []
	var p := path(of(from), of(to))
	if p.is_empty(): return []
	var out := []
	for i in range(1, p.size() - 1): out.append(stations(p[i])[0].id)
	out.append(to)
	return out

## Days one flight takes.
static func days(from: String, to: String) -> int:
	if from == to: return 0
	if of(from) == of(to): return 0 if Game.p.cargo.is_empty() else 1
	return 1

static func days_total(from: String, to: String) -> int:
	return days(from, to) if of(from) == of(to) else maxi(0, path(of(from), of(to)).size() - 1)

## The station with the next story job: here if this one has it, "" when the story is over.
static func story_stop() -> String:
	for r in DB.all("regions"):
		if r.id in Game.p.regions and not Game.next_story(r.id).is_empty():
			return str(Game.p.station) if DB.item("stations", Game.p.station).region == r.id else str(stations(r.id)[0].id)
	return ""

# ---------- rifts (core/rifts.gd, by another hand) ----------
const RIFTS := "res://core/rifts.gd"
static func rifts(sys := "") -> Array:
	if not ResourceLoader.exists(RIFTS): return []
	return load(RIFTS).open().filter(func(r): return DB.has("systems", r.system) and (sys == "" or r.system == sys))

static func rift(id: String) -> Dictionary:
	for r in rifts(): if str(r.id) == id: return r
	return {}

static func enter_rift(id: String) -> Dictionary: return load(RIFTS).enter(id)
