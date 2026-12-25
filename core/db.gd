extends Node
## Data registry. Every res://data/<category>/*.json is loaded; a file holds one entry or an array of entries, each with "id".
## Adding content = dropping in a JSON file. New categories need no code: DB.all("anything").
var tables := {}

func _ready() -> void:
	reload()

func reload() -> void:
	tables.clear()
	for cat in DirAccess.get_directories_at("res://data"):
		var tab := {}
		for f in DirAccess.get_files_at("res://data/" + cat):
			if not f.ends_with(".json"): continue
			var path := "res://data/%s/%s" % [cat, f]
			var j = JSON.parse_string(FileAccess.get_file_as_string(path))
			if j == null:
				push_error("DB: bad JSON " + path)
				continue
			for e in (j if j is Array else [j]):
				if not e.has("id"): push_error("DB: entry without id in " + path)
				elif tab.has(e.id): push_error("DB: duplicate id %s in %s" % [e.id, path])
				else: tab[e.id] = e
		tables[cat] = tab

func has(cat: String, id) -> bool:
	return tables.has(cat) and tables[cat].has(id)

func item(cat: String, id) -> Dictionary:
	if has(cat, id): return tables[cat][id]
	push_error("DB: no %s '%s'" % [cat, id])
	return {}

## All entries of a category, sorted by "order", then price, then id.
func all(cat: String) -> Array:
	var a: Array = tables.get(cat, {}).values()
	a.sort_custom(func(x, y):
		var ox: float = x.get("order", 0.0); var oy: float = y.get("order", 0.0)
		if ox != oy: return ox < oy
		var px: float = x.get("price", 0.0); var py: float = y.get("price", 0.0)
		return px < py if px != py else str(x.id) < str(y.id))
	return a

## A buyable part, whichever category it lives in (weapons or gear).
func part(id) -> Dictionary:
	return tables.weapons[id] if has("weapons", id) else item("gear", id)
