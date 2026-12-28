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
var pause := AGAIN
var job := {}                    ## what is on its way: {id, gone, text}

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
	pause = AGAIN

func _process(dt: float) -> void:
	if not ready() or not job.is_empty(): return
	wait -= dt
	if wait > 0.0: return
	wait = 5.0
	_next()

func _next() -> void:
	var gone := Notebook.gone()          # taking something back needs no permission
	if not gone.is_empty():
		_go({"id": gone[0], "gone": true}, HTTPClient.METHOD_DELETE, "/" + str(gone[0]).uri_encode(), "")
		return
	if Game.settings.get("wipe", false):
		_go({"wipe": true}, HTTPClient.METHOD_DELETE, "", "", "/installs/%s/sessions" % install())
		return
	for q in Notebook.all() if allowed() else []:
		if q.get("send", false) and str(q.get("state", "")) == "":
			_go({"id": q.id, "gone": false, "text": q.text}, HTTPClient.METHOD_POST, "", JSON.stringify(_letter(q)))
			return
	var parts := Recorder.files() if Recorder.allowed() else []
	if not parts.is_empty(): _go({"part": parts[0]}, HTTPClient.METHOD_POST, "", FileAccess.get_file_as_string(parts[0]), "/sessions")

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

## other: a place beside /feedback on the server.
func _go(j: Dictionary, method: int, path: String, body: String, other := "") -> void:
	job = j
	if http.request((str(conf.url) if other == "" else str(conf.url).get_base_dir() + other) + path, ["Content-Type: application/json", "X-Api-Key: " + str(conf.key), "User-Agent: FinalInvoice/" + str(ProjectSettings.get_setting("application/config/version", "?"))], method, body) != OK: _back(HTTPRequest.RESULT_CANT_CONNECT, 0, [], [])

func _back(result: int, code: int, _h: PackedStringArray, _b: PackedByteArray) -> void:
	var j := job
	job = {}
	var ok := result == HTTPRequest.RESULT_SUCCESS and code in [200, 201, 204]
	var never := result == HTTPRequest.RESULT_SUCCESS and code in [400, 413, 415, 422]          # the same letter would be refused again
	if j.has("part"):
		if ok or never: DirAccess.remove_absolute(ProjectSettings.globalize_path(j.part))
		else: _later()
	elif j.has("wipe"):
		if ok:
			Game.settings.erase("wipe")
			Game.save_settings()
		else: _later()
	elif j.gone:
		if ok or (result == HTTPRequest.RESULT_SUCCESS and code == 404): Notebook.forget(j.id)
		else: _later()
	elif ok: Notebook.mark(j.id, "sent", j.text)
	elif never: Notebook.mark(j.id, "refused", j.text)
	else: _later()
	if ok: hurry()

func _later() -> void:
	wait = pause
	pause = minf(pause * 2.0, MAX)
