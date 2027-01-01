class_name Logbook
## One line per flight in user://flights.csv, for balancing with real numbers. Stays on this computer.
const PATH := "user://flights.csv"
const HEAD := ["version", "date", "lab", "file", "difficulty", "mission", "kind", "region", "danger", "won", "seconds", "wrecks", "of", "hits", "lowest_hull", "overtime", "specials", "money", "tries", "paper_dps", "ship", "loadout", "fun", "hard", "boss", "note"]

static func write(def: Dictionary, r: Dictionary) -> void:
	var fresh := not FileAccess.file_exists(PATH)
	if not fresh: _new_head()
	var f := FileAccess.open(PATH, FileAccess.WRITE if fresh else FileAccess.READ_WRITE)
	if f == null: return
	if fresh: f.store_csv_line(PackedStringArray(HEAD))
	f.seek_end()
	f.store_csv_line(line(def, r))

static func line(def: Dictionary, r: Dictionary) -> PackedStringArray:
	var gear := Loadout.SLOTS.filter(func(sl): return Game.p.loadout[sl] != null).map(func(sl):
		var q: Dictionary = Game.p.loadout[sl]
		return "%s=%s:%d%s" % [sl, q.id, int(q.lvl), "".join(q.get("mods", {}).values().map(func(x): return "+" + str(x)))])
	var a := [ProjectSettings.get_setting("application/config/version", "?"), Time.get_datetime_string_from_system(), "lab" if Dev.on() else "", Game.slot, Game.p.difficulty, def.get("id", ""), def.get("kind", "story"),
		def.get("region", ""), def.get("danger", ""), 1 if r.win else 0, int(r.get("time", 0)), r.kills, r.total, r.get("hits", 0), "%.2f" % float(r.get("low", 1.0)), r.get("overtime", 0), r.get("specials", 0), r.money,
		Game.p.flags.get("tries", {}).get(def.get("id", ""), 0), int(Pilot.strength().dps), Game.p.ship, " ".join(gear), "", "", "", ""]
	return PackedStringArray(a.map(func(x): return str(x)))

## What the pilot thought of the last flight: fun 1 to 5, hard and boss -2 (far too easy) to 2 (far too hard), and a note in their own words. more: which test it was (Checklist), only for the black box.
static func rate(fun: int, hard: int, boss := Tuning.NONE, note := "", more := {}) -> void:
	var all := FileAccess.get_file_as_string(PATH).strip_edges(false, true).split("\n")
	if all.size() < 2 or not all[-1].ends_with(",,,,"): return
	all[-1] = all[-1].trim_suffix(",,,,") + ",%d,%d,%s,\"%s\"" % [fun, hard, "" if boss == Tuning.NONE else str(boss), note.replace("\"", "'").replace("\n", " ")]
	_put(all)
	if Dev.on(): BlackBox.rate({"fun": fun, "hard": hard, "boss": boss, "note": note}.merged(more))

static func _put(all: PackedStringArray) -> void:
	var f := FileAccess.open(PATH, FileAccess.WRITE)
	if f: f.store_string("\n".join(all) + "\n")

## Logs from before version 31 lack the last two columns.
static func _new_head() -> void:
	var all := FileAccess.get_file_as_string(PATH).strip_edges(false, true).split("\n")
	if all[0].ends_with(",note"): return
	all[0] = ",".join(HEAD)
	_put(all)

## Asks after flights in the lab, and in the pilot's own files if they switched it on there.
static func asks() -> bool: return Dev.on() or bool(Game.settings.get("rate", false))
