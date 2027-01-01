class_name UiVerdict
## What is asked after the flights of a test (core/checklist.gd), and what comes next. Everything can be answered without typing: Maro tests on the Steam Deck.
const WHICH := [["THE FIRST", 0, Ui.CYAN], ["THE SECOND", 1, Ui.CYAN], ["NO DIFFERENCE", -1, Ui.GOLD], ["FLY BOTH AGAIN", -2, Ui.PURPLE]]          ## old or new numbers?
const ANSWERS := [["NO, KEEP IT", "right", Ui.GREEN], ["YES, CHANGE IT", "work", Ui.ORANGE], ["NOT SURE, FLY AGAIN", "again", Ui.CYAN]]

static func _last(def: Dictionary) -> bool: return int(def.test.flight) + 1 >= int(def.test.of)

## After the last flight: then(verdict, words). After the others at once: then("", "").
static func ask(s: UiScreen, def: Dictionary, then: Callable) -> void:
	if not _last(def):
		then.call("", "")
		return
	var t: Dictionary = DB.item("tests", def.test.id)
	if t.has("change"):
		_box(s, "WHICH WAS BETTER?", t.name, WHICH.map(func(q): return [q[0], func(): _words(s, t, func(words: String): then.call("again" if q[1] == -2 else "same" if q[1] == -1 else "new" if Checklist.changed(t, q[1]) else "old", words)), {"accent": q[2]}]))
		return
	_words(s, t, func(words: String): _box(s, "SHOULD I CHANGE %s?" % str(t.get("about", "this")).to_upper(), "You said: %s" % words if words != "" else "", ANSWERS.map(func(q): return [q[0], func(): then.call(q[1], words), {"accent": q[2]}])))

static func _words(s: UiScreen, t: Dictionary, then: Callable) -> void:
	var o: Array = t.picks.map(func(p): return [str(p).to_upper(), then.bind(p)])
	o.append(["SAY IT IN MY OWN WORDS", func(): (func(): UiAsk.open(s.stage, "IN YOUR OWN WORDS", t.ask, "", func(x: String): then.call(x.strip_edges()), true)).call_deferred(), {"accent": Ui.PURPLE}])
	_box(s, str(t.ask).to_upper(), "", o)

## The next flight, the next test, or enough.
static func go_on(s: UiScreen, def: Dictionary, verdict := "") -> void:
	var o := []
	var t: Dictionary = DB.item("tests", def.test.id)
	var i := int(def.test.flight) + 1
	var told := "The %s had %s." % ["second" if Checklist.changed(t, 1) else "first", Trials.words(t.change)] if t.has("change") and verdict in ["old", "new", "same"] else ""
	if _last(def): Checklist.adopt()
	var nx := Checklist.next()
	if not _last(def): o.append(["FLY NUMBER %d OF %d" % [i + 1, int(def.test.of)], func(): s.leave_by(Checklist.begin.bind(t, i)), {"accent": Ui.GREEN, "sub": Checklist.words(t, i), "h": 92.0}])
	elif not nx.is_empty(): o.append(["NEXT: %s" % nx.name, func(): s.leave_by(Checklist.begin.bind(nx)), {"accent": Ui.GREEN, "sub": Checklist.words(nx, 0), "h": 92.0}])
	o.append(["ENOUGH FOR TODAY", func(): s.leave("lab"), {"accent": Ui.GOLD}])
	_box(s, "WRITTEN DOWN", " ".join([told, "Nothing left to fly." if o.size() == 1 else ""]).strip_edges(), o)

## Deferred: the question before is still closing. Back leads to the lab.
static func _box(s: UiScreen, title: String, text: String, options: Array) -> void:
	(func(): UiModal.ask(s.stage, title, text, options, Ui.GOLD, 0, 1100.0).on_cancel = func(): s.leave("lab")).call_deferred()
