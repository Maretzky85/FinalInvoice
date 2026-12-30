class_name UiSlots
## Names of the places on a ship, and which of them may never be empty.
const NAMES := {"front": "MAIN GUN 1", "front2": "MAIN GUN 2", "missile": "MISSILES", "rear": "REAR GUN", "left": "LEFT SIDEKICK", "right": "RIGHT SIDEKICK", "special": "SPECIAL", "shield": "SHIELD", "generator": "GENERATOR", "stash": "YOUR STASH"}
## The slots in groups that are shown one at a time.
const SYSTEMS := [["WEAPONS", ["front", "front2", "rear", "left", "right", "missile", "special"]], ["DEFENSE", ["shield", "generator"]], ["STASH", ["stash"]]]
static func system(sl: String) -> int: return SYSTEMS.find_custom(func(q): return sl in q[1])
## The kind of part that goes there.
static func kind(sl: String) -> String: return {"front2": "front", "left": "side", "right": "side"}.get(sl, sl)
static func needed(sl: String) -> bool: return sl in ["front", "shield", "generator"]
