class_name MajorJet
extends RefCounted
## Major Deduction's jet: a shark with gold teeth. Nose to +z, about 18 wide. The node "jaw" opens around x.
const GREY := Color("566078")
const DARK := Color("2c3242")
const PALE := Color("a4aec4")
const LIP := Color("c81e34")
const GOLD := Color("ffc42e")

## Convex pieces between cross sections [z, half width, y at the mouth, y at the back or belly].
static func loft(k: Kit, sec: Array, col: Color, grow := 0.0) -> void:
	for i in sec.size() - 1:
		var pts := []
		for q in [sec[i], sec[i + 1]]:
			var w: float = q[1] + grow
			var m: float = q[2]
			var e: float = q[3] + signf(q[3] - q[2]) * grow
			pts.append_array([Vector3(-w, m, q[0]), Vector3(-w * 0.94, lerpf(m, e, 0.5), q[0]), Vector3(-w * 0.52, e, q[0]), Vector3(w * 0.52, e, q[0]), Vector3(w * 0.94, lerpf(m, e, 0.5), q[0]), Vector3(w, m, q[0])])
		var f := [range(0, 6), range(6, 12)]
		for j in 6: f.append([j, (j + 1) % 6, 6 + (j + 1) % 6, 6 + j])
		k.solid(pts, f, col)

const SKULL := [[7.7, 0.5, 0.2, 0.62], [6.4, 1.3, 0.05, 1.25], [3.6, 1.9, -0.25, 1.95], [0.4, 2.05, -0.6, 2.25]]
const JAW := [[6.3, 0.5, 0.55, 0.05], [5.1, 1.2, 0.42, -0.5], [2.6, 1.75, 0.12, -1.1], [0.0, 1.95, -0.1, -1.3]]        # origin at (0, -0.55, 0.9)

## Points along the rim of the mouth, from the back left round the nose to the back right.
static func rim(sec: Array, n: int) -> Array:
	var line := []
	for i in range(sec.size() - 1, -1, -1): line.append(Vector3(-sec[i][1], sec[i][2], sec[i][0]))
	for i in sec.size(): line.append(Vector3(sec[i][1], sec[i][2], sec[i][0]))
	var total := 0.0
	for i in line.size() - 1: total += line[i].distance_to(line[i + 1])
	var out := []
	for j in n:
		var d := total * (0.06 + 0.88 * j / (n - 1.0))
		for i in line.size() - 1:
			var l: float = line[i].distance_to(line[i + 1])
			if d <= l:
				out.append(line[i].lerp(line[i + 1], d / l))
				break
			d -= l
	return out

## A shape painted on the front of the skull: [x, y] as seen by the victim. out = how far it stands off the metal.
static func paint(k: Kit, q: Array, out: float, col: Color) -> void:
	var pts := []
	for d in [out, out - 0.4]:
		for v in q: pts.append(Vector3(v[0], v[1], 8.35 - 1.62 * v[0] - (v[1] - 0.5) * 1.1 + d))
	k.solid(pts, [[0, 1, 2, 3], [4, 5, 6, 7], [0, 1, 5, 4], [1, 2, 6, 5], [2, 3, 7, 6], [3, 0, 4, 7]], col)

static func build() -> Node3D:
	var k := Kit.new()
	k.outline = 0.075
	loft(k, SKULL, GREY)
	loft(k, [[0.4, 2.05, -0.6, 2.25], [-5.0, 1.6, -0.5, 1.7], [-8.5, 1.1, -0.3, 1.1]], GREY)
	loft(k, [[0.9, 1.95, -0.6, -1.85], [-5.0, 1.55, -0.5, -1.4], [-8.5, 1.1, -0.3, -0.9]], PALE.darkened(0.25))
	loft(k, [[5.6, 0.35, 1.45, 1.7], [3.6, 0.6, 1.9, 2.1], [0.4, 0.7, 2.2, 2.4]], DARK)                       # stripe on the nose
	loft(k, [[3.0, 0.45, 2.0, 2.45], [1.4, 0.95, 2.15, 3.25], [-1.0, 0.95, 2.1, 3.3], [-3.2, 0.5, 1.9, 2.4]], Color("16283e"))       # cockpit
	k.mirror = true
	k.glow = true
	k.box(Vector3(0.42, 2.95, 1.75), Vector3(0.08, 0.5, 0.9), Color("ff9a4a"), Vector3(-28, 0, 14))
	k.glow = false
	var up := rim(SKULL, 15)                                                                              # lips and teeth
	k.mirror = false
	for i in up.size() - 1: lip(k, up[i], up[i + 1], 0.13)
	for q in up: k.tube(q * Vector3(0.93, 1, 0.985) + Vector3(0, -0.4, 0), 0.0, 0.3, 0.95, GOLD, "y", 4)
	k.mirror = true
	# eyes: painted, and lit from inside
	paint(k, [[0.30, 0.44], [1.42, 0.50], [1.66, 1.34], [1.2, 1.22]], 0.10, Color("08080e"))
	k.glow = true
	paint(k, [[0.46, 0.53], [1.34, 0.58], [1.52, 1.18], [1.15, 1.08]], 0.20, Color("ffd23c"))
	paint(k, [[0.86, 0.55], [1.12, 0.57], [1.14, 0.98], [0.9, 0.82]], 0.28, Color("c00010"))
	k.glow = false
	paint(k, [[0.16, 0.62], [0.24, 0.92], [1.62, 1.72], [1.78, 1.36]], 0.34, DARK)                         # the brow
	for i in 3: k.box(Vector3(2.02, 0.35 - i * 0.02, 1.4 - i * 0.8), Vector3(0.12, 1.3, 0.22), Color("12141e"), Vector3(-18, 0, 0))      # gills
	# air intakes, wings, tail
	k.box(Vector3(2.75, 0.1, -1.6), Vector3(1.7, 2.1, 4.6), DARK)
	k.box(Vector3(2.75, 0.1, 0.72), Vector3(1.35, 1.7, 0.1), Color("07070c"))
	k.plate([[2.2, 0.6], [9.2, -5.6], [9.2, -7.2], [2.2, -5.6]], -0.18, 0.16, GREY, 0.96, -0.07)
	k.plate([[2.4, 0.2], [9.0, -5.6], [9.0, -5.95], [2.4, -0.6]], 0.14, 0.24, LIP, 0.96, -0.07)
	k.box(Vector3(9.25, -0.65, -6.4), Vector3(0.2, 0.2, 2.6), GOLD)
	k.plate([[1.0, -6.4], [4.4, -9.2], [4.4, -10.2], [1.0, -8.8]], 0.0, 0.18, GREY, 0.96)
	k.box(Vector3(1.5, 2.6, -7.4), Vector3(0.18, 3.6, 2.4), GREY, Vector3(-22, 0, -16), Vector2(1, 0.8))
	k.box(Vector3(2.02, 4.25, -8.1), Vector3(0.22, 0.6, 1.9), LIP, Vector3(-22, 0, -16))
	for x in [4.3, 6.1]:                                                                                  # what he drops on people
		k.box(Vector3(x, -0.6, -3.6), Vector3(0.16, 0.7, 1.2), DARK)
		k.tube(Vector3(x, -1.1, -3.0), 0.34, 0.34, 3.4, PALE, "z", 8)
		k.tube(Vector3(x, -1.1, -0.95), 0.34, 0.04, 0.8, LIP, "z", 8)
		k.box(Vector3(x, -1.1, -4.5), Vector3(1.0, 0.08, 0.6), DARK)
		k.box(Vector3(x, -1.1, -4.5), Vector3(0.08, 1.0, 0.6), DARK)
	k.tube(Vector3(3.3, -0.75, 1.0), 0.17, 0.17, 2.4, Color("14161f"), "z", 6)                             # cannon
	k.mirror = false
	# the throat
	k.box(Vector3(0, -0.6, 0.9), Vector3(3.2, 1.4, 0.2), Color("3a0610"))
	k.glow = true
	k.tube(Vector3(0, -0.55, 1.1), 0.95, 0.95, 0.2, Color("ff7a1e"), "z", 12)
	k.tube(Vector3(0, -0.55, 1.25), 0.55, 0.5, 0.2, Color("fff0b0"), "z", 12)
	k.glow = false
	var n := k.build()
	var j := Kit.new()
	j.outline = 0.075
	loft(j, JAW, PALE)
	loft(j, [[5.0, 1.0, 0.47, 0.3], [2.6, 1.5, 0.2, 0.0], [0.2, 1.6, 0.0, -0.2]], Color("7a1020"))           # tongue
	var low := rim(JAW, 14)
	for i in low.size() - 1: lip(j, low[i], low[i + 1], 0.13)
	for q in low: j.tube(q * Vector3(0.9, 1, 0.975) + Vector3(0, 0.36, 0), 0.27, 0.0, 0.85, GOLD.darkened(0.1), "y", 4)
	var jaw := j.build()
	jaw.name = "jaw"
	jaw.position = Vector3(0, -0.72, 0.9)
	n.add_child(jaw)
	return n

static func lip(k: Kit, a: Vector3, b: Vector3, w: float) -> void:
	var d := b - a
	var yaw := rad_to_deg(atan2(d.x, d.z))
	k.box((a + b) * 0.5, Vector3(w * 2.2, w * 2.0, d.length() + 0.12), LIP, Vector3(-rad_to_deg(atan2(d.y, Vector2(d.x, d.z).length())), yaw, 0))
