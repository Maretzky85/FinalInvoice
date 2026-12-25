class_name HudRadio
extends HudPart
## Bottom left: who is on the radio, their face, and the words as they are spoken.
const CPS := 38.0           ## letters per second
var talk := []              ## {who, name, text, t}; the first one is speaking

func say(text: String, who: String, nm := "") -> void:
	if nm == "": nm = DB.item("characters", who).get("name", who) if DB.has("characters", who) else who
	talk.append({"who": who, "name": nm, "text": text, "t": 0.0})

func step(dt: float) -> void:
	if talk.is_empty(): return
	var q: Dictionary = talk[0]
	var c := int(q.t * CPS)
	q.t += dt
	if c < q.text.length(): Sfx.talk(q.who, q.text, c, int(q.t * CPS))
	if q.t > q.text.length() / (CPS if talk.size() > 2 else 22.0) + 2.8: talk.pop_front()

func paint(_p: Player, _W: float, H: float, _blink: bool) -> void:
	if talk.is_empty(): return
	var q: Dictionary = talk[0]
	var slide := ease(minf(1.0, q.t * 4.0), 0.3)
	var rx := -460.0 + (470.0 + EDGE) * slide
	var lines := T.get_multiline_string_size(q.text, HORIZONTAL_ALIGNMENT_LEFT, 380, 26).y
	var rh := 74.0 + lines
	var ry := H - 30.0 - rh
	var col := Color("ff4f7b") if not DB.has("characters", q.who) else Color(DB.item("characters", q.who).get("color", "28e6ff"))
	panel(Rect2(rx, ry, 440, rh), col)
	if DB.has("characters", q.who):
		var pr := Rect2(rx + 8, ry - 176, 170, 170)
		draw_rect(pr.grow(6), INK)
		draw_rect(pr, col.darkened(0.75))
		Portraits.draw(self, q.who, pr, m.clock, q.t * CPS < q.text.length())
		draw_rect(pr, col, false, 4.0)
	txt(Vector2(rx + 26, ry + 38), str(q.name).to_upper(), 30, col)
	draw_multiline_string(T, Vector2(rx + 26, ry + 70), q.text.substr(0, int(q.t * CPS)), HORIZONTAL_ALIGNMENT_LEFT, 390, 26, -1, Color.WHITE)
