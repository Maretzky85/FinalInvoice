class_name Graze
extends RefCounted
## Close calls: an enemy bullet that passes the ship by a hair fills overtime a little and keeps the combo alive.
const MARGIN := 0.75        ## how near, measured between the edges
const OVERTIME := 0.7
const COMBO := 0.5          ## seconds the combo gets back, up to the usual time
const CARD := 5             ## the card that explains it comes with this one
var m: Mission
var _voice := 0.0

func step(dt: float) -> void: _voice -= dt

## Called for every enemy bullet that has not hit. It counts once, when it is past the ship: before that it might still hit.
func watch(b: Bullets.B) -> void:
	var pl := m.player
	if b.grazed or pl.dead or m.state != "play": return
	var to := pl.pos - b.pos
	var reach := b.r + pl.r + MARGIN
	if to.length_squared() > reach * reach or b.vel.dot(to) >= 0.0 or b.vel.length_squared() < 4.0: return
	b.grazed = true
	m.tally.close += 1
	pl.add_overtime(OVERTIME)
	if m.tally.combo > 0: m.tally.combo_t = minf(Tally.KEEP, m.tally.combo_t + COMBO)
	m.fx.sparks(m.v3(b.pos, 0.4), 3, 7.0, Color("fff0a0"))
	if _voice <= 0.0:
		_voice = 0.09
		Sfx.play("ui_move", -7.0, 1.6)
	if m.tally.close == CARD and int(Game.p.get("stats", {}).get("missions", 0)) > 0: m.teach("close")
	elif m.tally.close % 10 == 0: m.comic(["CLOSE ONE!", "MISSED ME!", "NICE TRY!", "TOO SLOW!"][m.tally.close / 10 % 4], pl.pos + Vector2(0, -2.6), 0.8, Color("fff0a0"))
