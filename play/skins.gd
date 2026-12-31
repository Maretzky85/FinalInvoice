class_name Skins
## How a shot LOOKS. B.shape stays the behaviour (hit rules), B.skin is only the picture: a number in shot.gdshader, a length and a width factor.
## Yours: cool colours, bright, no outline. Theirs: warm colours, dark outline, white core, about as large as the hit circle.
## A gun or weapon can pick one in its data with "skin": "<name>".
const ID := {
	"orb": 1, "dart": 10,
	"shell": 20, "moon": 21, "star": 22, "bit": 23, "swirl": 24, "stamp": 25, "skull": 26, "button": 27, "bingo": 28, "letter": 29, "checker": 30, "drop": 31, "block": 32, "arrow": 33,
	"chevron": 40, "tracer": 41, "shard": 42, "helix": 43, "boil": 44, "trident": 45, "case": 46, "bubble": 47, "hex": 48, "comet": 49, "burr": 50, "moons": 51, "void": 52, "digits": 53, "rocket": 54, "twin": 55, "pellet": 56, "slug": 57, "staple": 58, "ion": 59,
	"banana": 63, "bowl": 64, "plane": 65, "corn": 66}
## Length and width factors on top of the enemy hit circle.
const FOE := {20: [1.45, 0.95], 21: [1.15, 1.15], 22: [1.25, 1.25], 23: [1.1, 1.1], 24: [1.15, 1.15], 25: [1.25, 1.0], 26: [1.15, 1.15], 27: [1.1, 1.1], 28: [1.15, 1.15], 29: [1.3, 0.95], 30: [1.1, 1.1], 31: [1.7, 0.95], 32: [1.0, 1.25], 33: [1.35, 1.1]}
## Where an enemy comes from decides what it throws: [aimed and fans, rings and spirals, colour of guns without one].
const HOUSE := {
	"earth": ["shell", "orb", "ff4f7b"], "moon": ["arrow", "moon", "ff7a4a"], "mars": ["dart", "star", "ff6a2a"], "ledger": ["arrow", "bit", "ff3aa8"],
	"rift": ["dart", "swirl", "ff5a9a"], "secret": ["arrow", "star", "ff4f7b"], "rival": ["arrow", "orb", "ff4f7b"], "founder": ["bit", "star", "ff4a5a"],
	"lost": ["button", "button", "ff6a8a"], "nofix": ["skull", "skull", "ff5a3a"], "queue": ["stamp", "stamp", "ff4a6a"], "sunset": ["bingo", "bingo", "ff5aa0"],
	"haven": ["letter", "letter", "ff7a5a"], "beta": ["checker", "checker", "ff3af0"]}

const VOICES := ["moon", "mars", "ledger", "rift", "lost", "nofix", "queue", "sunset", "haven", "beta"]

## What an enemy shot DOES, by picture, so that a player can learn it. A gun may override it with "way": "<name>" ("" = plain). Bullets._way and Bullets._sting do the work.
## slug: a third goes through shields | curve: bends | aim: some stop, then dart at you | stamp: stop and go | bounce: off the side edges once | weave: snakes
## glue: slows you down | fork: splits in two | drain: hurts shields more, hull less, eats energy
const WAY := {10: "slug", 20: "slug", 26: "slug", 21: "curve", 24: "curve", 22: "late", 23: "aim", 25: "stamp", 27: "bounce", 28: "weave", 29: "glue", 30: "fork", 33: "drain"}

static func foe(g: Dictionary, who: String) -> int:
	if g.has("skin"): return ID.get(g.skin, 1)
	if g.get("shape", "") == "dart": return 10
	var h: Array = HOUSE.get(who.get_slice("_", 0), ["orb", "orb", ""])
	match g.get("type", ""):
		"rain": return 31
		"wall": return 32
		"ring", "spiral": return ID[h[1]]
	return ID[h[0]]

## What the gun of an enemy sounds like: its region's own (audio/eshot_<region>_small and _big), else the plain one.
static func voice(who: String, big: bool) -> String:
	var w := who.get_slice("_", 0)
	return "eshot_%s%s" % [w + "_" if w in VOICES else "", "big" if big else "small"]

static func foe_col(g: Dictionary, who: String) -> Color:
	if g.has("color"): return Color(g.color)
	var h: Array = HOUSE.get(who.get_slice("_", 0), ["", "", "ff4f7b"])
	return Color(h[2])

## Weapons: skin -> [length / width, width factor, trail, impact]. Flash, trail and impact of each family of guns: play/flair.gd.
const MINE := {
	"chevron": [1.5, 1.7, "", "spark"], "tracer": [7.0, 0.8, "", "chip"], "shard": [1.9, 1.35, "", "shard"], "helix": [6.0, 1.5, "rail", "ring"], "boil": [1.0, 1.35, "", "splash"],
	"trident": [1.5, 1.6, "", "shard"], "case": [1.25, 1.35, "smoke", "splash"], "bubble": [1.0, 1.5, "", "ring"], "hex": [1.0, 1.7, "", "shard"], "comet": [3.6, 1.2, "", "spark"],
	"burr": [1.0, 1.4, "", "splash"], "moons": [1.0, 2.0, "", "ring"], "void": [1.0, 1.25, "", "ring"], "digits": [1.5, 1.6, "", "shard"], "rocket": [2.6, 1.3, "smoke", "splash"], "twin": [2.0, 1.7, "", "chip"],
	"pellet": [1.0, 1.3, "", "chip"], "slug": [1.9, 1.35, "smoke", "splash"], "staple": [1.3, 1.7, "", "chip"], "ion": [1.0, 1.4, "", "ring"],
	"banana": [1.0, 2.0, "", "splash"], "bowl": [1.0, 1.35, "", "chip"], "plane": [1.35, 2.1, "ember", "spark"], "corn": [1.0, 1.7, "", "chip"]}
