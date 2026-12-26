extends RefCounted
## Vehicles of the surprises (play/surprise.gd): the payroll van and the looter.
static func build(name: String) -> Node3D:
	var k := Kit.new()
	k.outline = 0.08
	match name:
		"van":        # an armoured hover van, nose to +z
			var steel := Color("6f8a74")
			k.box(Vector3(0, 0.3, -0.35), Vector3(2.0, 1.2, 2.7), steel, Vector3.ZERO, Vector2(0.9, 0.95))
			k.box(Vector3(0, 0.1, 1.45), Vector3(1.8, 0.85, 1.0), Color("566b5a"), Vector3.ZERO, Vector2(0.85, 0.7))
			for x in [-1.08, 1.08]:
				for z in [-1.1, 1.0]: k.tube(Vector3(x, -0.35, z), 0.42, 0.42, 0.34, Color("22242c"), "x", 8)
			for z in [-1.3, -0.35, 0.6]: k.box(Vector3(0, 0.93, z), Vector3(1.9, 0.12, 0.16), Color("2c362e"))
			k.box(Vector3(0, 0.95, -0.85), Vector3(1.0, 0.25, 0.6), Color("c99a1c"))
			k.glow = true
			k.box(Vector3(0, 0.5, 1.75), Vector3(1.3, 0.22, 0.1), Color("9fd8c8"))
			for x in [-0.7, 0.7]: k.box(Vector3(x, 0.05, 1.97), Vector3(0.3, 0.16, 0.06), Color("fff0b0"))
			k.box(Vector3(0, 1.1, -0.85), Vector3(0.16, 0.06, 0.42), Color("1fae54"))
			for x in [-0.99, 0.99]: k.box(Vector3(x, 0.25, -0.35), Vector3(0.05, 0.12, 2.2), Color("1fae54"))
			k.part("lamp", Vector3(0, 1.0, 0.75), Vector3(0, 7, 0))
			k.glow = true
			k.box(Vector3(0.2, 0, 0), Vector3(0.3, 0.2, 0.2), Color("ffae1a"))
			k.box(Vector3(-0.2, 0, 0), Vector3(0.3, 0.2, 0.2), Color("ff4a1a"))
		"cutter":     # customs: a white launch with a blue stripe and one large lamp
			var white := Color("dfe6f2")
			k.box(Vector3(0, 0.1, 0), Vector3(1.5, 0.8, 3.2), white, Vector3.ZERO, Vector2(0.8, 0.85))
			k.box(Vector3(0, 0.05, 1.95), Vector3(1.1, 0.55, 0.9), white.darkened(0.12), Vector3.ZERO, Vector2(0.6, 0.6))
			k.box(Vector3(0, 0.55, 0.35), Vector3(0.95, 0.5, 1.1), Color("1b2a48"), Vector3.ZERO, Vector2(0.8, 0.75))
			k.box(Vector3(0, 0.52, -0.95), Vector3(1.3, 0.12, 0.5), Color("2f5fa8"))
			for s in [-1.0, 1.0]:
				k.box(Vector3(s * 1.35, 0.0, -0.4), Vector3(1.3, 0.14, 1.3), Color("2f5fa8"), Vector3(0, s * 0.3, 0))
				k.tube(Vector3(s * 0.95, 0.0, -1.3), 0.34, 0.28, 1.3, Color("3a4356"), "z", 8)
			k.glow = true
			k.ball(Vector3(0, 0.1, 2.45), Vector3(0.3, 0.3, 0.2), Color("e8f8ff"), 8, 4)
			for s in [-1.0, 1.0]: k.box(Vector3(s * 0.95, 0.0, -1.98), Vector3(0.4, 0.3, 0.08), Color("6fc8ff"))
			k.part("lamp", Vector3(0, 0.95, 0.2), Vector3(0, 9, 0))
			k.glow = true
			k.box(Vector3(0.22, 0, 0), Vector3(0.34, 0.22, 0.22), Color("ff3a4a"))
			k.box(Vector3(-0.22, 0, 0), Vector3(0.34, 0.22, 0.22), Color("3a8aff"))
		"looter":     # a tow truck with wings and a grabbing claw
			var paint := Color("9a5fd0")
			k.box(Vector3(0, 0.1, 0), Vector3(1.3, 0.8, 2.5), paint, Vector3.ZERO, Vector2(0.8, 0.8))
			k.ball(Vector3(0, 0.5, 0.45), Vector3(0.45, 0.4, 0.65), Color("1b2430"), 8, 4)
			for s in [-1.0, 1.0]:
				k.box(Vector3(s * 1.25, 0.05, -0.35), Vector3(1.5, 0.16, 1.0), paint.darkened(0.25), Vector3(0, s * 0.35, 0))
				k.tube(Vector3(s * 1.75, 0.05, -0.5), 0.3, 0.24, 1.3, Color("3a3d49"), "z", 7)
				k.box(Vector3(s * 0.5, -0.05, 1.75), Vector3(0.16, 0.2, 1.1), Color("b9bcc6"), Vector3(0, -s * 0.35, 0))
				k.box(Vector3(s * 0.42, -0.05, 2.3), Vector3(0.36, 0.2, 0.16), Color("b9bcc6"))
			k.box(Vector3(0, 0.55, -0.9), Vector3(1.0, 0.5, 0.8), Color("8a6a3a"))
			k.glow = true
			for s in [-1.0, 1.0]:
				k.box(Vector3(s * 1.75, 0.05, -1.18), Vector3(0.34, 0.3, 0.08), Color("ff7ad0"))
				k.box(Vector3(s * 0.25, 0.62, 0.95), Vector3(0.2, 0.12, 0.08), Color("ffe14a"))
			k.box(Vector3(0, 0.82, -0.9), Vector3(0.5, 0.05, 0.3), Color("ffd23a"))
	return k.build()
