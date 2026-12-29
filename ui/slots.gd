class_name UiSlots
## Names of the places on a ship, and which of them may never be empty.
const NAMES := {"front": "MAIN GUN 1", "front2": "MAIN GUN 2", "missile": "MISSILES", "rear": "REAR GUN", "left": "LEFT SIDEKICK", "right": "RIGHT SIDEKICK", "special": "SPECIAL", "shield": "SHIELD", "generator": "GENERATOR", "stash": "YOUR STASH"}
static func needed(sl: String) -> bool: return sl in ["front", "shield", "generator"]
