extends Node
## Sfx.play("boom_big"), Sfx.play_music("earth"). Files: audio/<name>.wav, music/<name>.ogg. Missing files are silently ignored.
var streams := {}
var last := {}
var pool: Array[AudioStreamPlayer] = []
var music: Array[AudioStreamPlayer] = []
var alerts: Array[AudioStreamPlayer] = []      ## what happens to YOUR ship: never dropped, everything else steps back
var duck: Tween
var cur := 0
var fades := []
var cur_name := ""
var muted := false
var hush := false      ## weapon previews are silent

func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	muted = DisplayServer.get_name() == "headless"
	for b in ["Music", "Effects", "Alerts"]:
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
	for i in 4:
		var p := AudioStreamPlayer.new()
		p.bus = "Alerts"
		add_child(p)
		alerts.append(p)
	for i in 2:
		var p := AudioStreamPlayer.new()
		p.bus = "Music"
		add_child(p)
		music.append(p)
	apply_volumes()

func apply_volumes() -> void:
	AudioServer.set_bus_volume_db(AudioServer.get_bus_index("Music"), linear_to_db(maxf(0.0001, float(Game.settings.get("music", 0.7)))))
	for b in ["Effects", "Alerts"]: AudioServer.set_bus_volume_db(AudioServer.get_bus_index(b), linear_to_db(maxf(0.0001, float(Game.settings.get("sfx", 0.8)))))

func _stream(path: String) -> AudioStream:
	if not streams.has(path): streams[path] = load(path) if ResourceLoader.exists(path) else null
	return streams[path]

## The same sound is never retriggered within 45 ms, so mass explosions do not clip.
func play(n: String, vol := 0.0, pitch := 1.0) -> void:
	if muted or hush: return
	var s := _stream("res://audio/%s.wav" % n)
	if s == null: return
	var now := Time.get_ticks_msec()
	if now - int(last.get(n, -999)) < 45: return
	last[n] = now
	for p in pool:
		if not p.playing:
			p.stream = s
			p.volume_db = vol
			p.pitch_scale = pitch * randf_range(0.95, 1.05)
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
	for b in [["Music", "music", 0.7, -4.0], ["Effects", "sfx", 0.8, -8.0]]:
		AudioServer.set_bus_volume_db(AudioServer.get_bus_index(b[0]), linear_to_db(maxf(0.0001, float(Game.settings.get(b[1], b[2])))) + b[3] * k)

## Crossfades. "" stops.
func play_music(n: String, fade := 0.8) -> void:
	if muted or n == cur_name: return
	var s: AudioStream = _stream("res://music/%s.ogg" % n) if n != "" else null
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
		s.set("loop", true)
		var p := music[cur]
		p.stream = s
		p.volume_db = -30.0
		p.play()
		var up := create_tween()
		fades.append(up)
		up.tween_property(p, "volume_db", 0.0, fade * 0.6)
