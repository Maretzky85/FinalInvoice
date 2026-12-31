class_name UiCoach
extends Control
## One tip at a time for a new pilot: a card with Dolores and a marker on the thing she means. Never blocks anything, takes no input.
## A tip goes away when its reason is gone, or for good once its page was left. State: Game.p.flags.tips {id: true}. No tips after LAST missions.
const LAST := 12
var id := ""
var text := ""
var mark: Control
var at_top := true        ## on the dock
var side := false          ## card on the left: the bar, where the guest is on the right
var t := 0.0

## Shops open one at a time in the first flights, so that nobody has to learn everything at once.
static func open_now(k: String) -> bool:
	var n := int(Game.p.stats.missions)
	if n >= 5 or Game.year() > 0 or k in Game.p.flags.get("dock_lit", []): return true         # what was open once stays open
	match k:
		"jobs": return n >= 1
		"extras", "paint": return open_now("hangar")
		"news": return n >= 2
		"market": return n >= 2 or Game.cargo_used() > 0
		"hangar": return n >= 3 or Game.p.ships.size() > 1 or Game.ship_stock().any(func(s): return not s.id in Game.p.ships and int(s.price) <= int(Game.p.credits))
		"bar": return n >= 4
	return true

static func opens(k: String) -> String:
	var left: int = {"jobs": 1, "market": 2, "news": 2, "hangar": 3, "extras": 3, "paint": 3, "bar": 4}.get(k, 0) - int(Game.p.stats.missions)
	return "after your next flight" if left <= 1 else "in %d flights" % left

static func seen(q: String) -> bool: return Game.p.flags.get("tips", {}).get(q, false)

static func done(q: String) -> void:
	if q == "" or seen(q): return
	if not Game.p.flags.has("tips"): Game.p.flags.tips = {}
	Game.p.flags.tips[q] = true

## What the next level of the main gun costs, if she would tell this pilot to buy it now. 0 = she would not.
static func gun_advice() -> int:
	if not rookie() or Dev.on() or Game.settings.get("dolores", "explains") != "explains": return 0
	var gun = Game.p.loadout.front
	var up: int = Game.upgrade_cost(gun.id, int(gun.lvl)) if gun != null and int(gun.lvl) < 3 else 0
	return up if up <= int(Game.p.credits) else 0

static func rookie() -> bool: return int(Game.p.stats.missions) < LAST

## What to say on a page of the port: [id, text, control to point at] or [].
static func for_page(page: UiPage) -> Array:
	if not rookie() or Dev.on() or Game.settings.get("dolores", "explains") != "explains": return []
	var gun = Game.p.loadout.front
	var up := gun_advice()
	var can_up := up > 0
	var o := []
	match page.id:
		"dock":
			if can_up: o.append(["gun%d" % int(gun.lvl), "You have %s and a very small gun. The WORKSHOP makes it bigger for %s. Do that before you fly." % [Ui.cr(int(Game.p.credits)), Ui.cr(up)], page.spots.outfit])
			if page.plate.get("title") != "NO MORE WARS": o.append(["story", "This is the next story job. It is the best way to earn at the start. Everything else in this port is optional.", page.plate])
			if int(Game.p.stats.missions) > 0: o.append(["jobs", "Need money? This office has extra jobs, a new list every day. Look at the skulls before you sign.", page.spots.jobs])
		"jobs": o.append(["skulls", "The skulls show the danger. Take one or two for now. Three or more is for pilots with better guns, or worse luck.", page.list])
		"outfit":
			if can_up: o.append(["up%d" % int(gun.lvl), "This is your main gun. Press %s to upgrade it for %s. Until you fly with it, you can give it back for the same money." % [Pad.glyph("alt"), Ui.cr(up)], page.slots.get("front")])
			var room: bool = Game.has_slot("front2") and Game.p.loadout.front2 == null
			o.append(["colours", ("There is room for a second main gun here. The shop sells some, there is no hurry.\n" if room else "") + "Two kinds of guns: ENERGY eats blue shields, KINETIC breaks steel plates and reloads. In the end you want one of each.", page.slots.get("front2")])
			o.append(["rear", "This one shoots backwards. Remember it when somebody comes from behind.", page.slots.get("rear")])
		"hangar": o.append(["ships", "Ships. Too dear for now, dear. Each one has a trick of its own, so have a look and save up.", null])
		"market": o.append(["market", "Optional. Buy what is cheap here and sell it where it is dear. You can win this war without a single noodle.", null])
		"news": o.append(["companies", "This company owns the port and pays for some of the jobs. Work for it and it likes you: cheaper parts, better tips. You can ignore it for now.", page.company])
		"bar": o.append(["bar", "Optional too. Everybody here talks to you once a day. Some know secrets, some have work, one is a goose.", null])
	for q in o: if not seen(q[0]): return q
	return []

func _init() -> void:
	mouse_filter = MOUSE_FILTER_IGNORE
	z_index = 20

func show_tip(q: Array) -> void:
	var fresh: bool = not q.is_empty() and q[0] != id
	id = q[0] if not q.is_empty() else ""
	text = q[1] if not q.is_empty() else ""
	mark = q[2] if not q.is_empty() else null
	visible = id != ""
	if fresh: t = 0.0
	queue_redraw()

func _process(dt: float) -> void:
	if not visible: return
	t += dt
	queue_redraw()

func _draw() -> void:
	if id == "": return
	var k := ease(clampf(t * 3.0, 0.0, 1.0), 0.4)
	var w := 980.0
	# on the keeper's place on the dock, on the strip on other pages: a tip never covers anything that can be pressed
	var card := Rect2(40, size.y - 60 - 250, 616, 238) if at_top else Rect2(40, size.y - 60 - 146, size.x - 80, 134)
	if side: card = Rect2(44, 124, w, 144)
	card.position.y += (1.0 - k) * 40.0
	if is_instance_valid(mark) and mark.is_visible_in_tree():
		var spot := Rect2(Vector2.ZERO, mark.size)
		if mark.get("house") is Rect2: spot = Rect2(mark.house.position, mark.house.size + Vector2(0, 80))      # a building is larger than its walls
		var r := Rect2(mark.global_position - global_position + spot.position * mark.scale, spot.size * mark.scale).grow(4.0 + 5.0 * sin(t * 5.0))
		var c := PackedVector2Array([r.position, r.position + Vector2(r.size.x, 0), r.end, r.position + Vector2(0, r.size.y), r.position, r.position + Vector2(r.size.x, 0)])
		draw_polyline(c, Color(Ui.INK, 0.8 * k), 12.0)
		Ui.neon(self, c, Color(Ui.GOLD, k), 5.0, 1.0)
		var tip := Vector2(r.get_center().x, r.position.y - 14.0 - 10.0 * absf(sin(t * 4.0)))
		if not mark.has_meta("framed") and tip.y > (card.end.y + 40.0 if side else 180.0):
			for q in [[1.3, Ui.INK], [1.0, Ui.GOLD]]: draw_colored_polygon(PackedVector2Array([tip + Vector2(0, 6) * (q[0] - 1.0) * 4.0, tip + Vector2(-26, -34) * q[0], tip + Vector2(26, -34) * q[0]]), Color(q[1], k))
	Ui.panel(self, card, Ui.GOLD, {"fill": Ui.INK})
	Portraits.draw(self, "handler", Rect2(card.position + Vector2(14, 12), Vector2(116, 116)), t, t < text.length() / 30.0)
	Ui.text(self, card.position + Vector2(150, 10), "DOLORES EXPLAINS", 24, Ui.GOLD, {"title": true})
	Ui.para(self, card.position + Vector2(150, 40), text, card.size.x - 180.0, 27 if at_top else 28, Ui.TEXT)
