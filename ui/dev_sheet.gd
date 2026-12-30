class_name UiDev
extends UiSheet
## The test lab in the pause menu of a flight: switches and shortcuts. Tests are put together in ui/lab.gd.
var box: UiPanel
var list: UiList
var m: Mission
var page := "main"
var word := "Your own three files are safe. Nothing here touches them."

static func open(parent: Control, mission: Mission) -> UiDev:
	var o := UiDev.new()
	o.m = mission
	o.process_mode = Node.PROCESS_MODE_ALWAYS
	o.lay(parent)
	return o

func build() -> void:
	var w := 1240.0
	var h := minf(980.0, size.y - 80.0)
	box = UiPanel.make(self, Rect2((size.x - w) * 0.5, (size.y - h) * 0.5, w, h), Ui.GREEN, func(c):
		Ui.text(c, Vector2(50, 22), "TEST LAB", 60, Ui.GREEN, {"title": true})
		Ui.text(c, Vector2(330, 46), word, 26, Ui.TEXT, {"w": w - 370.0}))
	list = UiList.make(box, Rect2(36, 104, w - 72, h - 130))
	_fill()
	Ui.pop(box)

func _row(text: String, cb: Callable, sub := "", right := "", col := Ui.CYAN) -> void:
	var o := {"accent": col, "h": 84.0 if sub != "" else 62.0}
	if sub != "": o.sub = sub
	if right != "": o.right = right
	list.row(text, UiBtn.make(text, cb, o))

## Does something, says so, and the menu stays open.
func _do(text: String, cb: Callable, says: String, sub := "", right := "") -> void:
	_row(text, func():
		cb.call()
		Dev.remember()
		word = says
		_fill(), sub, right)

func _switch(text: String, on: bool, cb: Callable, sub: String) -> void:
	_do(text, cb, "%s is %s." % [text.capitalize(), "off" if on else "on"], sub, "ON" if on else "OFF")

func _to(where: String) -> void:
	page = where
	_fill(true)

func _fill(top := false) -> void:
	var was := list.focused()
	list.clear()
	if page.begins_with("parts_"): _parts(page.trim_prefix("parts_"))
	else: call("_" + page)
	list.done()
	list.grab("", 0 if top else maxi(was, 0))
	box.queue_redraw()

# ---------- pages ----------
func _main() -> void:
	list.heading("SWITCHES", Ui.GREEN, "They stay on for the next flights.")
	_switch("IMMORTAL", Dev.god, func(): Dev.god = not Dev.god, "Nothing hurts.")
	_switch("FULL TANK", Dev.fuel, func(): Dev.fuel = not Dev.fuel, "Energy, overtime, missiles and the special never run out.")
	_switch("DAMAGE METER", Dev.meter, func(): Dev.meter = not Dev.meter, "Real damage per second, next to what the shop promises.")
	_do("SPEED OF TIME", func(): Dev.pace = {1.0: 0.5, 0.5: 2.0}.get(Dev.pace, 1.0), "Time is a suggestion.", "", "x%s" % Ui.dec(Dev.pace))
	list.heading("NOW", Ui.GOLD)
	_do("REPAIR AND REFILL", func():
		m.player.heal(9999)
		m.player.shield = float(m.player.sh.get("cap", 0.0))
		m.lab.refill(), "As good as new, which was not very good.")
	_do("ORANGE BRIEFCASE", func(): m.pickups.drop(Vector2(0, -6), 0.0, true), "It comes down in front of you.")
	_do("CLEAR THE SCREEN", func(): m.lab.clear(), "Done. You may feel something about it later.")
	_row("WIN THIS", _out.bind(func(): m.finish(true)))
	list.heading("START THIS FLIGHT AGAIN", Ui.CYAN)
	_row("FROM THE BEGINNING", _again.bind(false))
	if Dev.boss_time(_whole()) > 0.0: _row("JUST BEFORE THE BOSS", _again.bind(true))
	_parts_rows()
	_row("DONE", close, "", "", Ui.GOLD)

func _parts_rows() -> void:
	_row("GET A PART", _to.bind("kinds"), "Any gun, shield or generator, for this test only. Start the flight again to use it.", ">")

func _kinds() -> void:
	_do("LEVEL OF THE PART", func(): Dev.level = Dev.level % 7 + 1, "Modifications are at levels 3, 5 and 7, at any outfitter.", "", str(Dev.level))
	for q in [["front", "MAIN GUNS"], ["side", "SIDEKICKS"], ["rear", "REAR GUNS"], ["missile", "MISSILES"], ["special", "SPECIALS"], ["shield", "SHIELDS"], ["generator", "GENERATORS"]]: _row(q[1], _to.bind("parts_" + q[0]), "", ">")
	_back()

func _parts(kind: String) -> void:
	for w in Dev.parts(kind):
		var note: String = w.get("odd", w.get("quirk", w.get("desc", "")))
		_row(str(w.name).to_upper(), func():
			word = "%s is on your ship." % w.name if Dev.fit(w.id) else "This ship has no slot for that."
			_fill(), note, Dev.RANKS[Dev.rank(w)], [Ui.CYAN, Ui.GREEN, Ui.PURPLE, Ui.ORANGE][Dev.rank(w)])
	_back()

func _back() -> void: _row("BACK", _to.bind("main"), "", "", Ui.GOLD)

# ---------- ways out ----------
func _out(cb: Callable) -> void:
	get_tree().paused = false
	cb.call()

## The mission as it was signed: m.def has been worked on since.
func _whole() -> Dictionary:
	var def: Dictionary = Game.args.get("mission", m.def)
	return def.get("whole", def)

func _again(boss: bool) -> void:
	var def := _whole()
	_out(func(): Game.goto("mission", {"mission": Dev.cut(def) if boss else def}))

func on_key(a: String) -> bool:
	if page == "main" or not a in ["ui_cancel", "pause"]: return false
	Sfx.play("ui_back")
	_to("kinds" if page.begins_with("parts_") else "main")
	return true

## F12: into the lab from the title and from the port of its pilot; in a flight the menu.
static func key() -> void:
	var s := Game.screen
	if s is Mission:
		if Dev.on() and s.pause_ui == null and s.state in ["play", "intro"]:
			s.pause()
			open(s.pause_ui.root, s)
	elif s is UiScreen and not s.leaving:
		if not UiSheet.over(s.stage).is_empty(): return
		var here: String = s.get_script().resource_path
		if here == Game.SCREENS.title or (Dev.on() and here == Game.SCREENS.base): s.leave("lab")
