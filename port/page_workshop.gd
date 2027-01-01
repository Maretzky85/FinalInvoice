extends UiPage
## The workshop: the slots of one system on the left, the part in action in the middle, everything about the chosen slot on the right (levels, modifications, your parts, the shelf).
## Nothing is paid before it was seen: the focus only tries things on. Selling has a page of its own (page_sell.gd).
const SLOT_W := 400.0
const VIEW_W := 718.0
const BAR_H := 62.0
const SLOT_H := 97.0
static var slot := "front"
var slots := {}              ## the buttons of the system shown
var systems: UiSystemBar
var list: UiList
var view: UiPartView
var bar: UiLevelBar          ## null when the slot has no levels to choose
var stay := false            ## a level was just given back: do not offer it again at once
var home := 0                ## which of the possible slots a stored part is compared with
var in_list := false

func open() -> void:
	if not Loadout.has_slot(slot): slot = "shield" if Loadout.has_slot("shield") else "generator"
	systems = UiSystemBar.put(self, Rect2(0, 0, SLOT_W, BAR_H), UiSlots.system(slot))
	systems.focus_entered.connect(_systems_focus)
	systems.chosen.connect(_show_system)
	view = UiPartView.put(self, Rect2(SLOT_W + 14, 10, VIEW_W, size.y - 16))
	var x := SLOT_W + VIEW_W + 24.0
	list = UiList.make(self, Rect2(x, 0, size.x - x, size.y))
	_make_slots()
	_fill()

func grab() -> void: Ui.grab(slots[slot])

func _make_slots() -> void:
	for b in slots.values():
		b.hide()
		b.queue_free()             # never free() here: it may be the one being pressed
	slots.clear()
	var ids: Array = UiSlots.SYSTEMS[systems.now][1]
	var h := minf(SLOT_H, (size.y - BAR_H - 6.0) / ids.size())
	for i in ids.size():
		var b := UiBtn.at(self, Rect2(0, BAR_H + 4.0 + i * h, SLOT_W, h), "", _enter, {"on_alt": _quick, "on_focus": _slot_focus.bind(ids[i])})
		b.painter = _draw_slot.bind(ids[i])
		b.set_meta("framed", true)       # an arrow of Dolores would cover the slot above
		slots[ids[i]] = b
	Ui.chain([systems] + slots.values())

## Another group of slots. The focus stays on the choice of systems if it is there.
func _show_system(i: int) -> void:
	var there := systems.has_focus()
	var open_ones: Array = UiSlots.SYSTEMS[i][1].filter(func(sl): return sl == "stash" or Loadout.has_slot(sl))
	slot = open_ones[0] if not open_ones.is_empty() else UiSlots.SYSTEMS[i][1][0]
	stay = false
	in_list = false
	_make_slots()
	_fill()
	if there: _systems_focus()
	else: grab()

func _systems_focus() -> void:
	in_list = false
	_show_slot()
	base.prompts([["ui_right", "Weapons, defense, stash"], ["ui_down", "Slots"], ["tabs", "Switch page"], ["ui_cancel", "Dock"]])

func sell() -> void: systems.turn(1)

# ---------- left ----------
func _draw_slot(c: UiBtn, heat: float, ink: Color, sl: String) -> void:
	var hot := heat > 0.5
	var it = Game.p.loadout.get(sl)
	var ac := UiEcon.part_color(it) if it != null else Color("6a6a95")
	var cy := c.size.y * 0.5 - 2.0
	Ui.icon(c, sl if sl != "stash" else "crate", Vector2(46, cy), 21, ac if not hot else Ui.TEXT)
	Ui.text(c, Vector2(86, cy - 28), UiSlots.NAMES[sl], 17, ink if hot else Ui.DIM)
	if not Loadout.has_slot(sl): Ui.text(c, Vector2(86, cy - 11), "WELDED SHUT", 27, ink if hot else Color("6a6a95"), {"title": true})
	elif sl == "stash":
		var n: int = Game.p.stash.size()
		Ui.text(c, Vector2(86, cy - 11), "EMPTY" if n == 0 else "%d PART%s" % [n, "" if n == 1 else "S"], 27, ink if hot else (Ui.CYAN if n > 0 else Color("8a8ab0")), {"title": true})
	elif it == null: Ui.text(c, Vector2(86, cy - 11), "EMPTY", 27, ink if hot else Color("8a8ab0"), {"title": true})
	else:
		Ui.text(c, Vector2(86, cy - 11), Arms.title(it), 26, ink if hot else Ui.TEXT, {"title": true, "w": c.size.x - 150.0})
		Ui.level_pips(c, Vector2(88, cy + 19), int(it.lvl), Loadout.max_level(it.id), ac if not hot else Ui.TEXT, 9.0)
		if not (in_list and sl == slot) and int(it.lvl) < Loadout.max_level(it.id) and Loadout.upgrade_cost(it.id, int(it.lvl)) <= int(Game.p.credits):
			Ui.icon(c, "up", Vector2(c.size.x - 44, cy + 8), 12, Ui.GREEN if not hot else Ui.INK)
	if in_list and sl == slot: Ui.icon(c, "arrow", Vector2(c.size.x - 36, cy - 8), 16, Ui.GOLD)
	elif not Arms.open_mods(it).is_empty(): Ui.text(c, Vector2(c.size.x - 230, cy - 29), "FREE MOD", 20, Ui.GOLD if not hot else Ui.INK, {"title": true, "w": 190.0, "al": 2})

func _slot_focus(sl: String) -> void:
	in_list = false
	stay = false
	if sl != slot:
		slot = sl
		_fill()
	_show_slot()
	_prompts()

func _show_slot() -> void:
	var it = Game.p.loadout.get(slot)
	_show(it, "" if it != null else ("Spare parts. Everything here is yours." if slot == "stash" else "Nothing fitted."))

func _enter() -> void:
	var open_mods := Arms.open_mods(Game.p.loadout.get(slot))
	if not open_mods.is_empty(): _pick_mod(open_mods[0])
	else: _browse()

func _browse() -> void:
	if list.grab(): return
	if slot == "stash": base.say("Nothing in there. I checked twice, hoping.")
	elif Loadout.has_slot(slot): base.say("Nothing for that slot in this port. Try another one.")
	else: base.say("That slot is welded shut. Buy a ship with more holes.")

func _quick() -> void:
	var it = Game.p.loadout.get(slot)
	if it == null or int(it.lvl) >= Loadout.max_level(it.id): Sfx.play("ui_deny")
	else: _to_level(int(it.lvl) + 1)

func back() -> bool:
	if list.focused() < 0: return false
	Sfx.play("ui_back")
	Ui.grab(slots[slot])
	return true

func alt() -> void: Sfx.play("ui_deny")

func _prompts(ok := "", more := []) -> void:
	var a := []
	if in_list:
		if ok != "": a.append(["ui_accept", ok])
		a += more + [["ui_cancel", "Back to slots"], ["tabs", "Switch page"]]
	else:
		var it = Game.p.loadout.get(slot)
		a = [["move", "Slot"], ["ui_accept", "Choose" if Arms.open_mods(it).is_empty() else "Pick a free modification"]]
		if it != null and int(it.lvl) < Loadout.max_level(it.id): a.append(["alt", "Upgrade, %s" % Ui.cr(Loadout.upgrade_cost(it.id, int(it.lvl)))])
		a += [["sell", "Weapons, defense, stash"], ["tabs", "Switch page"], ["ui_cancel", "Dock"]]
	base.prompts(a)

# ---------- middle ----------
func _fill() -> void:
	var it = Game.p.loadout.get(slot)
	list.clear()
	bar = null
	if slot == "stash": _fill_stash()
	elif Loadout.has_slot(slot):
		if it != null: _fill_fitted(it)
		_fill_yours(it)
		_fill_shelf(it)
	list.done()
	for b in list.rows: b.focus_neighbor_left = b.get_path_to(slots[slot])
	slots[slot].focus_neighbor_right = slots[slot].get_path_to(slots[slot] if list.rows.is_empty() else list.rows[0])

## seen: called when the row gets the focus.
func _row(key: String, b: UiBtn, seen: Callable) -> void:
	b.focus_entered.connect(func():
		in_list = true
		home = 0
		seen.call()
		slots[slot].queue_redraw())
	list.row(key, b)

func _fill_fitted(it: Dictionary) -> void:
	list.heading("FITTED: " + Arms.title(it).to_upper(), UiEcon.part_color(it))
	if Loadout.max_level(it.id) > 1:
		bar = UiLevelBar.of(it, int(it.lvl) if stay else int(it.lvl) + 1, _deal)
		bar.tried.connect(func(_l):
			_see_level()
			if bar.level > int(bar.part.lvl): base.remark("look"))
		_row("levels", bar, _see_level)
	if slot == "missile":
		var on := Rack.auto()
		_row("auto", UiBtn.make("AUTOFIRE", _auto_missile, {"icon": "missile", "accent": Ui.CYAN, "sub": "Fires with your guns, when it will hit." if on else "You fire it yourself with %s." % Pad.glyph("missile"), "right": "ON" if on else "OFF", "right_col": Ui.GREEN if on else Ui.DIM, "snd": "ui_equip", "h": 76.0}), _see.bind(it, "Missiles", "Switch"))
	for t in Arms.TIERS: if not Arms.mods_for(it.id, t).is_empty(): _socket(it, t)
	if not Loadout.needed(slot): _row("off", UiBtn.make("TAKE IT OFF", _stow, {"icon": "cross", "accent": Ui.RED, "sub": "It waits in your stash.", "snd": "", "h": 78.0}), _see.bind(null, "It stays yours.", "Take off"))

## One place for a modification: locked, empty or taken.
func _socket(it: Dictionary, t: int) -> void:
	var got: String = it.get("mods", {}).get(str(t), "")
	var o := {"icon": "star", "h": 78.0, "snd": "", "accent": Ui.CYAN, "right": "ALWAYS ON", "right_col": Ui.GREEN}
	var title := ""
	if int(it.lvl) < t:
		title = "LOCKED"
		o.merge({"sub": "Reach level %d, then choose one for free." % t, "right": "LEVEL %d" % t, "right_col": Ui.DIM, "dull": true}, true)
	elif got == "":
		title = "EMPTY: CHOOSE A MODIFICATION"
		o.merge({"sub": "Free, works all the time, change it whenever you like.", "right": "FREE", "accent": Ui.GOLD}, true)
	else:
		title = DB.item("mods", got).name
		o.sub = DB.item("mods", got).desc
	_row("mod%d" % t, UiBtn.make(title, _pick_mod.bind(t), o), _see.bind(it, "Modification", "" if int(it.lvl) < t else "Choose"))

func _fill_yours(it) -> void:
	var mine := range(Game.p.stash.size()).filter(func(i): return Loadout.fits(Game.p.stash[i].id, slot))
	if mine.is_empty(): return
	list.heading("YOURS", Ui.CYAN, "Already paid for.")
	for i in mine: _stash_row(i)

func _fill_shelf(it) -> void:
	var shelf := Loadout.stock(slot)
	if shelf.is_empty():
		list.heading("This port sells nothing for this slot.", Ui.DIM)
		return
	var note := Companies.discount_note()
	if note == "": note = "Different ones tomorrow." if Shelf.short() else "Try before you pay."
	list.heading("IN THE SHOP", Ui.GOLD, note)
	for w in shelf:
		var price := Loadout.part_price(w.id)
		var left := int(Game.p.credits) - price
		var new := {"id": w.id, "lvl": 1}
		var o := {"icon": slot, "accent": Ui.col_of(w), "price": -price, "dull": left < 0, "h": 84.0, "snd": "", "sub": UiEcon.traits(new) if w.has("kind") else _gear_line(w), "right_sub": "leaves %s" % Ui.num(left) if left >= 0 else "%s short" % Ui.num(-left)}
		if it != null and it.id == w.id: o.sub = "The same as you have now."
		_row("buy" + str(w.id), UiBtn.make(w.name, _buy.bind(str(w.id)), o), func():
			_see(new, "New, level 1", "Buy and fit")
			if left < 0: base.remark("dear")
			else: base.remark("look"))

func _gear_line(w: Dictionary) -> String:
	var s := Arms.stats(w.id, 1)
	return "%s capacity, %s/s" % [Ui.dec(float(s.cap)), Ui.dec(float(s.regen))] if w.slot == "shield" else "%s power, %s battery" % [Ui.dec(float(s.power)), Ui.dec(float(s.store))]

## Everything that is stored, whatever slot it fits.
func _fill_stash() -> void:
	list.heading("YOUR STASH", Ui.CYAN, "Already paid for." if not Game.p.stash.is_empty() else "Empty. Not even dust.")
	for i in Game.p.stash.size(): _stash_row(i)

## One stored part; go fits it. In YOUR STASH right compares it with the other slot it fits.
func _stash_row(i: int) -> void:
	var s: Dictionary = Game.p.stash[i]
	var homes := Loadout.homes(s)
	var ok := not homes.is_empty()
	var b := UiBtn.make(Arms.title(s), _fit.bind(i), {"icon": DB.part(s.id).slot, "accent": UiEcon.part_color(s), "pips": Vector2i(int(s.lvl), Loadout.max_level(s.id)), "right": "FIT" if ok else "NO SLOT", "dull": not ok, "h": 84.0, "snd": ""})
	if slot == "stash" and homes.size() > 1: b.on_side = _side.bind(s)
	_row("st%s%d" % [Arms.key(s), int(s.lvl)], b, _see_stored.bind(s))

func _side(d: int, part: Dictionary) -> void:
	if d < 0:
		back()
		return
	home += 1
	Sfx.play("ui_move")
	_see_stored(part)

# ---------- right ----------
func _show(part, note: String) -> void:
	var into := slot
	if slot == "stash": into = "" if part == null or Loadout.homes(part).is_empty() else str(Loadout.homes(part)[home % Loadout.homes(part).size()])
	view.show_part(part, into, note, "YOUR STASH" if slot == "stash" else ("NOTHING" if Loadout.has_slot(slot) else "NO SUCH SLOT"))

func _see(part, note: String, ok: String) -> void:
	_show(part, note)
	_prompts(ok)

func _see_level() -> void:
	var q: Dictionary = bar.part.duplicate()
	q.lvl = bar.level
	_show(q, "Level %d" % bar.level)
	_prompts("" if not bar.changes() else ("Pay" if bar.level > int(bar.part.lvl) else "Give it back"), [["move", "Try a level"]])

func _see_stored(part: Dictionary) -> void:
	var homes := Loadout.homes(part)
	_show(part, "From your stash" if not homes.is_empty() else "This ship has no slot for it.")
	_prompts("Fit", [["ui_right", "Compare with %s" % str(UiSlots.NAMES[homes[(home + 1) % homes.size()]]).to_lower()]] if slot == "stash" and homes.size() > 1 else [])

func refresh() -> void:
	var i := list.focused()
	var key: String = list.keys[i] if i >= 0 else ""
	_fill()
	for sl in slots: slots[sl].queue_redraw()
	systems.queue_redraw()
	if systems.has_focus(): _show_slot()
	elif i < 0: _slot_focus(slot)
	elif key == "off" and not key in list.keys: Ui.grab(slots[slot])       # a second Enter must not do something else
	elif not list.grab(key, i): Ui.grab(slots[slot])
	view.queue_redraw()

# ---------- deals ----------
func _flash(sl: String) -> void:
	if not slots.has(sl): return
	var b: UiBtn = slots[sl]
	var f := ColorRect.new()
	f.color = Color(1, 1, 1, 0.8)
	f.size = b.size - Vector2(20, 14)
	f.position = Vector2(6, 4)
	f.mouse_filter = Control.MOUSE_FILTER_IGNORE
	b.add_child(f)
	var tw := f.create_tween()
	tw.tween_property(f, "color:a", 0.0, 0.3)
	tw.tween_callback(f.queue_free)

func _did(ok: bool, snd: String, says := "", sl := slot) -> void:
	Sfx.play(snd if ok else "ui_deny")
	if ok: _flash(sl)
	if says != "": base.say(says)

func _deal() -> void:
	if bar.changes(): _to_level(bar.level)
	else: _did(false, "", "That is the level you have." if bar.reach() > int(bar.part.lvl) or int(bar.part.lvl) == bar.top() else Keeper.says("dear"))

func _to_level(l: int) -> void:
	var up := l > int(Game.p.loadout[slot].lvl)
	stay = not up
	if not Loadout.set_level(slot, l):
		_did(false, "", Keeper.says("dear"))
		return
	_did(true, "ui_buy" if up else "ui_sell", Keeper.says("buy" if up else "sell"))
	var open_mods := Arms.open_mods(Game.p.loadout[slot])
	if up and not open_mods.is_empty(): _pick_mod(open_mods[-1], true)

func _auto_missile() -> void:
	Game.p.flags["auto_missile"] = not Rack.auto()
	Game.save()
	refresh()

## earned = the level was just reached: "not now" is preselected, so that somebody hammering the upgrade button picks nothing by accident.
func _pick_mod(t: int, earned := false) -> void:
	var it: Dictionary = Game.p.loadout.get(slot)
	var o := []
	for q in Arms.mods_for(it.id, t): o.append([q.name, func(): _did(Loadout.set_mod(slot, t, q.id), "ui_equip", "Voids the warranty. There was no warranty."), {"sub": q.desc, "accent": Ui.GOLD if it.get("mods", {}).get(str(t), "") == q.id else Ui.CYAN, "h": 88.0}])
	o.append(["NOT NOW", Callable() if earned or in_list else _browse])
	UiModal.ask(base.stage, "LEVEL %d: FREE MODIFICATION" % t, "Choose one extra for your %s. It is free, works all the time, and you can change it in any port." % Arms.title(it), o, Ui.GOLD, o.size() - 1 if earned else 0)

## Buys for this slot; asks when this one is taken and its twin is empty.
func _buy(what: String) -> void:
	var part := {"id": what, "lvl": 1}
	var homes := Loadout.homes(part)
	if Game.p.loadout[slot] != null and homes.size() > 1 and Game.p.loadout[homes[0]] == null: UiMountAsk.open(base.stage, part, homes, homes[0], _buy_for.bind(what))
	else: _buy_for(slot, what)

func _buy_for(sl: String, what: String) -> void:
	var old = Game.p.loadout[sl]
	var ok := Loadout.buy_part(what, sl)
	var says := Keeper.says("buy" if ok else "dear")
	if ok and old != null: says = "Fitted. Your %s is in your stash. The SELL page gives %s for it." % [Arms.title(old), Ui.cr(Loadout.value(old))]
	_did(ok, "ui_buy", says, sl)

func _fit(i: int) -> void:
	var part: Dictionary = Game.p.stash[i]
	var homes := Loadout.homes(part) if slot == "stash" else [slot]
	if homes.size() == 1 or Game.p.loadout[homes[0]] == null: _fit_to(homes[0], part)
	else: UiMountAsk.open(base.stage, part, homes, view.aim, _fit_to.bind(part))

func _fit_to(sl: String, part: Dictionary) -> void:
	var ok := Loadout.equip_from_stash(Game.p.stash.find_custom(func(q): return is_same(q, part)), sl)
	_did(ok, "ui_equip", "Fitted: %s." % UiSlots.NAMES[sl].to_lower() if ok and sl != slot else "", sl)

func _stow() -> void: _did(Loadout.unequip(slot), "ui_equip")
