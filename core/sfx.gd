extends Node
## Sfx.play("boom_big"), Sfx.play_music("earth"). Files: audio/<name>.wav, music/<name>.ogg. Missing files are silently ignored.
var dice := RandomNumberGenerator.new()      ## own dice: how often a sound may play depends on the clock, and must not change the flight
var streams := {}
var last := {}
var pool: Array[AudioStreamPlayer] = []
var music: Array[AudioStreamPlayer] = []
var guns: Array[AudioStreamPlayer] = []        ## your own shots: explosions cannot take their places, the oldest shot makes room
var alerts: Array[AudioStreamPlayer] = []      ## what happens to YOUR ship: never dropped, everything else steps back
var mouths: Array[AudioStreamPlayer] = []     ## voices: own players and volume, so explosions cannot crowd them out
var duck: Tween
var cur := 0
var fades := []
var cur_name := ""
var muted := false
var hush := false      ## weapon previews are silent
var mood := [1.0, 0.0]         ## wanted share of melody and of the overtime layer, see drive()
var heard := [1.0, 0.0]
var blah := {}                 ## who spoke when
## How people sound on the radio: [kind, pitch]. Everybody else gets a voice from the name. "" = says nothing out loud.
const VOICE := {"you": ["man", 1.12], "handler": ["woman", 0.86], "accounts": ["robot", 0.7], "mags": ["woman", 0.74], "salvage": ["gruff", 1.0], "unit7": ["robot", 1.35], "variance": ["woman", 1.08],
	"olm": ["man", 1.3], "discount": ["man", 0.86], "captcha": ["robot", 1.1], "halfcent": ["man", 1.5], "overhead": ["gruff", 1.2], "escrow": ["man", 0.76], "quota": ["gruff", 0.86], "depreciator": ["gruff", 0.7],
	"auditor": ["robot", 0.85], "founder": ["gruff", 0.94], "skipper": ["man", 0.92], "chip": ["man", 1.38], "vivian": ["woman", 0.94], "gus": ["gruff", 1.32], "copy": ["man", 1.16], "gerald": ["man", 0.96],
	"odette": ["woman", 1.0], "darn": ["woman", 1.22], "widow": ["woman", 0.9], "joy": ["woman", 1.34], "sister": ["woman", 0.8], "gran": ["woman", 1.4], "mum": ["woman", 0.7], "cook": ["woman", 0.78], "print": ["woman", 1.14],
	"escalation": ["woman", 1.02], "trucker": ["woman", 0.68], "snax": ["robot", 1.5], "npc": ["robot", 1.2], "vend": ["robot", 1.0], "parrot": ["woman", 1.8], "goose": ["gruff", 1.9], "ficus": ["", 1.0], "mime": ["", 1.0], "boss": ["gruff", 0.8]}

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
	for i in 2:
		var p := AudioStreamPlayer.new()
		p.bus = "Voices"
		add_child(p)
		mouths.append(p)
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
var spoke := -9999          ## time of the last syllable, ms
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

## Radio mumble: one syllable per vowel that was just typed (letters from..to of the text), so pauses and speed follow the words.
func talk(who: String, text: String, from: int, to: int) -> void:
	if muted or hush or float(Game.settings.get("voice", 0.0)) <= 0.0: return
	var now := Time.get_ticks_msec()
	if now - int(blah.get(who, -999)) < 88: return
	var v: Array = VOICE.get(who, [["man", "woman", "gruff"][posmod(hash(who), 3)], 0.85 + float(posmod(hash(who + "x"), 40)) / 100.0])
	if v[0] == "": return
	for i in range(maxi(0, from), mini(to, text.length())):
		var c := text[i].to_lower()
		if not c in "aeiouy": continue
		blah[who] = now
		var left := text.length() - i
		var tune: float = v[1] * (1.0 + 0.07 * sin(i * 0.9) + (0.16 if text.ends_with("?") and left < 8 else (-0.08 if left < 6 else 0.0)))
		spoke = now
		var p := mouths[0] if not mouths[0].playing else mouths[1]
		p.stream = _stream("res://audio/vox_%s_%s.wav" % [v[0], "i" if c == "y" else c])
		p.pitch_scale = tune * dice.randf_range(0.97, 1.03)
		p.play()
		return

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
	var talking := 1.0 if Time.get_ticks_msec() - spoke < 350 else 0.0
	if speech != talking:
		speech = move_toward(speech, talking, dt * (8.0 if talking > 0.0 else 2.5))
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
