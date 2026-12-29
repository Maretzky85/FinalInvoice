class_name PadBook
## What the player chose for each gamepad, by model, so that every pad keeps its own buttons. Two of the same model: first, second.
## One page: {"pads": {action: ["b0", "a5"]}, "swap_ab": bool, "pad": "xbox"}. Kept in Game.settings.pad_book.
const FIELDS := ["pads", "swap_ab", "pad"]
static var slots := {}          ## device number: page name

static func page(dev: int) -> Dictionary:
	return Game.settings.get("pad_book", {}).get(_slot(dev), _before())

static func write(dev: int, field: String, value) -> void:
	var p := page(dev).duplicate(true)
	p[field] = value
	_keep(dev, p)

static func clear(dev: int) -> void: _keep(dev, {})

static func forget(dev: int) -> void: slots.erase(dev)

## Up to 0.50 all pads shared one setup: a pad without a page starts with that.
static func _before() -> Dictionary:
	var p := {}
	for f in FIELDS: if Game.settings.has(f): p[f] = Game.settings[f]
	return p

static func _keep(dev: int, p: Dictionary) -> void:
	var book: Dictionary = Game.settings.get_or_add("pad_book", {})
	book[_slot(dev)] = p
	Game.save_settings()

static func _slot(dev: int) -> String:
	if not slots.has(dev):
		var id := "%s %s" % [Input.get_joy_guid(dev), Input.get_joy_name(dev)] if dev in Input.get_connected_joypads() else "pad"
		var k := 1
		while "%s #%d" % [id, k] in slots.values(): k += 1
		slots[dev] = "%s #%d" % [id, k]
	return slots[dev]
