## Sidekick pods (name = weapon id of the "side" slot, about 0.9 wide, nose to -z, float beside the ship)
## and projectile models: missile, rocket, mine, saw, blade, goldblade, hole, moon.
const S := preload("res://models/ships.gd")
const CY := S.CY
const HULL := S.HULL
const HULL2 := S.HULL2
const STEEL := S.STEEL
const GUN := S.GUN

static func build(name: String) -> Node3D:
	var k := Kit.new()
	k.outline = 0.035
	match name:
		"side_drone":     # a small eager ball with one eye and a bow tie
			k.ball(Vector3(0, 0, .05), Vector3(.3, .22, .34), HULL2, 8, 4)
			k.plate([[-.2, .3], [.2, .3], [.24, .02], [-.24, .02]], .12, .24, S.WH, .75)
			k.tube(Vector3(0, .06, -.24), .13, .16, .14, STEEL, "z", 8)
			S.gun(k, Vector3(0, -.08, -.38), .44, .045)
			k.glow = true
			k.ball(Vector3(0, .15, -.2), Vector3(.1, .08, .1), CY, 6, 3)
			k.glow = false
			k.mirror = true
			k.plate([[.26, .22], [.26, -.06], [.48, .1], [.48, .28]], -.04, .04, Color("2a7794"), .9)
			S.dot(k, Vector3(.42, .06, .19), .035)
			k.mirror = false
			S.engine(k, Vector3(0, 0, .38), .13, .16, GUN, STEEL)
			k.tube(Vector3(.12, .32, .2), .012, .012, .2, STEEL, "y", 4)
			S.dot(k, Vector3(.12, .43, .2), .03, Color.WHITE)
		"side_missile":   # a rack of four, one already leaving
			k.box(Vector3(0, 0, .1), Vector3(.62, .24, .62), HULL2, Vector3.ZERO, Vector2(.9, .8))
			k.box(Vector3(0, .15, .14), Vector3(.4, .06, .46), Color("1f8f68"))
			k.mirror = true
			for q in [[.12, .02], [.3, -.03]]:
				k.tube(Vector3(q[0], q[1], -.26), .075, .075, .34, STEEL, "z", 6)
				k.cone(Vector3(q[0], q[1], -.5), .07, .16, Color("b9d8c8"), "z", 6)
			k.box(Vector3(.36, .02, .3), Vector3(.12, .06, .3), GUN, Vector3(0, 0, -20))
			S.path(k, [[.16, -.04], [.16, .34]], .185, .03)
			k.mirror = false
			S.engine(k, Vector3(0, 0, .46), .13, .14, GUN, Color("1f8f68"))
		"side_gatling":   # spinning barrels
			k.box(Vector3(0, 0, .2), Vector3(.42, .34, .5), HULL2)
			k.box(Vector3(0, .19, .2), Vector3(.24, .06, .36), Color("5f86a8"))
			k.tube(Vector3(.3, -.02, .22), .16, .16, .2, GUN, "x", 8)
			k.tube(Vector3(-.28, 0, .2), .1, .1, .16, STEEL, "x", 6)
			k.tube(Vector3(0, 0, -.08), .2, .2, .1, STEEL, "z", 8)
			S.path(k, [[-.08, .04], [-.08, .36]], .225, .03)
			S.engine(k, Vector3(0, 0, .48), .11, .1, GUN, STEEL)
			k.part("barrels", Vector3(0, 0, -.32), Vector3(0, 0, 16))
			for i in 5:
				var a := TAU * i / 5.0
				k.tube(Vector3(cos(a) * .11, sin(a) * .11, 0), .035, .035, .56, GUN if i % 2 else STEEL, "z", 6)
			k.tube(Vector3(0, 0, -.18), .16, .16, .06, Color("5f86a8"), "z", 8)
			k.glow = true
			k.tube(Vector3(0, 0, -.27), .05, .05, .03, CY, "z", 6)
		"side_mine":      # a dispenser with its next mine showing
			k.box(Vector3(0, -.04, .12), Vector3(.6, .2, .6), HULL2, Vector3.ZERO, Vector2(.7, .9))
			k.mirror = true
			k.box(Vector3(.27, .06, .08), Vector3(.1, .24, .66), Color("5d46a8"))
			k.box(Vector3(.2, .02, -.34), Vector3(.07, .1, .26), GUN, Vector3(0, 14, 0))
			S.path(k, [[.27, -.2], [.27, .36]], .19, .03)
			k.mirror = false
			_mine(k, Vector3(0, .12, .02), .17)
			S.engine(k, Vector3(0, 0, .44), .12, .12, GUN, STEEL)
		"side_saw":       # a hub that keeps the blades spinning
			k.tube(Vector3(0, -.03, 0), .3, .34, .16, HULL2, "y", 8)
			k.tube(Vector3(0, .09, 0), .2, .16, .12, S.WH, "y", 8)
			S.dot(k, Vector3(0, .17, 0), .08)
			k.mirror = true
			k.plate([[.26, .2], [.26, -.12], [.46, -.04], [.44, .26]], -.06, .05, GUN, .9)
			k.mirror = false
			k.part("blade", Vector3(0, .02, 0), Vector3(0, 11, 0))
			_blade(k, .44, 8, S.WH, Color("8696a4"))
		"side_rocket":    # two fat tubes
			k.box(Vector3(0, .02, .12), Vector3(.2, .26, .66), HULL2)
			k.box(Vector3(0, .17, .12), Vector3(.12, .06, .5), Color("9a7ac8"))
			k.mirror = true
			k.tube(Vector3(.25, 0, .02), .17, .17, .74, GUN, "z", 8)
			k.tube(Vector3(.25, 0, -.32), .2, .2, .1, Color("9a7ac8"), "z", 8)
			k.tube(Vector3(.25, 0, .3), .19, .19, .08, STEEL, "z", 8)
			k.cone(Vector3(.25, 0, -.42), .12, .22, S.WH, "z", 6)
			S.path(k, [[.25, -.2], [.25, .2]], .18, .035)
			k.mirror = false
			S.engine(k, Vector3(0, 0, .46), .1, .1, GUN, STEEL)
		"side_tesla":     # a coil with opinions
			k.tube(Vector3(0, -.04, .1), .34, .28, .16, HULL2, "y", 8)
			for i in 3: k.tube(Vector3(0, .08 + i * .09, .1), .22 - i * .04, .22 - i * .04, .05, Color("b0683a"), "y", 8)
			k.tube(Vector3(0, .18, .1), .08, .08, .3, STEEL, "y", 6)
			k.glow = true
			k.ball(Vector3(0, .4, .1), Vector3(.13, .13, .13), Color("2a78f0"), 8, 4)
			k.glow = false
			k.mirror = true
			k.box(Vector3(.16, .02, -.3), Vector3(.06, .08, .4), GUN, Vector3(0, 12, 0))
			S.dot(k, Vector3(.115, .06, -.5), .05, Color("2a78f0"))
			k.plate([[.28, .28], [.28, -.06], [.46, .1], [.44, .32]], -.06, .04, Color("b0683a"), .9)
			k.mirror = false
			S.engine(k, Vector3(0, -.02, .46), .1, .1, GUN, STEEL)
		"side_lance":     # a lens on a long, thin, expensive body
			k.plate([[-.12, .5], [.12, .5], [.16, 0], [.08, -.5], [-.08, -.5], [-.16, 0]], -.1, .1, S.WH, .8)
			k.box(Vector3(0, .12, .16), Vector3(.12, .05, .4), HULL)
			k.mirror = true
			k.plate([[.15, .4], [.15, -.05], [.4, -.42], [.44, -.36], [.36, .36]], -.05, .04, Color("128c78"), .9)
			S.path(k, [[.17, -.03], [.4, -.36]], .055, .035)
			k.box(Vector3(.12, .02, -.52), Vector3(.05, .1, .26), GUN, Vector3(0, 10, 0))
			k.mirror = false
			k.tube(Vector3(0, .02, -.52), .07, .1, .1, STEEL, "z", 8)
			k.glow = true
			k.ball(Vector3(0, .02, -.6), Vector3(.07, .07, .07), Color.WHITE, 6, 3)
			k.box(Vector3(0, .15, .16), Vector3(.04, .02, .34), CY)
			k.glow = false
			S.engine(k, Vector3(0, 0, .54), .1, .12, GUN, STEEL)
		"loot_earth":     # torn off a riot tank: a fat drum with three crooked barrels
			k.tube(Vector3(0, 0, .14), .3, .3, .3, Color("4f6b3a"), "y", 8)
			k.tube(Vector3(0, .17, .14), .2, .16, .08, STEEL, "y", 8)
			for i in 3:
				var a := (i - 1) * 16.0
				var d := Vector3(sin(deg_to_rad(a)), 0, -cos(deg_to_rad(a)))
				k.tube(Vector3(0, .02, .1) + d * .42, .08, .075, .44, GUN, "z", 6, Vector3(0, -a, 0))
				k.tube(Vector3(0, .02, .1) + d * .62, .11, .11, .1, Color("4f6b3a"), "z", 6, Vector3(0, -a, 0))
			k.box(Vector3(.26, .06, .36), Vector3(.2, .16, .2), Color("6b4a2a"), Vector3(0, 20, 0))
			k.box(Vector3(-.1, .2, .3), Vector3(.24, .04, .07), S.WH, Vector3(0, -14, 0))
			S.dot(k, Vector3(0, .22, .14), .09, Color("20c878"))
			S.engine(k, Vector3(0, 0, .46), .13, .12, GUN, Color("4f6b3a"))
		"loot_secret":    # solid gold, naturally
			var g := Color("d8a83a"); var g2 := Color("8f6a1c")
			k.tube(Vector3(0, -.02, 0), .32, .26, .16, g2, "y", 10)
			k.tube(Vector3(0, .1, 0), .22, .12, .12, g, "y", 10)
			S.dot(k, Vector3(0, .18, 0), .08, Color.WHITE)
			k.mirror = true
			k.plate([[.2, .3], [.24, -.1], [.4, -.44], [.5, -.06], [.42, .3]], -.05, .05, g, .85)
			S.path(k, [[.28, -.08], [.4, -.34], [.45, -.06]], .065, .03)
			k.mirror = false
			k.part("blade", Vector3(0, .02, 0), Vector3(0, -8, 0))
			_blade(k, .42, 5, g, g2)
		"missile":
			k.tube(Vector3(0, 0, .05), .1, .1, .6, S.WH, "z", 6)
			k.cone(Vector3(0, 0, -.35), .1, .22, Color("1f8f68"), "z", 6)
			for i in 4: k.box(Vector3(0, 0, .28), Vector3(.36 if i % 2 == 0 else .03, .03 if i % 2 == 0 else .36, .16), GUN, Vector3(0, 0, 45), Vector2(.4, .4))
			k.glow = true
			k.cone(Vector3(0, 0, .5), .08, .3, CY, "z", 6, Vector3(0, 180, 0))
		"rocket":
			k.tube(Vector3(0, 0, .08), .17, .17, .8, Color("6a5a88"), "z", 8)
			k.tube(Vector3(0, 0, -.18), .185, .185, .1, S.WH, "z", 8)
			k.cone(Vector3(0, 0, -.5), .17, .38, S.WH, "z", 8)
			for i in 2: k.box(Vector3(0, 0, .4), Vector3(.6 if i == 0 else .04, .04 if i == 0 else .6, .24), GUN, Vector3(0, 0, 45), Vector2(.3, .3))
			k.glow = true
			k.cone(Vector3(0, 0, .7), .14, .46, Color("3a14d0"), "z", 6, Vector3(0, 180, 0))
		"mine": _mine(k, Vector3.ZERO, .34)
		"saw": _blade(k, .6, 10, S.WH, Color("8696a4"))
		"goldblade": _blade(k, .7, 6, Color("d8a83a"), Color("8f6a1c"))
		"blade":          # boomerang: three swept arms
			for i in 3:
				var b := Basis(Vector3.UP, TAU * i / 3.0)
				var p := []
				for y in [-.05, .05]:
					for q in [[-.1, 0.0], [.1, 0.0], [.3, -.42], [.16, -.66]]: p.append(b * Vector3(q[0], y, q[1]))
				k.solid(p, [[0, 1, 2, 3], [4, 5, 6, 7], [0, 1, 5, 4], [1, 2, 6, 5], [2, 3, 7, 6], [3, 0, 4, 7]], Color("128c78"))
				S.ln(k, b * Vector3(-.06, .06, -.05), b * Vector3(.17, .06, -.6), .05)
			S.dot(k, Vector3(0, .07, 0), .1, Color.WHITE)
		"hole":           # Chapter Eleven
			k.ball(Vector3.ZERO, Vector3(.42, .42, .42), Color("06040e"), 10, 6)
			k.part("ring", Vector3.ZERO, Vector3(0, 5, 0))
			for i in 12:
				var a := TAU * i / 12.0
				k.glow = true
				k.box(Vector3(cos(a) * .62, 0, sin(a) * .62), Vector3(.05, .04, .26), Color("4a3cf0") if i % 3 else CY, Vector3(0, -rad_to_deg(a) + 18, 0))
		"moon":           # Tidal Lock
			k.rock(Vector3.ZERO, Vector3(.5, .5, .5), Color("8b97a6"), 4, 8, 5)
			k.part("ring", Vector3.ZERO, Vector3(0, 3, 0))
			for i in 8:
				var a := TAU * i / 8.0
				k.glow = true
				k.box(Vector3(cos(a) * .72, 0, sin(a) * .72), Vector3(.04, .04, .3), CY, Vector3(0, -rad_to_deg(a), 0))
		_: return null
	return k.build()

static func _mine(k: Kit, p: Vector3, r: float) -> void:
	k.ball(p, Vector3(r, r * .7, r), HULL2, 8, 4)
	k.tube(p, r * 1.08, r * 1.08, r * .24, Color("5d46a8"), "y", 8)
	for i in 8:
		var a := TAU * i / 8.0
		k.box(p + Vector3(cos(a), 0, sin(a)) * r * 1.15, Vector3(r * .34, r * .2, r * .2), STEEL, Vector3(0, -rad_to_deg(a), 0))
	S.dot(k, p + Vector3(0, r * .7, 0), r * .36, Color("4a16c8"))

## Saw blade around the current part's origin.
static func _blade(k: Kit, r: float, teeth: int, col: Color, dark: Color) -> void:
	k.tube(Vector3.ZERO, r * .72, r * .72, .05, dark, "y", 12)
	for i in teeth:
		var b := Basis(Vector3.UP, TAU * i / teeth)
		var h := .03
		var p := []
		for y in [-h, h]:
			for q in [[-.2, .6], [.22, .62], [.3, 1.02]]: p.append(b * Vector3(q[0] * r, y, q[1] * r))
		k.solid(p, [[0, 1, 2], [3, 4, 5], [0, 1, 4, 3], [1, 2, 5, 4], [2, 0, 3, 5]], col)
	k.tube(Vector3.ZERO, r * .4, r * .4, .08, col, "y", 8)
