extends UiPage
## Everything that can be turned into money, with its price: junk in one go, the stash, the ship. What was sold can be bought back until takeoff.
var list: UiList
var view: UiPartView

func open() -> void:
	list = UiList.make(self, Rect2(0, 0, 1102, size.y))
	view = UiPartView.put(self, Rect2(1122, 10, size.x - 1122, size.y - 16))
	_fill()

func grab() -> void:
	if list.grab(): return
	view.show_part(null, "", "Nothing to sell. You own what you wear.", "SOLD OUT")
	base.prompts([["tabs", "Switch page"], ["ui_cancel", "Dock"]])

func alt() -> void: Sfx.play("ui_deny")
func sell() -> void: _sell_junk()

func _fill() -> void:
	list.clear()
	var junk := Loadout.junk()
	if not junk.is_empty(): _row("junk", UiBtn.make("SELL ALL JUNK", _sell_junk, _money(_sum(junk), {"icon": "crate", "accent": Ui.GREEN, "sub": "%d part%s. %s does it from anywhere on this page." % [junk.size(), "" if junk.size() == 1 else "s", Pad.glyph("sell")]})), null, "Sell all of it")
	list.heading("IN YOUR STASH", Ui.CYAN, "%s marks junk." % Pad.glyph("alt") if not Game.p.stash.is_empty() else "Nothing. Tidy.")
	for i in Game.p.stash.size(): _stored(i)
	list.heading("ON YOUR SHIP", Ui.GREEN, "All your money back until you fly with it, then %d%%. Finds bring scrap value." % int(Loadout.LATE * 100))
	for sl in Loadout.SLOTS:
		var it = Game.p.loadout[sl]
		if it == null or not (_can_sell(sl) or _can_lower(sl)): continue
		var most: int = Loadout.value(it) if _can_sell(sl) else Loadout.refund(it, int(it.lvl))
		_row("on_" + sl, UiBtn.make(Arms.title(it), _ask.bind(sl), _money(most, {"icon": DB.part(it.id).slot, "accent": UiEcon.part_color(it), "sub": "%s%s. %s" % [str(UiSlots.NAMES[sl]).capitalize(), "" if _can_sell(sl) else ", only its last level", _state(it)]})), it, "Sell")
	var sold: Array = Game.p.get("sold", [])
	if not sold.is_empty(): list.heading("SOLD JUST NOW", Ui.GOLD, "Yours again for the same money, until you fly.")
	for i in sold.size():
		var q: Dictionary = sold[i].part
		_row("back%d" % i, UiBtn.make(Arms.title(q), _again.bind(i), _money(-int(sold[i].paid), {"icon": DB.part(q.id).slot, "accent": UiEcon.part_color(q), "sub": "Level %d" % int(q.lvl), "dull": int(sold[i].paid) > int(Game.p.credits)}, "FREE")), q, "Buy it back")
	list.done()

func _stored(i: int) -> void:
	var s: Dictionary = Game.p.stash[i]
	var junk: bool = s.get("junk", false)
	var o := _money(Loadout.value(s), {"icon": DB.part(s.id).slot, "accent": UiEcon.part_color(s) if not junk else Ui.DIM, "sub": "%s, level %d" % [_state(s), int(s.lvl)], "badge": "JUNK" if junk else "", "on_alt": _mark.bind(i)})
	_row("st%d" % i, UiBtn.make(Arms.title(s), _sell.bind(i), o), s, "Sell" if Loadout.value(s) > 0 else "Throw it away", [["alt", "Not junk" if junk else "Mark as junk"]])

func _row(key: String, b: UiBtn, part, ok: String, more := []) -> void:
	b.focus_entered.connect(func():
		view.show_part(part, "", "Everything you marked. Gone in one go.", "JUNK")
		base.prompts([["ui_accept", ok]] + more + ([["sell", "Sell all junk"]] if not Loadout.junk().is_empty() else []) + [["ui_cancel", "Dock"], ["tabs", "Switch page"]]))
	list.row(key, b)

func _money(n: int, o: Dictionary, none := "NO VALUE") -> Dictionary:
	o.merge({"snd": "", "h": 84.0})
	if n != 0: o.price = n
	else: o.right = none
	return o

func _sum(parts: Array) -> int: return parts.reduce(func(a, q): return a + Loadout.value(q), 0)

func _state(part: Dictionary) -> String:
	if Rarity.has(part): return str(Rarity.info(part).name).capitalize()
	if UiEcon.irreplaceable(part): return "One of a kind"
	return "Used, %d%% back" % int(Loadout.LATE * 100) if Loadout.used(part) else "New, all your money back"

func _can_sell(sl: String) -> bool: return not Loadout.needed(sl)      # nobody flies without these
func _can_lower(sl: String) -> bool: return int(Game.p.loadout[sl].lvl) > Loadout.lowest(Game.p.loadout[sl])

func refresh() -> void:
	var i := list.focused()
	var key: String = list.keys[i] if i >= 0 else ""
	_fill()
	if i < 0: return
	if key.begins_with("on_") and not key in list.keys: key = ""           # the row below moves up
	if not list.grab(key, i): grab()

func _sold() -> void:
	Sfx.play("ui_sell")
	base.say(Keeper.says("sell"))

func _mark(i: int) -> void:
	Sfx.play("ui_equip")
	Loadout.mark_junk(i)

func _sell_junk() -> void:
	var junk := Loadout.junk()
	if junk.is_empty():
		Sfx.play("ui_deny")
		return
	Loadout.sell_parts(junk)
	_sold()

func _again(i: int) -> void:
	Sfx.play("ui_buy" if Loadout.buy_back(i) else "ui_deny")

func _sell(i: int) -> void:
	var s: Dictionary = Game.p.stash[i]
	if not UiEcon.irreplaceable(s):
		Loadout.sell_parts([s])
		_sold()
		return
	var v := Loadout.value(s)
	UiModal.ask(base.stage, "PART WITH IT?", "%s was found, not bought. No shop sells another one. %s" % [Arms.title(s), "They offer %s for scrap." % Ui.cr(v) if v > 0 else "They offer nothing. It has sentimental value."],
		[["KEEP IT", Callable()], ["SELL FOR SCRAP" if v > 0 else "THROW IT AWAY", func():
			Loadout.sell_parts([s])
			_sold(), {"accent": Ui.RED, "price": v} if v > 0 else {"accent": Ui.RED}]], Ui.GOLD)

## A fitted part: all of it, or only the last level.
func _ask(sl: String) -> void:
	var it: Dictionary = Game.p.loadout[sl]
	var lv := int(it.lvl)
	var o := [["KEEP IT", Callable()]]
	if _can_lower(sl): o.append(["ONLY LEVEL %d" % lv, func(): if Loadout.downgrade(sl): _sold(), {"accent": Ui.ORANGE, "price": Loadout.refund(it, lv), "sub": "It stays on your ship, at level %d." % (lv - 1)}])
	if _can_sell(sl): o.append(["ALL OF IT", _sell_fitted.bind(sl), {"accent": Ui.GREEN, "price": Loadout.value(it), "sub": "The slot will be empty."} if Loadout.value(it) > 0 else {"accent": Ui.RED, "sub": "It is worth nothing. The slot will be empty."}])
	var why := "This one was found. No shop sells another." if UiEcon.irreplaceable(it) else ("You flew with it: %d%% of what you paid." % int(Loadout.LATE * 100) if Loadout.used(it) else "Not flown yet: you get back all you paid.")
	UiModal.ask(base.stage, "SELL IT?", "%s. %s" % [Arms.title(it), why], o, Ui.GREEN)

func _sell_fitted(sl: String) -> void:
	if not Loadout.unequip(sl): return
	Loadout.sell_parts([Game.p.stash[-1]])
	_sold()
