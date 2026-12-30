extends Node
## Updates a pretend game from tools/fake_site.py. Run by tools/updater.sh.
var fails := 0
var dir := ""
var game := ""
var up: Updater
var body := PackedByteArray()

var past := []                   ## the history the site sends
const NOTES := "New: a bigger button.\nFixed: the small one."

func check(ok: bool, what: String) -> void:
	if ok: return
	fails += 1
	print("FAIL: ", what)

func wait(t: float) -> void: await get_tree().create_timer(t).timeout

func until(f: Callable, what: String, t := 8.0) -> void:
	while t > 0.0 and not f.call():
		await wait(0.05)
		t -= 0.05
	check(f.call(), what)

func put(path: String, b: PackedByteArray) -> void:
	var f := FileAccess.open(path, FileAccess.WRITE)
	f.store_buffer(b)
	f.close()

func text(path: String) -> String: return FileAccess.get_file_as_string(path) if FileAccess.file_exists(path) else "-"

## What the site says from now on.
func release(version: String, name := "game.bin", o := {}) -> void:
	put(dir + "/site/files/" + name, body)
	var h := HashingContext.new()
	h.start(HashingContext.HASH_SHA256)
	h.update(body)
	var f := {"url": Updater.site + "files/" + name, "size": body.size(), "sha256": h.finish().hex_encode()}
	f.merge(o, true)
	put(dir + "/site/latest.json", JSON.stringify({"version": version, "notes": NOTES, "history": past, "files": {Updater.system(): f}}).to_utf8_buffer())

## A game that has just been started.
func fresh(can := true) -> void:
	if up:
		up.state = ""          # as if somebody pulled the plug: nothing is installed on the way out
		up.queue_free()
		await up.tree_exited
	put(game, "old game".to_utf8_buffer())
	up = Updater.new()
	add_child(up)
	up.target = game if can else ""
	up.wait = 0.0

func modal() -> UiModal:
	var a := Game.screen.find_children("*", "UiModal", true, false).filter(func(m): return not m.is_queued_for_deletion())
	return a[0] if a else null

func press(i: int) -> void:
	await wait(0.7)
	modal().find_children("*", "UiBtn", true, false)[i].go.emit()
	await wait(0.1)

func rules() -> void:
	for q in [["0.48", "0.47", true], ["0.47", "0.47", false], ["0.9", "0.48", false], ["1.0", "0.99", true], ["0.48.1", "0.48", true], ["0.48", "0.48.0", false], ["0.100", "0.99", true]]: check(Updater.newer(q[0], q[1]) == q[2], "newer %s %s" % [q[0], q[1]])
	check(Updater.own_file("Linux", "/tmp/.mount_a/game/x", "/home/m/g.AppImage", "/tmp/.mount_a") == "/home/m/g.AppImage", "an AppImage knows its file")
	check(Updater.own_file("Linux", "/home/m/build/x", "/home/m/other.AppImage", "/tmp/.mount_a") == "", "never the file of the program that started us")
	check(Updater.own_file("Linux", "/tmp/.mount_ab/x", "/home/m/other.AppImage", "/tmp/.mount_a") == "", "nor of one with a similar folder")
	check(Updater.own_file("Linux", "/home/m/x", "", "") == "" and Updater.own_file("macOS", "/a", "/b", "/") == "", "a plain copy and a Mac: by hand")
	check(Updater.own_file("Windows", "C:/g.exe", "", "") == "C:/g.exe", "Windows: the exe")
	var good := {"url": Updater.site + "files/a.exe", "size": 5, "sha256": "a".repeat(64)}
	check(Updater.read(JSON.stringify({"version": "0.49", "files": {"windows": good}}), "windows").get("size") == 5, "a good answer")
	for bad in [{"url": "https://evil.example/files/a.exe"}, {"url": Updater.site + "files/../a"}, {"url": 5}, {"size": 0}, {"size": "5"}, {"size": 3e9}, {"sha256": "a"}, {"sha256": null}]:
		var f := good.duplicate()
		f.merge(bad, true)
		check(Updater.read(JSON.stringify({"version": "0.49", "files": {"windows": f}}), "windows").is_empty(), "refused: " + str(bad))
	for q in [[null, ""], [7, ""], [" a\r\nb\t\u0007 ", "a\nb"], ["x".repeat(900), "x".repeat(497) + "..."]]:
		check(Updater.read(JSON.stringify({"version": "0.49", "notes": q[0], "files": {"windows": good}}), "windows").get("notes") == q[1], "what is new: " + str(q[0]).left(20))
	var old := {"version": "0.50", "notes": "d", "history": [{"version": "0.50", "notes": "d"}, {"version": "0.49", "notes": ""}, {"version": "0.48", "notes": "b"}, {"version": "0.9", "notes": "a"}]}
	var names := func(n, since): return Updater.gains(n, since).map(func(q): return q.version)
	check(names.call(old, "0.47") == ["0.50", "0.48"], "every version since mine, newest first, no empty ones")
	check(names.call(old, "0.49") == ["0.50"], "only the newest for who is nearly there")
	check(names.call({"version": "0.50", "notes": "d"}, "0.40") == ["0.50"] and names.call({"version": "0.50", "notes": ""}, "0.40") == [], "a site without a history")
	for q in [["x", 0], [{"a": 1}, 0], [[5, {}, {"version": 7}, {"version": "9; rm", "notes": "x"}, {"version": "0.48", "notes": 3}], 1], [range(50).map(func(i): return {"version": "0.%d" % i, "notes": "x"}), 20]]:
		check(Updater.read(JSON.stringify({"version": "0.49", "history": q[0], "files": {"windows": good}}), "windows").history.size() == q[1], "odd history: " + str(q[0]).left(20))
	for t in ["", "<html>", "[]", "{}", "{\"version\":\"0.49\",\"files\":[]}", JSON.stringify({"version": "9; rm", "files": {"windows": good}}), JSON.stringify({"version": "0.49", "files": {"mac": good}})]: check(Updater.read(t, "windows").is_empty(), "refused: " + t)

func _ready() -> void:
	var a := OS.get_cmdline_user_args()
	dir = a[1]
	game = dir + "/game/My Game.AppImage"
	Updater.site = "http://127.0.0.1:%s/" % a[0]
	Updater.on = true
	body.resize(3000000)
	body.fill(65)
	Game.host = self
	Courier.conf = {}
	rules()
	await fresh()
	Game.goto("title")
	await wait(1.0)
	check(up.state == "" and modal() == null and not Game.screen.update.visible, "no answer from the site: nothing shows")
	release(Updater.mine())
	await fresh()
	await wait(0.6)
	check(up.state == "", "the same version is no news")
	release("99.1")
	Courier.conf = {"url": "http://127.0.0.1:1/x/feedback", "key": "k"}
	Game.settings.erase("agreed")
	await fresh()
	await wait(0.6)
	check(up.state == "", "nothing is asked before the player agreed")
	Courier.conf = {}
	await until(func(): return modal() != null, "the title asks")
	modal().find_children("*", "UiBtn", true, false)[0].go.emit()
	await wait(0.3)
	check(up.state == "offer" and modal() != null, "a key hammered through is no answer")
	await fresh()
	Game.goto("title")
	await until(func(): return modal() != null, "asks")
	for i in 5:
		if modal(): modal().find_children("*", "UiBtn", true, false)[1].go.emit()
		await wait(0.3)
	check(modal() == null, "quick presses get through in the end")
	Game.settings.erase("no_update")
	await fresh()
	Game.goto("title")
	await until(func(): return modal() != null, "asks")
	await press(1)
	check(modal() == null and Game.settings.no_update == "99.1" and Game.screen.update.visible, "not now: quiet, the button stays")
	Game.goto("title")
	await wait(0.8)
	check(modal() == null and Game.screen.update.title == "UPDATE 99.1", "and does not ask again")
	var b: UiBtn = Game.screen.update
	for c in Game.screen.cards: check(c.find_valid_focus_neighbor(SIDE_TOP) == b, "up from every file leads to the update")
	check(b.size.x > 1000 and b.sub != "", "the button is large and says what it is")
	check(UiUpdateBar._new(up).contains(NOTES), "the question says what is new")
	up.news.history = range(19, -1, -1).map(func(i): return {"version": "99.0.%d" % (i + 1), "notes": "Line one.\nLine two.\nLine three."})
	Game.screen.find_children("*", "UiUpdateBar", true, false)[0].ask(0)
	await wait(0.3)
	var page: UiList = modal().find_children("*", "UiList", true, false)[0]
	var ok: UiBtn = modal().find_children("*", "UiBtn", true, false)[0]
	check(modal().box.position.y >= 0.0 and modal().box.size.y <= Game.screen.stage.size.y and ok.has_focus(), "twenty versions: the question still fits on the screen")
	for i in 30: ok.on_side.call(1)
	await wait(0.1)
	check(page.scroll_vertical > 0 and page.scroll_vertical + page.size.y >= page.get_v_scroll_bar().max_value - 1.0, "and can be read to the end")
	modal().close()
	await wait(0.1)
	b.grab_focus()
	check(b.has_focus() and b.find_valid_focus_neighbor(SIDE_TOP) != null, "the button can be reached")
	b.go.emit()
	await press(0)
	await until(func(): return up.state == "ready", "fetched, is " + up.state)
	check(text(game) == "old game", "nothing is replaced before the restart")
	Game.goto("title")
	await wait(0.6)
	check(Game.screen.update.title == "RESTART TO UPDATE", "the button says so")
	await fresh()
	await until(func(): return up.state == "ready", "fetched last time, still there", 3.0)
	var ran := []
	up.launch = func(f): ran.append(f); return true
	up.quit = func(): ran.append("quit")
	up.restart()
	check(ran == [game, "quit"] and FileAccess.get_file_as_bytes(game) == body and text(game + ".old") == "old game", "swapped, the old one is kept")
	check(FileAccess.get_unix_permissions(game) == 493, "and may be started")
	up.ran = 10.0
	await wait(0.2)
	check(not FileAccess.file_exists(game + ".old"), "the old one goes when the new one runs")
	# quitting installs it, but only what is whole and was asked for
	await fresh()
	await until(func(): return up.state == "offer", "offer")
	up._exit_tree()
	check(text(game) == "old game", "quit without a yes: nothing changes")
	await up.start()
	up._exit_tree()
	check(FileAccess.get_file_as_bytes(game) == body and text(game + ".old") == "old game" and FileAccess.get_unix_permissions(game) == 493, "quit with a fetched one: it is in place")
	up._exit_tree()
	check(FileAccess.get_file_as_bytes(game) == body, "and only once")
	await fresh()
	await until(func(): return up.state == "offer", "offer")
	await up.start()
	DirAccess.remove_absolute(game + ".old")
	DirAccess.make_dir_absolute(game + ".old")
	put(game + ".old/x", body)
	up._exit_tree()
	check(text(game) == "old game" and FileAccess.file_exists(game + ".new"), "it cannot be put in place: the old one stays, the new one waits")
	DirAccess.remove_absolute(game + ".old/x")
	DirAccess.remove_absolute(game + ".old")
	DirAccess.remove_absolute(game + ".new")
	# it does not start: the old one comes back
	await fresh()
	await until(func(): return up.state == "offer", "offer")
	await up.start()
	up.launch = func(_f): return false
	up.quit = func(): check(false, "must not quit")
	up.restart()
	check(up.state == "failed" and text(game) == "old game" and DirAccess.get_files_at(dir + "/game").size() == 1, "a new one that does not start is taken back")
	# damaged, wrong length, gone, stuck
	Updater.stall = 1.0
	for q in [["wrong sum", "game.bin", {"sha256": "b".repeat(64)}], ["too long", "game.bin", {"size": 2999999}], ["too short", "game.bin", {"size": 3000001}], ["missing", "game.bin", {"url": Updater.site + "files/none"}], ["stuck", "stall.bin", {}]]:
		release("99.1", q[1], q[2])
		await fresh()
		await until(func(): return up.state == "offer", q[0] + ": offer")
		up.start()
		await until(func(): return up.state == "failed", q[0] + ": failed, is " + up.state)
		check(text(game) == "old game" and DirAccess.get_files_at(dir + "/game").size() == 1, q[0] + ": the game is untouched, nothing is left behind")
	release("99.2")
	up.start()
	await until(func(): return up.state == "ready" and up.news.version == "99.2", "try again takes the newest")
	DirAccess.remove_absolute(game + ".new")
	# a copy that cannot replace itself
	await fresh(false)
	Game.goto("title")
	await until(func(): return modal() != null, "asks for the next version")
	check(modal().find_children("*", "UiBtn", true, false)[0].title == "OPEN THE DOWNLOAD PAGE", "by hand")
	up.start()
	check(up.state == "offer", "and never tries to")
	# the last word has tools/updater.sh: this program really quits now
	await fresh()
	await until(func(): return up.state == "offer", "offer")
	await up.start()
	check(up.state == "ready" and text(game) == "old game", "ready to quit")
	print("updater ok" if fails == 0 else "updater FAILED: %d" % fails)
	print("all done")
	get_tree().quit()
