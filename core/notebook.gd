class_name Notebook
## The player's notes: user://feedback/notes.jsonl, one per line, with a picture each. Stays on this computer until the player sends it. Read by tools/feedback.py.
const DIR := "user://feedback"
const PATH := DIR + "/notes.jsonl"
## Sections of the game, as in the plan: A flying, B upgrades, C ships, D loot, E story, F side missions, G town, H trade and travel, I first steps and menus.
const PAGES := {"dock": "I", "story": "E", "jobs": "F", "outfit": "B", "hangar": "C", "extras": "B", "paint": "C", "market": "H", "bar": "G", "news": "G"}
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
		if s.tab == "outfit": d.place += ", " + str(s.page.slot)
	elif s is Mission:
		d.place = "flight: %s, %d s" % [s.def.get("id", "?"), int(s.clock)]
		if not s.bosses.is_empty(): d.place += ", boss"
	elif id in ["brief", "results"]: d.place += ": " + str(Game.args.get("mission", {}).get("id", "?"))
	for q in [[UiOptions, "options"], [UiHandbook, "handbook"], [UiControls, "controls"], [UiLesson, "tutorial card"]]:
		if s.find_children("*", "Control", true, false).any(func(c): return is_instance_of(c, q[0])):
			d.section = "I"
			d.place += ", " + q[1]
	return d

static func add(mood: String, text: String, where: Dictionary, shot: Image = null) -> void:
	DirAccess.make_dir_recursive_absolute(DIR)
	var d := {"version": ProjectSettings.get_setting("application/config/version", "?"), "date": Time.get_datetime_string_from_system(), "mood": mood, "text": text}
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

static func edit(i: int, text: String) -> void:
	var a := all()
	a[i].text = text
	_put(a)

static func remove(i: int) -> void:
	var a := all()
	var pic: String = a[i].get("picture", "")
	if pic != "" and pic == pic.get_file(): DirAccess.remove_absolute(ProjectSettings.globalize_path(DIR + "/" + pic))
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
