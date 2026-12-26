class_name Rarity
## How good a found part is: 0 white .. 4 orange. Stored as part.rare; colour, strength and scrap value follow from it.
const LEVELS := [
	{"name": "COMMON", "col": Color("e8ecf8"), "power": 1.0, "scrap": 0.3},
	{"name": "UNCOMMON", "col": Color("4dff7a"), "power": 1.0, "scrap": 0.3},      # a clause, nothing else: what every find was before version 17
	{"name": "RARE", "col": Color("4aa8ff"), "power": 1.1, "scrap": 0.35},
	{"name": "EPIC", "col": Color("c86bff"), "power": 1.2, "scrap": 0.4},
	{"name": "LEGENDARY", "col": Color("ff9a2a"), "power": 1.3, "scrap": 0.5}]
## Chances per level without luck and with luck 1.
const PLAIN := [14.0, 48.0, 25.0, 10.0, 3.0]
const LUCKY := [0.0, 34.0, 38.0, 20.0, 8.0]
const STRONGER := ["dmg", "cap", "regen", "power"]

## Is it a find at all? Shop parts have no rarity.
static func has(part) -> bool: return part != null and (part.get("found", false) or DB.part(part.id).get("unique", false))

static func of(part) -> int:
	if part == null: return 0
	var b := DB.part(part.id)
	if b.get("unique", false) or b.get("legend", false): return 4
	return clampi(int(part.get("rare", 1 if part.get("clause", "") != "" else 0)), 0, 4)

static func info(part) -> Dictionary: return LEVELS[of(part)]

## Multiplies the main numbers of a merged part. Boss trophies have their own numbers.
static func strengthen(s: Dictionary, part: Dictionary) -> void:
	if not part.has("rare"): return
	var k: float = LEVELS[clampi(int(part.rare), 0, 4)].power
	if k == 1.0: return
	for f in STRONGER: if s.has(f): s[f] = float(s[f]) * k

static func roll(luck := 0.0) -> int:
	luck += 0.2 * Game.year()
	var w := []
	var sum := 0.0
	for i in 5:
		w.append(lerpf(PLAIN[i], LUCKY[i], clampf(luck, 0.0, 1.0)))
		sum += w[i]
	var x := randf() * sum
	for i in 5:
		x -= w[i]
		if x <= 0.0: return i
	return 1
