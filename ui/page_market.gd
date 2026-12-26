extends UiPage
## Trading. Rows of goods with buy/sell cells; the right panel remembers prices of every station you have seen.
const COLS := [["buy", 1, "1"], ["buy", 5, "5"], ["buy", 999, "MAX"], ["sell", 1, "1"], ["sell", 5, "5"], ["sell", 999, "ALL"]]
const CX := [664.0, 742.0, 820.0, 936.0, 1014.0, 1092.0]
var goods := []
var cells := []
var rows: UiPanel
var info: UiPanel
var row := 0
var col := 0
var rh := 70.0
var top := 62.0

func open() -> void:
	goods = Game.goods_here()
	for g in Game.p.cargo:                                   # things in the hold that nobody buys here
		if not goods.any(func(x): return x.id == g): goods.append(DB.item("goods", g))
	rows = UiPanel.make(self, Rect2(0, 10, 1196, size.y - 16), Ui.GREEN, _draw_rows, {"skew": 6.0})
	info = UiPanel.make(self, Rect2(1218, 10, size.x - 1218, size.y - 16), Ui.GREEN, _draw_info)
	rh = minf(70.0, (size.y - 170.0) / maxf(1.0, goods.size()))
	for i in goods.size():
		var line := []
		for j in 6:
			var b := UiBtn.at(rows, Rect2(CX[j], top + i * rh, 90 if j % 3 == 2 else 76, rh), COLS[j][2], _do.bind(i, j), {"center": true, "font_size": 30, "snd": "", "skew": 5.0, "accent": Ui.RED if j < 3 else Ui.GREEN, "on_focus": _focus.bind(i, j)})
			line.append(b)
		cells.append(line)
	for i in goods.size():
		for j in 6:
			var b: Control = cells[i][j]
			b.focus_neighbor_top = b.get_path_to(cells[posmod(i - 1, goods.size())][j])
			b.focus_neighbor_bottom = b.get_path_to(cells[(i + 1) % goods.size()][j])
			b.focus_neighbor_left = b.get_path_to(cells[i][posmod(j - 1, 6)])
			b.focus_neighbor_right = b.get_path_to(cells[i][(j + 1) % 6])
	refresh()
	base.prompts([["move", "Good and amount"], ["ui_accept", "Trade"], ["tabs", "Switch page"], ["ui_cancel", "Dock"]])

func grab() -> void:
	if not cells.is_empty(): Ui.grab(cells[mini(row, cells.size() - 1)][col])

func _here(g: Dictionary) -> int: return Game.price(g.id) if g.prices.has(Game.p.loc) else 0

func _amount(i: int, j: int) -> int:
	var g: Dictionary = goods[i]
	var pr := _here(g)
	if pr <= 0: return 0
	if COLS[j][0] == "sell": return mini(COLS[j][1], int(Game.p.cargo.get(g.id, 0)))
	return Trade.affordable(g.id, mini(COLS[j][1], Game.cargo_max() - Game.cargo_used()))

func refresh() -> void:
	for i in cells.size():
		for j in 6:
			cells[i][j].dull = _amount(i, j) <= 0
			cells[i][j].queue_redraw()
	rows.queue_redraw()
	info.queue_redraw()

func _focus(i: int, j: int) -> void:
	row = i
	col = j
	rows.queue_redraw()
	info.queue_redraw()

func _do(i: int, j: int) -> void:
	var g: Dictionary = goods[i]
	if COLS[j][0] == "buy":
		var money := int(Game.p.credits)
		var n := Game.buy_good(g.id, COLS[j][1])
		Sfx.play("ui_buy" if n > 0 else "ui_deny")
		if n > 0:
			_paid(g.id, n, money - int(Game.p.credits))
			if g.get("illegal", false): base.say("You didn't get that from me. I don't know what that is. I don't know what anything is.")
	else:
		var paid := int(round(_cost(g.id)))
		var money := int(Game.p.credits)
		var n := Game.sell_good(g.id, COLS[j][1])
		Sfx.play("ui_sell" if n > 0 else "ui_deny")
		if n > 0:
			var gain := int(Game.p.credits) - money - paid * n
			if paid > 0 and gain != 0:
				base.toast("%s PROFIT" % Ui.cr(gain) if gain > 0 else "%s LOSS" % Ui.cr(gain), Ui.GREEN if gain > 0 else Ui.RED)
				if gain > 0: Sfx.play("coin")
			if not Game.p.cargo.has(g.id): _costs().erase(g.id)
	refresh()          # the margin is known only now

# average price paid, kept in the profile so the player sees his margin
func _costs() -> Dictionary:
	if not Game.p.flags.has("paid"): Game.p.flags.paid = {}
	return Game.p.flags.paid

func _cost(id: String) -> float: return float(_costs().get(id, 0.0)) if Game.p.cargo.has(id) else 0.0

func _paid(id: String, n: int, total: int) -> void:
	var have := int(Game.p.cargo.get(id, 0))
	var before := have - n
	var old := float(_costs().get(id, 0.0)) if before > 0 else 0.0
	_costs()[id] = (old * before + float(total)) / maxf(1.0, have)

func _draw_rows(c: Control) -> void:
	for h in [["GOODS", 40.0], ["HOLD", 372.0], ["PRICE", 452.0], ["ELSEWHERE", 548.0]]:
		Ui.text(c, Vector2(h[1], 18), h[0], 26, Ui.GOLD, {"title": true, "w": 110.0})
	for q in [["BUY", CX[0], Ui.RED], ["SELL", CX[3], Ui.GREEN]]:            # one solid bar over each half
		c.draw_rect(Rect2(q[1] + 4, 18, 236, 38), q[2])
		Ui.text(c, Vector2(q[1] + 4, 21), q[0], 28, Ui.INK, {"title": true, "w": 236.0, "al": 1})
	for i in goods.size():
		var g: Dictionary = goods[i]
		var y := top + i * rh
		var mid := y + rh * 0.5
		if i == row: c.draw_rect(Rect2(18, y + 2, 640, rh - 6), Color(Ui.GREEN, 0.14))
		c.draw_line(Vector2(24, y + rh - 1), Vector2(658, y + rh - 1), Color(Ui.GREEN, 0.15), 2.0)
		Ui.icon(c, "crate", Vector2(46, mid - 2), 14, Color(g.color))
		var nw := Ui.text(c, Vector2(72, mid - 18), g.name, 27, Ui.TEXT, {"w": 288.0 if not g.get("illegal", false) else 254.0})
		if g.get("illegal", false): Ui.icon(c, "skull", Vector2(72 + nw + 20, mid - 1), 12, Ui.RED)
		var n := int(Game.p.cargo.get(g.id, 0))
		Ui.text(c, Vector2(372, mid - 20), str(n) if n > 0 else "-", 32, Ui.TEXT if n > 0 else Color("6a6a95"), {"title": true, "w": 56.0, "al": 1})
		var pr := _here(g)
		var av := UiEcon.average(g.id)
		if pr <= 0:
			Ui.text(c, Vector2(452, mid - 16), "no buyer", 24, Color("8a8ab0"))
			continue
		var k := float(pr) / av if av > 0 else 1.0
		Ui.text(c, Vector2(446, mid - 20), str(pr), 32, Ui.GREEN if k < 0.9 else (Ui.ORANGE if k > 1.1 else Ui.TEXT), {"title": true, "w": 80.0, "al": 1})
		if av > 0:
			Ui.text(c, Vector2(548, mid - 17), str(av), 27, Ui.DIM)
			if absf(k - 1.0) > 0.1: Ui.icon(c, "down" if k < 1.0 else "up", Vector2(626, mid - 2), 12, Ui.GREEN if k < 1.0 else Ui.ORANGE)
		else: Ui.text(c, Vector2(548, mid - 17), "?", 27, Color("6a6a95"))
	var y := c.size.y - 62.0
	Ui.text(c, Vector2(40, y), "HOLD", 28, Ui.GOLD, {"title": true})
	Ui.bar(c, Rect2(130, y + 8, 420, 20), float(Game.cargo_used()) / maxf(1.0, Game.cargo_max()), Ui.GREEN)
	Ui.text(c, Vector2(574, y), "%d / %d" % [Game.cargo_used(), Game.cargo_max()], 28, Ui.TEXT)
	Ui.text(c, Vector2(720, y + 1), ("%s keeps %d%% of your sales." % [str(DB.item("corps", Corps.owner()).name).capitalize(), int(round(Trade.cut() * 100.0))]) if Trade.cut() > 0.004 else "%s waives its cut for you." % str(DB.item("corps", Corps.owner()).name).capitalize(), 25, Ui.DIM, {"w": 440.0})

func _draw_info(c: Control) -> void:
	if goods.is_empty(): return
	var g: Dictionary = goods[mini(row, goods.size() - 1)]
	var w := c.size.x
	Ui.text(c, Vector2(34, 18), str(g.name).to_upper(), 42, Color(g.color), {"title": true, "w": w - 74.0})
	var y := 76.0 + Ui.para(c, Vector2(36, 76), g.desc, w - 80.0, 26)
	if g.get("illegal", false):
		Ui.text(c, Vector2(36, y + 2), "ILLEGAL. Pirates and patrols can smell it.", 25, Ui.RED, {"w": w - 80.0})
		y += 34.0
	for e in Trade.news():
		if not g.id in e.goods: continue
		var k := Ui.ORANGE if float(e.mul) > 1.0 else Ui.GREEN
		Ui.icon(c, "up" if float(e.mul) > 1.0 else "down", Vector2(48, y + 20), 12, k)
		y += Ui.para(c, Vector2(72, y + 4), "%s: %s%d%% %s, %d more day%s." % [str(e.head).capitalize(), "+" if float(e.mul) > 1.0 else "", int(round((float(e.mul) - 1.0) * 100.0)), "on " + str(DB.item("regions", e.region).name).capitalize() if e.has("region") else "everywhere", e.left, "" if e.left == 1 else "s"], w - 116.0, 25, k) + 8.0
	y += 14.0
	Ui.text(c, Vector2(36, y), "BOOK PRICE", 27, Ui.GOLD, {"title": true})
	Ui.text(c, Vector2(330, y - 2), str(int(g.base)), 29, Ui.TEXT, {"title": true, "w": 80.0, "al": 2})
	y += 44.0
	Ui.text(c, Vector2(36, y), "PRICES YOU REMEMBER", 27, Ui.GOLD, {"title": true})
	y += 40.0
	var here := _here(g)
	var mem := UiEcon.known(g.id)
	if mem.is_empty():
		y += Ui.para(c, Vector2(36, y), "None yet. Fly somewhere and write it on your hand.", w - 80.0, 25, Ui.DIM)
	for k in mem.slice(0, 7):
		if y > c.size.y - 150.0: break
		var d := k[1] - here as int
		Ui.text(c, Vector2(36, y), str(DB.item("locations", k[0]).name).capitalize(), 25, Ui.TEXT, {"w": 290.0})
		Ui.text(c, Vector2(330, y - 2), str(k[1]), 29, Ui.TEXT, {"title": true, "w": 80.0, "al": 2})
		if here > 0: Ui.text(c, Vector2(430, y), "%s%d%%" % ["+" if d > 0 else "", int(100.0 * d / here)], 25, Ui.GREEN if d > 0 else Ui.RED, {"w": 110.0, "al": 2})
		y += 38.0
	var n := _amount(row, col)
	var yy := c.size.y - 108.0
	c.draw_line(Vector2(34, yy - 10), Vector2(w - 44, yy - 10), Color(Ui.GREEN, 0.3), 2.0)
	if here <= 0: Ui.text(c, Vector2(36, yy), "Nobody here wants this.", 27, Ui.DIM)
	elif COLS[col][0] == "buy":
		if n > 0:
			Ui.text(c, Vector2(36, yy), "BUY %d" % n, 36, Ui.TEXT, {"title": true, "w": w - 300.0})
			Ui.price_tag(c, w - 44, yy + 2, -Trade.buy_cost(g.id, n))
		else: Ui.text(c, Vector2(36, yy), "The hold is full." if Game.cargo_used() >= Game.cargo_max() else "You cannot afford one.", 28, Ui.RED)
		if n > 0 and not mem.is_empty() and mem[0][1] > here:
			var more := int(mem[0][1] * n * (1.0 - Trade.STEP * n * 0.5) * (1.0 - Trade.cut(mem[0][0]))) - Trade.buy_cost(g.id, n)
			if more > 0: Ui.text(c, Vector2(36, yy + 48), "About %s profit at %s" % [Ui.cr(more), str(DB.item("locations", mem[0][0]).name).capitalize()], 25, Ui.GREEN, {"w": w - 80.0})
			else: Ui.text(c, Vector2(36, yy + 48), "Big orders move the price. Buy less.", 25, Ui.ORANGE, {"w": w - 80.0})
	elif n > 0:
		Ui.text(c, Vector2(36, yy), "SELL %d" % n, 36, Ui.TEXT, {"title": true, "w": w - 300.0})
		Ui.price_tag(c, w - 44, yy + 2, Trade.sell_value(g.id, n))
		var paid := _cost(g.id)
		if paid > 0.0: Ui.text(c, Vector2(36, yy + 48), "Paid %d each: %s %s" % [int(paid), Ui.cr(int(Trade.sell_value(g.id, n) - paid * n)), "profit" if Trade.sell_value(g.id, n) > paid * n else "loss"], 25, Ui.GREEN if Trade.sell_value(g.id, n) > paid * n else Ui.RED, {"w": w - 80.0})
	else: Ui.text(c, Vector2(36, yy), "You have none of it.", 27, Ui.DIM)
