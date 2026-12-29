class_name Notebook
## The player's notes: user://feedback/notes.jsonl, one per line, with a picture each. Read by tools/feedback.py.
## Every note goes to the maker once the player has agreed, also those written before, see core/courier.gd. state: "" = waiting, "sent", "refused".
const DIR := "user://feedback"
const PATH := DIR + "/notes.jsonl"
const GONE := DIR + "/gone.json"          ## ids of deleted notes that the server still has
## Sections of the game, as in the plan: A flying, B upgrades, C ships, D loot, E story, F side missions, G town, H trade and travel, I first steps and menus.
const PAGES := {"dock": "I", "story": "E", "jobs": "F", "outfit": "B", "buy": "B", "sell": "B", "hangar": "C", "extras": "B", "paint": "C", "market": "H", "bar": "G", "news": "G"}
const SCREENS := {"title": "I", "map": "H", "brief": "E", "mission": "A", "results": "A", "encounter": "H", "tale": "E", "loot": "D"}

## Where the player is now: section, place in words, and what matters there.
static func place() -> Dictionary:
	var s := Game.screen
	var id := ""
	for k in Game.SCREENS: if s.get_script().resource_path == Game.SCREENS[k]: id = k
	var d := {"section": SCREENS.get(id, "I"), "place": id}
	if id == "base":
		d.place = "port: " + str(s.tab)
		d.section = PAGES.get(s.tab, "I")
		if s.tab in ["outfit", "buy"]: d.place += ", " + str(s.page.slot)
	elif s is Mission:
		d.place = "flight: %s, %d s" % [s.def.get("id", "?"), int(s.clock)]
		if s.school: d.place += ", lesson " + s.school.lesson()
		if not s.bosses.is_empty(): d.place += ", boss"
	elif id in ["brief", "results"]: d.place += ": " + str(Game.args.get("mission", {}).get("id", "?"))
	for q in [[UiOptions, "options"], [UiHandbook, "handbook"], [UiControls, "controls"]]:
		if s.find_children("*", "Control", true, false).any(func(c): return is_instance_of(c, q[0])):
			d.section = "I"
			d.place += ", " + q[1]
	return d

static func add(mood: String, text: String, where: Dictionary, shot: Image = null) -> void:
	DirAccess.make_dir_recursive_absolute(DIR)
	var d := {"id": new_id(), "state": "", "version": ProjectSettings.get_setting("application/config/version", "?"), "date": Time.get_datetime_string_from_system(), "mood": mood, "text": text}
	d.merge(where)
	if not Game.p.is_empty():
		var gear := {}
		for sl in Game.SLOTS: if Game.p.loadout[sl] != null: gear[sl] = "%s:%d" % [Game.p.loadout[sl].id, int(Game.p.loadout[sl].lvl)]
		d.merge({"file": Game.slot, "wars": Game.p.done.size(), "credits": int(Game.p.credits), "ship": Game.p.ship, "gear": gear})
	if shot:
		var pic := "%s_%d.jpg" % [str(d.date).replace(":", "-"), Time.get_ticks_msec()]
		if shot.get_width() > 1280: shot.resize(1280, int(1280.0 * shot.get_height() / shot.get_width()), Image.INTERPOLATE_BILINEAR)
		shot.convert(Image.FORMAT_RGB8)
		if shot.save_jpg(DIR + "/" + pic, 0.8) == OK: d.picture = pic
	var f := FileAccess.open(PATH, FileAccess.READ_WRITE if FileAccess.file_exists(PATH) else FileAccess.WRITE)
	if f == null: return
	f.seek_end()
	f.store_line(JSON.stringify(d))

static func count() -> int: return all().size()

static func all() -> Array:
	if not FileAccess.file_exists(PATH): return []
	return Array(FileAccess.get_file_as_string(PATH).split("\n", false)).map(func(x): return JSON.parse_string(x)).filter(func(q): return q is Dictionary and q.has_all(["text", "mood", "date"]))

## What the server does not have yet. Notes from v0.37 have no id: they get one here.
static func waiting() -> Array:
	var a := all()
	var bare := a.filter(func(q): return not q.has("id"))
	for q in bare: q.id = new_id()
	if not bare.is_empty(): _put(a)
	return a.filter(func(q): return str(q.get("state", "")) == "")

static func new_id() -> String: return Crypto.new().generate_random_bytes(16).hex_encode()

static func edit(i: int, text: String) -> void:
	var a := all()
	if a[i].text == text: return
	a[i].text = text
	a[i].state = ""          # goes out again under the same id
	_put(a)

## The server has answered. Changed in the meantime: it has to go again.
static func mark(id: String, state: String, text: String) -> void:
	var a := all()
	for q in a: if q.get("id", "") == id and q.text == text: q.state = state
	_put(a)

static func gone() -> Array:
	var d = JSON.parse_string(FileAccess.get_file_as_string(GONE)) if FileAccess.file_exists(GONE) else []
	return d if d is Array else []

static func forget(id: String) -> void: _gone(gone().filter(func(x): return x != id))

static func _gone(a: Array) -> void:
	var f := FileAccess.open(GONE, FileAccess.WRITE)
	if f: f.store_string(JSON.stringify(a))

static func picture(q: Dictionary) -> String:
	var pic: String = q.get("picture", "")
	return DIR + "/" + pic if pic != "" and pic == pic.get_file() and FileAccess.file_exists(DIR + "/" + pic) else ""

static func remove(i: int) -> void:
	var a := all()
	if picture(a[i]) != "": DirAccess.remove_absolute(ProjectSettings.globalize_path(picture(a[i])))
	if a[i].has("id"): _gone(gone() + [a[i].id])          # also if it seems unsent: an answer may have been lost
	a.remove_at(i)
	_put(a)

static func _put(a: Array) -> void:
	var f := FileAccess.open(PATH, FileAccess.WRITE)
	if f: f.store_string("".join(a.map(func(q): return JSON.stringify(q) + "\n")))

## All notes, pictures and the flight log in one zip among the downloads. Returns its path, "" = failed.
static func pack() -> String:
	var dir := OS.get_system_dir(OS.SYSTEM_DIR_DOWNLOADS)
	if dir == "" or DisplayServer.get_name() == "headless" or not DirAccess.dir_exists_absolute(dir): dir = ProjectSettings.globalize_path("user://")
	var out := dir.path_join("FinalInvoice-feedback.zip")
	var z := ZIPPacker.new()
	if z.open(out) != OK: return ""
	var files := Array(DirAccess.get_files_at(DIR)).map(func(n): return DIR + "/" + n)
	if FileAccess.file_exists(Logbook.PATH): files.append(Logbook.PATH)
	for f in files:
		z.start_file(str(f).get_file())
		z.write_file(FileAccess.get_file_as_bytes(f))
		z.close_file()
	z.close()
	return out
