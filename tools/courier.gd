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

func _ready() -> void:
	port = OS.get_cmdline_user_args()[0]
	Game.host = self
	Game.settings.erase("send")
	Game.settings.track = "no"
	fb = UiFeedback.new()
	add_child(fb)
	Game.start_new(7, "normal")
	Game.goto("title")
	await wait(0.6)
	Courier.conf = {}
	Game.settings.send = "yes"
	await note("no server")
	check(not fb.busy, "without a server there is no question")
	Courier.conf = {"url": "http://127.0.0.1:%s/api/v1/feedback" % port, "key": "test-key"}
	Game.settings.erase("send")
	await now()
	await note("one")
	check(fb.busy and (await server()).log.is_empty(), "nothing goes out before the answer")
	check("127.0.0.1" in Courier.terms(), "the question names the address")
	check(fb.get_viewport().gui_get_focus_owner().title == "ASK ME NEXT TIME", "a second Enter agrees to nothing")
	await answer(2)
	check(not fb.busy and Game.settings.get("send", "ask") == "ask" and (await server()).log.is_empty(), "later: nothing sent, nothing decided")
	await note("one again")
	await answer(1)
	check(not fb.busy and Game.settings.send == "no", "no is remembered")
	await note("two")
	await now()
	check(not fb.busy and (await server()).log.is_empty(), "no means no")
	Game.settings.send = "ask"
	await note("three")
	await answer(0)
	var st := await server()
	check(st.notes.size() == 1 and st.notes.values()[0].text == "three", "yes sends this note and none of the older ones, has %d" % st.notes.size())
	check(Notebook.all()[-1].state == "sent", "marked as sent")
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
	Game.settings.send = "no"
	Notebook.remove(Notebook.count() - 1)
	await now()
	check((await server()).notes.size() == 1 and Notebook.gone().is_empty(), "deleted here, deleted there, even after a no")
	Game.settings.send = "yes"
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
	print("courier ok" if fails == 0 else "courier FAILED: %d" % fails)
	print("all done")
	get_tree().quit()

## How the game is played: nothing before a yes, no typed words ever, and gone when the player wants it gone.
func recordings() -> void:
	Game.settings.erase("track")
	Game.goto("title")
	await wait(0.8)
	check(fb.busy and get_viewport().gui_get_focus_owner().title == "ASK ME NEXT TIME", "the first start asks, and a hasty Enter agrees to nothing")
	check("127.0.0.1" in Recorder.terms() and "90 days" in Recorder.terms(), "the question says where to and for how long")
	Recorder.note("press", {"what": "early"})
	check(Recorder.me.events.is_empty(), "nothing is recorded before the answer")
	await answer(0)
	check(Game.settings.track == "yes", "yes is remembered")
	Game.goto("base")
	await wait(1.6)
	Game.screen.show_tab("outfit")
	await wait(1.2)
	Game.upgrade("front")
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
	Game.settings.track = "no"
	Recorder.stop(true)
	await now()
	check(Recorder.files().is_empty() and (await server()).parts.is_empty() and not Game.settings.has("wipe"), "deleted here and there")
	Recorder.note("press", {"what": "late"})
	check(Recorder.me.events.is_empty(), "and nothing more is recorded")
