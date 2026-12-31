class_name Shelf
## What of its stock a port puts out today. Normally everything; with the short shelf (switch in the test lab) a few things, others every day.
const SIZE := 6

static func short() -> bool: return Game.settings.get("short_shelf", false)

## The cheapest and the specialties of the port always lie there, chance picks the rest. Keeps the order.
static func today(all: Array, station: String) -> Array:
	if not short() or all.size() <= SIZE: return all
	var cheap: String = all[0].id
	var rank := func(w): return -1 if w.id == cheap or w.has("only_at") else hash("%s|%s|%d|%d" % [w.id, station, int(Game.p.day), int(Game.p.seed)])
	var a := all.duplicate()
	a.sort_custom(func(x, y): return [rank.call(x), str(x.id)] < [rank.call(y), str(y.id)])
	var out := a.slice(0, SIZE).map(func(w): return w.id)
	return all.filter(func(w): return w.id in out)
