## Things that only turn up in contracts: salvage, the convoy barge, the bullion train, rival pilots, and the Founder's golden yacht.
## Enemies' noses to +z; the barge and the train travel up the screen, so theirs point to -z.
const E := preload("res://models/earth.gd")
const NO := Color("d04408")
const NR := Color("c81420")
const NM := Color("c01860")
const NY := Color("c08410")
const NG := Color("18b85a")
const CY := Color("00a2dc")
const HULL := Color("241c30")
const HULL2 := Color("3e2e48")
const STEEL := Color("6f6880")
const GUN := Color("272332")
const GOLD := Color("e0a02c")
const GOLD2 := Color("9a6414")
const GOLD3 := Color("ffd060")
const IVORY := Color("eee6d2")
const IVORY2 := Color("b9ab98")
const TEAK := Color("a8683a")
const TEAK2 := Color("8a5230")
const PIG := Color("f08aa8")
const PIG2 := Color("b8506e")

static func build(name: String) -> Node3D:
	if name.begins_with("rival_"): return _rival(name.trim_prefix("rival_"))
	var k := Kit.new()
	k.outline = 0.06
	match name:
		"salvage": _salvage(k)
		"hulk": _hulk(k)
		"junk": _junk(k)
		"magpie": _magpie(k)
		"convoy": _convoy(k)
		"wagon": _wagon(k)
		"guard": _guard(k)
		"guard_gun": _guard_gun(k)
		"loco": _loco(k)
		"intern": _intern(k)
		"lawyer": _lawyer(k)
		"buoy": _buoy(k)
		"yacht": _yacht(k)
		"fo_legal": _fo_legal(k)
		"fo_cork": _fo_cork(k)
		"fo_pool": _fo_pool(k)
		"fo_band": _fo_band(k)
		"fo_bust": _fo_bust(k)
		_: return null
	return k.build()

# ---------- rivals: the player's ships, turned around and repainted ----------
static func _rival(ship: String) -> Node3D:
	var n: Node3D = load("res://models/ships.gd").build(ship)
	if n == null: return null
	for c in n.get_children():
		c.position = Vector3(-c.position.x, c.position.y, -c.position.z)
		var src: ArrayMesh = c.mesh
		var out := ArrayMesh.new()
		for s in src.get_surface_count():
			var a := src.surface_get_arrays(s)
			var v: PackedVector3Array = a[Mesh.ARRAY_VERTEX]
			var nn: PackedVector3Array = a[Mesh.ARRAY_NORMAL]
			var col: PackedColorArray = a[Mesh.ARRAY_COLOR]
			var u1: PackedVector2Array = a[Mesh.ARRAY_TEX_UV]
			var u2: PackedVector2Array = a[Mesh.ARRAY_TEX_UV2]
			for i in v.size():
				v[i] = Vector3(-v[i].x, v[i].y, -v[i].z)
				nn[i] = Vector3(-nn[i].x, nn[i].y, -nn[i].z)
				col[i] = _paint(col[i], ship == "bottomline")
				u1[i] = Vector2(-u1[i].x, u1[i].y)
				u2[i] = Vector2(-u2[i].x, u2[i].y)
			a[Mesh.ARRAY_VERTEX] = v; a[Mesh.ARRAY_NORMAL] = nn; a[Mesh.ARRAY_COLOR] = col; a[Mesh.ARRAY_TEX_UV] = u1; a[Mesh.ARRAY_TEX_UV2] = u2
			out.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, a)
			out.surface_set_material(s, src.surface_get_material(s))
		c.mesh = out
	return n

static func _paint(c: Color, glitch: bool) -> Color:
	if c.s < 0.3: return Color(c.r * 0.62, c.g * 0.5, c.b * 0.62)      # greys turn plum
	if c.h > 0.4 and c.h < 0.72: return Color(c.b, c.g * 0.12, c.b * 0.75) if glitch else Color(c.b, c.g * 0.42, c.r * 0.5)
	return Color(c.r * 0.8, c.g * 0.5, c.b * 0.5)

# ---------- salvage ----------
static func _salvage(k: Kit) -> void:
	k.box(Vector3.ZERO, Vector3(1.3, .9, 1.3), Color("2c5a46"))
	for x in [-.5, .5]: k.box(Vector3(x, 0, 0), Vector3(.16, 1.0, 1.4), Color("15302a"))
	k.box(Vector3(0, 0, 0), Vector3(1.4, .3, 1.38), Color("15302a"))
	k.glow = true
	k.box(Vector3(0, .47, 0), Vector3(.62, .06, .16), NG)
	k.box(Vector3(0, .47, 0), Vector3(.16, .06, .62), NG)
	for q in [[0, -.7, 1.3, .07], [0, .7, 1.3, .07]]: k.box(Vector3(q[0], .3, q[1]), Vector3(q[2], .08, q[3]), NG)
	k.glow = false

static func _hulk(k: Kit) -> void:
	var dead := Color("4a5266"); var dead2 := Color("333a4c"); var rust := Color("7a4a34")
	k.outline = 0.08
	# front half, torn off
	k.plate([[-1.2, 3.3], [1.0, 3.5], [1.7, 1.6], [1.4, .7], [-.3, .3], [-1.7, .9]], -.7, .45, dead, .88)
	k.plate([[-.7, 2.9], [.6, 3.0], [.9, 2.0], [-.9, 1.9]], .4, .8, Color("1c2230"), .8)
	k.box(Vector3(.3, .5, 1.2), Vector3(1.5, .12, .5), rust, Vector3(0, 12, 0))
	# back half, drifting a little to one side
	k.plate([[-1.9, -.6], [.2, -.3], [1.6, -.9], [1.9, -3.0], [.7, -3.8], [-1.5, -3.5]], -.75, .4, dead2, .9)
	k.box(Vector3(-.2, .5, -2.2), Vector3(2.2, .3, 1.8), dead, Vector3(0, -7, 0))
	for i in 4: k.box(Vector3(-1.0 + i * .62, .15, .1 - (i % 2) * .3), Vector3(.12, .2, 1.3), STEEL, Vector3(4 * i, 14 - i * 9, 0))       # bare ribs in the gap
	k.tube(Vector3(-.9, 0, -3.8), .5, .42, .8, GUN, "z", 8)
	k.tube(Vector3(.6, 0, -4.0), .5, .42, .8, GUN, "z", 8)
	k.box(Vector3(-2.3, 0, -1.6), Vector3(1.4, .16, 1.0), dead, Vector3(6, 24, -14))
	k.box(Vector3(2.3, .1, 1.2), Vector3(1.3, .14, .9), rust, Vector3(-9, -30, 12))
	# the cargo everybody came for
	for q in [[-.6, -1.8, 10], [.35, -2.3, -14], [.1, -1.3, 32]]:
		k.box(Vector3(q[0], .85, q[1]), Vector3(.62, .5, .62), Color("2c5a46"), Vector3(0, q[2], 0))
		k.glow = true
		k.box(Vector3(q[0], 1.12, q[1]), Vector3(.4, .05, .12), NG, Vector3(0, q[2], 0))
		k.glow = false
	E.path(k, [[-1.2, 1.0], [-.5, .5], [-.8, -.2], [-1.3, -.8]], .42, .06, NR)
	E.path(k, [[1.1, .8], [.9, .1], [1.2, -.7]], .42, .06, NO)
	E.dot(k, Vector3(.95, .5, 1.7), .12, NR)
	E.text(k, "SOLD", Vector3(.1, .5, 1.75), .1, Color("6a6458"))

static func _junk(k: Kit) -> void:
	k.rock(Vector3(0, 0, 0), Vector3(.85, .7, .95), Color("4a4458"), 4)
	k.box(Vector3(.5, .3, -.3), Vector3(.9, .12, .7), Color("56607a"), Vector3(18, 30, 14))
	k.tube(Vector3(-.4, .35, .3), .14, .14, 1.4, Color("7a4a34"), "x", 6, Vector3(0, 40, 8))
	E.dot(k, Vector3(.55, .45, -.3), .1, NO)

static func _magpie(k: Kit) -> void:
	var bk := Color("20202e"); var wh := Color("cfd0dc")
	k.plate([[-.34, .7], [.34, .7], [.42, -.2], [0, -1.0], [-.42, -.2]], -.22, .26, bk, .8)
	k.plate([[-.22, .2], [.22, .2], [.2, -.5], [-.2, -.5]], .24, .34, wh, .8)
	k.ball(Vector3(0, .12, .85), Vector3(.34, .3, .36), bk, 7, 4)
	k.cone(Vector3(0, .08, 1.35), .16, .6, Color("c08410"), "z", 5, Vector3(0, 180, 0))
	k.mirror = true
	k.plate([[.3, .4], [1.55, -.15], [1.7, -.6], [.35, -.35]], -.05, .1, bk, .92)
	k.plate([[.9, .02], [1.5, -.2], [1.6, -.52], [.95, -.36]], .08, .15, wh, .92)
	E.path(k, [[.35, .3], [1.5, -.2]], .13, .06, NO)
	k.box(Vector3(.26, -.3, .5), Vector3(.1, .12, .6), STEEL, Vector3(20, 14, 0))
	E.dot(k, Vector3(.17, .34, .98), .09, NR)
	k.mirror = false
	k.plate([[-.16, -.8], [.16, -.8], [.3, -1.75], [-.3, -1.75]], -.05, .08, bk, .9)
	E.dot(k, Vector3(0, .1, -1.5), .1, NO)

# ---------- the convoy barge: a pension fund with an engine. Nose to -z ----------
static func _convoy(k: Kit) -> void:
	var a := Color("22405a"); var b := Color("35647e"); var w := Color("b8ccd6")
	k.outline = 0.08
	k.plate([[-1.0, -4.3], [1.0, -4.3], [1.75, -3.0], [1.75, 3.2], [1.3, 3.9], [-1.3, 3.9], [-1.75, 3.2], [-1.75, -3.0]], -.9, .1, a, 1.02)
	k.plate([[-.85, -4.0], [.85, -4.0], [1.5, -2.85], [1.5, 3.0], [1.1, 3.6], [-1.1, 3.6], [-1.5, 3.0], [-1.5, -2.85]], .08, .3, b, .95)
	k.plate([[-.75, -3.7], [.75, -3.7], [.95, -2.6], [-.95, -2.6]], .28, .95, w, .78)
	k.plate([[-.6, -3.62], [.6, -3.62], [.68, -3.15], [-.68, -3.15]], .5, .92, Color("0f6f9c"), .85)
	k.mirror = true
	k.box(Vector3(1.8, -.3, -1.4), Vector3(.5, .7, 1.7), w)
	k.box(Vector3(1.8, -.3, 1.4), Vector3(.5, .7, 1.7), w)
	E.jet(k, Vector3(.95, -.3, 3.9), .55, .9, a, CY)
	E.path(k, [[.8, -4.15], [1.62, -2.95], [1.62, 3.1], [1.15, 3.75]], .13, .09, CY)
	for z in [-1.9, -1.3, .9, 1.5]: E.dot(k, Vector3(1.82, .08, z), .1, CY)
	# the straps that hold the savings
	k.box(Vector3(.95, 1.0, -.9), Vector3(1.5, .12, .22), Color("8a6a3a"), Vector3(0, 0, -52))
	k.box(Vector3(.95, 1.0, 1.4), Vector3(1.5, .12, .22), Color("8a6a3a"), Vector3(0, 0, -52))
	k.mirror = false
	# THE FUND
	k.ball(Vector3(0, 1.15, .3), Vector3(1.3, 1.1, 1.75), PIG, 10, 6)
	k.ball(Vector3(0, 1.3, -1.55), Vector3(.85, .75, .7), PIG, 9, 5)
	k.tube(Vector3(0, 1.25, -2.2), .36, .4, .4, PIG2, "z", 8)
	k.mirror = true
	k.cone(Vector3(.55, 2.0, -1.35), .3, .6, PIG2, "y", 4, Vector3(180, 0, -18))
	k.ball(Vector3(.36, 1.85, -1.98), Vector3(.12, .12, .12), Color("120a14"), 6, 4)
	k.ball(Vector3(.14, 1.32, -2.42), Vector3(.08, .1, .06), Color("5a1a30"), 5, 3)
	k.mirror = false
	k.box(Vector3(0, 2.26, .3), Vector3(.22, .08, 1.1), Color("3a1020"))
	k.tube(Vector3(.05, 1.4, 2.1), .08, .14, .5, PIG2, "z", 5, Vector3(24, 20, 0))
	k.glow = true
	k.tube(Vector3(0, 2.45, .3), .42, .42, .1, Color("c89010"), "x", 10)          # a coin, halfway in
	k.glow = false

# ---------- the Bullion Express. Travels up the screen ----------
static func _chassis(k: Kit, w: float, l: float) -> void:
	k.plate([[-w, -l + .3], [-w + .3, -l], [w - .3, -l], [w, -l + .3], [w, l - .3], [w - .3, l], [-w + .3, l], [-w, l - .3]], -.6, .05, HULL, .97)
	k.mirror = true
	k.box(Vector3(w + .08, -.35, 0), Vector3(.35, .45, l * 1.5), HULL2)
	E.path(k, [[w + .1, -l * .72], [w + .1, l * .72]], -.1, .1, NO)
	k.mirror = false
	k.box(Vector3(0, -.3, -l - .2), Vector3(.4, .3, .6), STEEL)
	k.box(Vector3(0, -.3, l + .1), Vector3(.3, .25, .5), STEEL)

static func _wagon(k: Kit) -> void:
	k.outline = 0.07
	_chassis(k, 1.25, 1.5)
	k.box(Vector3(0, .15, 0), Vector3(2.2, .3, 2.7), GOLD2)
	for y in 3:                       # bricks of gold
		var n := 3 - y
		for i in n:
			for z in 3 - (1 if y == 2 else 0):
				k.box(Vector3((i - (n - 1) * .5) * .66, .42 + y * .3, (z - (1.0 if y < 2 else .5)) * .84), Vector3(.56, .27, .74), GOLD if (i + z + y) % 2 else GOLD3, Vector3.ZERO, Vector2(.9, 1))
	k.mirror = true
	k.box(Vector3(1.12, .5, 1.36), Vector3(.14, .7, .14), STEEL)
	k.box(Vector3(1.12, .5, -1.36), Vector3(.14, .7, .14), STEEL)
	k.mirror = false

static func _guard(k: Kit) -> void:
	k.outline = 0.07
	_chassis(k, 1.25, 1.5)
	k.plate([[-1.1, -1.35], [1.1, -1.35], [1.1, 1.35], [-1.1, 1.35]], .04, .5, HULL2, .86)
	k.tube(Vector3(0, .55, 0), .82, .74, .25, GOLD2, "y", 10)
	k.mirror = true
	k.box(Vector3(.78, .5, .95), Vector3(.34, .2, .5), GOLD)
	k.box(Vector3(.78, .5, -.95), Vector3(.34, .2, .5), GOLD)
	k.mirror = false

static func _guard_gun(k: Kit) -> void:
	k.ball(Vector3(0, .3, 0), Vector3(.62, .45, .62), GOLD2, 8, 4)
	k.mirror = true
	E.barrel(k, Vector3(.22, .35, .35), .9, .11, NO)
	k.mirror = false
	E.dot(k, Vector3(0, .75, -.1), .15, NR)

static func _loco(k: Kit) -> void:
	k.outline = 0.08
	k.plate([[-.5, -3.3], [.5, -3.3], [1.35, -2.2], [1.5, 2.3], [-1.5, 2.3], [-1.35, -2.2]], -.7, .1, HULL, 1.0)
	k.plate([[-.35, -3.1], [.35, -3.1], [1.1, -2.0], [1.15, 1.9], [-1.15, 1.9], [-1.1, -2.0]], .08, .95, GOLD2, .78)
	k.plate([[-.2, -2.7], [.2, -2.7], [.6, -1.8], [.65, .4], [-.65, .4], [-.6, -1.8]], .9, 1.3, GOLD, .8)
	k.plate([[-.75, .6], [.75, .6], [.8, 1.7], [-.8, 1.7]], .9, 1.55, HULL2, .85)
	k.plate([[-.6, .72], [.6, .72], [.6, 1.05], [-.6, 1.05]], 1.35, 1.62, Color("7a3410"), .9)
	k.mirror = true
	for i in 3: k.plate([[1.1, -1.9 + i * 1.2], [2.05, -1.2 + i * 1.2], [2.05, -.85 + i * 1.2], [1.1, -1.1 + i * 1.2]], -.1, .1, GOLD, .9)
	k.tube(Vector3(1.45, -.3, .2), .4, .4, 3.6, STEEL, "z", 8)
	E.jet(k, Vector3(1.45, -.3, 2.4), .45, .8, HULL2, NO)
	E.path(k, [[.3, -3.0], [.98, -1.9], [1.02, 1.8]], .8, .09, NO)
	k.mirror = false
	k.tube(Vector3(0, 1.55, -1.1), .3, .4, .6, GUN, "y", 8)
	E.dot(k, Vector3(0, 1.86, -1.1), .24, NO)
	E.dot(k, Vector3(0, .5, -3.1), .22, Color("d8c890"), .3)
	E.text(k, "VIP", Vector3(0, 1.58, 1.4), .11, NY)

# ---------- the Founder's staff ----------
static func _intern(k: Kit) -> void:
	k.plate([[-.3, 1.2], [.3, 1.2], [.55, .3], [.5, -1.0], [-.5, -1.0], [-.55, .3]], -.3, .15, IVORY, .8)
	k.plate([[-.18, 1.0], [.18, 1.0], [.32, .3], [-.32, .3]], .12, .3, GOLD, .8)
	k.box(Vector3(0, .35, .15), Vector3(1.2, .1, .12), GUN)
	k.box(Vector3(0, .3, -.45), Vector3(.4, .3, .7), HULL2)
	k.box(Vector3(0, .65, -.3), Vector3(.5, .55, .36), Color("3a4a78"))              # the intern
	k.ball(Vector3(0, 1.1, -.25), Vector3(.24, .26, .24), Color("d9a27c"), 7, 4)
	k.box(Vector3(0, 1.3, -.32), Vector3(.4, .14, .36), Color("5a3018"))
	k.mirror = true
	k.box(Vector3(.36, .6, .0), Vector3(.12, .12, .6), Color("d9a27c"), Vector3(20, -14, 0))
	E.path(k, [[.3, 1.0], [.5, .2], [.46, -.9]], .16, .07, NO)
	k.mirror = false
	k.tube(Vector3(.62, .75, .28), .12, .16, .28, IVORY, "y", 7)                      # and his real job: coffee
	E.jet(k, Vector3(0, -.05, -1.1), .22, .35, HULL2, NO)

static func _lawyer(k: Kit) -> void:
	k.outline = 0.07
	k.box(Vector3(0, .1, 0), Vector3(2.0, .8, 1.5), Color("4a2c20"))
	k.box(Vector3(0, .1, 0), Vector3(2.06, .16, 1.56), Color("2c1812"))
	k.box(Vector3(0, .15, -.95), Vector3(.8, .22, .16), GUN)
	k.mirror = true
	k.box(Vector3(.3, .15, -.85), Vector3(.12, .2, .3), GUN)
	k.box(Vector3(.62, .54, .2), Vector3(.24, .08, .34), GOLD)
	k.plate([[.95, .5], [2.3, 1.0], [2.9, .35], [2.6, -.3], [1.0, -.35]], .0, .16, IVORY, .93)         # wings of paper
	for i in 3: k.box(Vector3(1.7 + i * .08, .2, .45 - i * .3), Vector3(1.0, .03, .07), IVORY2, Vector3(0, -8, 0))
	E.path(k, [[1.0, .55], [2.3, 1.02], [2.85, .38]], .19, .07, NM)
	E.barrel(k, Vector3(.7, -.15, .7), .6, .1, NO)
	k.mirror = false
	k.plate([[-.12, 1.25], [.12, 1.25], [.22, .1], [0, -.15], [-.22, .1]], .52, .64, Color("b8203a"), .9)      # a tie
	k.box(Vector3(0, .62, -.2), Vector3(.24, .16, .2), Color("8a1428"))
	E.dot(k, Vector3(0, .62, .95), .1, NR)

static func _buoy(k: Kit) -> void:
	k.tube(Vector3(0, .0, 0), .95, .95, .4, Color("b8203a"), "y", 10)
	k.tube(Vector3(0, .02, 0), .96, .96, .16, IVORY, "y", 10)
	k.cone(Vector3(0, .8, 0), .5, 1.2, GOLD2, "y", 6, Vector3(180, 0, 0))
	k.ball(Vector3(0, .5, 0), Vector3(.5, .4, .5), GOLD, 7, 4)
	E.dot(k, Vector3(0, 1.1, 0), .2, NR)
	for i in 6: E.dot(k, Vector3(cos(TAU * i / 6) * .75, .22, sin(TAU * i / 6) * .75), .1, NO)

# ---------- THE GOLDEN HANDSHAKE ----------
static func _yacht(k: Kit) -> void:
	k.outline = 0.09
	# hull: white above, gold below
	k.plate([[-.4, 7.6], [.4, 7.6], [2.2, 5.0], [3.2, 1.4], [3.3, -5.0], [2.7, -8.2], [-2.7, -8.2], [-3.3, -5.0], [-3.2, 1.4], [-2.2, 5.0]], -2.0, -.5, GOLD2, 1.06)
	k.plate([[-.45, 8.0], [.45, 8.0], [2.4, 5.2], [3.5, 1.4], [3.6, -5.2], [2.9, -8.5], [-2.9, -8.5], [-3.6, -5.2], [-3.5, 1.4], [-2.4, 5.2]], -.55, .15, IVORY, .98)
	k.plate([[-.25, 7.2], [.25, 7.2], [2.0, 4.9], [3.05, 1.3], [3.15, -5.0], [2.5, -7.9], [-2.5, -7.9], [-3.15, -5.0], [-3.05, 1.3], [-2.0, 4.9]], .12, .22, TEAK, .99)
	for i in 9: k.box(Vector3(0, .235, 4.6 - i * 1.4), Vector3(minf(5.6, 3.6 + i * .6), .02, .07), TEAK2)
	# superstructure: three tiers of not paying tax
	k.plate([[-1.7, 3.0], [1.7, 3.0], [2.3, 1.2], [2.3, -4.4], [-2.3, -4.4], [-2.3, 1.2]], .2, 1.0, IVORY, .93)
	k.plate([[-1.55, 2.75], [1.55, 2.75], [1.75, 1.9], [-1.75, 1.9]], .7, 1.08, Color("20283c"), .9)
	k.plate([[-1.25, 1.5], [1.25, 1.5], [1.75, .2], [1.75, -3.8], [-1.75, -3.8], [-1.75, .2]], .98, 1.7, IVORY2, .92)
	k.plate([[-1.1, 1.3], [1.1, 1.3], [1.3, .5], [-1.3, .5]], 1.4, 1.78, Color("20283c"), .9)
	k.plate([[-1.0, .1], [1.0, .1], [1.2, -3.2], [-1.2, -3.2]], 1.68, 2.1, GOLD, .9)
	E.text(k, "TAX", Vector3(0, 2.14, -2.35), .2, Color("3a2004"))
	E.text(k, "FREE", Vector3(0, 2.14, -1.1), .15, Color("3a2004"))
	k.mirror = true
	k.box(Vector3(2.05, .7, -1.6), Vector3(.7, .16, 4.6), Color("20283c"))
	for i in 5: E.dot(k, Vector3(2.2, 1.02, .4 - i * 1.05), .11, NY)
	# railings, portholes, neon trim
	E.path(k, [[.35, 7.75], [2.3, 5.1], [3.38, 1.4], [3.46, -5.1], [2.8, -8.3], [.3, -8.3]], .2, .13, NO)
	for i in 6: k.box(Vector3(3.2 - (0.35 if i == 0 else 0.0), .4, 2.0 - i * 1.5), Vector3(.1, .5, .1), GOLD)
	# sun loungers with shareholders
	for i in 2:
		k.box(Vector3(1.05, .32, 4.3 - i * 1.0), Vector3(.5, .12, .85), Color("b8203a") if i else Color("3a4a78"), Vector3(0, 12, 0))
		k.box(Vector3(1.05, .46, 4.3 - i * 1.0), Vector3(.24, .14, .6), Color("d9a27c"), Vector3(0, 12, 0))
	# booms for the side stations
	k.box(Vector3(4.9, -.2, -2.2), Vector3(3.6, .28, .5), GOLD2, Vector3(0, 8, 0))
	k.box(Vector3(4.4, -.2, 2.6), Vector3(2.6, .28, .5), GOLD2, Vector3(0, -10, 0))
	E.jet(k, Vector3(1.6, -.9, -8.8), .8, 1.2, GOLD2, NO)
	# stairs of money
	for i in 4: k.box(Vector3(2.55, .3 + i * .12, -5.2 - i * .3), Vector3(.6, .14, .28), GOLD3)
	k.mirror = false
	k.tube(Vector3(0, 2.3, -3.6), .14, .2, 1.4, STEEL, "y", 6)
	k.part("radar", Vector3(0, 3.1, -3.6), Vector3(0, 2.4, 0))
	k.box(Vector3.ZERO, Vector3(2.4, .16, .3), GOLD3)
	E.dot(k, Vector3(1.1, .12, 0), .12, NR); E.dot(k, Vector3(-1.1, .12, 0), .12, NR)

## The legal team: a floating desk with scales and a paragraph shield.
static func _fo_legal(k: Kit) -> void:
	k.outline = 0.07
	k.plate([[-1.3, .7], [1.3, .7], [1.3, -.7], [-1.3, -.7]], -.4, .25, Color("4a2c20"), .95)
	k.box(Vector3(0, .32, .1), Vector3(1.7, .08, .9), Color("2c5a46"))
	for i in 3: k.box(Vector3(-.7 + i * .25, .42 + i * .05, -.2), Vector3(.5, .1, .7), IVORY, Vector3(0, i * 9, 0))
	k.box(Vector3(.55, .8, 0), Vector3(.12, 1.0, .12), GOLD)
	k.box(Vector3(.55, 1.3, 0), Vector3(1.3, .1, .12), GOLD3, Vector3(0, 0, 9))
	k.tube(Vector3(0, 1.1, 0), .34, .26, .1, GOLD, "y", 8)
	k.tube(Vector3(1.12, 1.28, 0), .34, .26, .1, GOLD, "y", 8)
	for i in 12:
		var a := TAU * i / 12
		k.glow = true
		k.box(Vector3(cos(a) * 1.75, 0, sin(a) * 1.75), Vector3(.12, .12, .6), NM, Vector3(0, -rad_to_deg(a), 0))
		k.glow = false
	E.dot(k, Vector3(-.7, .7, .3), .16, NM)

## Champagne battery: the bottle is the barrel.
static func _fo_cork(k: Kit) -> void:
	k.outline = 0.06
	k.tube(Vector3(0, .0, 0), .8, .7, .4, GOLD, "y", 10)
	k.tube(Vector3(0, .5, -.1), .45, .45, 1.3, Color("1c5a34"), "z", 9)
	k.tube(Vector3(0, .5, .8), .45, .17, .5, Color("1c5a34"), "z", 9)
	k.tube(Vector3(0, .5, 1.25), .17, .17, .5, GOLD3, "z", 8)
	k.tube(Vector3(0, .5, 1.6), .2, .16, .26, Color("c89868"), "z", 8)
	k.box(Vector3(0, .93, -.05), Vector3(.5, .05, .7), IVORY)
	E.dot(k, Vector3(0, .97, -.05), .12, NO)

static func _fo_pool(k: Kit) -> void:
	k.outline = 0.07
	k.plate([[-1.5, 1.0], [-1.0, 1.35], [1.0, 1.35], [1.5, 1.0], [1.5, -1.0], [1.0, -1.35], [-1.0, -1.35], [-1.5, -1.0]], -.2, .2, GOLD, .97)
	k.glow = true
	k.plate([[-1.2, .85], [-.85, 1.08], [.85, 1.08], [1.2, .85], [1.2, -.85], [.85, -1.08], [-.85, -1.08], [-1.2, -.85]], .19, .24, Color("0a6a78"), 1.0)
	for i in 3: k.box(Vector3(-.4 + i * .5, .26, .5 - i * .5), Vector3(.7, .02, .06), Color("4aa8b0"), Vector3(0, 14, 0))
	k.glow = false
	k.ball(Vector3(-.3, .4, -.2), Vector3(.5, .24, .4), PIG, 8, 4)                      # inflatable flamingo
	k.tube(Vector3(-.02, .72, .1), .08, .1, .6, PIG, "y", 6)
	k.ball(Vector3(.02, 1.05, .16), Vector3(.15, .13, .18), PIG, 6, 4)
	k.cone(Vector3(.03, 1.02, .4), .07, .22, GUN, "z", 5, Vector3(0, 180, 0))

static func _fo_band(k: Kit) -> void:
	k.outline = 0.07
	k.tube(Vector3(0, 0, 0), 1.5, 1.4, .4, Color("6a2030"), "y", 12)
	k.tube(Vector3(0, .22, 0), 1.25, 1.25, .1, Color("8a3044"), "y", 12)
	for i in 4:
		var a := TAU * (i + .5) / 4
		var p := Vector3(cos(a) * .8, .45, sin(a) * .8)
		k.box(p, Vector3(.4, .5, .34), GUN, Vector3(0, -rad_to_deg(a), 0))
		k.ball(p + Vector3(0, .42, 0), Vector3(.18, .2, .18), Color("d9a27c"), 6, 4)
		k.box(p * 1.12 + Vector3(0, .3, 0), Vector3(.24, .1, .6), TEAK, Vector3(0, -rad_to_deg(a) + 30, 0))
	k.part("horn", Vector3(0, .7, 0), Vector3(0, 1.3, 0))
	k.tube(Vector3(0, .1, .55), .1, .62, 1.0, GOLD3, "z", 10, Vector3(-14, 0, 0))
	k.tube(Vector3(0, .1, -.55), .62, .1, 1.0, GOLD, "z", 10, Vector3(14, 0, 0))
	E.dot(k, Vector3(0, .35, 0), .16, NO)

## The statue of himself, bow edition. Eyes are load-bearing lasers.
static func _fo_bust(k: Kit) -> void:
	k.outline = 0.07
	k.tube(Vector3(0, -.2, 0), 1.0, .9, .5, GOLD2, "y", 10)
	k.plate([[-1.1, .35], [1.1, .35], [.8, -.6], [-.8, -.6]], .0, .6, GOLD, .75)
	k.ball(Vector3(0, 1.0, .1), Vector3(.72, .78, .75), GOLD, 9, 6)
	k.ball(Vector3(0, .95, .82), Vector3(.16, .16, .2), GOLD3, 6, 4)
	k.box(Vector3(0, 1.62, -.1), Vector3(1.0, .3, .95), GOLD3, Vector3(-8, 0, 0), Vector2(.8, .8))               # magnificent hair
	k.box(Vector3(.12, 1.78, .3), Vector3(.8, .2, .4), GOLD3, Vector3(12, 12, 0))
	k.box(Vector3(0, .62, .72), Vector3(.62, .1, .16), IVORY)
	k.mirror = true
	E.dot(k, Vector3(.28, 1.34, .58), .15, NR, .2)
	k.box(Vector3(.72, .98, .05), Vector3(.14, .3, .24), GOLD2)
	k.mirror = false
