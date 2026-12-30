class_name UiUpdateBar
extends Node
## The update on the title screen: a wide button that fills up while the new version is fetched, and the question with what is new. What really happens: core/updater.gd.
signal shown                     ## the button is there from now on
var btn: UiBtn
var stage: Control
var may_ask: Callable            ## is nothing else open?

static func make(on: Control, r: Rect2, may: Callable) -> UiUpdateBar:
	var u := UiUpdateBar.new()
	u.stage = on
	u.may_ask = may
	u.btn = UiBtn.at(on, r, "", u.ask, {"center": true, "accent": Ui.GREEN, "font_size": 40, "painter": u._fill})
	u.btn.hide()
	on.add_child(u)
	return u

func _process(_dt: float) -> void:
	var u := Updater.me
	if u == null: return
	if u.state != "": _show(u)
	if u.asks() and may_ask.call(): ask()

func _show(u: Updater) -> void:
	btn.title = {"offer": "UPDATE %s" % u.news.version, "loading": "UPDATE: %d%%" % u.percent(), "ready": "RESTART TO UPDATE", "failed": "UPDATE FAILED"}[u.state]
	btn.sub = {"offer": "A new version is out. %d MB, fetched while you play." % u.megabytes(), "loading": "%d of %d MB. Play on, it does not mind." % [int(u.got / 1e6), u.megabytes()],
		"ready": "Version %s is here. Quitting the game installs it too." % u.news.version, "failed": "This version still works. Choose for more."}[u.state]
	btn.accent = Ui.RED if u.state == "failed" else Ui.GREEN
	btn.queue_redraw()
	if btn.visible: return
	btn.show()
	shown.emit()

## Loading: as full as the file. Waiting for the player: all of it, slowly breathing.
func _fill(c: UiBtn, heat: float, _ink: Color) -> void:
	var u := Updater.me
	if u == null or heat > 0.5 and u.state != "loading": return
	var part := u.percent() / 100.0 if u.state == "loading" else 1.0
	var glow := 0.6 if u.state == "loading" else 0.3 + 0.15 * sin(Time.get_ticks_msec() * 0.004)
	c.draw_rect(Rect2(14, 10, (c.size.x - 32) * part, c.size.y - 24), Color(c.accent.darkened(0.35), glow))

func ask(since := Time.get_ticks_msec()) -> void:
	var u := Updater.me
	u.asked = true
	var sure := func(f: Callable) -> Callable: return func():          # a key meant for the menu is no answer
		if Time.get_ticks_msec() - since > 600: f.call()
		else: ask.call_deferred(since)
	var page := ["OPEN THE DOWNLOAD PAGE", sure.call(func(): OS.shell_open(Updater.site)), {"accent": Ui.GREEN}]
	var no := ["NOT NOW", sure.call(u.not_now)]
	var facts := "You have %s. Your files and settings stay." % Updater.mine()
	match u.state:
		"offer":
			var go := ["UPDATE (%d MB)" % u.megabytes(), sure.call(u.start), {"accent": Ui.GREEN}]
			UiModal.ask(stage, "VERSION %s IS OUT" % u.news.version, "%s %s\n\n%s" % [facts, "It is fetched while you play." if u.can_swap() else "This copy cannot replace itself: fetch the new one from the download page.", _new(u)], [go if u.can_swap() else page, no], Ui.GREEN, 0, 1100.0).on_cancel = u.not_now
		"ready": UiModal.ask(stage, "RESTART TO UPDATE?", "Version %s is here. The game closes and comes back as the new one. Or play on, and it is installed when you quit. %s\n\n%s" % [u.news.version, facts, _new(u)], [["RESTART NOW", u.restart, {"accent": Ui.GREEN}], ["WHEN I QUIT", Callable()]], Ui.GREEN, 0, 1100.0)
		"failed": UiModal.ask(stage, "THE UPDATE FAILED", "This version still works, as far as it ever did.\n\nNo internet, or no room on the disk? Try again, or fetch it from the download page.", [["TRY AGAIN", u.start, {"accent": Ui.GREEN}], page, ["NOT NOW", Callable()]], Ui.RED)

## What is new in every version since the player's own.
static func _new(u: Updater) -> String:
	var a := Updater.gains(u.news, Updater.mine())
	if a.is_empty(): return "What we broke last time is fixed. Probably."
	return "\n\n".join(a.map(func(q): return "NEW IN %s\n%s" % [q.version, q.notes]))
