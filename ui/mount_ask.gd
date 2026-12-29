class_name UiMountAsk
## "Where does it go?" with your ship seen from above. The part is bolted on where the focus is, before anything is decided.
const PIC := Vector2(560, 560)

## cb(slot) fits it. homes = the possible slots, start = the one preselected.
static func open(parent: Control, part: Dictionary, homes: Array, start: String, cb: Callable) -> void:
	var order := Game.SLOTS.filter(func(sl): return sl in homes)
	var show := {"pic": null}
	var see := func(sl: String): if show.pic: show.pic.aim(sl)
	var o := order.map(func(sl):
		var now = Game.p.loadout[sl]
		return [UiSlots.NAMES[sl], cb.bind(sl), {"sub": "Empty" if now == null else "Now: %s, level %d" % [Arms.title(now), int(now.lvl)], "h": 92.0, "accent": Ui.GREEN if now == null else Ui.CYAN, "on_focus": see.bind(sl)}])
	o.append(["NOT NOW", Callable()])
	var first := maxi(0, order.find(start))
	var w := 820.0
	var aside := PIC.x + 24.0
	var m := UiModal.ask(parent, "WHERE DOES IT GO?", "%s fits in two places. What is there now goes into your stash." % Arms.title(part), o, Ui.CYAN, first, w, aside)
	show.pic = Picture.put(m, Vector2(600 + (parent.size.x + w - aside) * 0.5 + 24.0, (parent.size.y - PIC.y) * 0.5), part)
	show.pic.aim(order[first])

class Picture extends UiPanel:
	var part := {}
	var slot := ""
	var ship: UiModel
	var pods := []

	static func put(parent: Node, at: Vector2, q: Dictionary) -> Picture:
		var v := Picture.new()
		v.part = q
		v.position = at
		v.size = PIC
		v.edge = Ui.CYAN
		v.live = true
		v.mouse_filter = MOUSE_FILTER_IGNORE
		parent.add_child(v)
		v.ship = UiModel.make(v, Rect2(20, 20, PIC.x - 40, PIC.y - 90))
		v.ship.tilt = 72.0
		v.ship.spin = 0.0
		var marks := UiPanel.make(v, Rect2(v.ship.position, v.ship.size), Ui.GOLD, v._marks, {"frame": false, "live": true})
		marks.clip_contents = false
		return v

	func aim(sl: String) -> void:
		slot = sl
		var lo: Dictionary = Game.p.loadout.duplicate()
		lo[sl] = part
		ship.show_model(DB.item("ships", Game.p.ship).model, lo, Paint.current())
		ship.pivot.rotation.y = 0.0
		_pods(lo)

	## The sidekicks fly beside the ship and are no part of its model.
	func _pods(lo: Dictionary) -> void:
		for q in pods: q.queue_free()
		pods.clear()
		for sl in ["left", "right"]:
			if lo.get(sl) == null: continue
			var w := Arms.of(lo[sl])
			var pod := Kit.model(w.get("model", "pods/side_drone"))
			Mounts.dress_pod(pod, w)
			ship.pivot.add_child(pod)
			pod.position = ship.model.transform * Mounts.spots(ship.model, sl, lo)[0]
			pods.append(pod)

	func _marks(c: Control) -> void:
		if slot == "" or ship.model == null: return
		var r := 30.0 + 4.0 * sin(c.t * 6.0)
		var lo: Dictionary = Game.p.loadout.duplicate()
		lo[slot] = part
		for p in Mounts.spots(ship.model, slot, lo):
			var at := ship.cam.unproject_position(ship.model.transform * p)
			c.draw_arc(at, r, 0, TAU, 40, Ui.INK, 10.0, true)
			c.draw_arc(at, r, 0, TAU, 40, Ui.GOLD, 5.0, true)
		Ui.text(c, Vector2(0, c.size.y + 8), UiSlots.NAMES[slot], 34, Ui.GOLD, {"title": true, "w": c.size.x, "al": 1})
