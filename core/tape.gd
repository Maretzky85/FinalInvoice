class_name Tape
extends RefCounted
## Writes what happened into files of events, a part at a time. For Recorder (the game as it is played) and BlackBox (flights of the test lab), which decide what goes in and when.
## A file: {session, install, part, version, system, started, events}; an event: [seconds, kind, {..}]. Read by tools/sessions.py and tools/flights.py, and by the server: change it only together with them.
const FULL := 2500               ## events in a part
const LONG := 200                ## letters of a text that may be longer than that
var dir := ""
var keep := 0                    ## files in the folder; the oldest go first
var session := ""
var started := ""
var part := 0
var events := []

func _init(folder: String, most: int) -> void:
	dir = folder
	keep = most
	rewind()

## Forgets what is not written yet; what follows belongs to a new session.
func rewind() -> void:
	events = []
	session = Notebook.new_id()
	started = Time.get_datetime_string_from_system()
	part = 0

func is_blank() -> bool: return events.is_empty() and part == 0

func add(seconds: float, kind: String, d: Dictionary) -> void:
	events.append([snappedf(seconds, 0.01), kind, d])
	if events.size() >= FULL: flush()

func flush() -> void:
	if events.is_empty(): return
	DirAccess.make_dir_recursive_absolute(dir)
	var f := FileAccess.open("%s/%s_%s_%04d.json" % [dir, started.replace(":", "-"), session.left(8), part], FileAccess.WRITE)
	if f: f.store_string(JSON.stringify({"session": session, "install": Courier.install(), "part": part, "version": ProjectSettings.get_setting("application/config/version", "?"), "system": OS.get_name(), "started": started, "events": events}))
	part += 1
	events = []
	tidy(dir, keep)

## The same with long texts cut.
static func short(d: Dictionary) -> Dictionary:
	for k in d: if d[k] is String: d[k] = d[k].left(LONG)
	return d

## All parts in a folder, the oldest first.
static func files(folder: String) -> Array:
	var a := Array(DirAccess.get_files_at(folder)) if DirAccess.dir_exists_absolute(folder) else []
	a = a.filter(func(f): return f.ends_with(".json"))
	a.sort()
	return a.map(func(f): return folder + "/" + f)

static func tidy(folder: String, most: int) -> void:
	var a := files(folder)
	for i in a.size() - most: DirAccess.remove_absolute(a[i])
