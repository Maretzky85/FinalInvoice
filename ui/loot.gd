extends UiScreen
## After the invoice: what was found, next to what is fitted. Fit it, sell it or keep it for later.
## args: {"parts": the finds, as they lie in the stash; "to": next screen}
const NAMES := {"front": "MAIN GUN 1", "front2": "MAIN GUN 2", "missile": "MISSILES", "rear": "REAR GUN", "left": "LEFT SIDEKICK", "right": "RIGHT SIDEKICK", "special": "SPECIAL", "shield": "SHIELD", "generator": "GENERATOR"}
const CARDS_W := 1140.0
var parts := []
var fate := {}              ## index -> "FITTED" / "SOLD"
var rows := []
var list: UiList            ## only when there are too many finds for the screen
var done_btn: UiBtn
var panel: UiPanel
var pics := []              ## previews: fitted, found
var sel := 0
var home := 0               ## which of the possible slots is compared
var opened := false

func _init() -> void:
	parts = Game.args.parts
	music = "base"

func backdrop() -> void: UiBackdrop.make(self, "map")

func build() -> void:
	rows.clear()
	pics.clear()
	UiPanel.make(stage, Rect2(0, 0, W, 104), Ui.GOLD, func(c):
		c.draw_rect(Rect2(-600, 0, W + 1200, 98), Color(Ui.INK, 0.88))
		Ui.text(c, Vector2(44, 14), "FELL OFF THE BACK OF A WRECK", 62, Ui.GOLD, {"title": true})
		Ui.text(c, Vector2(W - 400, 18), Ui.num(int(Game.p.credits)), 56, Ui.GOLD, {"title": true, "w": 300.0, "al": 2})
		Ui.icon(c, "coin", Vector2(W - 60, 50), 24, Ui.GOLD), {"frame": false})
	var rh := 104.0
	list = UiList.make(stage, Rect2(40, 116, 650, H - 326)) if parts.size() > 7 else null      # a long shift: scroll
	for i in parts.size():
		var o := {"snd": "", "on_alt": _sell.bind(i), "on_focus": _focus.bind(i), "on_side": _side, "h": rh - 6}
		var b := UiBtn.at(stage, Rect2(50, 130 + i * rh, 620, rh - 6), "", _fit.bind(i), o) if list == null else list.row(str(i), UiBtn.make("", _fit.bind(i), o))
		b.painter = _row.bind(i)
		b.accent = _col(i)
		rows.append(b)
	done_btn = UiBtn.at(stage, Rect2(50, 150 + parts.size() * rh if list == null else H - 200.0, 620, 80), "TO THE DOCK", _go, {"center": true, "accent": Ui.GOLD, "on_focus": _focus_done})
	Ui.chain(rows + [done_btn])
	panel = UiPanel.make(stage, Rect2(710, 126, CARDS_W, 720), Ui.CYAN, _draw_cards, {"frame": false})
	for i in 2:
		var v := WeaponPreview.new()
		v.hide()
		panel.add_child(v)
		pics.append(v)
	Ui.grab.call_deferred(rows[mini(sel, rows.size() - 1)])
	if not opened: _reveal()

## The finds arrive one by one; good ones are heard.
func _reveal() -> void:
	opened = true
	for i in rows.size():
		if list == null: Ui.pop(rows[i], 0.25 + 0.22 * i, Vector2(-240, 0))
		if i > 7: continue
		var tw := create_tween()
		tw.tween_interval(0.25 + 0.22 * i)
		tw.tween_callback(Sfx.play.bind("loot_top" if Rarity.of(parts[i]) >= 3 else ("loot_good" if Rarity.of(parts[i]) == 2 else "crate"), -3.0))
	Ui.pop(panel, 0.2, Vector2(200, 0))

func _col(i: int) -> Color: return UiEcon.part_color(parts[i])

func _row(c: UiBtn, heat: float, ink: Color, i: int) -> void:
	var q: Dictionary = parts[i]
	var gone := fate.has(i)
	var col := _col(i) if not gone else Ui.DIM
	var mid := c.size.y * 0.5 - 3.0
	Ui.icon(c, DB.part(q.id).slot, Vector2(48, mid), 24, col if heat < 0.5 else Ui.INK)
	Ui.text(c, Vector2(92, mid - 36), Arms.title(q).to_upper(), 34, (col if heat < 0.5 else Ui.INK), {"title": true, "w": 370.0})
	Ui.text(c, Vector2(92, mid + 5), "%s, level %d" % [str(Rarity.info(q).name).to_lower().capitalize(), int(q.lvl)], 25, ink)
	Ui.text(c, Vector2(c.size.x - 170, mid - 20), fate.get(i, "NEW"), 32, (Ui.GOLD if not gone else Ui.GREEN) if heat < 0.5 else Ui.INK, {"title": true, "w": 140.0, "al": 2})

func _focus(i: int) -> void:
	sel = i
	home = 0
	_show()

func _focus_done() -> void:
	prompts([["ui_accept", "To the dock, the rest stays in your stash"]])

func _slot() -> String:
	var h := Game.homes(parts[sel])
	return "" if h.is_empty() else str(h[home % h.size()])

func _show() -> void:
	var now = Game.p.loadout.get(_slot())
	if fate.has(sel): now = null
	for i in 2:
		var q = [now, parts[sel]][i]
		var v: WeaponPreview = pics[i]
		var r := UiCompare.picture(CARDS_W, i)
		v.visible = q != null and DB.part(q.id).has("kind")
		v.custom_minimum_size = r.size
		v.position = r.position
		v.size = r.size
		if v.visible: v.show_part(q)
		else: v.stop()
	panel.queue_redraw()
	for b in rows: b.queue_redraw()
	var a := []
	if not fate.has(sel):
		if _slot() != "": a.append(["ui_accept", "Fit it"])
		a.append(["alt", "Sell, %s" % Ui.cr(Game.value(parts[sel])) if Game.value(parts[sel]) > 0 else "Throw it away"])
		var h := Game.homes(parts[sel])
		if h.size() > 1: a.append(["ui_right", "Compare with %s" % str(NAMES[h[(home + 1) % h.size()]]).to_lower()])
	prompts(a + [["ui_cancel", "To the dock"]])

func _draw_cards(c: Control) -> void:
	var sl := _slot()
	var now = Game.p.loadout.get(sl)
	if fate.has(sel): UiCompare.empty(c, CARDS_W, 0, str(fate[sel]), "Done. Next one, please.")
	elif sl == "": UiCompare.empty(c, CARDS_W, 0, "NO SLOT", "This ship has no place for it. Another ship might. It waits in your stash.")
	elif now == null: UiCompare.empty(c, CARDS_W, 0, "%s NOW" % NAMES[sl], "Empty. Anything is better than this.")
	else: UiCompare.one(c, CARDS_W, 0, now, "%s NOW" % NAMES[sl])
	UiCompare.one(c, CARDS_W, 1, parts[sel], "YOU FOUND", now if not fate.has(sel) else null)
	if sl == "" or fate.has(sel): return
	var b := UiEcon.budget({sl: parts[sel]})
	var a := UiEcon.budget()
	var y := UiCompare.card(CARDS_W, 0).end.y + 18.0
	var over: bool = b.draw > b.power * 1.005
	Ui.icon(c, "energy", Vector2(42, y + 20), 17, Ui.ORANGE if over else Ui.CYAN)
	Ui.text(c, Vector2(70, y + 4), "With it, your guns use %s of %s energy.%s" % [Ui.dec(b.draw), Ui.dec(b.power), " Too much: they will fire slower." if over else ""], 27, Ui.ORANGE if over else Ui.TEXT)
	Ui.text(c, Vector2(CARDS_W - 380, y), "TOTAL %s DPS" % Ui.num(int(round(b.dps))), 34, Ui.TEXT if absf(b.dps - a.dps) < 0.5 else (Ui.GREEN if b.dps > a.dps else Ui.RED), {"title": true, "w": 340.0, "al": 2})

func _side(d: int) -> void:
	if fate.has(sel) or Game.homes(parts[sel]).size() < 2: return
	home = posmod(home + d, Game.homes(parts[sel]).size())
	Sfx.play("ui_move")
	_show()

## Two slots, both taken: ask which one, like the outfitter does.
func _fit(i: int) -> void:
	var h := Game.homes(parts[i])
	if fate.has(i) or h.size() < 2 or Game.p.loadout[h[0]] == null:
		_fit_to(i, _slot())
		return
	h = Game.SLOTS.filter(func(sl): return sl in h)      # always in the same order
	var o := h.map(func(sl): return [NAMES[sl], _fit_to.bind(i, sl), {"sub": "Replaces %s, level %d" % [Arms.title(Game.p.loadout[sl]), int(Game.p.loadout[sl].lvl)]}])
	o.append(["NOT NOW", Callable()])
	UiModal.ask(stage, "FIT IT WHERE?", "%s fits in two places. The old part goes into your stash." % Arms.title(parts[i]), o, Ui.CYAN, maxi(0, h.find(_slot())))

func _fit_to(i: int, sl: String) -> void:
	var k := _find(i)
	if fate.has(i) or k < 0 or sl == "" or not Game.equip_from_stash(k, sl):
		Sfx.play("ui_deny")
		return
	for j in fate.keys(): if fate[j] == "FITTED" and _find(j) >= 0: fate.erase(j)      # an earlier find made room again
	Game.save()
	Sfx.play("ui_equip", 2.0)
	_settle(i, "FITTED")

func _sell(i: int) -> void:
	if fate.has(i) or _find(i) < 0:
		Sfx.play("ui_deny")
		return
	if Rarity.of(parts[i]) < 2: _sold(i)
	else: UiModal.ask(stage, "PART WITH IT?", "%s is %s. No shop sells another one." % [Arms.title(parts[i]), str(Rarity.info(parts[i]).name).to_lower()], [["KEEP IT", Callable()], ["SELL FOR SCRAP", _sold.bind(i), {"accent": Ui.RED, "price": Game.value(parts[i])}]], Ui.GOLD)

func _sold(i: int) -> void:
	Game.sell_stash(_find(i))
	Game.save()
	Sfx.play("ui_sell")
	_settle(i, "SOLD")

## Where find i lies in the stash; the very object, since two finds may look the same.
func _find(i: int) -> int:
	for k in Game.p.stash.size(): if is_same(Game.p.stash[k], parts[i]): return k
	return -1

func _settle(i: int, what: String) -> void:
	fate[i] = what
	for q in stage.get_children(): q.queue_redraw()
	for k in range(1, rows.size()):
		var j := (i + k) % rows.size()
		if not fate.has(j):
			Ui.grab(rows[j])
			return
	_show()
	Ui.grab(done_btn)

func _go() -> void: leave(str(Game.args.get("to", "base")))
func refocus() -> void: Ui.grab(rows[sel])
func on_cancel() -> void: _go()
