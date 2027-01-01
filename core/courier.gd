class_name Courier
extends Node
## Brings notes (core/notebook.gd) to the maker's server, one at a time, and tries again later when there is no internet. Contract: docs/feedback-server-prompt.md.
## Address and key: res://server.json {"url", "key"}, not in git; without it nothing is ever sent and nothing here shows. The key can be dug out of the game: it keeps out noise, it is no secret.
## Sends notes and recordings (core/recorder.gd) only after the player agreed on the first screen; who does not agree does not play this test version (menus/feedback.gd).
const FILE := "res://server.json"
const TERMS := 3                 ## raise it when terms() says something new: everybody is asked again
const AGAIN := 60.0              ## seconds until the next try, doubled up to MAX
const MAX := 960.0
static var conf := {}            ## tests put their own here
## The maker's own computers have a second key, which is in no build: flights of the test lab (play/black_box.gd) go to a door of their own. {"url", "key"}
const LAB_FILE := "user://lab_key.json"
static var lab := {}
static var me: Courier
static var wish := false         ## a newer test list, please
signal tests_came                ## the server answered, or did not
var http := HTTPRequest.new()
var wait := 2.0
var job := {}                    ## what is on its way: {lane, key, text}
var rest := {}                   ## lane -> {until, pause}: deleted notes, wiping, notes and recordings wait each on their own
var tried := {}                  ## key -> failed tries

## Finished builds only: tests and the editor must never reach the real server.
static func setup() -> void:
	if conf.is_empty() and OS.has_feature("template"): conf = _read(FILE)
	if lab.is_empty() and DisplayServer.get_name() != "headless": lab = _read(LAB_FILE)          # also from the editor: that is where the lab is used

static func _read(path: String) -> Dictionary:
	var d = JSON.parse_string(FileAccess.get_file_as_string(path)) if FileAccess.file_exists(path) else null
	return d if d is Dictionary and str(d.get("url", "")).begins_with("https://") and str(d.get("key", "")) != "" else {}

static func ready() -> bool: return not conf.is_empty()
static func allowed() -> bool: return ready() and _agreed()
static func _agreed() -> bool: return int(Game.settings.get("agreed", 0)) >= TERMS
static func host() -> String: return str(conf.get("url", "")).get_slice("://", 1).get_slice("/", 0)

## What the player agrees to. Everything that is ever sent has to be named here.
## The joke comes first, the facts after it: a joke must never replace one.
static func terms() -> String:
	return "Congratulations, you are our new unpaid tester. Management will watch you work. It does not know who you are and, in line with company tradition, has not asked.\n\nIN PLAIN WORDS (Legal was at lunch):\nWhile you play, the game sends anonymous reports over the internet to its maker, to %s. They show what is boring, too hard or confusing.\nIn them: the screens and buttons you use and for how long, what you buy, your flights (path, hits, weapons, results), breaks, how smoothly the game runs, gamepad or keyboard, window size, a few game settings, version, Windows, Mac or Linux. Random numbers tell which reports belong to one session and one installation. Shredded after 90 days.\n\nComplaints are welcome, for once: %s sends feedback from every screen. Your words, a picture of the game, and where you are in it. Notes you wrote earlier are sent too.\n\nThe game also asks sikoramarek.com whether there is a newer version. It says only which version you have, and downloads nothing before you say so.\n\nNever: your name, or anything outside the game. We have enough problems of our own. The server sees your internet address, like every website does. Under OPTIONS you can delete your reports or stop." % [host(), Pad.glyph("feedback")]

func _ready() -> void:
	me = self
	http.timeout = 25.0
	http.max_redirects = 0
	http.body_size_limit = 65536
	add_child(http)
	http.request_completed.connect(_back)

## Is there a newer test list (core/checklist.gd)? Only asked with the lab's key.
static func ask_tests() -> void:
	wish = true
	if me: me.rest.erase("tests")

## Something new to send.
func hurry() -> void:
	wait = 0.0
	rest.clear()

func _process(dt: float) -> void:
	if (conf.is_empty() and lab.is_empty()) or not job.is_empty(): return
	wait -= dt
	if wait > 0.0: return
	wait = 1.0
	for lane in (["gone", "wipe", "note", "part"] if ready() else []) + ["lab", "tests"]:
		if Time.get_ticks_msec() < int(rest.get(lane, {}).get("until", 0)): continue
		_next(lane)
		if not job.is_empty(): return

## The next thing of this kind, the least tried one first: nothing can block what is behind it.
func _next(lane: String) -> void:
	match lane:
		"gone":          # taking something back needs no permission
			var id = _least(Notebook.gone())
			if id != null: _go({"lane": lane, "key": id}, HTTPClient.METHOD_DELETE, "/feedback/" + str(id).uri_encode())
		"wipe":
			if Game.settings.get("wipe", false): _go({"lane": lane, "key": lane}, HTTPClient.METHOD_DELETE, "/installs/%s/sessions" % install())
		"note":
			var a := Notebook.waiting() if allowed() else []
			var id = _least(a.map(func(q): return q.id))
			for q in a: if q.id == id: _go({"lane": lane, "key": id, "text": q.text}, HTTPClient.METHOD_POST, "/feedback", JSON.stringify(_letter(q)))
		"part":
			var f = _least(Recorder.files() if Recorder.allowed() else [])
			if f != null: _go({"lane": lane, "key": f}, HTTPClient.METHOD_POST, "/sessions", FileAccess.get_file_as_string(f))
		"lab":
			var f = _least(BlackBox.files() if not lab.is_empty() and _agreed() else [])
			if f != null: _go({"lane": lane, "key": f}, HTTPClient.METHOD_POST, "/lab", FileAccess.get_file_as_string(f))
		"tests":
			if wish and not lab.is_empty() and _agreed(): _go({"lane": lane, "key": lane}, HTTPClient.METHOD_GET, "/tests?have=%d" % maxi(Checklist.rev, Checklist.stored))

func _least(a: Array):
	var best = null
	for k in a: if best == null or int(tried.get(k, 0)) < int(tried.get(best, 0)): best = k
	return best

func _letter(q: Dictionary) -> Dictionary:
	var d := {"id": q.id, "install": install(), "system": OS.get_name(), "picture": null}
	for k in ["version", "date", "mood", "text", "section", "place", "file", "wars", "credits", "ship", "gear"]: if q.has(k): d[k] = q[k]
	for k in ["file", "wars", "credits"]: if d.has(k): d[k] = int(d[k])          # JSON knows only decimals
	var pic := Notebook.picture(q)
	if pic != "": d.picture = Marshalls.raw_to_base64(FileAccess.get_file_as_bytes(pic))
	return d

static func install() -> String:
	if not Game.settings.has("install"):
		Game.settings.install = Notebook.new_id()
		Game.save_settings()
	return Game.settings.install

## The address in server.json ends in /feedback; the rest of the server is beside it.
func _go(j: Dictionary, method: int, path: String, body := "") -> void:
	job = j
	var mine := str(j.lane) in ["lab", "tests"]
	var to := lab if mine else conf
	if http.request(str(to.url).get_base_dir() + path, ["Content-Type: application/json", ("X-Lab-Key: " if mine else "X-Api-Key: ") + str(to.key), "User-Agent: FinalInvoice/" + str(ProjectSettings.get_setting("application/config/version", "?"))], method, body) != OK: _back(HTTPRequest.RESULT_CANT_CONNECT, 0, [], [])

func _back(result: int, code: int, _h: PackedStringArray, body: PackedByteArray) -> void:
	var j := job
	job = {}
	if result != HTTPRequest.RESULT_SUCCESS: code = 0
	var ok := code in [200, 201, 204]
	var never := code in [400, 413, 415, 422]          # the same letter would be refused again
	# A proxy also says 404 while the server is being restarted: only our own server's words count.
	if j.lane == "gone" and code == 404 and "not there" in body.get_string_from_utf8(): ok = true
	if not ok and not (never and j.lane in ["note", "part", "lab"]):
		tried[j.key] = int(tried.get(j.key, 0)) + 1
		if j.lane == "tests":
			Checklist.silent = true
			tests_came.emit()
		var pause := AGAIN if code == 429 else float(rest.get(j.lane, {}).get("pause", AGAIN))
		rest[j.lane] = {"until": Time.get_ticks_msec() + int(pause * 1000.0), "pause": minf(pause * 2.0, MAX)}
		return
	rest.erase(j.lane)
	wait = 0.0
	match j.lane:
		"gone": Notebook.forget(j.key)
		"wipe":
			Game.settings.erase("wipe")
			Game.save_settings()
		"note": Notebook.mark(j.key, "sent" if ok else "refused", j.text)
		"tests":
			wish = false
			Checklist.silent = false
			Checklist.refused = ""
			if code == 200: Checklist.take(body.get_string_from_utf8())
			tests_came.emit()
		"lab": BlackBox.put_away(j.key, BlackBox.SENT if ok else BlackBox.REFUSED)
		"part": DirAccess.remove_absolute(ProjectSettings.globalize_path(j.key))
