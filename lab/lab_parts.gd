class_name UiLabParts
extends Control
## The lab's shelf for one slot: every part there is, sorted by what it does, and the one in focus fires next to the one on the ship. Left and right change the level.
signal said(text: String)
const VIEW_W := 760.0
var slot := ""
var list: UiList
var view: UiPartView

static func put(parent: Node, r: Rect2, sl: String) -> UiLabParts:
	var o := UiLabParts.new()
	o.slot = sl
	o.position = r.position
	o.size = r.size
	o.mouse_filter = MOUSE_FILTER_IGNORE
	parent.add_child(o)
	o._build()
	return o

func _build() -> void:
	var it = Game.p.loadout[slot]
	if it != null and Loadout.max_level(it.id) > 1: Dev.rules.now.level = int(it.lvl)         # like against like
	view = UiPartView.put(self, Rect2(size.x - VIEW_W, 0, VIEW_W, size.y - 10.0))
	list = UiList.make(self, Rect2(0, 0, size.x - VIEW_W - 16.0, size.y))
	if not Loadout.needed(slot): _row("", "EMPTY", {"icon": "cross", "sub": "Nothing in this place."})
	var all := Catalogue.parts(Loadout.kind(slot))
	for g in UiGist.GROUPS:
		var some := all.filter(func(w): return UiGist.group(w) == g[0])
		if some.is_empty(): continue
		list.heading(g[1], Ui.GOLD, g[2])
		for w in some: _row(w.id, str(w.name).to_upper(), {"accent": Ui.col_of(w)})
	list.done()
	for b in list.rows: b.on_side = _level
	_mark()
	list.grab(_fitted())

func _fitted() -> String: return Game.p.loadout[slot].id if Game.p.loadout[slot] != null else ""

func _row(id: String, text: String, o: Dictionary) -> void:
	list.row(id, UiBtn.make(text, _take.bind(id), {"h": 80.0, "snd": "ui_equip", "on_focus": _see.bind(id)}.merged(o)))

## The part as it would be on the ship, or as it is.
func _part(id: String): return Game.p.loadout[slot] if id == _fitted() else Dev.part(id)

func _mark() -> void:
	for i in list.rows.size():
		var id: String = list.keys[i]
		var b: UiBtn = list.rows[i]
		b.on = id == _fitted()
		b.icon = "check" if b.on else ("cross" if id == "" else DB.part(id).slot)
		if id != "":
			b.sub = UiGist.words(_part(id))
			b.right = UiGist.number(_part(id))
			b.right_sub = UiGist.stage(DB.part(id))[0] + (", level %d" % int(_part(id).lvl) if Loadout.max_level(id) > 1 else "")
		b.queue_redraw()

func _see(id: String) -> void:
	view.show_part(_part(id) if id != "" else null, slot, "On your ship" if id == _fitted() else "Try it")
	said.emit(DB.part(id).desc if id != "" else "An empty slot. Aerodynamic, cheap, and useless.")

func _take(id: String) -> void:
	Dev.put(slot, id)
	Dev.remember()
	_mark()
	_see(id)
	said.emit("%s: on your ship." % (DB.part(id).name if id != "" else "Nothing"))

func _level(d: int) -> void:
	var id: String = list.keys[maxi(list.focused(), 0)]
	var from := int(_part(id).lvl) if id != "" else 0
	var to := clampi(from + d, 1, Loadout.max_level(id)) if id != "" else 0
	if to == from:
		Sfx.play("ui_deny")
		return
	Sfx.play("ui_move")
	if id == _fitted(): Dev.set_level(slot, to)
	Dev.rules.now.level = to
	Dev.remember()
	_mark()
	_see(id)
