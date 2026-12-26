class_name Logbook
## One line per flight in user://flights.csv, for balancing with real numbers. Stays on this computer.
const PATH := "user://flights.csv"
const HEAD := ["version", "date", "lab", "file", "difficulty", "mission", "kind", "region", "danger", "won", "seconds", "wrecks", "of", "hits", "lowest_hull", "overtime", "specials", "money", "tries", "paper_dps", "ship", "loadout", "fun", "hard"]

static func write(def: Dictionary, r: Dictionary) -> void:
	var fresh := not FileAccess.file_exists(PATH)
	var f := FileAccess.open(PATH, FileAccess.WRITE if fresh else FileAccess.READ_WRITE)
	if f == null: return
	if fresh: f.store_csv_line(PackedStringArray(HEAD))
	f.seek_end()
	f.store_csv_line(line(def, r))

static func line(def: Dictionary, r: Dictionary) -> PackedStringArray:
	var gear := Game.SLOTS.filter(func(sl): return Game.p.loadout[sl] != null).map(func(sl):
		var q: Dictionary = Game.p.loadout[sl]
		return "%s=%s:%d%s" % [sl, q.id, int(q.lvl), "".join(q.get("mods", {}).values().map(func(x): return "+" + str(x)))])
	var a := [ProjectSettings.get_setting("application/config/version", "?"), Time.get_datetime_string_from_system(), "lab" if Dev.on() else "", Game.slot, Game.p.difficulty, def.get("id", ""), def.get("kind", "story"),
		def.get("region", ""), def.get("danger", ""), 1 if r.win else 0, int(r.get("time", 0)), r.kills, r.total, r.get("hits", 0), "%.2f" % float(r.get("low", 1.0)), r.get("fury", 0), r.get("specials", 0), r.money,
		Game.p.flags.get("tries", {}).get(def.get("id", ""), 0), int(Contracts.strength().dps), Game.p.ship, " ".join(gear), "", ""]
	return PackedStringArray(a.map(func(x): return str(x)))

## What the pilot thought of the last flight: fun 1 to 4, hard -1 (too easy), 0 (right), 1 (too hard).
static func rate(fun: int, hard: int) -> void:
	var all := FileAccess.get_file_as_string(PATH).strip_edges(false, true).split("\n")
	if all.size() < 2 or not all[-1].ends_with(",,"): return
	all[-1] = all[-1].trim_suffix(",,") + ",%d,%d" % [fun, hard]
	var f := FileAccess.open(PATH, FileAccess.WRITE)
	if f: f.store_string("\n".join(all) + "\n")

## Asks after flights in the lab, and in the pilot's own files if they switched it on there.
static func asks() -> bool: return Dev.on() or bool(Game.settings.get("rate", false))
