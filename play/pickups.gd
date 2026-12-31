class_name Pickups
extends Node3D
## Coins, repair, shield, energy, overtime, cargo crates. Small objects, so plain nodes with shared meshes.
var m: Mission
var list := []      # {kind, pos, vel, val, node, t}

## A briefcase. What is in it is decided now, so that the light can tell how good it is.
func drop(p: Vector2, luck := 0.0, legendary := false) -> void:
	var tier: float = Region.of(m.def.get("loot_region", m.def.get("region", "earth"))).case
	var c := add("case", p)
	if Game.year() > 0: tier = 4.0
	var at := ceilf(tier) if randf() < 0.5 else floorf(tier)
	if Arms.legends_at(at): m.tally.dry += 1          # the seventh briefcase without an orange one is orange for sure; those that cannot be do not count
	c.part = Arms.legend(at) if legendary or (Arms.legends_at(at) and m.tally.dry >= 7) else Arms.roll(at, luck)
	var rare := Rarity.of(c.part)
	if rare == 4: m.tally.dry = 0
	var col: Color = Rarity.info(c.part).col
	c.light = Elite.shine(col, Vector2(1.3 + 0.35 * rare, 4.0 + 2.6 * rare), true)
	add_child(c.light)
	m.fx.p(Fx.RING, m.v3(p, 0.5), Vector3.ZERO, 0.5, 2.5 + rare * 1.5, 0.6, col)
	if rare < 2: return
	m.comic("%s!" % Rarity.LEVELS[rare].name, p + Vector2(0, -2.0), 0.8 + 0.2 * rare, col)
	Sfx.alert("loot_top" if rare >= 3 else "loot_good", 0.0, rare >= 3)

func _free(c: Dictionary) -> void:
	for k in ["node", "light"]: if c.get(k) != null: c[k].queue_free()

## Returns the new entry; {} if there are too many coins already: then it is paid at once.
func add(kind: String, p: Vector2, val := 0) -> Dictionary:
	if list.size() > 90 and kind == "coin":
		m.tally.earn(val)
		return {}
	var n: Node3D = null
	if kind != "coin":           # coins share one MultiMesh
		n = Kit.model(kind if "/" in kind else "pickups/" + kind)
		add_child(n)
	list.append({"kind": kind, "pos": p, "vel": Vector2.from_angle(randf() * TAU) * randf_range(2, 7), "val": val, "node": n, "t": randf() * 3.0, "age": 0.0})
	return list[-1]

func step(dt: float) -> void:
	var pl := m.player
	var reach := 4.2 * (2.5 if pl.can("magnet") else 1.0) * (1.0 + m.streak.v("magnet"))
	var keep := []
	for c in list:
		c.t += dt
		c.age += dt
		c.vel = c.vel.lerp(Vector2(0, 3.2 if c.kind != "case" else 1.7), 1.0 - exp(-2.5 * dt))
		var d: Vector2 = pl.pos - c.pos
		var pull: bool = not pl.dead and (d.length() < reach or m.collect_all) and c.age > 0.25
		if pull: c.pos += d.normalized() * dt * (18.0 + 14.0 * c.age if m.collect_all else 24.0)
		else: c.pos += c.vel * dt
		c.pos.x = clampf(c.pos.x, -14.5, 14.5)
		if not pl.dead and d.length() < 1.5 and c.age > 0.2:
			take(c)
			_free(c)
			continue
		if c.pos.y > 12.0:
			_free(c)
			continue
		if c.has("light"):
			c.light.position = Vector3(c.pos.x, 0.1, c.pos.y)
			c.light.scale.x = 0.85 + 0.2 * sin(c.t * 6.0)
		if c.node:
			c.node.position = Vector3(c.pos.x, 0.3, c.pos.y)
			c.node.rotation.y = c.t * 3.5
		keep.append(c)
	list = keep
	_draw_coins()

var coins: MultiMeshInstance3D
func _draw_coins() -> void:
	if coins == null:
		var one := Kit.model("pickups/coin")
		var src: MeshInstance3D = one if one is MeshInstance3D else one.find_children("*", "MeshInstance3D", true, false)[0]
		coins = MultiMeshInstance3D.new()
		coins.multimesh = MultiMesh.new()
		coins.multimesh.transform_format = MultiMesh.TRANSFORM_3D
		coins.multimesh.mesh = src.mesh
		coins.multimesh.instance_count = 128
		coins.material_override = src.material_override
		coins.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		coins.custom_aabb = AABB(Vector3(-40, -10, -40), Vector3(80, 20, 80))
		add_child(coins)
		one.free()
	var n := 0
	for c in list:
		if c.kind != "coin" or n >= 128: continue
		coins.multimesh.set_instance_transform(n, Transform3D(Basis.from_euler(Vector3(0.7, c.t * 3.5, 0)), Vector3(c.pos.x, 0.3, c.pos.y)))
		n += 1
	coins.multimesh.visible_instance_count = n

func take(c: Dictionary) -> void:
	var pl := m.player
	var p := m.v3(c.pos, 0.5)
	if m.duty and m.duty.take(c): return
	match c.kind:
		"coin":
			m.tally.earn(c.val)
			m.fx.sparks(p, 3, 6.0, Color("ffd23a"))
			Sfx.play("coin", -8.0, 1.0 + minf(0.5, m.tally.combo * 0.004))
			return
		"repair":
			pl.heal(pl.hull_max * 0.25)
			m.comic("+HULL", c.pos, 0.8, Color("7dffb0"))
		"shield":
			pl.shield = float(pl.sh.get("cap", 0))
			if pl.sh.is_empty(): pl.heal(20)
			m.comic("+SHIELD", c.pos, 0.8, Color("28e6ff"))
		"energy":
			pl.energy = pl.store
			if pl.rack: pl.rack.fill()
			pl.special.ammo += 1 if not pl.special.w.is_empty() and randf() < 0.5 else 0
			m.comic("+ENERGY", c.pos, 0.8, Color("ffd23a"))
		"overtime":
			pl.add_overtime(35.0)
			m.comic("+OVERTIME", c.pos, 0.8, Color("ffd23a"))
		"case":
			var part: Dictionary = c.get("part", {})
			if part.is_empty(): part = Arms.roll(2.0)
			var col: Color = Rarity.info(part).col
			m.tally.loot.append(part)
			m.tally.feat("cases")
			if m.hud: m.hud.banner(Arms.title(part).to_upper(), 2.6, col)
			m.fx.p(Fx.RING, p, Vector3.ZERO, 0.5, 5.0, 0.6, col)
			Sfx.play("loot_good" if Rarity.of(part) >= 2 else "overtime_ready", 2.0)
			m.teach("loot")
			return
		"crate":
			var gs: Array = DB.all("goods").filter(func(g): return not g.get("illegal", false) or randf() < 0.3)
			if not gs.is_empty():
				var g: Dictionary = gs.pick_random()
				m.tally.crates[g.id] = int(m.tally.crates.get(g.id, 0)) + 1
				m.comic("+1 " + str(g.name).to_upper(), c.pos, 0.7, Color("ffb35a"))
			Sfx.play("crate")
			return
	m.fx.p(Fx.RING, p, Vector3.ZERO, 0.3, 2.5, 0.35, Color("7dffb0"))
	Sfx.play("powerup")
