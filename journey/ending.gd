extends "res://journey/briefing.gd"
## After the last mission: comic panels from its outro, then the career invoice and the credits line, then the title.
var final_page := false

## Not in Game.SCREENS, so it swaps itself in the way Game.goto does.
static func start(mission: Dictionary, told := false) -> void:
	Game.args = {"mission": mission, "told": told}
	if Game.screen: Game.screen.queue_free()
	Game.screen = load("res://journey/ending.gd").new()
	Game.screen.name = "Screen"
	Game.host.add_child(Game.screen)

func _init() -> void:
	m = Game.args.mission
	brief = UiEcon.outro(m)
	final_page = Game.args.get("told", false)      # journey/tale.gd has told the rest
	music = "ending" if final_page else "win"

func backdrop() -> void: UiBackdrop.make(self, "title" if final_page else "paper", 0.25 if final_page else 0.55)

func heading() -> String: return "ACCOUNTS SETTLED"
func subheading() -> String: return "The books are closed. Mind your fingers."

func build() -> void:
	if not final_page:
		super()
		return
	panels.clear()
	shown = -1
	var st: Dictionary = Game.p.get("stats", {})
	UiPanel.make(stage, Rect2(0, 20, W, 230), Ui.GOLD, func(c):
		Ui.text(c, Vector2(0, 0), "PAID IN FULL", 190, Ui.GOLD, {"title": true, "w": W, "al": 1, "ink": 30}), {"frame": false})
	var rows := [["Wrecks delivered", Ui.num(int(st.get("kills", 0)))], ["Bosses made redundant", str(int(st.get("bosses", 0)))], ["Contracts flown", str(int(st.get("missions", 0)))],
		["Best combo", "x%d" % int(st.get("best_combo", 0))], ["Times scraped off the scenery", str(int(st.get("deaths", 0)))], ["Total earned", Ui.cr(int(st.get("earned", 0)))],
		["Days at work", str(int(Game.p.get("day", 1)))], ["Position held", Game.diff().name], ["Thanks received", "0"]]
	var h := H - 270.0 - 200.0
	var p := UiPanel.make(stage, Rect2(410, 262, 1100, h), Ui.GOLD, func(c):
		Ui.text(c, Vector2(60, 24), "CAREER STATEMENT", 50, Ui.TEXT, {"title": true})
		var lh := (h - 130.0) / rows.size()
		for i in rows.size():
			var y := 98.0 + i * lh
			Ui.text(c, Vector2(60, y + 4), rows[i][0], 32, Ui.TEXT)
			Ui.text(c, Vector2(620, y), rows[i][1], 38, Ui.GOLD, {"title": true, "w": 410.0, "al": 2})
			c.draw_line(Vector2(60, y + lh - 6), Vector2(1030, y + lh - 6), Color(Ui.GOLD, 0.2), 2.0))
	Ui.pop(p, 0.2, Vector2(0, 120))
	var cr := UiPanel.make(stage, Rect2(410, H - 178, 1100, 100), Ui.CYAN, func(c):
		Ui.text(c, Vector2(0, 20), "A game made for Maro", 46, Ui.CYAN, {"title": true, "w": 1100.0, "al": 1}), {"fill": Ui.INK})
	Ui.pop(cr, 0.9, Vector2(0, 60))
	var a := UiPortrait.make(stage, Rect2(90, H - 420, 260, 300), "handler")
	var b := UiPortrait.make(stage, Rect2(W - 350, H - 420, 260, 300), "you")
	Ui.pop(a, 0.4, Vector2(-100, 0))
	Ui.pop(b, 0.5, Vector2(100, 0))
	prompts([["ui_accept", "Close the file"]])

func _launch() -> void:
	if final_page:
		Game.save()
		leave("title")
		return
	final_page = true
	_rebuild()
	wipe.open()
	Sfx.play("ui_stamp")

func on_action(a: String) -> void:
	if final_page:
		if a in ["ui_accept", "alt"]: _launch()
	else: super(a)
