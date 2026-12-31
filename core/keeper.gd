class_name Keeper
## The opinion of the shopkeeper of this port (data/keepers). about: "look" at something on the shelf, "buy", "sell", "dear" = cannot pay.
## Says everything once before anything comes again, and never the same line twice in a row.
static var _said := []
static func says(about: String) -> String:
	var lines: Array = DB.item("keepers", DB.item("stations", Game.p.station).keeper.id)[about]
	var fresh := lines.filter(func(s): return not s in _said)
	if fresh.is_empty():
		var last: String = _said[-1]
		_said = _said.filter(func(s): return not s in lines)
		fresh = lines.filter(func(s): return s != last)
	_said.append(fresh.pick_random())
	return _said[-1]
