class_name Migrate
## Brings files of older versions up to date in the one place where each is read; everything else knows only today's names.
## A new format: raise VERSION, add a step for the number before it, and a file of the old kind to the test "migrate".
## 3: the trading market is gone. The hold is paid out on the next invoice, for what was paid or the fixed price if that is more.
## 2: the words of GLOSSARY.md. Until then "overtime" was The Endless Shift and "fury" the overtime bar.
const VERSION := 3

static func is_old(d: Dictionary) -> bool: return int(d.get("version", 1)) < VERSION

## A save file.
static func profile(d: Dictionary) -> Dictionary:
	if not is_old(d): return d
	_rename(d, "loc", "station")
	_rename(d.get("stats"), "contracts", "jobs")
	var f = d.get("flags")
	_rename(f, "overtime", "endless")
	_rename(f, "overtime_best", "endless_best")
	_rename(f, "used_fury", "used_overtime")
	if f is Dictionary:
		if f.get("last_job") is Dictionary and f.last_job.get("kind") == "overtime": f.last_job.kind = "endless"
		if f.get("module") == "fury_plus": f.module = "overtime_plus"
		if f.get("modules") is Array: f.modules = f.modules.map(func(id): return "overtime_plus" if id == "fury_plus" else id)
		_close_market(d, f)
	d.version = VERSION
	return d

static func _close_market(d: Dictionary, f: Dictionary) -> void:
	var paid = f.get("paid")
	var owed := 0.0
	if d.get("cargo") is Dictionary:
		for g in d.cargo: if DB.has("goods", g): owed += int(d.cargo[g]) * maxf(float(DB.item("goods", g).base), float(paid.get(g, 0.0)) if paid is Dictionary else 0.0)
		d.cargo = {}
	if owed > 0.0: f.owed = int(owed)
	for k in ["paid", "prices", "depth", "news", "news_day", "news_next", "smuggle_day"]: f.erase(k)
	if f.get("dock_lit") is Array: f.dock_lit.erase("market")

## settings.json: the player's own keys and buttons. "pads" at the top is from before every gamepad had its page (core/pad_book.gd).
static func settings(d: Dictionary) -> Dictionary:
	if not is_old(d): return d
	_rename(d.get("keys"), "fury", "overtime")
	_rename(d.get("pads"), "fury", "overtime")
	if d.get("pad_book") is Dictionary:
		for page in d.pad_book.values(): if page is Dictionary: _rename(page.get("pads"), "fury", "overtime")
	d.version = VERSION
	return d

## The mission chosen in the lab (lab.json). It has no version; the old word means nothing else.
static func lab(mission: Dictionary) -> Dictionary:
	if mission.get("kind") == "war": mission.kind = "story_mission"
	return mission

## A crazy mission, from a file or pasted: players keep and share them, so old ones have to fly for ever.
static func recipe(r):
	if r is Dictionary and r.get("beats") is Array:
		for b in r.beats: if b is Dictionary and b.get("drop") is String and b.drop == "fury": b.drop = "overtime"
	return r

static func _rename(d, from: String, to: String) -> void:
	if not d is Dictionary or not d.has(from): return
	d[to] = d[from]
	d.erase(from)
