class_name UiGist
## What a part does in a few plain words and one number, for those who do not know it by name.
const KINDS := {"homing": "seeks its targets", "beam": "beam", "lightning": "lightning", "wave": "wide wave", "mine": "mines", "orbit": "blades around you", "bomb": "bomb"}
const UNITS := {"shield": "shield", "generator": "power", "missile": "damage", "special": "damage"}
const GROUPS := [["energy", "ENERGY", "Good against shields."], ["kinetic", "KINETIC", "Good against armour."], ["explosive", "EXPLOSIVE", "The same on both."], ["ion", "ION", "Eats shields."], ["shop", "IN THE SHOPS", ""], ["found", "FOUND", "Cannot be bought everywhere, or at all."], ["legend", "LEGENDS", "Each breaks a rule."]]

## The group it is listed in: found things apart, guns by damage.
static func group(w: Dictionary) -> String:
	if Catalogue.rank(w) >= 2: return "legend" if Catalogue.rank(w) == 3 else "found"
	return "shop" if w.slot in ["special", "shield", "generator"] else Arms.cls_raw(w)

## Where in the story parts like this belong: [name, colour].
static func stage(w: Dictionary) -> Array:
	var r: Dictionary = DB.item("regions", Region.ORDER[Catalogue.stage(w)])
	return [str(r.name).to_upper().trim_prefix("THE "), Ui.col_of(r)]

static func number(part: Dictionary) -> String:
	var v: float = UiEcon.stats(part)[0][1]
	return "%s %s" % [Ui.dec(v) if v < 100.0 else Ui.num(int(v)), UNITS.get(DB.part(part.id).slot, "dmg/s")]

## Odd guns and legends are known by the rule they break.
static func words(part: Dictionary) -> String:
	var b := DB.part(part.id)
	if b.has("odd") or b.has("quirk"): return b.get("odd", b.get("quirk", ""))
	var s := Arms.of(part)
	if s.slot == "shield": return "recharges %s/s, waits %s s after a hit" % [Ui.dec(float(s.regen)), Ui.dec(float(s.delay))]
	if s.slot == "generator": return "%s battery" % Ui.dec(float(s.store))
	var a := [_way(s)] if s.kind == "bullet" else [KINDS.get(s.kind, s.kind)]
	if s.kind in ["bullet", "wave"] and float(s.get("life", 9.0)) * float(s.get("speed", 30.0)) < 14.0: a.append("short range")
	if s.slot in ["front", "side", "rear"] and s.kind in ["bullet", "homing", "mine"]:
		if float(s.rate) >= 9.0: a.append("very fast")
		elif float(s.rate) <= 1.6: a.append("slow and heavy")
	if s.get("return", false): a.append("comes back")
	if s.has("tug") or s.has("gravity"): a.append("pulls them in")
	if s.has("split"): a.append("splits")
	if s.has("bounce"): a.append("bounces")
	if s.kind in ["bullet", "wave"] and int(s.get("pierce", 0)) > 1: a.append("goes through")
	if float(s.get("splash", 0)) >= 30.0: a.append("whole screen")
	elif float(s.get("splash", 0)) > 0.0: a.append("explodes")
	if s.has("burn"): a.append("burns")
	if s.has("stun"): a.append("stuns")
	if s.get("block", false): a.append("eats bullets")
	return ", ".join(a)

## Where bullets go, by the angles of the shots.
static func _way(s: Dictionary) -> String:
	var turns: Array = s.get("shots", [[0, 0, 1]]).map(func(q): return absf(float(q[1])))
	var back := turns.any(func(q): return q > 100.0)
	if back: return "back" if not turns.any(func(q): return q < 100.0) else ("all around" if turns.size() >= 6 else "front and back")
	var far: float = turns.max()
	if s.slot == "front" and Arms.stats(s.id, 1).get("shots", []).size() >= 5 and far < 60.0: return "shotgun, best up close"
	return "to the sides" if far >= 60.0 else ("wide fan" if far >= 20.0 else ("fan" if far >= 7.0 else "straight ahead"))
