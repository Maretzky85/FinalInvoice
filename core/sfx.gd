extends Node
## Sfx.play("boom_big"), Sfx.play_music("earth"). Files: audio/<name>.wav, music/<name>.ogg. Missing files are silently ignored.
var dice := RandomNumberGenerator.new()      ## own dice: how often a sound may play depends on the clock, and must not change the flight
var streams := {}
var last := {}
var pool: Array[AudioStreamPlayer] = []
var music: Array[AudioStreamPlayer] = []
var guns: Array[AudioStreamPlayer] = []        ## your own shots: explosions cannot take their places, the oldest shot makes room
var alerts: Array[AudioStreamPlayer] = []      ## what happens to YOUR ship: never dropped, everything else steps back
var mouth: AudioStreamPlayer                  ## voices: own player and volume, so explosions cannot crowd them out
var duck: Tween
var cur := 0
var fades := []
var cur_name := ""
var muted := false
var hush := false      ## weapon previews are silent
var mood := [1.0, 0.0]         ## wanted share of melody and of the overtime layer, see drive()
var heard := [1.0, 0.0]
var said := ["", -9999]        ## the line somebody speaks, and since when (ms)
var said_on: Node              ## the screen they speak on: the voice ends with it
var mumbled := {}                 ## who -> their last mumble, so none comes twice in a row
const SILENT := ["", "ficus", "mime"]
const MACHINES := ["accounts", "unit7", "captcha", "auditor", "snax", "npc", "vend"]

func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	muted = DisplayServer.get_name() == "headless"
	for b in ["Music", "Effects", "Alerts", "Voices"]:
		AudioServer.add_bus()
		AudioServer.set_bus_name(AudioServer.bus_count - 1, b)
		AudioServer.set_bus_send(AudioServer.bus_count - 1, "Master")
	var lim := AudioEffectHardLimiter.new()
	AudioServer.add_bus_effect(0, lim)
	for i in 28:
		var p := AudioStreamPlayer.new()
		p.bus = "Effects"
		add_child(p)
		pool.append(p)
	for i in 10:
		var p := AudioStreamPlayer.new()
		p.bus = "Effects"
		add_child(p)
		guns.append(p)
	for i in 4:
		var p := AudioStreamPlayer.new()
		p.bus = "Alerts"
		add_child(p)
		alerts.append(p)
	mouth = AudioStreamPlayer.new()
	mouth.bus = "Voices"
	add_child(mouth)
	for i in 2:
		var p := AudioStreamPlayer.new()
		p.bus = "Music"
		add_child(p)
		music.append(p)
	apply_volumes()

## [bus, setting, default, extra dB, dB less during an alert, dB less while somebody speaks]
const BUSES := [["Music", "music", 0.7, 0.0, 4.0, 5.0], ["Effects", "sfx", 0.8, 0.0, 8.0, 7.0], ["Alerts", "sfx", 0.8, 0.0, 0.0, 0.0], ["Voices", "voice", 0.0, 7.0, 0.0, 0.0]]
var alarm := 0.0            ## 1 = an alert is sounding
var hushed := 0.0           ## seconds the music still stays back, see calm()
var quiet := 0.0            ## 1 = it is back
var speech := 0.0           ## 1 = somebody speaks
func apply_volumes() -> void:
	for b in BUSES: AudioServer.set_bus_volume_db(AudioServer.get_bus_index(b[0]), linear_to_db(maxf(0.0001, float(Game.settings.get(b[1], b[2])))) + b[3] - (16.0 * quiet if b[0] == "Music" else 0.0) - maxf(b[4] * alarm, b[5] * speech))

func _stream(path: String) -> AudioStream:
	if not streams.has(path): streams[path] = load(path) if ResourceLoader.exists(path) else null
	return streams[path]

## Your guns against the explosions: all of them this much louder than asked for, and the quiet ones a little more (measured, loudest 50 ms).
const SHOTS_UP := 8.0
const LIFT := {"shot_blade": 2, "shot_copier": 1, "shot_disco": 1, "shot_flame": 2, "shot_gossip": 4, "shot_help": 3, "shot_laser": 4, "shot_lightning": 1, "shot_plane": 3, "shot_pulse": 1, "shot_pyramid": 2, "shot_spread": 1, "shot_stapler": 3}
func _shot(n: String, vol: float, pitch: float, s: AudioStream) -> void:
	var p := guns[0]
	for q in guns:
		if not q.playing:
			p = q
			break
		if q.get_playback_position() > p.get_playback_position(): p = q
	p.stream = s
	p.volume_db = vol + SHOTS_UP + float(LIFT.get(n, 0.0))
	p.pitch_scale = pitch * dice.randf_range(0.95, 1.05)
	p.play()

## The same sound is never retriggered within 45 ms, so mass explosions do not clip.
func play(n: String, vol := 0.0, pitch := 1.0) -> void:
	if n == "ui_deny" and Recorder.me: Recorder.note("deny", {"at": Recorder.me.place})
	if muted or hush: return
	var s := _stream("res://audio/%s.wav" % n)
	if s == null: return
	var now := Time.get_ticks_msec()
	if now - int(last.get(n, -999)) < 45: return
	last[n] = now
	if n.begins_with("shot_"):
		_shot(n, vol, pitch, s)
		return
	for p in pool:
		if not p.playing:
			p.stream = s
			p.volume_db = vol
			p.pitch_scale = pitch * dice.randf_range(0.95, 1.05)
			p.play()
			return

## A sound the player must hear. With push the other effects and the music get quieter for a moment.
func alert(n: String, vol := 0.0, push := true) -> void:
	if muted or hush: return
	var s := _stream("res://audio/%s.wav" % n)
	if s == null: return
	var p := alerts[0]
	for q in alerts: if q.stream == s or not q.playing: p = q
	p.stream = s
	p.volume_db = vol
	p.play()
	if not push: return
	if duck: duck.kill()
	_duck(1.0)
	duck = create_tween()
	duck.tween_interval(0.2)
	duck.tween_method(_duck, 1.0, 0.0, 0.35)

func _duck(k: float) -> void:
	alarm = k
	apply_volumes()

## Somebody starts a line: letters from..to of it were just typed. One sound per line, then the rest is read in peace.
func talk(who: String, text: String, from: int, to: int) -> void:
	if muted or hush or from > 0 or to <= 0: return
	var now := Time.get_ticks_msec()
	if text == said[0] and now - int(said[1]) < 500: return
	said = [text, now]
	speak(voice_for(who, text))

## What to play (tools/gen_voices.py makes all of it). Machines read their lines, people talk nonsense: calm or wild. Style "robots": everybody reads. "" = silent.
func voice_for(who: String, text: String) -> String:
	if who in SILENT: return ""
	var style: String = Game.settings.get("voice_style", "wild")
	if who in MACHINES or style == "robots":
		var line := "line_" + text.md5_text().left(8)
		if _spoken(line): return line
	if not _spoken(who + "_0"): who = "any%d" % posmod(hash(who), 4)
	var pick := ["0", "1", "2"]                                                   # a machine without this line
	if not who in MACHINES:
		var sort := 2 if text.ends_with("?") else (0 if text.length() < 30 else 1)      # short, normal, question
		pick = [["w0", "w1", "w2"], ["w3", "w4", "w5", "w6", "w7"], ["w8", "w9"]][sort] if style != "calm" else [["0", "1"], ["2", "3", "4"], ["5"]][sort]
	if pick.size() > 1: pick.erase(mumbled.get(who, ""))
	mumbled[who] = pick[dice.randi() % pick.size()]
	return "%s_%s" % [who, mumbled[who]]

func _spoken(voice: String) -> bool: return ResourceLoader.exists("res://audio/voices/%s.ogg" % voice)

func speak(voice: String) -> void:
	mouth.stop()
	if voice == "" or float(Game.settings.get("voice", 0.0)) <= 0.0: return
	mouth.stream = _stream("res://audio/voices/%s.ogg" % voice)
	mouth.pitch_scale = 1.0 if voice.begins_with("line_") else dice.randf_range(0.96, 1.04)
	mouth.volume_db = 0.0
	mouth.play()
	said_on = Game.screen

## For the options: Dolores in the chosen style, then the client, then the Baron ...
var tried := -1
func sample() -> void:
	tried = (tried + 1) % 3
	speak(voice_for(["handler", "accounts", "escrow"][tried], ["Then go and collect. I take ten percent.", "REMINDER: BILLBOARDS ARE BILLABLE.", "I am Baron Escrow. I own everything here that has no air. Breathing is billed in blocks of six."][tried]))

## The fight sets the music: tune = share of the melody, heat = share of the overtime layer. Only tracks that come in layers care.
func drive(tune: float, heat: float) -> void: mood = [clampf(tune, 0.0, 1.0), clampf(heat, 0.0, 1.0)]

## The music steps back for so many seconds, then returns slowly. A new call replaces the old one.
func calm(secs: float) -> void: hushed = secs

func _process(dt: float) -> void:
	if muted: return
	hushed = maxf(0.0, hushed - dt)
	var back := 1.0 if hushed > 0.0 else 0.0
	if quiet != back:
		quiet = move_toward(quiet, back, dt * (1.6 if back > 0.0 else 0.7))
		apply_volumes()
	if mouth.playing and said_on != Game.screen:
		mouth.volume_db -= dt * 120.0
		if mouth.volume_db < -40.0: mouth.stop()
	var talking := 0.0 if not mouth.playing else (0.6 if str(mouth.stream.resource_path).contains("/line_") else 1.0)      # a machine talks longer: the fight steps back less
	if speech != talking:
		speech = move_toward(speech, talking, dt * (8.0 if talking > speech else 2.5))
		apply_volumes()
	heard[0] = move_toward(heard[0], mood[0], dt * (0.5 if mood[0] > heard[0] else 0.12))
	heard[1] = move_toward(heard[1], mood[1], dt * (3.0 if mood[1] > heard[1] else 0.8))
	var s := music[cur].stream as AudioStreamSynchronized
	if s:
		for i in 2: s.set_sync_stream_volume(i + 1, linear_to_db(maxf(0.0001, heard[i])))

## <name>.ogg alone, or together with <name>_tune.ogg and <name>_heat.ogg (tools/gen_music.py).
func _track(n: String) -> AudioStream:
	var s := _stream("res://music/%s.ogg" % n)
	if s == null: return null
	s.set("loop", true)
	if not ResourceLoader.exists("res://music/%s_tune.ogg" % n): return s
	var y := AudioStreamSynchronized.new()
	y.stream_count = 3
	y.set_sync_stream(0, s)
	for i in 2:
		var q := _stream("res://music/%s_%s.ogg" % [n, ["tune", "heat"][i]])
		q.set("loop", true)
		y.set_sync_stream(i + 1, q)
		y.set_sync_stream_volume(i + 1, linear_to_db(maxf(0.0001, heard[i])))
	return y

## Crossfades. "" stops.
func play_music(n: String, fade := 0.8) -> void:
	if muted or n == cur_name: return
	var s: AudioStream = _track(n) if n != "" else null
	if n != "" and s == null: return
	cur_name = n
	var old := music[cur]
	cur = 1 - cur
	for f in fades: f.kill()             # an old fade-out would stop the player that is reused now
	var tw := create_tween()
	fades = [tw]
	tw.tween_property(old, "volume_db", -50.0, fade)
	tw.tween_callback(old.stop)
	if s:
		var p := music[cur]
		p.stream = s
		p.volume_db = -30.0
		p.play()
		var up := create_tween()
		fades.append(up)
		up.tween_property(p, "volume_db", 0.0, fade * 0.6)
