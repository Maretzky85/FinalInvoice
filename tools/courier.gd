extends Node
## Sends notes to tools/fake_server.py and looks at what arrives. Run by tools/courier.sh.
var fails := 0
var port := ""
var fb: UiFeedback

func check(ok: bool, what: String) -> void:
	if ok: return
	fails += 1
	print("FAIL: ", what)

func wait(t: float) -> void: await get_tree().create_timer(t).timeout

func server(path := "/_state") -> Dictionary:
	var h := HTTPRequest.new()
	h.process_mode = Node.PROCESS_MODE_ALWAYS          # the game is paused while the box is open
	add_child(h)
	h.request("http://127.0.0.1:%s%s" % [port, path])
	var r: Array = await h.request_completed
	h.queue_free()
	return JSON.parse_string(r[3].get_string_from_utf8())

func now() -> void:
	Courier.me.hurry()
	await wait(0.5)

## Writes a note the way a player does.
func note(s: String) -> void:
	fb.open()
	await wait(0.2)
	fb.stage.find_children("*", "UiAsk", true, false)[0].line.text_submitted.emit(s)
	await wait(0.3)

func answer(i: int) -> void:
	var m: UiModal = fb.stage.find_children("*", "UiModal", true, false)[0]
	m.find_children("*", "UiBtn", true, false)[i].go.emit()
	await wait(0.7)

func push(b: JoyButton) -> void:
	for down in [true, false]:
		var e := InputEventJoypadButton.new()
		e.button_index = b
		e.pressed = down
		Input.parse_input_event(e)
		await wait(0.05)

func _ready() -> void:
	port = OS.get_cmdline_user_args()[0]
	Game.host = self
	Game.settings.erase("agreed")
	fb = UiFeedback.new()
	add_child(fb)
	Game.start_new(7, "normal")
	Game.goto("title")
	await wait(0.6)
	Courier.conf = {}
	await note("no server")
	check(not fb.busy, "without a server there is no question")
	var old := FileAccess.open(Notebook.PATH, FileAccess.READ_WRITE)          # as v0.37 wrote them: no id, no state
	old.seek_end()
	old.store_line(JSON.stringify({"mood": "note", "text": "very old", "date": "2026-12-28T10:00:00", "version": "0.37", "section": "I", "place": "title"}))
	old.close()
	Courier.conf = {"url": "http://127.0.0.1:%s/api/v1/feedback" % port, "key": "test-key"}
	await wait(0.3)
	var left := [0]
	fb.quit = func(): left[0] += 1
	check(fb.busy and "127.0.0.1" in Courier.terms() and "90 days" in Courier.terms(), "the first screen says where to and for how long")
	Recorder.note("press", {"what": "early"})
	await answer(0)
	check(not Courier.allowed(), "a key hammered through the start is no answer")
	await answer(1)
	check(left[0] == 1 and not Courier.allowed(), "quit quits")
	fb._close()
	await wait(1.6)
	check(fb.busy and Recorder.me.tape.events.is_empty() and (await server()).log.is_empty(), "nothing is recorded or sent before the agreement, and it asks again")
	var box: UiModal = fb.stage.find_children("*", "UiModal", true, false)[0]
	await push(JOY_BUTTON_DPAD_DOWN)
	var on := get_viewport().gui_get_focus_owner()
	for b in [JOY_BUTTON_B, JOY_BUTTON_START]: await push(b)
	await wait(1.6)
	check(is_instance_valid(box) and not box.is_queued_for_deletion() and get_viewport().gui_get_focus_owner() == on, "back does not close and reopen the first screen: on a Nintendo or 8BitDo pad it carries the letter A")
	await push(JOY_BUTTON_DPAD_UP)
	await push(JOY_BUTTON_A)
	await wait(0.7)
	Pad.using_pad = false          # the rest is written with a keyboard
	check(not fb.busy and Courier.allowed(), "agreed")
	await note("three")
	await wait(0.5)
	var st := await server()
	check(st.notes.values().map(func(q): return q.text) == ["no server", "very old", "three"], "yes sends every note, the older ones too, has " + str(st.notes.values().map(func(q): return q.text)))
	check(Notebook.all().all(func(q): return q.get("state", "") == "sent"), "marked as sent")
	for i in 2:
		Notebook.remove(0)
		await now()
	st = await server()
	check(st.notes.size() == 1 and Notebook.gone().is_empty(), "an old note deleted here is deleted there")
	check(st.notes.values()[0].keys().all(func(k): return k in ["id", "install", "system", "version", "date", "mood", "text", "section", "place", "file", "wars", "credits", "ship", "gear", "picture"]), "nothing but what the terms say: " + str(st.notes.values()[0].keys()))
	await server("/_fail/503")
	Notebook.add("good", "with a picture", Notebook.place(), Image.create(1920, 1080, false, Image.FORMAT_RGB8))
	await now()
	check((await server()).notes.size() == 1 and Notebook.all()[-1].state == "", "server down: it waits")
	await now()
	st = await server()
	check(st.notes.size() == 2 and str(st.notes[Notebook.all()[-1].id].picture).begins_with("jpg "), "and goes later, with the picture")
	Notebook.edit(Notebook.count() - 1, "better words")
	await now()
	st = await server()
	check(st.notes.size() == 2 and st.notes[Notebook.all()[-1].id].text == "better words", "changed here, changed there")
	Game.settings.erase("agreed")
	Game.goto("base")
	await wait(0.6)
	Notebook.remove(Notebook.count() - 1)
	await now()
	check((await server()).notes.size() == 1 and Notebook.gone().is_empty(), "deleted here, deleted there, even without an agreement")
	Game.settings.agreed = Courier.TERMS
	Notebook.add("note", "gone soon", Notebook.place())
	await now()
	Notebook.remove(Notebook.count() - 1)
	await server("/_fail/404")
	await now()
	check(Notebook.gone().size() == 1, "a 404 from a proxy is no proof that the note is gone")
	await now()
	check(Notebook.gone().is_empty() and (await server()).notes.size() == 1, "deleted at the second try")
	Notebook.add("note", "stuck", Notebook.place())
	Notebook.add("note", "behind it", Notebook.place())
	await server("/_fail/409")
	await now()
	Courier.me.hurry()
	await wait(0.1)
	check(Notebook.all()[-1].state == "sent", "a stuck note does not block the next one")
	await now()
	check(Notebook.all()[-2].state == "sent", "and gets its turn again")
	await server("/_fail/422")
	Notebook.add("note", "bad", Notebook.place())
	await now()
	var n: int = (await server()).log.size()
	await now()
	check(Notebook.all()[-1].state == "refused" and (await server()).log.size() == n, "refused: not sent again and again")
	await recordings()
	await laboratory()
	await lists()
	print("courier ok" if fails == 0 else "courier FAILED: %d" % fails)
	print("all done")
	get_tree().quit()

## How the game is played: nothing before a yes, no typed words ever, and gone when the player wants it gone.
func recordings() -> void:
	Recorder.me._flush()
	await now()
	await now()
	Recorder.wipe()
	await now()
	check((await server()).parts.is_empty(), "a clean start")
	Game.goto("base")
	await wait(1.6)
	Game.screen.show_tab("outfit")
	await wait(1.2)
	Loadout.upgrade("front")
	Sfx.play("ui_deny")
	await note("secret words")
	Game.goto("title")
	await wait(0.6)
	var mine := UiNotes.open(Game.screen.stage)
	await wait(0.3)
	mine.list.rows[1].go.emit()
	Recorder.press(mine.list.rows[1])
	Game.goto("mission", {"mission": DB.item("missions", "earth_1")})
	await wait(4.0)
	Game.screen.player.hurt(5.0, Vector2.ZERO)
	Recorder.me._flush()
	check(Recorder.files().size() == 1, "a part is written")
	await now()
	var st := await server()
	check(st.parts.size() == 1 and Recorder.files().is_empty(), "and sent, and gone from here")
	if st.parts.is_empty(): return
	var ev: Array = st.parts.values()[0].events
	var kinds := {}
	for e in ev: kinds[e[1]] = int(kinds.get(e[1], 0)) + 1
	for k in ["start", "screen", "press", "deny", "money", "fly", "flight", "hit"]: check(kinds.has(k), "recorded: " + k + " in " + str(kinds))
	check(not "secret words" in JSON.stringify(ev), "never what was typed")
	print("a part: ", JSON.stringify(st.parts.values()[0]).length(), " bytes, ", kinds)
	await server("/_fail/503")
	Notebook.add("note", "waits", Notebook.place())
	Recorder.note("press", {"what": "y"})
	Recorder.me._flush()
	Courier.me.hurry()
	await wait(1.6)
	check(Notebook.all()[-1].state == "" and Recorder.files().is_empty(), "a waiting note does not block recordings")
	await now()
	await server("/_fail/503")
	Recorder.note("press", {"what": "x"})
	Recorder.me._flush()
	await now()
	check(Recorder.files().size() == 1, "server down: it waits here")
	Game.goto("base")
	await wait(0.6)
	var left := [0]
	fb.quit = func(): left[0] += 1
	var o := UiOptions.open(Game.screen.stage)
	await o._stop()
	check(left[0] == 1 and not Courier.allowed(), "delete and stop ends the game and the agreement")
	await now()
	check(Recorder.files().is_empty() and (await server()).parts.is_empty() and not Game.settings.has("wipe"), "deleted here and there")
	Recorder.note("press", {"what": "late"})
	check(Recorder.me.tape.events.is_empty(), "and nothing more is recorded")

## A flight of the test lab goes through its own door with its own key, answers and all; a copy stays here.
func laboratory() -> void:
	Game.settings.agreed = Courier.TERMS
	var before: int = (await server()).parts.size()
	Dev.enter()
	Dev.fly()
	await wait(3.0)
	Dev.rules.now.shots = 2.0
	await wait(0.3)
	check(is_equal_approx(Game.screen.crowd, 2.0), "more shots, also in the middle of a flight")
	var p: Player = Game.screen.player
	p.control = true
	p.iframe = 0.0
	p.hurt(5.0, Vector2.ZERO, false, 0.0, "needle")
	p.hurt(1.0, Vector2.ZERO, true, 0.0, "laser:needle")
	await wait(0.3)
	Game.screen.finish(false)
	await wait(0.6)
	Logbook.rate(4, 1, Tuning.NONE, "too many shots")
	check(BlackBox.files().size() == 2, "the flight and the answers: %s" % [BlackBox.files()])
	await now()
	check((await server()).lab.is_empty() and BlackBox.files().size() == 2, "without the lab's key they stay here")
	Courier.lab = {"url": Courier.conf.url, "key": "lab-key"}
	for i in 2: await now()
	var st := await server()
	check(st.lab.size() == 2 and st.parts.size() == before and BlackBox.files().is_empty() and BlackBox.files(BlackBox.DIR + "/" + BlackBox.SENT).size() == 2, "sent through the door of the lab, and a copy kept: %d" % st.lab.size())
	var ev := []
	for q in st.lab.values(): ev += q.events
	for k in ["setup", "gear", "strength", "rules", "fly", "hit", "burn", "end", "rate"]: check(ev.any(func(e): return e[1] == k), "in the box: " + k)
	check(ev.filter(func(e): return e[1] == "hit").any(func(e): return e[2].by == "needle") and ev.filter(func(e): return e[1] == "rate")[0][2].note == "too many shots", "who it was, and what the pilot said")
	print("a part: a lab flight, ", ev.size(), " events")

func give(l: Dictionary, raw := "") -> void:
	var h := HTTPRequest.new()
	add_child(h)
	h.request("http://127.0.0.1:%s/_tests" % port, [], HTTPClient.METHOD_PUT, raw if raw != "" else JSON.stringify(l))
	await h.request_completed
	h.queue_free()

func asked() -> Array: return (await server()).log.filter(func(e): return e[1].begins_with("/api/v1/tests"))

## The test list comes from the server, only with the lab's key and after a yes.
func lists() -> void:
	var built: Dictionary = DB.tables.tests
	var l := {"format": 1, "rev": 7, "needs": "0.1", "tests": DB.all("tests").slice(0, 2)}
	var key := Courier.lab
	var came := [0]
	Courier.me.tests_came.connect(func(): came[0] += 1)
	Courier.lab = {}
	Courier.ask_tests()
	await now()
	Courier.lab = key
	Game.settings.agreed = 0
	await now()
	check((await asked()).is_empty(), "no list without the key or without a yes")
	Game.settings.agreed = Courier.TERMS
	await now()
	check((await asked()) == [["GET", "/api/v1/tests?have=%d" % Checklist.REV]] and came[0] == 1 and not Courier.wish and not Checklist.adopt(), "there is none yet")
	await now()
	check((await asked()).size() == 1, "asked once")
	await give(l)
	for code in [500, 404]:
		await server("/_fail/%d" % code)
		Courier.ask_tests()
		await now()
		check(Checklist.silent and Courier.wish and Checklist.stored == 0, "no answer: %d" % code)
	await now()
	check(not Checklist.silent and not Courier.wish and Checklist.stored == 7 and DB.tables.tests == built, "the next try brings it, nothing changes yet")
	check(Checklist.adopt() and DB.all("tests").size() == 2, "and then it is used")
	Courier.ask_tests()
	await now()
	check((await asked())[-1][1].ends_with("have=7") and not Checklist.silent, "nothing newer")
	for raw in ["no list", "{}", JSON.stringify(l.merged({"rev": 9, "tests": [7]}, true))]:
		await give({}, raw)
		Courier.ask_tests()
		await now()
		check(Checklist.refused != "" and not Checklist.adopt() and Checklist.rev == 7, "a bad list: " + raw.left(20))
	await give(l.merged({"rev": 10}, true))
	# a flight that waits is not held up, and the lab on the screen takes the list over
	Game.settings.test_list = true
	Game.goto("lab")
	await wait(1.0)
	await now()
	check(Checklist.rev == 10 and Checklist.refused == "" and Game.screen.test != null, "the open lab has it: %d" % Checklist.rev)
	await give(l.merged({"rev": 11}, true))
	UiModal.ask(Game.screen.stage, "A QUESTION", "", [["YES", Callable()]])
	Courier.ask_tests()
	await now()
	check(Checklist.rev == 10 and Checklist.stored == 11, "not while something is asked")
	Game.goto("lab")
	await wait(1.0)
	await give(l.merged({"rev": 12}, true))
	UiAsk.open(Game.screen.stage, "A QUESTION", "", "", Callable(), true)
	await wait(0.2)
	Courier.ask_tests()
	await now()
	check(Checklist.rev == 11 and Checklist.stored == 12, "nor while something is typed")
	Game.goto("title")
	await wait(0.3)
	Game.goto("lab")
	check(Checklist.rev == 12, "but with the next visit")
	BlackBox.last = Tape.new(BlackBox.DIR, BlackBox.KEEP)
	BlackBox.rate({"fun": 3})
	await server("/_fail/500")
	Courier.ask_tests()
	for i in 2: await now()
	check(BlackBox.files().is_empty(), "flights go on being sent")
	DirAccess.remove_absolute(Checklist.LIST)
