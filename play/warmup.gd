class_name Warmup
## Builds models and landscapes before they are needed, so that nothing stutters in flight.

static func mission(m: Mission) -> void:
	var foes := {}
	for e in m.def.get("events", []):
		if e.has("spawn"): foes[e.spawn] = true
		if e.has("scene") and not m.lands.has(e.scene):
			m.lands[e.scene] = m.terrain.get_script().new()
			m.lands[e.scene].setup(e.scene, hash(e.scene))
		if e.has("boss") and DB.has("bosses", e.boss):
			var b := DB.item("bosses", e.boss)
			boss(b)
			Shatter.cut(b.model)
			for ph in b.phases: if ph.has("adds"): foes[ph.adds.enemy] = true
	for id in foes: enemy(id)
	for k in ["coin", "repair", "shield", "energy", "overtime", "crate", "case"]: _model("pickups/" + k)

## Everybody a region can send, for the endless shift.
static func pool(p: Dictionary) -> void:
	for g in ["small", "medium", "large", "ground"]: for id in p.get(g, []): enemy(id)
	for id in p.get("mini", []): boss(DB.item("bosses", id))

static func enemy(id: String) -> void:
	if not DB.has("enemies", id): return
	var d := DB.item("enemies", id)
	_model(d.model)
	if d.has("turret"): _model(d.turret)

static func boss(b: Dictionary) -> void: for q in [b] + b.get("parts", []): if q.has("model"): _model(q.model)

static func _model(id: String) -> void: Kit.model(id).free()
