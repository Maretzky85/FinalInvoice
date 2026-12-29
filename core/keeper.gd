class_name Keeper
## The opinion of the shopkeeper of this port (data/keepers). about: "look" at something on the shelf, "buy", "sell", "dear" = cannot pay.
static func says(about: String) -> String:
	var id: String = DB.item("locations", Game.p.loc).keeper.id
	return DB.item("keepers", id)[about].pick_random()
