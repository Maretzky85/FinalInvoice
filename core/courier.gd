class_name Courier
extends Node
## Brings notes (core/notebook.gd) to the maker's server, one at a time, and tries again later when there is no internet. Contract: docs/feedback-server-prompt.md.
## Address and key: res://server.json {"url", "key"}, not in git; without it nothing is ever sent and nothing here shows. The key can be dug out of the game: it keeps out noise, it is no secret.
## Sends notes written after the player said yes (Game.settings.send: "ask", "yes", "no"), and recordings (core/recorder.gd) under a yes of their own.
const FILE := "res://server.json"
const AGAIN := 60.0              ## seconds until the next try, doubled up to MAX
const MAX := 960.0
static var conf := {}            ## tests put their own here
static var me: Courier
var http := HTTPRequest.new()
var wait := 2.0
var job := {}                    ## what is on its way: {lane, key, text}
var rest := {}                   ## lane -> {until, pause}: deleted notes, wiping, notes and recordings wait each on their own
var tried := {}                  ## key -> failed tries

static func setup() -> void:
	if conf.is_empty() and FileAccess.file_exists(FILE):
		var d = JSON.parse_string(FileAccess.get_file_as_string(FILE))
		if d is Dictionary and str(d.get("url", "")).begins_with("https://") and str(d.get("key", "")) != "": conf = d

static func ready() -> bool: return not conf.is_empty()
static func allowed() -> bool: return ready() and Game.settings.get("send", "ask") == "yes"
static func host() -> String: return str(conf.get("url", "")).get_slice("://", 1).get_slice("/", 0)

## What the player reads before saying yes. If more is ever sent, it has to be said here.
static func terms() -> String:
	return "Your notes would go over the internet to the maker of this game, to %s.\n\nWith each note: your words, one picture of the game, the place in the game, date, version, Windows or Linux, your ship and progress, and a random number for this installation.\n\nNot your name, no files, nothing else on your screen. The server sees your internet address, like every website does. You can change your mind under OPTIONS." % host()

func _ready() -> void:
	me = self
	http.timeout = 25.0
	http.max_redirects = 0
	http.body_size_limit = 65536
	add_child(http)
	http.request_completed.connect(_back)

## Something new to send.
func hurry() -> void:
	wait = 0.0
	rest.clear()

func _process(dt: float) -> void:
	if not ready() or not job.is_empty(): return
	wait -= dt
	if wait > 0.0: return
	wait = 1.0
	for lane in ["gone", "wipe", "note", "part"]:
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
			var a := Notebook.all().filter(func(q): return q.get("send", false) and str(q.get("state", "")) == "") if allowed() else []
			var id = _least(a.map(func(q): return q.id))
			for q in a: if q.id == id: _go({"lane": lane, "key": id, "text": q.text}, HTTPClient.METHOD_POST, "/feedback", JSON.stringify(_letter(q)))
		"part":
			var f = _least(Recorder.files() if Recorder.allowed() else [])
			if f != null: _go({"lane": lane, "key": f}, HTTPClient.METHOD_POST, "/sessions", FileAccess.get_file_as_string(f))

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
	if http.request(str(conf.url).get_base_dir() + path, ["Content-Type: application/json", "X-Api-Key: " + str(conf.key), "User-Agent: FinalInvoice/" + str(ProjectSettings.get_setting("application/config/version", "?"))], method, body) != OK: _back(HTTPRequest.RESULT_CANT_CONNECT, 0, [], [])

func _back(result: int, code: int, _h: PackedStringArray, body: PackedByteArray) -> void:
	var j := job
	job = {}
	if result != HTTPRequest.RESULT_SUCCESS: code = 0
	var ok := code in [200, 201, 204]
	var never := code in [400, 413, 415, 422]          # the same letter would be refused again
	# A proxy also says 404 while the server is being restarted: only our own server's words count.
	if j.lane == "gone" and code == 404 and "not there" in body.get_string_from_utf8(): ok = true
	if not ok and not (never and j.lane in ["note", "part"]):
		tried[j.key] = int(tried.get(j.key, 0)) + 1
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
		"part": DirAccess.remove_absolute(ProjectSettings.globalize_path(j.key))
