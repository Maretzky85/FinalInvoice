extends UiPage
## Tinkering: slots on the left, choices in the middle, what it does on the right.
const NAMES := {"front": "MAIN GUN 1", "front2": "MAIN GUN 2", "missile": "MISSILES", "rear": "REAR GUN", "left": "LEFT SIDEKICK", "right": "RIGHT SIDEKICK", "special": "SPECIAL", "shield": "SHIELD", "generator": "GENERATOR", "stash": "YOUR STASH"}
const SWEET := ["Good choice. Terrible for everyone else.", "Sold. The previous owner won't be needing it.", "Keep the receipt. Bring back whatever is left of you.", "That one hums. It is not supposed to hum.", "An excellent way to spend money you'd otherwise leave to family."]
const REFUND := ["100% refund. Our lawyer quit.", "Full refund. I hate this policy.", "Every credit back. Do not tell anyone. Everyone knows."]
static var slot := "front"
var slots := {}
var list: UiList
var info: UiPanel
var cand = null          ## part shown on the right: {id, lvl} or null
var note := ""
var preview: WeaponPreview
var other: WeaponPreview     ## the fitted part, while two cards are compared
var duel := false            ## two cards are shown
var home := 0                ## which of the possible slots a stored part is compared with
var in_list := false
var aim := ""             ## slot that the part on the right would go into

func open() -> void:
	if not Game.has_slot(slot): slot = "shield" if Game.has_slot("shield") else "generator"
	var h := size.y
	var all: Array = Game.SLOTS + ["stash"]
	var sh := (h - 6.0) / all.size()
	for i in all.size():
		var sl: String = all[i]
		var b := UiBtn.at(self, Rect2(0, i * sh, 440, sh), "", _enter, {"on_alt": _quick, "on_focus": _slot_focus.bind(sl)})
		b.painter = _draw_slot.bind(sl)
		slots[sl] = b
	Ui.chain(slots.values())
	list = UiList.make(self, Rect2(452, 0, 650, h))
	info = UiPanel.make(self, Rect2(1122, 10, size.x - 1122, h - 16), Ui.CYAN, _draw_info)
	preview = _make_preview()
	other = _make_preview()
	_fill()

func _make_preview() -> WeaponPreview:
	var v := WeaponPreview.new()
	v.hide()
	info.add_child(v)
	return v

## Shows a part firing in this place of the panel; nothing for null, shields and generators.
func _place(v: WeaponPreview, r: Rect2, part) -> void:
	v.visible = part != null and DB.part(part.id).has("kind")
	v.custom_minimum_size = r.size
	v.position = r.position
	v.size = r.size
	if v.visible: v.show_part(part)
	else: v.stop()

func grab() -> void: Ui.grab(slots[slot])

func _at_level(it: Dictionary, l: int) -> Dictionary:
	var q := it.duplicate()
	q.lvl = l
	return q

# ---------- left ----------
func _draw_slot(c: UiBtn, heat: float, ink: Color, sl: String) -> void:
	var hot := heat > 0.5
	var it = Game.p.loadout.get(sl)
	var cur: bool = in_list and sl == slot
	var ac := UiEcon.part_color(it) if it != null else Color("6a6a95")
	var cy := c.size.y * 0.5 - 2.0
	var spare: int = Game.p.stash.filter(func(q): return Game.fits(q.id, sl)).size() if sl != "stash" and Game.has_slot(sl) else 0
	Ui.icon(c, sl if sl != "stash" else "crate", Vector2(46, cy), 21, ac if not hot else Ui.TEXT)
	Ui.text(c, Vector2(86, cy - 28), NAMES[sl], 17, ink if hot else Ui.DIM)
	if not Game.has_slot(sl): Ui.text(c, Vector2(86, cy - 11), "WELDED SHUT", 27, ink if hot else Color("6a6a95"), {"title": true})
	elif sl == "stash":
		var n: int = Game.p.stash.size()
		Ui.text(c, Vector2(86, cy - 11), "EMPTY" if n == 0 else "%d PART%s" % [n, "" if n == 1 else "S"], 27, ink if hot else (Ui.CYAN if n > 0 else Color("8a8ab0")), {"title": true})
	elif it == null: Ui.text(c, Vector2(86, cy - 11), "EMPTY", 27, ink if hot else Color("8a8ab0"), {"title": true})
	else:
		Ui.text(c, Vector2(86, cy - 11), Arms.title(it), 26, ink if hot else Ui.TEXT, {"title": true, "w": 320.0 if spare == 0 else 246.0})
		Ui.level_pips(c, Vector2(88, cy + 19), int(it.lvl), Game.max_level(it.id), ac if not hot else Ui.TEXT, 9.0)
		if int(it.lvl) < Game.max_level(it.id) and Game.upgrade_cost(it.id, int(it.lvl)) <= int(Game.p.credits):
			Ui.icon(c, "up", Vector2(c.size.x - 44, cy + 8), 12, Ui.GREEN if not hot else Ui.INK)
		if UiEcon.irreplaceable(it): Ui.icon(c, "star", Vector2(104 + Game.max_level(it.id) * 17, cy + 23), 8, Ui.GOLD if not hot else Ui.INK)
	if not Arms.open_mods(it).is_empty(): Ui.text(c, Vector2(c.size.x - 230, cy - 29), "FREE MOD: %s" % Pad.glyph("ui_accept") if hot else "FREE MOD", 20, Ui.GOLD if not hot else Ui.INK, {"title": true, "w": 190.0, "al": 2})
	if spare > 0:                                   # stored parts that fit here
		Ui.icon(c, "crate", Vector2(c.size.x - 98, cy + 8), 11, Ui.CYAN if not hot else Ui.INK)
		Ui.text(c, Vector2(c.size.x - 82, cy - 7), str(spare), 24, Ui.CYAN if not hot else Ui.INK, {"title": true})
	if cur: Ui.icon(c, "arrow", Vector2(c.size.x - 36, cy - 8), 16, Ui.GOLD)

func _slot_focus(sl: String) -> void:
	in_list = false
	if sl != slot:
		slot = sl
		_fill()
	var it = Game.p.loadout.get(sl)
	_show(it, "" if it != null else ("Spare parts and cargo. Everything here is yours." if sl == "stash" else "Nothing fitted."))
	_prompts()

func _enter() -> void:
	var open_mods := Arms.open_mods(Game.p.loadout.get(slot))
	if not open_mods.is_empty():
		_pick_mod(open_mods[0])
		return
	_browse()

func _browse() -> void:
	if not list.grab(): base.say("Nothing in there. I checked twice, hoping." if slot == "stash" else "That slot is welded shut. Buy a ship with more holes.")

func _quick() -> void:
	var it = Game.p.loadout.get(slot)
	if it == null or int(it.lvl) >= Game.max_level(it.id): Sfx.play("ui_deny")
	else: _upgrade()

func back() -> bool:
	if list.focused() < 0: return false
	Sfx.play("ui_back")
	Ui.grab(slots[slot])
	return true

func alt() -> void: Sfx.play("ui_deny")

func _prompts(ok := "", x := "") -> void:
	if not in_list:
		var it = Game.p.loadout.get(slot)
		var a := [["move", "Slot"], ["ui_accept", "Browse" if Arms.open_mods(it).is_empty() else "Pick a free modification"]]
		if it != null and int(it.lvl) < Game.max_level(it.id): a.append(["alt", "Upgrade, %s" % Ui.cr(Game.upgrade_cost(it.id, int(it.lvl)))])
		base.prompts(a + _sell_prompt() + [["tabs", "Switch page"], ["ui_cancel", "Dock"]])
	else:
		var a := [["ui_accept", ok]]
		if x != "": a.append(["alt", x])
		base.prompts(a + _sell_prompt() + [["ui_cancel", "Back to slots"], ["tabs", "Switch page"]])

# ---------- middle ----------
func _fill() -> void:
	var it = Game.p.loadout.get(slot)
	list.clear()
	if not Game.has_slot(slot): return
	var opt := func(key: String, title: String, cb: Callable, o: Dictionary, c, n: String, ok: String, x := ""):
		var b := UiBtn.make(title, cb, o)
		b.focus_entered.connect(func():
			in_list = true
			home = 0
			_show(c, n)
			_prompts(ok, x)
			slots[slot].queue_redraw())
		list.row(key, b)
	if slot == "stash":
		_fill_stash(opt)
		_link()
		return
	if it != null:
		var p := DB.part(it.id)
		var lv := int(it.lvl)
		list.heading("FITTED: " + Arms.title(it).to_upper(), UiEcon.part_color(it))
		if lv < Game.max_level(it.id):
			var c := Game.upgrade_cost(it.id, lv)
			opt.call("up", "UPGRADE TO LEVEL %d" % (lv + 1), _upgrade, {"icon": "up", "accent": Ui.GREEN, "price": -c, "dull": c > int(Game.p.credits), "snd": "", "h": 70.0}, _at_level(it, lv + 1), "Level %d" % (lv + 1), "Upgrade")
		if slot == "missile":
			var on := Rack.auto()
			opt.call("auto", "AUTOFIRE", _auto_missile, {"icon": "missile", "accent": Ui.CYAN, "sub": "Fires with your guns, when it will hit." if on else "You fire it yourself with %s." % Pad.glyph("missile"), "right": "ON" if on else "OFF", "right_col": Ui.GREEN if on else Ui.DIM, "snd": "ui_equip", "h": 76.0}, it, "Missiles", "Switch")
		for t in Arms.TIERS:
			var ms := Arms.mods_for(it.id, t)
			if ms.is_empty(): continue
			var got: String = it.get("mods", {}).get(str(t), "")
			if lv < t:
				if t == Arms.TIERS.filter(func(q): return q > lv)[0]: list.heading("NEXT MODIFICATION AT LEVEL %d" % t, Ui.DIM)
				continue
			opt.call("mod%d" % t, DB.item("mods", got).name if got != "" else "CHOOSE A MODIFICATION", _pick_mod.bind(t), {"icon": "star", "accent": Ui.GOLD if got == "" else Ui.CYAN, "sub": DB.item("mods", got).desc if got != "" else "Free extra for this gun. Change it whenever you like.", "right": "LEVEL %d" % t, "snd": "", "h": 76.0}, it, "Modification", "Choose")
		if not slot in ["front", "shield", "generator"] and UiEcon.irreplaceable(it):
			opt.call("off", "PUT IT IN THE STASH", _stow, {"icon": "cross", "accent": Ui.RED, "snd": "", "h": 70.0}, null, "It stays yours. Nobody else would understand it.", "Take off")
	_sell_rows(opt, it)
	var stash := []
	for i in Game.p.stash.size():
		if Game.fits(Game.p.stash[i].id, slot): stash.append(i)
	if not stash.is_empty():
		list.heading("YOUR STASH", Ui.CYAN, "Already paid for.")
		for i in stash: _stash_row(opt, i)
	list.heading("BUY NEW", Ui.GOLD, Corps.discount_note() if Corps.discount_note() != "" else "100% refund on anything bought. Our lawyer quit.")
	var had := false
	for w in Game.stock(slot):
		had = true
		var dear := Game.part_price(w.id) > int(Game.p.credits)
		var b_o := {"icon": slot, "accent": Ui.col_of(w), "price": -Game.part_price(w.id), "dull": dear, "h": 84.0, "snd": "", "sub": UiEcon.traits({"id": w.id, "lvl": 1}) if w.has("kind") else _gear_line(w), "badge": ""}
		var x := ""
		if it != null and it.id != w.id and not UiEcon.irreplaceable(it):
			var net := Game.part_price(w.id) - Game.value(it)
			b_o.on_alt = _trade.bind(str(w.id))
			x = "Trade in the old one, you %s %s" % ["pay" if net >= 0 else "get", Ui.cr(net)]
			if dear and net <= int(Game.p.credits): b_o.right_sub = "trade-in: %s" % Ui.num(net)
		if dear and not b_o.has("right_sub"): b_o.right_sub = "%s short" % Ui.num(Game.part_price(w.id) - int(Game.p.credits))
		if it != null and it.id == w.id: b_o.right_sub = "same as fitted"
		opt.call("buy" + str(w.id), w.name, _buy.bind(str(w.id)), b_o, {"id": w.id, "lvl": 1}, "New, level 1", "Buy and fit", x)
	if not had: list.heading("Nothing for this slot here.", Ui.DIM)
	_link()

## What can be given back, right under the fitted part: nobody scrolls past the whole shop to find it.
func _sell_rows(opt: Callable, it) -> void:
	if not _can_sell_level(it) and not _can_sell_whole(it): return
	list.heading("SELL", Ui.GREEN, "All your money back. Quick key: %s" % Pad.glyph("sell"))
	if _can_sell_level(it):
		var lv := int(it.lvl)
		opt.call("down", "SELL LEVEL %d" % lv, _downgrade, {"icon": "down", "accent": Ui.ORANGE, "price": Game.upgrade_cost(it.id, lv - 1), "snd": "", "h": 70.0}, _at_level(it, lv - 1), "Back to level %d" % (lv - 1), "Sell this level")
	if _can_sell_whole(it): opt.call("off", "SELL " + str(DB.part(it.id).name).to_upper(), _sell_fitted, {"icon": slot, "accent": Ui.GREEN, "price": Game.value(it), "snd": "", "h": 70.0, "on_alt": _stow}, null, "Sold for everything you paid.", "Sell", "Put in stash")

func _can_sell_level(it) -> bool: return it != null and int(it.lvl) > int(it.get("lvl0", 1))
func _can_sell_whole(it) -> bool: return it != null and not slot in ["front", "shield", "generator"] and not UiEcon.irreplaceable(it)

## The sell key, the opposite of the upgrade key: one level back, and at level 1 the part itself, after a question.
func sell() -> void:
	var it = Game.p.loadout.get(slot)
	if _can_sell_level(it): _downgrade()
	elif _can_sell_whole(it):
		UiModal.ask(base.stage, "SELL IT?", "%s. You get back all you paid." % Arms.title(it), [["KEEP IT", Callable()], ["SELL IT", _sell_fitted, {"accent": Ui.GREEN, "price": Game.value(it)}]], Ui.GREEN)
	else:
		Sfx.play("ui_deny")
		if it != null: base.say("Nothing to sell here. You need that to fly, dear." if slot in ["front", "shield", "generator"] else "That one was found, not bought. Put it in the stash first.")

func _sell_prompt() -> Array:
	var it = Game.p.loadout.get(slot)
	if _can_sell_level(it): return [["sell", "Sell level %d, %s" % [int(it.lvl), Ui.cr(Game.upgrade_cost(it.id, int(it.lvl) - 1))]]]
	return [["sell", "Sell, %s" % Ui.cr(Game.value(it))]] if _can_sell_whole(it) else []

func _link() -> void:
	list.done()
	for b in list.rows: b.focus_neighbor_left = b.get_path_to(slots[slot])
	slots[slot].focus_neighbor_right = slots[slot].get_path_to(slots[slot] if list.rows.is_empty() else list.rows[0])

func _gear_line(w: Dictionary) -> String:
	var s := Arms.stats(w.id, 1)
	return "%s capacity, %s/s" % [Ui.dec(float(s.cap)), Ui.dec(float(s.regen))] if w.slot == "shield" else "%s power, %s battery" % [Ui.dec(float(s.power)), Ui.dec(float(s.store))]

func refresh() -> void:
	var i := list.focused()
	var key: String = list.keys[i] if i >= 0 else ""
	_fill()
	for sl in slots: slots[sl].queue_redraw()
	if i < 0: _slot_focus(slot)
	elif key in ["off", "down"] and not key in list.keys: Ui.grab(slots[slot])       # sold: a second Enter must not buy something
	elif not list.grab(key, i): Ui.grab(slots[slot])
	info.queue_redraw()

func _flash(sl := slot) -> void:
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

func _did(ok: bool, snd: String, lines: Array) -> void:
	Sfx.play(snd if ok else "ui_deny")
	if ok:
		_flash()
		if not lines.is_empty(): base.say(lines.pick_random())

func _auto_missile() -> void:
	Game.p.flags["auto_missile"] = not Rack.auto()
	Game.save()
	refresh()

func _upgrade() -> void:
	var ok := Game.upgrade(slot)
	_did(ok, "ui_buy", SWEET if randf() < 0.4 else [])
	if ok and int(Game.p.loadout.get(slot).lvl) in Arms.open_mods(Game.p.loadout.get(slot)): _pick_mod(int(Game.p.loadout.get(slot).lvl), true)
	if not ok: base.say("Come back with money. Or with someone who has money.")

## earned = the level was just reached: "not now" is preselected, so that somebody hammering the upgrade button picks nothing by accident.
func _pick_mod(t: int, earned := false) -> void:
	var it: Dictionary = Game.p.loadout.get(slot)
	var o := []
	for q in Arms.mods_for(it.id, t): o.append([q.name, func(): _did(Game.set_mod(slot, t, q.id), "ui_equip", ["Voids the warranty. There was no warranty."]), {"sub": q.desc, "accent": Ui.GOLD if it.get("mods", {}).get(str(t), "") == q.id else Ui.CYAN, "h": 88.0}])
	o.append(["NOT NOW", Callable() if earned or in_list else _browse])
	UiModal.ask(base.stage, "LEVEL %d: FREE MODIFICATION" % t, "Choose one extra for your %s. It costs nothing, and you can change it in any port." % Arms.title(it), o, Ui.GOLD, o.size() - 1 if earned else 0)

func _downgrade() -> void: _did(Game.downgrade(slot), "ui_sell", REFUND if randf() < 0.5 else [])
func _buy(id: String) -> void: _did(Game.buy_part(id, slot), "ui_buy", SWEET)
func _fit(i: int) -> void:
	var part: Dictionary = Game.p.stash[i]
	var homes := Game.homes(part) if slot == "stash" else [slot]
	if homes.is_empty():
		_did(false, "", [])
		base.say("This ship has no slot for that. Buy a ship with more holes.")
	elif homes.size() == 1 or Game.p.loadout[homes[0]] == null: _fit_to(part, homes[0])
	else:                                           # two slots, both taken: ask which one
		var o := homes.map(func(sl): return [NAMES[sl], _fit_to.bind(part, sl), {"sub": "Replaces %s" % Arms.title(Game.p.loadout[sl])}])
		o.append(["NOT NOW", Callable()])
		UiModal.ask(base.stage, "FIT IT WHERE?", "%s fits in two places. The old part goes into your stash." % Arms.title(part), o, Ui.CYAN, maxi(0, homes.find(aim)))

func _fit_to(part: Dictionary, sl: String) -> void:
	var ok := Game.equip_from_stash(Game.p.stash.find(part), sl)
	_did(ok, "ui_equip", [])
	if ok and sl != slot:
		_flash(sl)
		base.say("Fitted: %s." % NAMES[sl].to_lower())
func _stow() -> void: _did(Game.unequip(slot), "ui_equip", [])
func _sell_stash(i: int) -> void:
	var s: Dictionary = Game.p.stash[i]
	if not UiEcon.irreplaceable(s):
		Game.sell_stash(i)
		_did(true, "ui_sell", REFUND)
		return
	var v := Game.value(s)
	UiModal.ask(base.stage, "PART WITH IT?", "%s was found, not bought. No shop sells another one. %s" % [Arms.title(s), "They offer %s for scrap." % Ui.cr(v) if v > 0 else "They offer nothing. It has sentimental value."],
		[["KEEP IT", Callable()], ["SELL FOR SCRAP" if v > 0 else "THROW IT AWAY", func():
			var k: int = Game.p.stash.find(s)
			if k >= 0: Game.sell_stash(k)
			_did(k >= 0, "ui_sell", ["I'll put it with the other things people regret selling."]), {"accent": Ui.RED, "price": v} if v > 0 else {"accent": Ui.RED}]], Ui.GOLD)

func _sell_fitted() -> void:
	if Game.unequip(slot): _sell_stash(Game.p.stash.size() - 1)

## Sells the fitted part and buys the new one in one move.
func _trade(id: String) -> void:
	_did(Game.trade_in(id, slot), "ui_buy", ["Old one in, new one out. Like marriage, but with a refund."] + SWEET)

## One stored part as a row; Enter fits it, alt sells it.
func _stash_row(opt: Callable, i: int) -> void:
	var s: Dictionary = Game.p.stash[i]
	var homes := Game.homes(s)
	var ok := not homes.is_empty()
	opt.call("st%s%d" % [Arms.key(s), int(s.lvl)], Arms.title(s), _fit.bind(i), {"icon": DB.part(s.id).slot, "accent": UiEcon.part_color(s), "pips": Vector2i(int(s.lvl), Game.max_level(s.id)), "right": "FIT" if ok else "NO SLOT", "dull": not ok, "right_sub": UiEcon.sale_text(s), "h": 84.0, "snd": "", "on_alt": _sell_stash.bind(i)}, s, "From your stash" if ok else "This ship has no slot for it.", "Fit", ("Sell, %s" % Ui.cr(Game.value(s))) if Game.value(s) > 0 else "Throw it away")
	if slot == "stash" and homes.size() > 1:
		var b: UiBtn = list.rows[-1]
		b.on_side = _side.bind(s)
		b.focus_entered.connect(_stash_prompts.bind(s))

## Right on a stored part that fits two slots: compare it with the other one. Left goes back to the slots.
func _side(d: int, part: Dictionary) -> void:
	if d < 0:
		back()
		return
	home += 1
	Sfx.play("ui_move")
	_show(part, note)
	_stash_prompts(part)

func _stash_prompts(part: Dictionary) -> void:
	var homes := Game.homes(part)
	var a := [["ui_accept", "Fit"], ["alt", "Sell, %s" % Ui.cr(Game.value(part)) if Game.value(part) > 0 else "Throw it away"]]
	if homes.size() > 1: a.append(["ui_right", "Compare with %s" % str(NAMES[homes[(home + 1) % homes.size()]]).to_lower()])
	base.prompts(a + [["ui_cancel", "Back to slots"], ["tabs", "Switch page"]])

## Everything that is stored, whatever slot it fits, and a reminder of the cargo.
func _fill_stash(opt: Callable) -> void:
	list.heading("YOUR STASH", Ui.CYAN, "Already paid for.")
	for i in Game.p.stash.size(): _stash_row(opt, i)
	if Game.p.stash.is_empty(): list.heading("Empty. Not even dust.", Ui.DIM)
	list.heading("CARGO", Ui.GOLD, "You trade it at the market." if not Game.p.cargo.is_empty() else "None aboard.")
	for g in Game.p.cargo: list.heading("%d x %s" % [int(Game.p.cargo[g]), DB.item("goods", g).name], Ui.DIM)

# ---------- right ----------
func _show(c, n: String) -> void:
	cand = c
	note = n
	aim = slot
	if slot == "stash": aim = "" if Game.homes(c).is_empty() else str(Game.homes(c)[home % Game.homes(c).size()])
	var it = Game.p.loadout.get(aim)
	duel = UiCompare.needed(it, c)
	_place(preview, UiCompare.picture(info.size.x, 1) if duel else Rect2(26, 196, 290, info.size.y - 352), c)
	_place(other, UiCompare.picture(info.size.x, 0), it if duel else null)
	info.edge = UiEcon.part_color(c) if c != null else Ui.DIM
	info.queue_redraw()

func _draw_info(c: Control) -> void:
	var w := c.size.x
	var it = Game.p.loadout.get(aim)
	if cand == null:
		Ui.text(c, Vector2(34, 22), "YOUR STASH" if slot == "stash" else ("NOTHING" if Game.has_slot(slot) else "NO SUCH SLOT"), 52, Ui.DIM, {"title": true})
		Ui.para(c, Vector2(36, 92), "An empty slot. Aerodynamic, cheap, and useless." if note == "Nothing fitted." else note, w - 80.0, 28)
	elif duel: UiCompare.draw(c, w, it, cand, "%s NOW" % NAMES[aim], note.to_upper())
	else:
		var p := DB.part(cand.id)
		Ui.text(c, Vector2(34, 18), Arms.title(cand).to_upper(), 50, c.edge, {"title": true, "w": w - 230.0})
		Ui.level_pips(c, Vector2(w - 170, 42), int(cand.lvl), Game.max_level(cand.id), c.edge, 14.0)
		var ex := UiEcon.extras(cand)
		if ex.is_empty(): Ui.para(c, Vector2(36, 84), p.desc, w - 76.0, 26, Ui.TEXT)
		else:
			var cw := Ui.caption(c, Vector2(34, 82), "%s: %s" % [Rarity.info(cand).name, " + ".join(ex.map(func(x): return x[0]))], 24, c.edge)
			Ui.text(c, Vector2(52 + cw, 86), UiEcon.extras_text(cand), 26, ex[0][2], {"w": w - cw - 90.0})
			var d: String = p.desc
			while Ui.wrap_text(d, w - 76.0, 24).size() > 2 and d.trim_suffix(".").rfind(". ") > 0: d = d.left(d.trim_suffix(".").rfind(". ") + 1)
			Ui.para(c, Vector2(36, 128), d, w - 76.0, 24, Ui.DIM)
		var weapon: bool = p.has("kind")
		var x := 340.0 if weapon else 40.0
		var y := 200.0
		if weapon:
			Ui.para(c, Vector2(x, y - 6), UiEcon.traits(cand), w - x - 36.0, 25, c.edge)
			y += 58.0
		var now := UiEcon.stats(cand)
		var old := UiEcon.stats(it) if it != null else []
		var same: bool = it != null and int(it.lvl) == int(cand.lvl) and Arms.key(it) == Arms.key(cand)
		for i in now.size():
			var v: float = now[i][1]
			var o: float = old[i][1] if i < old.size() else 0.0
			var top := maxf(maxf(v, o) * 1.12, 0.001)
			var up: bool = now[i][2]
			Ui.text(c, Vector2(x, y), now[i][0], 25, Ui.DIM, {"title": true})
			var tw := 0.0
			if not same and absf(v - o) > 0.04:
				var good := (v > o) == up
				tw = Ui.text(c, Vector2(w - 200, y - 2), "%s%s" % ["+" if v > o else "", Ui.dec(v - o)], 27, Ui.GREEN if good else Ui.RED, {"w": 160.0, "al": 2}) + 16.0
			Ui.text(c, Vector2(w - 240 - tw, y - 6), Ui.dec(v), 34, Ui.TEXT, {"title": true, "w": 200.0, "al": 2})
			Ui.bar(c, Rect2(x + 2, y + 36, w - x - 48.0, 16), v / top, c.edge, o / top if not same else -1.0, up)
			y += 72.0
		Ui.para(c, Vector2(x, y + 2), UiEcon.rule(cand), w - x - 36.0, 25, Ui.TEXT)
	_draw_budget(c, Vector2(34, c.size.y - 142), w - 70.0)

func _draw_budget(c: Control, at: Vector2, w: float) -> void:
	var a := UiEcon.budget()
	var b := UiEcon.budget({aim: cand}) if Game.SLOTS.has(aim) and Game.has_slot(aim) else a
	c.draw_line(at + Vector2(0, -8), at + Vector2(w, -8), Color(Ui.CYAN, 0.35), 2.0)
	var over: bool = b.draw > b.power * 1.005
	Ui.icon(c, "energy", at + Vector2(14, 19), 17, Ui.ORANGE if over else Ui.CYAN)
	Ui.text(c, at + Vector2(40, 0), "ENERGY", 30, Ui.TEXT, {"title": true})
	Ui.text(c, at + Vector2(160, 4), "guns use %s of %s" % [Ui.dec(b.draw), Ui.dec(b.power)], 26, Ui.ORANGE if over else Ui.TEXT)
	var dd: float = b.dps - a.dps
	var s := "TOTAL %s DPS" % Ui.num(int(round(b.dps)))
	Ui.text(c, at + Vector2(w - 260, 0), s, 30, Ui.TEXT if absf(dd) < 0.5 else (Ui.GREEN if dd > 0 else Ui.RED), {"title": true, "w": 260.0, "al": 2})
	var top := maxf(maxf(a.power, b.power), maxf(a.draw, b.draw)) * 1.1 + 0.01
	var r := Rect2(at + Vector2(2, 44), Vector2(w - 10, 22))
	Ui.bar(c, r, b.draw / top, Ui.ORANGE if over else Ui.CYAN, a.draw / top, false)
	var px: float = r.position.x + r.size.x * b.power / top
	c.draw_line(Vector2(px + 5, r.position.y - 7), Vector2(px - 1, r.end.y + 7), Ui.INK, 10.0, true)
	c.draw_line(Vector2(px + 5, r.position.y - 6), Vector2(px - 1, r.end.y + 6), Ui.GREEN, 5.0, true)
	var msg := "Enough power to hold the trigger until the war ends."
	if b.power <= 0.0: msg = "No generator. That is a coffin with wings."
	elif over: msg = "Holding the trigger, guns fire at %d%%. Get a generator or smaller dreams." % int(100.0 * b.power / b.draw)
	Ui.text(c, at + Vector2(0, 80), msg, 25, Ui.ORANGE if over else Ui.DIM, {"w": w})
