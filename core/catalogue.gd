class_name Catalogue
## Every part there is, whoever owns it: how special it is, where it is sold, and where in the story it belongs.
const RANKS := ["", "ODD", "FOUND", "LEGEND"]
static func rank(w: Dictionary) -> int: return 3 if w.get("legend", false) else (2 if w.get("unique", false) or w.has("only_at") else (1 if w.has("odd") else 0))

## Everything there is of one kind of part, the plain and cheap ones first.
static func parts(kind: String) -> Array:
	var all := (DB.all("weapons") + DB.all("gear")).filter(func(w): return w.slot == kind)
	all.sort_custom(func(a, b): return [rank(a), int(a.get("tier", 1)), int(a.get("price", 0))] < [rank(b), int(b.get("tier", 1)), int(b.get("price", 0))])
	return all

## A station sells what is within its tech level. Finds are never sold, some parts only at certain stations.
static func sold_at(w: Dictionary, station: Dictionary) -> bool:
	if w.get("unique", false) or w.get("legend", false) or float(w.get("tier", 1)) > float(station.tech): return false
	return not w.has("only_at") or station.id in w.only_at

## The first region of the story where every port sells things as good as this: 0 = Earth.
static func stage(w: Dictionary) -> int:
	for i in Region.ORDER.size():
		if DB.all("stations").all(func(l): return l.region != Region.ORDER[i] or l.has("system") or float(l.tech) >= float(w.get("tier", 1))): return i
	return Region.ORDER.size() - 1
