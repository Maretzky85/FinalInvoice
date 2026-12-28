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
	await server("/_fail/422")
	Notebook.add("note", "bad", Notebook.place())
	await now()
	var n: int = (await server()).log.size()
	await now()
	check(Notebook.all()[-1].state == "refused" and (await server()).log.size() == n, "refused: not sent again and again")
	print("courier ok" if fails == 0 else "courier FAILED: %d" % fails)
	print("all done")
	get_tree().quit()
