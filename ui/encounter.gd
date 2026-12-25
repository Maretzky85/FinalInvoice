extends UiScreen
## A comic page between two stations: what you see, who talks, two or three ways out, and what came of it.
## args: {"id": encounter id, "to": final destination of the flight}. Rules and effects: core/encounters.gd.
var e := {}
var to := ""
var rift := ""             ## black hole at the end of the flight
var res := {}              ## what Encounters.choose returned; empty while choosing
var btns := []
var t := 0.0
var age := 0.0             ## since the page or the outcome opened (typewriter)
var col := Ui.CYAN
var region := "earth"

func _init() -> void:
	e = DB.item("encounters", Game.args.id)
	to = Game.args.get("to", Game.p.loc)
	rift = Game.args.get("rift", "")
	region = DB.item("locations", Game.p.loc).region
	music = "map"

func backdrop() -> void: UiBackdrop.make(self, "paper", 0.5)

func _who() -> String: return res.get("who", e.get("who", "")) if not res.is_empty() else e.get("who", "")

func build() -> void:
	btns.clear()
	col = Color(DB.item("characters", e.who).color) if e.has("who") else Ui.color_loc(DB.item("locations", Game.p.loc))
	UiPanel.make(stage, Rect2(0, 0, W, 120), Ui.GOLD, func(c):
		var w := Ui.caption(c, Vector2(60, 26), e.name, 58)
		Ui.text(c, Vector2(90 + w, 50), "Day %d, on the way to %s." % [int(Game.p.day), str(DB.item("locations", Game.p.loc).name).capitalize()], 30, Ui.DIM)
		Ui.icon(c, "coin", Vector2(W - 60, 56), 24, Ui.GOLD)
		Ui.text(c, Vector2(W - 400, 24), Ui.num(int(Game.p.credits)), 56, Ui.GOLD, {"title": true, "w": 300.0, "al": 2}), {"frame": false})
	var ph := H - 126.0 - 60.0 - 3 * 112.0 - 44.0
	var solo := _who() == ""
	_scene(Rect2(60, 126, W - 120.0, ph) if solo else Rect2(566, 126, W - 626.0, ph))
	if not solo: UiPanel.make(stage, Rect2(60, 126, 480, ph), col, _draw_talk, {"frame": false, "live": true}).clip_contents = true
	var y := 126.0 + ph + 26.0
	if res.is_empty(): _build_choices(y)
	else: _build_result(y)

# ---------- the picture ----------
func _scene(r: Rect2) -> void:
	var box := Control.new()
	box.position = r.position
	box.size = r.size
	box.clip_contents = true
	box.mouse_filter = Control.MOUSE_FILTER_IGNORE
	UiPanel.make(stage, r, col, func(c): c.draw_rect(Rect2(Vector2(10, 12), c.size), Color(Ui.INK, 0.8)), {"frame": false})
	stage.add_child(box)
	var rc := Color(DB.item("regions", region).color)
	UiPanel.make(box, Rect2(Vector2.ZERO, r.size), col, _draw_space.bind(rc), {"frame": false, "live": true})
	var art: Dictionary = e.get("art", {})
	var mine := UiModel.make(box, Rect2(10, r.size.y - 270, 340, 260))
	mine.fly = true
	mine.tilt = 48.0
	mine.show_model(DB.item("ships", Game.p.ship).model)
	var id: String = art.get("model", "pickups/crate")
	if id == "player": id = DB.item("ships", Game.p.ship).model
	if art.has("figure"):                                                                       # somebody floating outside, not a ship
		UiPanel.make(box, Rect2(r.size.x * 0.52, 20, 420, 420), col, func(c):
			c.draw_set_transform(Vector2(210, 150 + 14.0 * sin(c.t * 1.1)), 0.12 * sin(c.t * 0.7) - 0.1, Vector2(1.7, 1.7))
			Strangers.draw(c, art.figure, c.t, 0.0, fmod(c.t, 3.1) < 0.12)
			c.draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE), {"frame": false, "live": true})
		id = ""
	var big := minf(r.size.y + 30.0, 600.0) * (0.62 if id.begins_with("pickups/") else 1.0)
	var other := UiModel.make(box, Rect2(r.size.x * 0.60 - big * 0.42, r.size.y * 0.5 - big * 0.5 + 34, big * 1.15, big))
	other.fly = true
	other.tilt = 34.0
	other.show_model(id)
	UiPanel.make(box, Rect2(Vector2.ZERO, r.size), col, _draw_caption, {"frame": false, "live": true})
	UiPanel.make(stage, r, col, func(c):
		var q := PackedVector2Array([Vector2.ZERO, Vector2(c.size.x, 0), c.size, Vector2(0, c.size.y), Vector2.ZERO, Vector2(c.size.x, 0)])
		c.draw_polyline(q, Ui.INK, 18.0)
		Ui.neon(c, q, col, 4.0, 0.9), {"frame": false})

func _draw_space(c: UiPanel, rc: Color) -> void:
	var s := c.size
	c.draw_rect(Rect2(Vector2.ZERO, s), Color("070612").lerp(rc, 0.07))
	var rng := RandomNumberGenerator.new()
	rng.seed = hash(e.id)
	var p := Vector2(s.x * rng.randf_range(0.72, 0.9), s.y * rng.randf_range(0.15, 0.35))      # planet
	var rad := s.y * rng.randf_range(0.36, 0.5)
	c.draw_circle(p, rad + 30, Color(rc, 0.07), true, -1.0, true)
	c.draw_circle(p, rad, Color("0e1430").lerp(rc, 0.30), true, -1.0, true)
	c.draw_circle(p + Vector2(rad, rad) * 0.16, rad * 0.86, Color("0a0c20").lerp(rc, 0.18), true, -1.0, true)
	for i in 5:
		var a := rng.randf() * TAU
		c.draw_circle(p + Vector2.from_angle(a) * rad * rng.randf_range(0.2, 0.7), rad * rng.randf_range(0.06, 0.16), Color(rc, 0.14), true, -1.0, true)
	c.draw_arc(p, rad, 0, TAU, 60, Color(rc, 0.8), 3.0, true)
	for i in 60:                                                                                # drifting stars
		var d := rng.randf_range(0.3, 1.0)
		var x := fposmod(rng.randf() * s.x - c.t * 26.0 * d, s.x)
		var y := rng.randf() * s.y
		c.draw_line(Vector2(x, y), Vector2(x + 10.0 * d, y), Color(1, 1, 1, 0.25 + 0.5 * d), 1.0 + 1.5 * d)
	for i in 7:                                                                                 # comic speed lines
		var y := s.y * rng.randf()
		var x := fposmod(rng.randf() * s.x * 2.0 - c.t * 420.0, s.x * 2.0) - s.x * 0.3
		c.draw_line(Vector2(x, y), Vector2(x + 170, y), Color(col, 0.22), 3.0, true)
	Ui.halftone(c, PackedVector2Array([Vector2.ZERO, Vector2(s.x, 0), s, Vector2(0, s.y)]), Color(col, 0.20), 0.65)

func _draw_sign(c: UiPanel) -> void:
	var s := c.size
	var sign: String = e.get("art", {}).get("sign", "")
	if sign == "": return
	var fs := 60                                                                                # neon sign on two posts
	var w := Ui.title_font().get_string_size(sign, 0, -1, fs).x + 56.0
	var o := Vector2(s.x - w - 44.0, s.y - 128.0 + 4.0 * sin(c.t * 1.2))
	for x in [w * 0.2, w * 0.8]: c.draw_line(o + Vector2(x, 80), o + Vector2(x, 180), Color("2a2648"), 10.0)
	var q := Ui.quad(Rect2(o, Vector2(w, 88)), 10.0, 3.0, 5)
	Ui.ink_poly(c, q, Color("120d24"), 6.0)
	var on := 1.0 if fmod(c.t, 4.3) > 0.12 and absf(fmod(c.t, 4.3) - 0.3) > 0.05 else 0.35
	Ui.neon(c, Ui.closed(q), Color(col, on), 3.0, on)
	Ui.text(c, o + Vector2(0, 8), sign, fs, col.lerp(Color.WHITE, 0.45) * Color(1, 1, 1, on), {"title": true, "w": w, "al": 1})

func _draw_caption(c: UiPanel) -> void:
	_draw_sign(c)
	var w := minf(700.0, c.size.x - 60.0)
	var fs := 31
	var th := Ui.para_h(e.text, w - 48.0, fs)
	var q := Ui.quad(Rect2(26, 24, w, th + 34.0), 6.0, 3.0, 11)
	c.draw_colored_polygon(Ui.shift(q, Vector2(7, 9)), Color(Ui.INK, 0.8))
	c.draw_colored_polygon(q, Ui.GOLD.lerp(Ui.PAPER, 0.55))
	c.draw_polyline(Ui.closed(q), Ui.INK, 5.0, true)
	Ui.para(c, Vector2(50, 40), e.text, w - 48.0, fs, Ui.INK, {"chars": int(age * 90.0) if res.is_empty() else -1})

# ---------- the talker ----------
func _said() -> String: return res.text if not res.is_empty() else e.get("say", "")

func _draw_talk(c: UiPanel) -> void:
	var who := _who()
	var k := Color(DB.item("characters", who).color)
	var s := c.size
	var n: int = _said().length()
	var chars := int((age - (0.6 if res.is_empty() else 0.1)) * 60.0)
	Portraits.draw(c, who, Rect2(Vector2.ZERO, s), c.t, chars >= 0 and chars < n)
	var full := PackedVector2Array([Vector2.ZERO, Vector2(s.x, 0), s, Vector2(0, s.y), Vector2.ZERO, Vector2(s.x, 0)])
	c.draw_polyline(full, Ui.INK, 18.0)
	Ui.neon(c, full, k, 4.0, 0.9)
	Ui.caption(c, Vector2(20, s.y - 62), DB.item("characters", who).name, 32, k)

func _build_choices(y: float) -> void:
	for i in e.choices.size():
		var q: Dictionary = e.choices[i]
		var why := Encounters.blocked(q)
		var cost := Encounters.cost_text(q)
		var b := UiBtn.at(stage, Rect2(60 if _who() == "" else 566, y + i * 112, W - 120 if _who() == "" else W - 626, 106), q.t, _pick.bind(i),
			{"sub": q.get("hint", ""), "right": cost if why == "" else why, "right_col": Ui.RED if why != "" else Ui.GOLD, "dull": why != "", "font_size": 40, "accent": Ui.CYAN, "icon": "arrow", "snd": "ui_stamp"})
		btns.append(b)
		if age < 0.1: Ui.pop(b, 0.25 + 0.08 * i, Vector2(90, 0))
	Ui.chain(btns)
	if _who() != "":
		UiPanel.make(stage, Rect2(60, y, 480, 3 * 112 - 8), Color(DB.item("characters", e.who).color), func(c):
			Ui.balloon(c, Rect2(6, 6, c.size.x - 14, c.size.y - 14), Vector2(400, -74))
			var fs := 33
			while Ui.para_h(e.say, 380.0, fs) > c.size.y - 80.0 and fs > 26: fs -= 1
			Ui.para(c, Vector2(50, (c.size.y - Ui.para_h(e.say, 380.0, fs)) * 0.5), e.say, 380.0, fs, Ui.INK, {"al": 1, "chars": int((age - 0.6) * 60.0) if age < 6.0 else -1}), {"frame": false, "live": true})
	prompts([["move", "Choose"], ["ui_accept", "Live with it"]])
	_first.call_deferred()

func _first() -> void:
	for b in btns:
		if not b.dull:
			Ui.grab(b)
			return

func _build_result(y: float) -> void:
	var h := 3 * 112.0 - 8.0
	var w := W - 120.0 - 420.0
	UiPanel.make(stage, Rect2(60, y, w, h), col, func(c):
		var fs := 38
		Ui.para(c, Vector2(44, 34), res.text, w - 96.0, fs, Ui.TEXT, {"chars": int(age * 80.0)})
		var x := 44.0
		var yy := h - 78.0
		for i in res.chips.size():
			var a := clampf((age - 0.5 - 0.18 * i) * 6.0, 0.0, 1.0)
			if a <= 0.0: break
			var k: Array = res.chips[i]
			var kc: Color = [Ui.RED, Ui.GOLD, Ui.GREEN][int(k[1]) + 1]
			var cw := Ui.title_font().get_string_size(str(k[0]), 0, -1, 30).x + 32.0
			if x + cw > w - 40.0:
				x = 44.0
				yy -= 58.0
			Ui.caption(c, Vector2(x, yy - 10.0 * (1.0 - a)), k[0], 30, Color(kc, a), Color(Ui.INK, a))
			x += cw + 16.0, {"live": true, "skew": 8.0})
	var fight: bool = not res.fight.is_empty()
	var b := UiBtn.at(stage, Rect2(60 + w + 20, y, 400, h), "FIGHT" if fight else ("CONTINUE" if res.chips.size() > 0 else "FLY ON"), _go_on, {"center": true, "font_size": 64, "accent": Ui.RED if fight else Ui.CYAN, "snd": "go" if fight else "ui_ok", "sub": ("Pays %s plus wrecks" % Ui.cr(int(res.fight.reward * float(Game.diff().pay)))) if fight else ""})
	btns.append(b)
	Ui.chain(btns)
	Ui.grab.call_deferred(b)
	prompts([["ui_accept", "Fight" if fight else "Fly on"]])

func _pick(i: int) -> void:
	if not res.is_empty(): return
	res = Encounters.choose(e, i)
	age = 0.0
	var good := 0
	for k in res.chips: good += int(k[1])
	Sfx.play("boss_warn" if not res.fight.is_empty() else ("powerup" if good > 0 else ("ui_page" if good == 0 else "combo_lost")))
	_rebuild()

func _go_on() -> void:
	if not res.fight.is_empty(): leave_by(func(): Game.start_mission(res.fight))
	elif to != Game.p.loc and DB.has("locations", to): leave("map", {"fly": to, "rift": rift})
	else: leave("base")

func _process(dt: float) -> void:
	var was := int(age * 14.0)
	age += dt
	var full: String = _said()
	if int(age * 14.0) != was and age > 0.6 and age * 60.0 < full.length() + 36.0: Sfx.play("text_blip", -12.0, 0.8 + float(hash(_who()) % 60) / 100.0)

func refocus() -> void:
	if res.is_empty(): _first()
	elif not btns.is_empty(): Ui.grab(btns[0])

## There is no back button in space: cancel only hurries the text.
func on_cancel() -> void: age = maxf(age, 6.0)
