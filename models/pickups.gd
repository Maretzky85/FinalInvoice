extends RefCounted
static func build(name: String) -> Node3D:
	var k := Kit.new()
	k.outline = 0.07
	var gold := Color("ffc21a")
	match name:
		"coin":
			k.tube(Vector3.ZERO, 0.36, 0.36, 0.14, gold, "y", 8)
			k.glow = true
			k.box(Vector3(0, 0.09, 0), Vector3(0.12, 0.04, 0.36), Color("fff0a0"))
		"case":
			k.box(Vector3.ZERO, Vector3(1.5, 0.45, 1.1), Color("3a2a22"))
			k.box(Vector3(0, 0, -0.68), Vector3(0.5, 0.2, 0.2), Color("1a1412"))
			k.glow = true
			for x in [-0.45, 0.45]: k.box(Vector3(x, 0.24, -0.35), Vector3(0.18, 0.08, 0.25), Color("e0a010"))
			k.box(Vector3(0, 0.24, 0.15), Vector3(0.5, 0.05, 0.12), Color("e0a010"))
		"crate":
			k.box(Vector3.ZERO, Vector3(1, 0.8, 1), Color("a8682c"))
			for x in [-0.36, 0.36]: k.box(Vector3(x, 0, 0), Vector3(0.14, 0.9, 1.08), Color("5a3a1e"))
			k.glow = true
			k.box(Vector3(0, 0.43, 0), Vector3(0.4, 0.05, 0.12), Color("ffb35a"))
		_:
			var c: Color = {"repair": Color("40ff7a"), "shield": Color("28e6ff"), "energy": Color("ffe23a"), "fury": Color("ff9a1a")}.get(name, Color.WHITE)
			k.tube(Vector3.ZERO, 0.6, 0.6, 0.35, Color("1c2433"), "y", 6)
			k.glow = true
			for i in 6:
				var a := TAU * (i + 0.5) / 6
				k.box(Vector3(cos(a) * 0.58, 0.05, sin(a) * 0.58), Vector3(0.1, 0.3, 0.1), c)
			match name:
				"repair":
					k.box(Vector3(0, 0.2, 0), Vector3(0.65, 0.1, 0.2), c)
					k.box(Vector3(0, 0.2, 0), Vector3(0.2, 0.1, 0.65), c)
				"shield": k.plate([[-0.35, -0.35], [0.35, -0.35], [0.3, 0.1], [0, 0.42], [-0.3, 0.1]], 0.17, 0.25, c)
				"energy":
					k.plate([[0.12, -0.42], [-0.25, 0.05], [0.05, 0.05]], 0.17, 0.25, c)
					k.plate([[-0.12, 0.42], [0.25, -0.05], [-0.05, -0.05]], 0.17, 0.25, c)
				_: k.plate([[0, -0.45], [0.3, 0.0], [0.2, 0.35], [-0.2, 0.35], [-0.3, 0.0]], 0.17, 0.25, c)
	return k.build()
