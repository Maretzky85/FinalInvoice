class_name Lessons
extends RefCounted
## Explains a thing the first time it matters, once per player (Game.settings.cards): a new pilot or the test lab does not start from the beginning. Options: DOLORES. The flight stops until the player has read the card (ui/lesson.gd).
## Never while a boss is there or announced: what comes up then is taught at the next occasion.
## [title, text]. {fire}, {missile}... become the button the player really has.
const CARDS := {
	"start": ["HOW THIS WORKS", "Hold {fire} to shoot. Only the middle of your ship can be hit.\nMissile: {missile}. Wait for the red brackets, then it hits harder.\nFly close to coins to collect them. Shoot anything red and round."],
	"swap": ["TWO MAIN GUNS", "Press {swap} to change to the other one. The gun you are not using reloads by itself."],
	"fury": ["OVERTIME", "The yellow bar is full. Press {fury} and all enemy bullets vanish. For six seconds your guns fire much faster and harder, for free.\nWrecks fill it again. Save it for something large."],
	"special": ["YOUR SPECIAL", "That hurt. Press {special} on days like this: it clears some room.\nYou only get a few per flight."],
	"combo": ["COMBO BONUS", "Ten wrecks in a row earn you a bonus. It is listed on the left. The next one comes at 30.\nA hit on the hull takes one away."],
	"shield": ["SHIELD GONE", "The blue bar on the left comes back if nothing hits you for a moment.\nThe orange bar on the right is your hull. That one does not come back."],
	"energy": ["OUT OF ENERGY", "Every gun you add drinks from the same generator, and yours cannot keep up.\nBetter ones are under UPGRADES."],
	"power": ["OUT OF ENERGY", "Press {swap} for the other gun. That one runs on bullets, so your generator can recover."],
	"back": ["BEHIND YOU", "Enemies also come from the sides and from behind. An arrow at the edge shows where.\nRear guns are made for this."],
	"ward": ["BLUE BUBBLE = SHIELD", "Your bullets hardly scratch it. Energy weapons eat it for breakfast."],
	"elite": ["SOMEBODY IMPORTANT", "The one with the glow and the name is tougher than the rest. The word next to the name is the trick it has.\nIt always carries a briefcase. Fetch it."],
	"close": ["CLOSE CALLS", "Bullets that just miss you fill the overtime bar a little and keep your combo alive.\nBeing brave pays. Being hit does not."],
	"scan": ["CUSTOMS", "They want to see what is in your hold, and you know what is in your hold.\nHold {swap} to throw it out. Or stay out of the light until they give up. Or shoot them."],
	"loot": ["YOU FOUND A GUN", "The colour tells how good it is: white, green, blue, purple, orange.\nAfter the flight you can compare it with yours and fit it."],
	"plate": ["STEEL CORNERS = ARMOUR", "Energy weapons only warm it up. Kinetic guns and missiles go through."]}
const GAP := 5.0            ## seconds of flight between two cards
var m: Mission
var queue := []
var last := -GAP

func teach(what: String) -> void:
	if m.preview or m.manual or m.state != "play" or Game.p.is_empty(): return
	if Game.settings.get("dolores", "explains") != "explains" or what in known() or what in queue or not m.bosses.is_empty(): return
	queue.append(what)

## The cards this player has read. The first time: collected from the three files, where they were kept before version 31.
static func known() -> Array:
	if not Game.settings.has("cards"):
		var a := []
		for i in 3:
			for k: String in Game.peek_slot(i).get("flags", {}): if k.begins_with("card_") and not k.trim_prefix("card_") in a: a.append(k.trim_prefix("card_"))
		Game.settings.cards = a
	return Game.settings.cards

func step() -> void:
	if queue.is_empty() or not m.bosses.is_empty() or m.state != "play" or m.clock - last < GAP: return
	last = m.clock
	var what: String = queue.pop_front()
	known().append(what)
	Game.save_settings()
	m.hold(UiLesson.make(m.hud, what, CARDS[what]))
