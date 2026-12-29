class_name Lessons
extends RefCounted
## Dolores explains a thing the first time it matters, once per player (Game.settings.cards), on the radio while the flight goes on. Options: DOLORES. The basics are taught in ORIENTATION (play/school.gd), everything is in the handbook.
## Never while a boss is there or announced: what comes up then is taught at the next occasion.
## [what she says, what to press or ""]. The radio is easy to miss in a fight: a button also belongs into the second one, which appears at the bottom afterwards. {fire}, {missile}... become the button the player really has.
const LINES := {
	"start": ["Only the middle of your ship can be hit. The rest is decoration.", "HOLD {fire} TO SHOOT, PRESS {missile} FOR A MISSILE"],
	"swap": ["Two main guns, dear. The one you are not using reloads by itself. Be more like that gun.", "PRESS {swap} FOR YOUR OTHER GUN"],
	"special": ["That hurt. Your special is for days like this. You have only a few of them, like friends.", "PRESS {special} FOR YOUR SPECIAL"],
	"combo": ["Ten wrecks in a row: that is a bonus, it is on the left. Take a hit on the hull and we forget one.", ""],
	"shield": ["Shield gone. The blue bar grows back if nobody hits you for a moment. The orange one does not.", ""],
	"energy": ["Out of energy. All your guns drink from one generator, and it is a small one. The WORKSHOP has thirstier people in mind.", ""],
	"power": ["Out of energy. Your other gun runs on bullets. Let the generator have its little rest.", "PRESS {swap} FOR YOUR OTHER GUN"],
	"back": ["They also come from behind. The arrow at the edge shows where. Rear guns exist. I only mention it.", ""],
	"ward": ["Blue bubble: a shield. Your bullets tickle it. Energy guns have it for breakfast.", ""],
	"ring": ["See the one with the glow and the name? Management. Kill that one: it carries the briefcase with the good parts. The others only carry grudges.", ""],
	"close": ["That bullet missed you by a whisker. Do it again: close calls fill the yellow bar. Do not tell the insurance.", ""],
	"scan": ["Customs. They want to see your hold, and we both know what is in it. Stay out of the light. Or shoot them, I am not your mother.", "HOLD {swap} TO THROW THE GOODS OUT"],
	"loot": ["You found a gun. White, green, blue, purple, orange: the nicer the colour, the angrier the owner. Try it on after the flight.", ""],
	"plate": ["Steel corners: armour. Energy only warms it up. Kinetic guns and missiles go straight through.", ""]}
const URGENT := ["scan", "ring"]          ## no use later
const GAP := 5.0            ## seconds of flight between two of them
var m: Mission
var queue := []
var last := -GAP

func teach(what: String) -> void:
	if m.preview or m.manual or m.school or m.state != "play" or Game.p.is_empty(): return
	if Game.settings.get("dolores", "explains") != "explains" or what in known() or what in queue or not m.bosses.is_empty(): return
	if what in URGENT: queue.push_front(what)
	else: queue.append(what)

## What this player has been told. The first time: collected from the three files, where they were kept before version 31.
static func known() -> Array:
	if not Game.settings.has("cards"):
		var a := []
		for i in 3:
			for k: String in Game.peek_slot(i).get("flags", {}): if k.begins_with("card_") and not k.trim_prefix("card_") in a: a.append(k.trim_prefix("card_"))
		Game.settings.cards = a
	return Game.settings.cards

func step() -> void:
	if queue.is_empty() or m.hud == null or not m.hud.radio.talk.is_empty() or not m.bosses.is_empty() or m.state != "play" or m.clock - last < GAP: return
	var what: String = queue.pop_front()
	if what == "ring" and not m.enemies.any(func(e): return e.elite != null and not e.dead): return          # gone already: the next one will do
	last = m.clock
	known().append(what)
	Game.save_settings()
	m.say(LINES[what][0])
	if LINES[what][1] != "":
		m.hud.hints = [UiHandbook.words(LINES[what][1])]
		m.hud.hint_t = 0.0
