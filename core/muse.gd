class_name Muse
extends Node
## Asks a language model for a mission recipe. Any server that speaks the OpenAI chat format (llama.cpp, Ollama, LM Studio, a paid one).
## Settings: user://llm.json {url, model, key, extra}. No address = never contacts anybody. Only kit() and the wish are sent, nothing about the player.
signal done(ok: bool, text: String)
const PATH := "user://llm.json"
const TRIES := 3
static var now: Muse               ## the question that is being asked
var http := HTTPRequest.new()
var talk := []
var left := TRIES
var t := 0.0

static func settings() -> Dictionary:
	var d = JSON.parse_string(FileAccess.get_file_as_string(PATH)) if FileAccess.file_exists(PATH) else null
	var s := {"url": "", "model": "", "key": "", "extra": {}}
	if d is Dictionary: s.merge(d, true)
	return s

static func set_url(url: String) -> void:
	var s := settings()
	s.url = url.strip_edges().trim_suffix("/")
	if s.url != "" and not s.url.contains("://"): s.url = "http://" + s.url
	var f := FileAccess.open(PATH, FileAccess.WRITE)
	if f: f.store_string(JSON.stringify(s, "\t"))

static func ask(wish: String) -> Muse:
	now = Muse.new()
	now.talk = [{"role": "system", "content": kit()}, {"role": "user", "content": "The wish: " + (wish if wish.strip_edges() != "" else "surprise me with something crazy")}]
	Game.add_child(now)
	return now

func _ready() -> void:
	process_mode = PROCESS_MODE_ALWAYS
	http.timeout = 300.0
	add_child(http)
	http.request_completed.connect(_answer)
	_send()

func _process(dt: float) -> void: t += dt

func _send() -> void:
	left -= 1
	var s := settings()
	var body := {"messages": talk, "temperature": 0.9, "max_tokens": 12000}
	if s.model != "": body.model = s.model
	body.merge(s.extra, true)
	var head := ["Content-Type: application/json"]
	if s.key != "": head.append("Authorization: Bearer " + s.key)
	if http.request(str(s.url) + "/v1/chat/completions", head, HTTPClient.METHOD_POST, JSON.stringify(body)) != OK: _end(false, "That address does not look like one.")

func _answer(result: int, code: int, _head: PackedStringArray, raw: PackedByteArray) -> void:
	if result != HTTPRequest.RESULT_SUCCESS: return _end(false, "Nobody answers at %s." % settings().url)
	var j = JSON.parse_string(raw.get_string_from_utf8())
	if code != 200 or not j is Dictionary or not j.get("choices") is Array or j.choices.is_empty(): return _end(false, "The model says no (%d): %s" % [code, raw.get_string_from_utf8().left(120)])
	take(str(j.choices[0].get("message", {}).get("content", "")))

## Good: kept. Bad: the model gets the list of mistakes and may try again.
func take(text: String) -> void:
	var r = Recipe.read(text)
	var bad := Recipe.check(r) if r != null else ["There was no JSON object in the answer."]
	if bad.is_empty():
		Recipe.keep(r)
		_end(true, str(r.name))
	elif left <= 0: _end(false, "It did not get it right: %s" % bad[0])
	else:
		talk.append_array([{"role": "assistant", "content": text}, {"role": "user", "content": "The checker found mistakes. Send the whole corrected JSON object, nothing else.\n- " + "\n- ".join(bad.slice(0, 12))}])
		_send()

func _end(ok: bool, text: String) -> void:
	now = null
	done.emit(ok, text)
	queue_free()

## Everything a language model has to know, written from the game's own data, so it is never out of date.
static func kit() -> String:
	var a := ["You design missions for a vertical arcade shooter (like Tyrian and Raptor) with dry, dark office humour: a mercenary pilot is paid per wreck and war is paperwork.",
		"Fun first: one crazy idea per mission that the player notices, a gentle start, a rise, a rest in the middle, a loud end. 15 to 30 beats, that is 2 to 4 minutes. Surprise with combinations: any enemy of any world may appear anywhere, with any move and any fire. Strength is scaled to the player by the game.",
		"The wish has to be PLAYED, not only talked about: turn it into beats. Use at least four special beats (hole, gravity, rapture, stop, ghost, speed, swarm with an unusual move or fire). Black holes in the wish mean hole beats, a gift means drops or rapture, a chase means speed. Mix enemies from at least two worlds. Radio lines are short, one sentence.",
		"Answer with ONE JSON object and nothing else:",
		'{"name": "short title", "pitch": "one or two funny sentences", "world": "...", "scene": "...", "danger": 1-5, "speed": 5-20 (7 is normal), "cast": {"small": [2 ids], "medium": [1-2 ids], "large": [1 id], "ground": [1-2 ids]}, "twists": [0-2 ids], "beats": [...]}',
		"", "BEATS, played in order. Either the name of a ready scene (uses the cast):"]
	for k in Recipe.SCENES: a.append("- \"%s\": %s" % [k, Recipe.SCENES[k]])
	a.append_array(["or an object:",
		'- {"swarm": enemy id, "n": 1-%d, "form": %s, "x": -12..12, "side": "top|left|right", "move": %s, "fire": %s, "tough": 0.3-4}  (all but swarm optional; no "move" for ground enemies; many = weak fire)' % [Recipe.MOST, "|".join(Recipe.FORMS), "|".join(Recipe.MOVES.keys()), "|".join(Recipe.FIRE.keys())],
		'- {"boss": boss id}  (usually last; the mission waits until it is dead)', '- {"say": "one short radio line", "who": speaker id}', '- {"warn": "BIG BANNER"}', '- {"drop": "%s", "x": -12..12}' % "|".join(Recipe.GIFTS), '- {"wait": seconds}', '- {"speed": 4-22}  (scrolling)', '- {"scene": other scene of the same world}',
		'- {"gravity": [x, y]}  (-5 to 5, bends all shots and pulls the ship; [0, 0] ends it)', '- {"hole": "black|white", "x": -12..12, "size": 4-10}', '- {"rapture": seconds}  (coins fall from the sky)', '- {"stop": seconds}  (time stands still for enemies)', '- {"ghost": "friend|foe", "lag": seconds}  (your own flight, repeated; "" ends it)',
		"", "WORLDS and their scenes:"])
	for w in Recipe.systems(): a.append("- %s: %s" % [w, ", ".join(Recipe.scenes(w))])
	a.append_array(["", "TWISTS (rules for the whole mission):"])
	for q in DB.all("riders"): a.append("- %s: %s%s" % [q.id, q.desc, " Not with %s." % ", ".join(q.not) if q.has("not") else ""])
	a.append_array(["", "FLYING ENEMIES by size (s small, m medium, l large):"])
	for size in ["s", "m", "l"]: a.append("%s: %s" % [size, ", ".join(DB.all("enemies").filter(func(e): return not e.get("ground", false) and str(e.get("size", "s")) == size).map(func(e): return e.id))])
	a.append("GROUND ENEMIES: " + ", ".join(DB.all("enemies").filter(func(e): return e.get("ground", false)).map(func(e): return e.id)))
	a.append("BOSSES: " + ", ".join(DB.all("bosses").map(func(b): return "%s (%s)" % [b.id, b.name])))
	a.append("SPEAKERS: " + ", ".join(DB.all("characters").map(func(c): return "%s (%s)" % [c.id, c.name])))
	return "\n".join(a)
