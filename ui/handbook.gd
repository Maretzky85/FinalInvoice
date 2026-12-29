class_name UiHandbook
extends Control
## The rules, page by page, open at any time (menu in the base, pause in flight). Shots are drawn by the code of play/shot.gdshader, so they look exactly as in flight.
## A row: [icon name or picture number, colour, headline, text]. {fire} and the like become the player's own button.
const PAGES := [
	["HOW THIS GAME WORKS", "You are a mercenary. Fly, get paid, buy a bigger gun, fly again.", [
		["star", "ffd23a", "1. THE WAY THROUGH", "20 story wars: 5 each on Earth, the Moon, Mars and at the Ledger. The gold NEXT JOB plate in the port starts the next one."],
		["coin", "ffd23a", "2. MONEY", "Wrecks and the fee pay. Fee in full from about half of all wrecks. Losing costs a repair bill, never your ship or your guns."],
		["up", "4dff9a", "3. GET STRONGER", "SHIP, then WORKSHOP, after every flight or two. Main gun first, then shield and generator, then sidekicks."],
		["skull", "ff4a5a", "4. STUCK?", "Fly an extra job with one or two skulls, upgrade, try again. A lost war gets a little easier each time."],
		["ship", "c45cff", "5. ALL THE REST IS OPTIONAL", "Trading, the bar, companies, other systems, black holes. More money, odd parts, good stories. You can finish without them."],
		["check", "28e6ff", "LOST THE THREAD?", "In any port: open the menu and ask WHAT SHOULD I DO NOW? Dolores looks at your ship and your money and tells you."]]],
	["FLYING", "Six things you need. The rest is optional.", [
		["ship", "28e6ff", "FLY AND SHOOT", "Hold {fire} to fire. Only the middle of your ship can be hit, so narrow gaps are fine."],
		["shield", "28e6ff", "SHIELD", "The blue bar on the left edge. Takes the hits first. Leave it alone for a moment and it fills up again."],
		["skull", "ff4a5a", "HULL", "The orange bar on the right edge. Does not come back by itself. Green boxes repair a quarter of it."],
		["generator", "c45cff", "ENERGY", "Every gun drinks from the generator. Empty bar: weak fire. Upgrade the generator or use fewer guns."],
		["coin", "ffd23a", "COINS", "Fly close and they come to you. Wrecks pay more while your combo is high."],
		["star", "ffd23a", "COMBO", "Shoot one wreck after another. At 10, 30, 60, 100 and 150 you get a bonus. A hit on the hull costs one step."]]],
	["YOUR GUNS", "Two kinds of damage. That is the whole secret.", [
		["front", "28e6ff", "ENERGY", "Eats blue shields. Weak against steel plates. Needs a good generator."],
		["front", "ffb35a", "KINETIC", "Breaks steel plates. Weak against blue shields. Has a magazine and reloads."],
		["front", "4dff9a", "TWO MAIN GUNS", "{swap} swaps them. The one you do not use reloads by itself. Best is one of each kind."],
		["side", "7dffb0", "TURN YOUR GUNS", "{mode} turns the rear gun to the front (weaker, and nobody watches your back), then the sidekicks to the back, then all as before."],
		["missile", "ff7a3c", "MISSILES", "{missile} fires. The tubes fill up again for free. If yours shows red brackets, wait for them: a full lock hits harder."],
		["special", "ff5fa8", "SPECIAL", "{special} fires. Few shots, big effect. Some also wipe away enemy bullets. The WORKSHOP sells them."],
		["star", "ffd23a", "OVERTIME", "Wrecks fill the yellow bar. When full, press {fury}: all bullets vanish, and for 6 seconds you fire faster and harder, for free, and take half damage."]]],
	["THEIR SHOTS", "The picture tells you what it does.", [
		[20, "ff4f7b", "SHELL, SKULL, DART", "A third of the damage goes through your shield."],
		[21, "ff7a4a", "MOON, SWIRL", "Flies in a curve. Do not stand where it is going."],
		[25, "ff4a6a", "STAMP", "Stops and goes, stops and goes."],
		[27, "ff6a8a", "BUTTON", "Bounces off the side of the screen once."],
		[28, "ff5aa0", "BINGO BALL", "Snakes from side to side."],
		[29, "ff7a5a", "LETTER", "Slows you down for a moment. It is a tax letter."],
		[30, "ff3af0", "CHECKER", "May split into two."],
		[22, "ff6a2a", "STAR", "Starts slowly, then hurries."],
		[23, "ff3aa8", "DIGIT", "Some stop, turn white and jump at you."],
		[33, "ff7a4a", "ARROW", "Hurts shields more, the hull less, and steals energy."]]],
	["WARNINGS", "Things that look bad and are.", [
		["arrow", "ff4a5a", "RED ARROWS AT THE EDGE", "Somebody comes in there in about a second: from the side or from behind."],
		["shield", "6fb0ff", "BLUE BUBBLE", "This enemy has a shield. Use an energy gun."],
		["shield", "cfd8ff", "STEEL CORNERS", "This enemy has armour. Use a kinetic gun or a missile."],
		["star", "ffd23a", "A NAME AND A GLOW", "An elite: tougher, with one trick, and always a briefcase. Its light has the colour of what is inside."],
		["skull", "ff4a5a", "BOSSES", "Shoot the parts off first. Every part you break is one gun less, and it pays."],
		["special", "ff8a2e", "RED BARRELS", "They explode, and so does everything around them. Start with those."]]],
	["MONEY", "The actual war.", [
		["star", "ffd23a", "STORY JOBS", "The big yellow sign in the dock. They open new worlds."],
		["crate", "ff5fa8", "EXTRA JOBS", "A new list after every flight. The skulls show the danger. One or two at the start."],
		["up", "4dff9a", "WORKSHOP", "Try any gun or level before you pay. Until you fly you get all your money back, after that 70%. Finds bring scrap value."],
		["front", "28e6ff", "LEVELS 3, 5 AND 7", "A gun gets one free modification at each. Choose it in the WORKSHOP. It works all the time, unlike the bonuses of a combo."],
		["crate", "ffb35a", "TRADE", "Optional. Buy where it is cheap and sell where it is dear."],
		["skull", "ff4a5a", "WHEN YOU CRASH", "You lose some money, never your ship or guns. A story job gets a little easier with every try."]]],
	["LOOT AND EXTRAS", "Found, not bought. Usually not returned either.", [
		["crate", "4aa8ff", "BRIEFCASES", "The light shows how good it is: white, green, blue, purple, orange. Elites always carry one."],
		["front", "4dff7a", "BONUSES", "Green and blue parts have one bonus, purple ones have two. Blue and up are stronger too."],
		["star", "ff9a2a", "LEGENDARY", "Orange, never on Earth. Each breaks a rule. Six good cases without one, and the seventh is orange."],
		["arrow", "ff4a5a", "SURPRISES", "Shoot down the audit. Rob the convoy. Stop the looter. All three pay."],
		["skull", "ff4a5a", "SECOND FORM", "Big bosses change at half health. They drop a repair and a shield then."],
		["check", "ffd23a", "BOUNTY BOARD", "Under SIDE JOBS: three goals that count in every job. Paid in parts."],
		["special", "c45cff", "THE ENDLESS SHIFT", "Open after Earth. It gets harder until you drop. Every shift leaves a better briefcase."],
		["up", "4dff9a", "ANOTHER YEAR", "After the ending: the story again, with your guns and tougher enemies."]]],
	["MORE FOR YOUR SHIP", "Under SHIP in the port: EXTRAS and PAINT.", [
		["special", "28e6ff", "MODULE BAY", "Opens when Earth is done. One slot, for a talent of another ship."],
		["star", "ff7ac0", "CO-PILOT", "Opens after two wars on the Moon. One seat. Works alone, takes a cut of your pay."],
		["star", "ffd23a", "BONUS SCHEME", "What a combo gives you, step by step. You choose, for free. It works only while the combo lasts."],
		["ship", "ff7ac0", "PAINT SHOP", "Changes only the looks. Some paint is for sale, some is worn by elites, one waits at the ending."]]],
	["STRANGE THINGS", "The shops sell them. Nobody asked why.", [
		["star", "4dff9a", "MODIFICATIONS", "At levels 3, 5 and 7 you choose one, free. The last ones in the list are strange: other ammunition, fire, frost, viruses."],
		["special", "ff8a2e", "FIRE AND POISON", "Keep working after the hit. Fire is orange, poison is green."],
		["front", "8fe0ff", "FROST AND SPARKS", "Frost stops them for a moment. Sparks jump to the two nearest neighbours."],
		["skull", "7dff4a", "VIRUS: CHAIN LETTER", "When an infected enemy dies, the virus jumps to the next two."],
		["lock", "6aa8ff", "VIRUS: BLUE SCREEN", "Infected enemies cannot shoot for a moment. Bosses only laugh."],
		["ship", "7fd4ff", "VIRUS: CAREER CHANGE", "Small enemies fight for you for 6 seconds. Then they are laid off, loudly."]]],
	["ASKING FOR TROUBLE", "All of it is optional. All of it pays.", [
		["special", "fff0a0", "CLOSE CALLS", "Bullets that just miss you fill the overtime bar a little and keep your combo alive."],
		["star", "ff4f7b", "YOUR OWN SMALL PRINT", "On the jobs page, press {alt} on a job and make it harder. Each line raises the fee, and together they earn you an extra part."],
		["check", "ffd23a", "THREE GOALS", "Every story mission has three. You can fly it again for them. Each pays once, all three bring a good part."],
		["skull", "ff4d6d", "CONTRABAND", "With illegal goods aboard, customs may stop you in flight. Throw them out (hold {swap}), stay out of the light, or shoot."],
		["coin", "4dff9a", "GETTING THROUGH", "If the goods get past a patrol, the buyer adds a fifth of their value. If they are found, you lose them and pay a fine."]]],
	["COMPANIES", "Four of them own the ports and hand out the extra jobs. You never have to choose one.", [
		["star", "ffd23a", "WHAT THEY THINK OF YOU", "Each company has an opinion of you, from -100 to 100. You start at 0. It never costs you a story job."],
		["up", "4dff9a", "HOW IT GOES UP", "Fly an extra job for a company and it likes you more. Its rival likes you a little less. Failing costs 3."],
		["coin", "ffd23a", "FRIENDS", "Their ports sell you parts for less, take a smaller cut when you trade, and add a tip to the fee."],
		["skull", "ff4a5a", "ENEMIES", "At -30 and below: higher prices in their ports, and ambushes on the way there."],
		["lock", "c45cff", "THE PERK", "From 50 up you get one extra: safe cargo, free towing, half an overtime bar, or fewer ambushes."],
		["coin", "ff5fa8", "GIFTS", "On the companies page you can buy +8 opinion with money, up to 40. Pure luxury. Buy guns first."]]]]
var back: Control
var box: UiPanel
var body: Control
var n := 0
var btn: UiBtn
static var last := 0
static var shot_shader: Shader

static func open(parent: Control) -> UiHandbook:
	var o := UiHandbook.new()
	o.back = parent.get_viewport().gui_get_focus_owner()
	o.size = parent.size
	o.z_index = 42
	parent.add_child(o)
	return o

func _ready() -> void:
	n = last
	var w := 1500.0
	var h := 960.0
	box = UiPanel.make(self, Rect2((size.x - w) * 0.5, (size.y - h) * 0.5, w, h), Ui.GOLD, _paint)
	btn = UiBtn.at(box, Rect2(500, h - 90, 500, 68), "DONE", close, {"center": true, "accent": Ui.GOLD, "snd": "ui_back", "on_side": turn})
	for d in ["left", "right", "top", "bottom"]: btn.set("focus_neighbor_" + d, btn.get_path_to(btn))
	for d in [-1, 1]:
		var b := UiBtn.at(box, Rect2(330 if d < 0 else 1010, h - 90, 160, 68), "<" if d < 0 else ">", turn.bind(d), {"center": true, "snd": ""})
		b.focus_mode = Control.FOCUS_NONE
	Pad.device_changed.connect(box.queue_redraw)
	_fill()
	Ui.grab(btn)
	Ui.pop(box)

func turn(d: int) -> void:
	n = posmod(n + d, PAGES.size())
	last = n
	Sfx.play("ui_page")
	_fill()

func _rows() -> Array: return PAGES[n][2]

func _spot(i: int) -> Rect2:
	var two := _rows().size() > 6
	var h := 132.0 if two else 116.0
	return Rect2(50 + (i % 2) * 710, 150 + (i / 2) * h, 690, h) if two else Rect2(50, 150 + i * h, 1400, h)

func _fill() -> void:
	if body: body.queue_free()
	body = Control.new()
	body.mouse_filter = MOUSE_FILTER_IGNORE
	box.add_child(body)
	for i in _rows().size():
		var q: Array = _rows()[i]
		if q[0] is int:
			var s := shot(q[0], Color(q[1]))
			s.position = _spot(i).position + Vector2(60, 50) - s.size * 0.5
			body.add_child(s)
	box.queue_redraw()

func _paint(c: Control) -> void:
	Ui.text(c, Vector2(50, 24), PAGES[n][0], 64, Ui.GOLD, {"title": true})
	Ui.text(c, Vector2(52, 98), PAGES[n][1], 27, Ui.DIM)
	Ui.text(c, Vector2(1050, 44), "HANDBOOK, PAGE %d OF %d" % [n + 1, PAGES.size()], 30, Ui.DIM, {"title": true, "w": 400.0, "al": 2})
	for i in _rows().size():
		var q: Array = _rows()[i]
		var r := _spot(i)
		if q[0] is String:
			c.draw_circle(r.position + Vector2(60, 50), 41, Ui.INK, true, -1.0, true)
			Ui.icon(c, q[0], r.position + Vector2(60, 50), 25, Color(q[1]))
		Ui.text(c, r.position + Vector2(124, 6), q[2], 34, Color(q[1]).lerp(Color.WHITE, 0.25), {"title": true})
		Ui.para(c, r.position + Vector2(124, 48), words(q[3]), r.size.x - 140.0, 28, Ui.TEXT)

static func words(s: String) -> String:
	for a in ["fire", "swap", "missile", "special", "fury", "mode", "alt", "sell"]: s = s.replace("{%s}" % a, Pad.glyph(a))
	return s

## An enemy shot flying down the screen, at three times its size.
static func shot(id: int, col: Color) -> ColorRect:
	if shot_shader == null:
		var src: String = load("res://play/shot.gdshader").code
		var a := src.find("float h(float n)")
		var b := src.find("// Pictures of your shots")
		shot_shader = Shader.new()
		shot_shader.code = "shader_type canvas_item;\nuniform float pic; uniform vec3 paint;\n" + src.substr(a, b - a) + "\nvoid fragment() { vec2 v = UV * 2.0 - 1.0; COLOR = foe(pic, vec2(v.y, -v.x), paint, TIME, 0.3); }"
	var m := ShaderMaterial.new()
	m.shader = shot_shader
	m.set_shader_parameter("pic", float(id))
	m.set_shader_parameter("paint", Vector3(col.r, col.g, col.b))
	var r := ColorRect.new()
	r.mouse_filter = MOUSE_FILTER_IGNORE
	r.material = m
	r.size = Vector2(Skins.FOE[id][1], Skins.FOE[id][0]) * 56.0
	return r

func close() -> void:
	if is_queued_for_deletion(): return
	queue_free()
	if back and is_instance_valid(back): Ui.grab(back)

func _draw() -> void: draw_rect(Rect2(Vector2(-900, 0), size + Vector2(1800, 0)), Color(Ui.INK, 0.8))

func _unhandled_input(e: InputEvent) -> void:
	for a in Pad.MENU:
		if e.is_action_pressed(a):
			get_viewport().set_input_as_handled()
			if a == "tab_prev": turn(-1)
			elif a == "tab_next": turn(1)
			elif a in ["ui_cancel", "pause"]:
				Sfx.play("ui_back")
				close()
			return
