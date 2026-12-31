class_name News
## The headlines of the day (data/news): jokes, they change nothing. One the pilot started on the way (fx "news") stays in print for some days.
## An entry: {id, head, text, needs: region that has to be open, tip: only printed when somebody starts it}
const IN_PRINT := 4

static func today() -> Array:
	var f: Dictionary = Game.p.get("flags", {})
	var day := int(Game.p.get("day", 1))
	var out := []
	var own: Array = f.get("headline", [])                    # [id, day]
	if own.size() == 2 and DB.has("news", own[0]) and day - int(own[1]) < IN_PRINT: out.append(DB.item("news", own[0]))
	var pool := DB.all("news").filter(func(e): return not e.get("tip", false) and e.get("needs", "earth") in Game.p.regions)
	var h := absi(hash("news%d|%d" % [int(Game.p.get("seed", 0)), day]))
	for i in mini(2, pool.size()): out.append(pool.pop_at((h / (1 + i * 97)) % pool.size()))
	return out.slice(0, 2)

static func start(id: String) -> void: Game.p.flags.headline = [id, int(Game.p.day)]
