extends UiScreen
## Comic page before a mission. args: {"mission": definition}. Accept = finish the balloon / next panel, cancel = skip all.
var m := {}
var brief := []
var panels := []
var shown := -1
var typed := 0.0
var last_blip := 0

func _init() -> void:
	m = Game.args.mission
	brief = m.get("brief", [])
	music = "map"

func backdrop() -> void: UiBackdrop.make(self, "paper", 0.55)

func heading() -> String: return str(m.get("name", "JOB")).to_upper()

func subheading() -> String:
	return "%s. Fee: %s.%s" % [str(DB.item("regions", m.region).name).capitalize(), Ui.cr(int(float(m.get("reward", 0)) * Game.diff().pay * (0.4 if m.get("id", "") in Game.p.done else 1.0))), " They have heard about your guns, and brought more." if float(Challenge.of(m).get("hp", 1.0)) > 1.1 else ""]

func build() -> void:
	panels.clear()
	UiPanel.make(stage, Rect2(0, 0, W, 120), Ui.GOLD, func(c):
		var w := Ui.caption(c, Vector2(60, 26), heading(), 58)
		Ui.text(c, Vector2(90 + w, 50), subheading(), 30, Ui.DIM), {"frame": false})
	var a := Rect2(60, 126, W - 120, H - 126 - 86)
	var g := 26.0
	var n := brief.size()
	var rects := []
	var hh := (a.size.y - g) * 0.5
	match n:
		1: rects = [a]
		2: rects = [Rect2(a.position, Vector2(a.size.x, hh)), Rect2(a.position + Vector2(0, hh + g), Vector2(a.size.x, hh))]
		3: rects = [Rect2(a.position, Vector2(a.size.x, hh)), Rect2(a.position + Vector2(0, hh + g), Vector2(a.size.x * 0.47, hh)), Rect2(a.position + Vector2(a.size.x * 0.47 + g, hh + g), Vector2(a.size.x * 0.53 - g, hh))]
		_:
			var rows := ceili(n / 2.0)
			hh = (a.size.y - g * (rows - 1)) / rows
			for i in n:
				var u := 0.55 if (i / 2) % 2 == 0 else 0.45
				var last_alone := i == n - 1 and n % 2 == 1
				var x0 := 0.0 if i % 2 == 0 else a.size.x * u + g
				var w := a.size.x if last_alone else (a.size.x * u if i % 2 == 0 else a.size.x * (1.0 - u) - g)
				rects.append(Rect2(a.position + Vector2(x0, (i / 2) * (hh + g)), Vector2(w, hh)))
	for i in n:
		var p := ComicPanel.new()
		p.position = rects[i].position
		p.size = rects[i].size
		p.setup(str(brief[i].get("who", "accounts")), str(brief[i].text), i)
		p.visible = i <= shown
		p.chars = 9999 if i < shown else 0
		stage.add_child(p)
		panels.append(p)
	prompts([["ui_accept", "Next"], ["ui_cancel", "Skip"]])
	if shown < 0: _next()

func _next() -> void:
	if shown >= panels.size() - 1:
		_launch()
		return
	shown += 1
	typed = 0.0
	last_blip = 0
	var p: ComicPanel = panels[shown]
	p.visible = true
	Ui.pop(p, 0.0, Vector2(80 if shown % 2 else -80, 0))
	Sfx.play("ui_page")
	if shown == panels.size() - 1: prompts([["ui_accept", "Continue"], ["ui_cancel", "Skip"]])

func _process(dt: float) -> void:
	if shown < 0 or shown >= panels.size() or leaving: return
	var p: ComicPanel = panels[shown]
	var full: int = p.text.length()
	typed += dt * 48.0
	p.chars = int(typed)
	p.talking = p.chars < full
	if p.talking and p.chars > last_blip:
		Sfx.talk(p.who, p.text, last_blip, p.chars)
		last_blip = p.chars

func on_action(a: String) -> void:
	if a in ["ui_accept", "alt"]:
		var p: ComicPanel = panels[shown]
		if p.chars < p.text.length(): typed = 9999.0
		else: _next()

func on_cancel() -> void: _launch()

func _gui_input(e: InputEvent) -> void:
	if e is InputEventMouseButton and e.pressed and e.button_index == MOUSE_BUTTON_LEFT: on_action("ui_accept")

func _ready() -> void:
	super()
	mouse_filter = Control.MOUSE_FILTER_STOP
	if brief.is_empty(): _launch()

func _launch() -> void:
	Sfx.play("go")
	leave("mission", {"mission": m})

## One panel: big portrait on one side, balloon on the other.
class ComicPanel extends Control:
	var who := ""
	var text := ""
	var idx := 0
	var chars := 0
	var talking := false
	var t := 0.0
	var col := Ui.CYAN
	var nm := ""
	func setup(w: String, s: String, i: int) -> void:
		who = w
		text = s
		idx = i
		clip_contents = false
		mouse_filter = Control.MOUSE_FILTER_IGNORE
		if DB.has("characters", w):
			var c := DB.item("characters", w)
			col = Color(c.color)
			nm = c.name
	func _process(dt: float) -> void:
		t += dt
		if visible: queue_redraw()
	func _draw() -> void:
		var r := Rect2(Vector2.ZERO, size)
		draw_rect(Rect2(Vector2(10, 12), size), Color(Ui.INK, 0.8))
		draw_rect(r, Ui.INK.lerp(col, 0.17))
		var pw := minf(size.y, size.x * 0.44)
		var right := idx % 2 == 1
		var px := size.x - pw if right else 0.0
		var pr := Rect2(px, 0, pw, size.y)
		# speed lines behind the balloon
		var o := Vector2(px + pw * 0.5, size.y * 0.55)
		for i in 26:
			var a := TAU * i / 26.0 + 0.1 * float(hash(i + idx) % 10)
			var q := PackedVector2Array([o + Vector2.from_angle(a) * 260.0, o + Vector2.from_angle(a - 0.02) * 2600.0, o + Vector2.from_angle(a + 0.02) * 2600.0])
			for poly in Geometry2D.intersect_polygons(q, PackedVector2Array([Vector2.ZERO, Vector2(size.x, 0), size, Vector2(0, size.y)])): draw_colored_polygon(poly, Color(col, 0.13))
		Ui.halftone(self, PackedVector2Array([Vector2.ZERO, Vector2(size.x, 0), size, Vector2(0, size.y)]), Color(col, 0.16), 0.75)
		Portraits.draw(self, who, pr, t + idx * 3.0, talking)
		var ex := px if right else px + pw
		draw_line(Vector2(ex, 0), Vector2(ex, size.y), Ui.INK, 12.0)
		Ui.neon(self, PackedVector2Array([Vector2(ex, 0), Vector2(ex, size.y)]), col, 2.5, 0.8)
		var area := Rect2(36 if right else pw + 60, 30, size.x - pw - 96, size.y - 60)
		var fs := 36
		var bw := minf(area.size.x, 900.0)
		var th := 0.0
		while fs > 26:
			th = Ui.para_h(text, bw - 96.0, fs)
			if th < area.size.y - 100.0: break
			fs -= 2
		th = Ui.para_h(text, bw - 96.0, fs)
		var bh := minf(area.size.y, th + 90.0)
		var bx := area.position.x + (area.size.x - bw) * (0.75 if right else 0.25)
		var b := Rect2(bx, area.position.y + (area.size.y - bh) * 0.42, bw, bh)
		Ui.balloon(self, b, Vector2(px + pw * (0.12 if right else 0.88), size.y * 0.66))
		Ui.para(self, Vector2(b.position.x + 48, b.get_center().y - th * 0.5), text, bw - 96.0, fs, Ui.INK, {"chars": chars, "al": 1})
		var c := PackedVector2Array([Vector2.ZERO, Vector2(size.x, 0), size, Vector2(0, size.y), Vector2.ZERO, Vector2(size.x, 0)])
		draw_polyline(c, Ui.INK, 18.0)
		Ui.neon(self, c, col, 4.0, 0.9)
		if nm != "":
			Ui.caption(self, Vector2(px + 14 if right else 16.0, size.y - 60), nm, 30, col)
