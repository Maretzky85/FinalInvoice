extends UiScreen
## Story scenes: drawn pictures with a slow camera, one line of text each. args: {"tale": id, "to": screen, "args": {}} or {"tale": id, "finale": mission}
## Data: data/tales. {id, name, music, bpm + bars (pictures change with the music) or neither (by length of text), shots: [{art, cam: [x, y, zoom, x, y, zoom], who, text, sfx, loop, secs, big}]}
## Accept = finish the line / next picture, cancel = skip all. With bpm it plays by itself, the others wait for the reader.
var d := {}
var shots := []
var i := -1
var st := 0.0            ## seconds in this picture
var typed := 0.0
var blip := 0
var art: Art
var words: Words
var white: ColorRect
var hint := 6.0
var noise: AudioStreamPlayer      ## "loop" of a shot (rain): ends with the picture

func _init() -> void:
	d = DB.item("tales", Game.args.tale)
	shots = d.shots
	music = d.get("music", "")

## Which stories a profile has seen: for the menu on the title screen.
static func seen(p: Dictionary) -> Array:
	return DB.all("tales").filter(func(q): return q.get("after", "") == "" or q.after in p.get("done", [])).map(func(q): return q.id)

func backdrop() -> void:
	var b := ColorRect.new()
	b.color = Ui.INK
	b.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	b.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(b)

func build() -> void:
	var clip := Control.new()
	clip.position = Vector2(40, 34)
	clip.size = Vector2(W - 80, H - 68)
	clip.clip_contents = true
	clip.mouse_filter = Control.MOUSE_FILTER_IGNORE
	stage.add_child(clip)
	art = Art.new()
	art.size = Vector2(1920, 1080)
	art.mouse_filter = Control.MOUSE_FILTER_IGNORE
	clip.add_child(art)
	white = ColorRect.new()
	white.size = clip.size
	white.color = Color(1, 1, 1, 0)
	white.mouse_filter = Control.MOUSE_FILTER_IGNORE
	clip.add_child(white)
	words = Words.new()
	words.size = Vector2(W, H)
	words.mouse_filter = Control.MOUSE_FILTER_IGNORE
	stage.add_child(words)
	footer.hide()
	if i >= 0: _show()

func _ready() -> void:
	super()
	mouse_filter = Control.MOUSE_FILTER_STOP
	if Sfx.cur_name == music and not Sfx.muted: Sfx.music[Sfx.cur].seek(0.0)
	_next()

func dur() -> float:
	if d.has("bpm"): return float(shots[i].get("bars", 4)) * 240.0 / float(d.bpm)
	return float(shots[i].get("secs", maxf(4.5, str(shots[i].get("text", "")).length() * 0.065 + 2.6)))

## Where a picture begins in the music.
func _start(n: int) -> float:
	var at := 0.0
	for k in n: at += float(shots[k].get("bars", 4)) * 240.0 / float(d.bpm)
	return at

func _next(by_hand := false) -> void:
	if i >= shots.size() - 1:
		_end()
		return
	i += 1
	st = 0.0
	typed = 0.0
	blip = 0
	_show()
	white.color.a = 1.0 if shots[i].get("flash", false) else 0.0
	if is_instance_valid(noise): noise.queue_free()
	noise = null
	if shots[i].has("loop") and not Sfx.muted:
		noise = AudioStreamPlayer.new()
		noise.stream = Sfx._stream("res://audio/%s.wav" % shots[i].loop)
		noise.bus = "Effects"
		add_child(noise)
		noise.play()
	if shots[i].has("sfx"): Sfx.play(shots[i].sfx)
	elif i > 0: Sfx.play("tape", -8.0)
	if by_hand and d.has("bpm") and not Sfx.muted and Sfx.cur_name == music:       # the music jumps along
		Sfx.music[Sfx.cur].seek(_start(i))

func _show() -> void:
	var s: Dictionary = shots[i]
	art.set_art(s.art)
	words.who = s.get("who", "")
	words.text = s.get("text", "")
	words.big = s.get("big", false)

func _process(dt: float) -> void:
	if i < 0 or leaving: return
	st += dt
	if d.has("bpm") and not Sfx.muted and Sfx.cur_name == music and Sfx.music[Sfx.cur].playing:      # follow the music, also when frames are lost
		var off := Sfx.music[Sfx.cur].get_playback_position() - _start(i) - st
		if absf(off) > 0.05 and absf(off) < 3.0: st = maxf(0.0, st + off * 0.3)
	hint -= dt
	var s: Dictionary = shots[i]
	var u := clampf(st / dur(), 0.0, 1.0)
	var m: Array = s.get("cam", [960, 540, 1.0, 960, 540, 1.06])
	if s.has("cuts"):                                # more than one camera on the same picture: [[bars, cam], ...]
		var left := st
		for q in s.cuts:
			var len := float(q[0]) * 240.0 / float(d.get("bpm", 120))
			m = q[1]
			u = clampf(left / len, 0.0, 1.0)
			if left < len: break
			left -= len
	if s.get("ease", true): u = lerpf(u, 1.0 - pow(1.0 - u, 2.6), 0.75)      # arrives fast, then drifts
	var z := lerpf(m[2], m[5], u) * maxf(art.get_parent().size.x / 1920.0, art.get_parent().size.y / 1080.0)
	var at := Vector2(lerpf(m[0], m[3], u), lerpf(m[1], m[4], u))
	var half: Vector2 = art.get_parent().size * 0.5
	at = at.clamp(half / z, Vector2(1920, 1080) - half / z)       # never past the edge of the picture
	var q: float = maxf(0.0, 1.0 - st * 1.6) * 14.0 * float(s.get("shake", 0.0))
	art.scale = Vector2.ONE * z
	art.position = half - at * z + Vector2(sin(st * 71.0), cos(st * 59.0)) * q
	art.t = st
	art.queue_redraw()
	white.color.a = maxf(0.0, white.color.a - dt * 2.2)
	if st > 0.35: typed += dt * 44.0
	words.chars = int(typed)
	words.t = st
	words.hint = clampf(hint, 0.0, 1.0)
	words.wait = not d.has("bpm") and words.chars >= words.text.length()
	words.queue_redraw()
	if words.chars < words.text.length() and words.chars > blip:
		if words.who != "": Sfx.talk(words.who, words.text, blip, words.chars, -5.0)
		elif words.chars / 3 != blip / 3: Sfx.play("text_blip", -13.0, 0.9)
		blip = words.chars
	if st >= dur() and d.has("bpm"):      # without a beat the reader decides
		var over := st - dur()            # keeps the pictures on the beat
		_next()
		if not leaving: st = minf(over, 0.1)

func on_action(a: String) -> void:
	if a == "ui_accept":
		if words.chars < words.text.length(): typed = 9999.0
		else: _next(true)
	elif a == "pause": _end()

func on_cancel() -> void: _end()

func _gui_input(e: InputEvent) -> void:
	if e is InputEventMouseButton and e.pressed and e.button_index == MOUSE_BUTTON_LEFT: on_action("ui_accept")

func _end() -> void:
	if Game.args.has("finale"):
		var m: Dictionary = Game.args.finale
		leave_by(func(): load("res://ui/ending.gd").start(m, true))
	else: leave(Game.args.get("to", "title"), Game.args.get("args", {}))

## The picture. Models (3D) sit on top of the drawing.
class Art extends Control:
	var id := ""
	var t := 0.0
	var ship: UiModel
	func set_art(a: String) -> void:
		if a == id: return
		id = a
		if ship: ship.queue_free()
		ship = null
		var m := TaleArt.model(a)
		if m.is_empty(): return
		ship = UiModel.make(self, m.rect)
		ship.fly = true
		ship.tilt = m.get("tilt", 32.0)
		ship.show_model(m.id)
	func _draw() -> void:
		TaleArt.draw(self, id, t)
		if ship: TaleArt.move(ship, id, t)

## Frame, caption or balloon, button hints.
class Words extends Control:
	var who := ""
	var text := ""
	var chars := 0
	var t := 0.0
	var hint := 0.0
	var big := false
	var wait := false
	func _draw() -> void:
		var f := PackedVector2Array([Vector2(40, 34), Vector2(size.x - 40, 34), Vector2(size.x - 40, size.y - 34), Vector2(40, size.y - 34), Vector2(40, 34), Vector2(size.x - 40, 34)])
		draw_polyline(f, Ui.INK, 22.0)
		Ui.neon(self, f, Ui.CYAN, 4.0, 0.8)
		if hint > 0.0:
			var x := size.x - 330.0
			var w := Ui.key(self, Vector2(x, 58), Pad.glyph("ui_cancel"), 24)
			Ui.text(self, Vector2(x + w + 12, 60), "Skip the story", 26, Color(Ui.TEXT, hint), {"ink": 8})
		if wait:
			var y := size.y - 84.0 + 5.0 * sin(t * 5.0)
			var kw := Ui.key(self, Vector2(size.x - 250, y), Pad.glyph("ui_accept"), 24)
			Ui.text(self, Vector2(size.x - 240 + kw, y + 2), "Next", 26, Ui.TEXT, {"ink": 8})
		if text == "": return
		if who == "":
			var th := Ui.para_h(text, 1240.0, 38)
			var r := Rect2(size.x * 0.5 - 690, size.y - 92 - th - 56, 1380, th + 56)
			draw_colored_polygon(Ui.shift(Ui.quad(r, 8.0, 3.0, 2), Vector2(10, 12)), Color(Ui.INK, 0.8))
			Ui.ink_poly(self, Ui.quad(r, 8.0, 3.0, 2), Ui.PAPER, 6.0)
			Ui.para(self, r.position + Vector2(70, 28), text, 1240.0, 38, Ui.PAPER_INK, {"chars": chars, "al": 1})
			return
		var col := Color(DB.item("characters", who).color)
		var p := Rect2(80, size.y - 74 - 270, 270, 270)
		draw_rect(Rect2(p.position + Vector2(10, 12), p.size), Color(Ui.INK, 0.8))
		Portraits.draw(self, who, p, t, chars < text.length())
		var c := PackedVector2Array([p.position, p.position + Vector2(270, 0), p.end, p.position + Vector2(0, 270), p.position, p.position + Vector2(270, 0)])
		draw_polyline(c, Ui.INK, 16.0)
		Ui.neon(self, c, col, 4.0, 0.8)
		Ui.caption(self, Vector2(94, size.y - 74 - 44), DB.item("characters", who).name, 28, col)
		var h := Ui.para_h(text, 1150.0, 38)
		var b := Rect2(420, size.y - 100 - h - 80, 1280, h + 80)
		Ui.balloon(self, b, Vector2(345, size.y - 190))
		Ui.para(self, b.position + Vector2(65, 40), text, 1150.0, 38, Ui.INK, {"chars": chars, "al": 1})
