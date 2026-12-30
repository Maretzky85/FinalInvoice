class_name LabFit
## Does the ship of the lab fit the chosen mission? Measured against the typical pilot of that point of the story (Dev.typical), and against how much stronger the enemies get because of the guns (Challenge).
const WEAK := 0.6            ## below this share of what is expected the guns are too weak
const STRONG := 1.25         ## above this they, or shield and hull, are too good
const THIN := 0.5            ## the same for hull and shield

## {} = nothing to compare with: jobs like the endless shift take their strength from the ship itself.
static func of(def: Dictionary) -> Dictionary:
	var war := _war(def)
	if war.is_empty(): return {}
	var mine := Contracts.strength()
	var want := expected(war)
	var c := Challenge.of(def)
	var out := {"war": war, "guns": float(mine.dps) / float(want.dps), "body": float(mine.tough) / float(want.tough), "foe": c}
	out.thin = out.body < THIN
	out.weak = out.guns < WEAK
	out.strong = out.guns > STRONG
	out.thick = out.body > STRONG
	out.fair = not (out.thin or out.thick or out.weak or out.strong)
	return out

## The war whose typical pilot is the measure: itself, or for a side job the middle one of its region.
static func _war(def: Dictionary) -> Dictionary:
	if Challenge.typical(def) > 0.0: return def
	if not def.has("danger") or not Contracts.KINDS.has(def.get("kind", "")): return {}
	return Game.story(def.region)[2]

## Strength of the typical pilot of a war. It never changes while the game runs.
static var _known := {}
static func expected(war: Dictionary) -> Dictionary:
	if not _known.has(war.id):
		var was: Dictionary = Game.p
		Game.p = Dev.typical(war)
		_known[war.id] = Contracts.strength()
		Game.p = was
	return _known[war.id]

## The ship and the parts of the typical pilot; money, place and career stay.
static func make_fair(def: Dictionary) -> void:
	Dev.dress(Dev.typical(_war(def)))
	Dev.call_it_fair()

## Another mission was chosen. A ship that was made fair for the last one is made fair for this one, unless somebody changed it by hand.
static func follow(def: Dictionary) -> void: if Dev.fair() and not def.is_empty() and not _war(def).is_empty(): make_fair(def)

## [[text, colour]]: guns first, then hull and shield.
static func words(f: Dictionary) -> Array:
	if f.is_empty(): return [["This one takes its strength from your ship.", Ui.GREEN], ["Whatever you fly, it fits.", Ui.TEXT]]
	var g := "FIREPOWER  fits this war"
	if f.weak: g = "FIREPOWER  %d%% of what it takes" % int(100.0 * f.guns)
	elif f.strong: g = "FIREPOWER  %sx what it takes%s" % [Ui.dec(f.guns), ": enemies get tougher" if f.foe.get("hp", 1.0) > 1.1 else ""]
	var b := "SHIELD AND HULL  fine"
	if f.thin: b = "SHIELD AND HULL  %d%% of the usual" % int(100.0 * f.body)
	if f.thick: b = "SHIELD AND HULL  %sx the usual" % Ui.dec(f.body)
	return [[g, Ui.GREEN if not (f.weak or f.strong) else Ui.ORANGE], [b, Ui.RED if f.thin else (Ui.ORANGE if f.thick else Ui.GREEN)]]
