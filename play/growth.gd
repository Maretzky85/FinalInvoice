class_name Growth
## Every upgrade of a weapon can be seen. The level only travels along here as a picture: nothing in this file is read by the rules (tools/same.sh).
## Shots: play/shot.gdshader adds one thing per upgrade (hotter core, glow, rim, side sparks, tail, two moons, gold crown). Ship: models/mounts.gd adds one part per upgrade.
const TOP := 7
const STEP := 100            ## the shader reads shape + STEP * upgrades

## Upgrades bought for this weapon: 0 to 6.
static func of(w: Dictionary) -> int: return clampi(int(w.get("look", 1)) - 1, 0, TOP - 1)

static func shape(s: int, up: int) -> int: return s + STEP * up

## Muzzle flash and impact.
static func flash(w: Dictionary) -> float: return 1.0 + 0.07 * of(w)

## A special announces its level: one more ring for each upgrade.
static func herald(m: Mission, w: Dictionary) -> void:
	var c := Color(w.color)
	for i in of(w): m.fx.p(Fx.RING, m.v3(m.player.pos, 0.4), Vector3.ZERO, 0.6, 3.2 + i * 1.5, 0.35 + 0.05 * i, c if i % 2 == 0 else Color.WHITE, i * 0.05)
