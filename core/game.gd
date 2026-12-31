extends Node
## Profile, economy, save files and screen flow. No rendering here: every rule is a plain function so tools can test it.

const SCREENS := {
	"title": "res://ui/title.gd",
	"map": "res://ui/starmap.gd",
	"base": "res://ui/base.gd",
	"brief": "res://ui/briefing.gd",
	"mission": "res://play/mission.gd",
	"results": "res://ui/results.gd",
	"encounter": "res://ui/encounter.gd",
	"tale": "res://ui/tale.gd",
	"loot": "res://ui/loot.gd",
	"lab": "res://ui/lab.gd",
}
## push: how much of Tuning.PUSH the story missions get.
## hp, dmg, pay; fire: how often enemies shoot; shot: how hard each shot hits on top of dmg (collisions do not); push: see Tuning.
const DIFF := {
	"easy": {"name": "UNPAID INTERN", "hp": 0.88, "dmg": 0.65, "pay": 0.9, "fire": 0.8, "shot": 1.0, "push": 0.0},
	"normal": {"name": "FREELANCER", "hp": 1.34, "dmg": 1.32, "pay": 1.0, "fire": 1.0, "shot": 1.0, "push": 1.0},
	"hard": {"name": "SENIOR PARTNER", "hp": 1.7, "dmg": 1.6, "pay": 1.25, "fire": 1.0, "shot": 1.25, "push": 1.0},
}

signal changed              ## profile changed (credits, loadout, cargo...)
signal receipt(n: int, what: String)      ## money moved: how much and what for. Shown by ui/receipt.gd
var host: Node
var screen: Node
var photo: Texture2D         ## the best wreck of the last flight, for the invoice
var args := {}              ## arguments given to the current screen
var p := {}                 ## the profile, see new_profile()
var slot := 0
var settings := {"version": Migrate.VERSION, "music": 0.7, "sfx": 0.8, "voice": 0.0, "voice_style": "calm", "shake": 1.0, "autofire": false, "rumble": true, "fullscreen": true, "quality": "auto", "fps": false, "band": "mixed", "hud": "large", "dolores": "explains", "pad_map": true, "hell": false}

func _enter_tree() -> void:
	var s = _read("user://settings.json")
	if s is Dictionary: settings.merge(Migrate.settings(s), true)

# ---------- screens ----------
func goto(name: String, a := {}) -> void:
	if screen is Mission and screen.school: screen.school.restore()          # before the next screen looks at the pilot
	args = a
	get_tree().paused = false
	Engine.time_scale = 1.0
	if screen: screen.queue_free()
	screen = load(SCREENS[name]).new()
	screen.name = "Screen"
	host.add_child(screen)

# ---------- profile ----------
func new_profile(difficulty := "normal") -> Dictionary:
	return {
		"version": Migrate.VERSION, "difficulty": difficulty, "credits": 1000, "day": 1, "seed": randi() % 1000000,
		"station": "earth_port", "ship": "sparrow", "ships": ["sparrow"],
		"loadout": {"front": {"id": "pulse", "lvl": 1}, "front2": null, "rear": null, "left": null, "right": null, "missile": {"id": "ms_dumb", "lvl": 1}, "special": null,
			"shield": {"id": "shield_1", "lvl": 1}, "generator": {"id": "gen_1", "lvl": 1}},
		"stash": [],         # spare parts: [{id, lvl}]
		"cargo": {},         # good id -> quantity
		"done": [],          # finished story mission ids
		"regions": ["earth"],# unlocked regions
		"streak": {},        # streak level -> chosen bonus id (core/streak.gd)
		"flags": {},         # free for new systems (factions, reputation...)
		"stats": {"kills": 0, "missions": 0, "deaths": 0, "earned": 0, "best_combo": 0, "bosses": 0},
	}

## Years signed after the first one: 0 = first playthrough.
func year() -> int: return int(p.get("flags", {}).get("year", 0)) if not p.is_empty() else 0

## New Game+: the story starts over; ships, parts, money and friends stay.
func new_year() -> void:
	p.flags.year = year() + 1
	p.done = []
	p.regions = ["earth"]
	p.station = "earth_port"
	p.flags.tries = {}
	changed.emit()
	save()

func save_path(i: int) -> String: return "user://save_%d.json" % i

func start_new(i: int, difficulty: String) -> void:
	slot = i
	p = new_profile(difficulty)
	save()

func load_slot(i: int) -> bool:
	var d = _read(save_path(i))
	if not d is Dictionary: return false
	if Migrate.is_old(d): DirAccess.copy_absolute(save_path(i), save_path(i).replace(".json", ".v%d.json" % int(d.get("version", 1))))      # for the way back to an older game
	Migrate.profile(d)
	slot = i
	p = new_profile()
	for k in p: if p[k] is Dictionary and d.get(k) is Dictionary: d[k].merge(p[k])
	p.merge(d, true)
	return true

func peek_slot(i: int) -> Dictionary:
	var d = _read(save_path(i))
	return Migrate.profile(d) if d is Dictionary else {}

func save() -> void:
	if Dev.trying(): return
	_write(save_path(slot), p)

func save_settings() -> void:
	_write("user://settings.json", settings)
	Sfx.apply_volumes()

func _read(path: String):
	return JSON.parse_string(FileAccess.get_file_as_string(path)) if FileAccess.file_exists(path) else null

func _write(path: String, d: Dictionary) -> void:
	var f := FileAccess.open(path + ".tmp", FileAccess.WRITE)
	if f == null: return
	f.store_string(JSON.stringify(d))
	f.close()
	DirAccess.rename_absolute(path + ".tmp", path)

func _exit_tree() -> void: Caches.clear()          # the game is closing

func diff() -> Dictionary: return DIFF[p.get("difficulty", "normal")]

## The chosen difficulty in words, with the story mission one is in; "" without a game.
func level_name() -> String:
	if p.is_empty(): return ""
	var story_mission := str(screen.def.get("name", "")).to_upper() if screen is Mission else ""
	return ("%s, " % story_mission if story_mission != "" else "") + "DIFFICULTY: %s" % str(diff().name).to_upper() + (" + BULLET HELL" if settings.hell and not Dev.on() else "")          # the lab has a switch of its own

## Moves money: negative = the player pays. "what" is told to the player.
func pay(n: int, what := "") -> void:
	book(n, what)
	changed.emit()

## The same without telling the screens that the profile changed: for deals that are not complete yet. income = false: money that only comes back, or a sale.
func book(n: int, what: String, income := true) -> void:
	p.credits = int(p.credits) + n
	if n > 0 and income: p.stats.earned = int(p.stats.earned) + n
	if n != 0 and what != "": receipt.emit(n, what)

# ---------- market ----------
func cargo_used() -> int:
	var n := 0
	for g in p.cargo: n += int(p.cargo[g])
	return n

func cargo_max() -> int: return int(DB.item("ships", p.ship).cargo)

func goods_here(station := "") -> Array:
	var l: String = station if station != "" else p.station
	return DB.all("goods").filter(func(g): return g.prices.has(l))

## Unit price: base for that station, moved up to +-25% by day, then by news and your own orders (core/trade.gd).
func price(good: String, station := "", day := -1, extra := 0.0) -> int:
	var l: String = station if station != "" else p.station
	var g: Dictionary = DB.item("goods", good)
	if not g.prices.has(l): return 0
	var d: int = day if day >= 0 else int(p.day)
	var h := hash("%s|%s|%d|%d" % [good, l, d / 2, int(p.seed)])
	return Trade.adjust(float(g.prices[l]) * (1.0 + (float(h % 1000) / 1000.0 - 0.5) * 0.5 * float(g.get("swing", 1.0))), good, l, extra)

func buy_good(good: String, n := 1) -> int:
	n = Trade.affordable(good, mini(n, Cargo.room()))
	if n <= 0: return 0
	var paid := Trade.buy_cost(good, n)
	book(-paid, "%d x %s" % [n, DB.item("goods", good).name])
	Trade.moved(good, n)
	Cargo.add(good, n, paid)
	changed.emit()
	return n

func sell_good(good: String, n := 1) -> int:
	n = Cargo.remove(good, n)
	if n <= 0: return 0
	var got := Trade.sell_value(good, n)
	Trade.moved(good, -n)
	pay(got, "%d x %s, sold" % [n, DB.item("goods", good).name])
	return n

func cargo_value() -> int:
	var v := 0
	for g in p.cargo: v += int(p.cargo[g]) * int(DB.item("goods", g).get("base", 50))
	return v

# ---------- travel ----------
func station_open(id: String) -> bool:
	return Systems.station_open(id)

func neighbours(id := "") -> Array:
	return Systems.neighbours(id)

## Moves one hop (inside a system or through one gate, core/systems.gd). Returns an ambush mission definition if pirates smelled the cargo, else {}.
func travel(to: String) -> Dictionary:
	var took := Systems.days(p.station, to)
	Loadout.takeoff()
	p.station = to
	if took == 0:                      # a local flight with an empty hold: no day, no trouble
		changed.emit()
		save()
		return {}
	p.day = int(p.day) + took
	var risk := clampf(0.08 + cargo_value() / 25000.0, 0.0, 0.55)
	for g in p.cargo:
		if DB.item("goods", g).get("illegal", false) and not Systems.house_rule("no_police", false, to): risk = minf(0.7, risk + 0.15)
	risk = Companies.ambush_risk(risk, to)
	changed.emit()
	save()
	if int(p.stats.missions) > 0 and randf() < risk:
		return Jobs.make("ambush", DB.item("stations", to).get("system", DB.item("stations", to).region), int(p.day), Pilot.power())
	return {}

# ---------- missions ----------
func story(region: String) -> Array:
	return DB.all("missions").filter(func(m): return m.region == region and m.get("story", true))

## Next unfinished story mission of a region, or {} when it is cleared.
func next_story(region: String) -> Dictionary:
	for m in story(region):
		if not m.id in p.done: return m
	return {}

## Three or four jobs at each station, new ones each day.
func jobs(station := "") -> Array:
	var l: Dictionary = DB.item("stations", station if station != "" else p.station)
	var b := Jobs.board(l, int(p.day), int(p.seed), Pilot.power())
	for m in b: m.client = Companies.client_for(m)
	return b

func start_mission(def: Dictionary) -> void:
	Loadout.takeoff()
	save()
	def = Encounters.prepare(Pact.sign_job(def))
	goto("brief" if def.has("brief") else "mission", {"mission": def})

## Lost tries in a row at this story mission, 0 to 4.
func mercy(def: Dictionary) -> int:
	return mini(4, int(p.get("flags", {}).get("tries", {}).get(def.get("id", ""), 0))) if def.get("story", false) else 0

## Called by the mission when it ends. r: the report of the flight (core/settlement.gd). Books it, saves, and returns it as the invoice.
func finish_mission(def: Dictionary, r: Dictionary) -> Dictionary:
	Settlement.book(def, r)
	changed.emit()
	save()
	return r
