class_name Rival
extends Boss
## Another mercenary in a player's ship: dodges, rolls, has a shield, goes into OVERTIME at the end and never stops talking.
## Boss data with "rival": true; extra fields: shield, agility (0..1), talk{hit[], shield[], low, idle[], win}
var sh := 0.0
var sh_max := 0.0
var quiet := 0.0            ## seconds since the last hit
var roll_t := 0.0
var roll_dir := 1.0
var roll_cd := 2.0
var goal_x := 0.0
var think_t := 0.0
var talk_t := 6.0
var hits_seen := 0
var over := false
var gloated := false

func start(mission: Mission, d: Dictionary, is_mini: bool, hpm := 1.0) -> void:
	super(mission, d, is_mini, hpm)
	sh_max = float(d.get("shield", 0.0)) * hpm * float(m.diff.hp)
	sh = sh_max
	hits_seen = m.tally.hits

func hurt(d: float, p := Vector2.ZERO, knock := 0.0, cls := "") -> void:
	if entering or dying > 0.0: return
	quiet = 0.0
	if roll_t > 0.0: d *= 0.35
	if sh > 0.0:
		d *= Enemy.WARD.get(cls, 1.0)
		sh -= d
		m.tally.dealt += d
		if flash < -0.06:
			flash = 0.05
			Sfx.play("hit_shield", -10.0)
			m.fx.p(Fx.RING, m.v3(pos, 0.5), Vector3.ZERO, 1.7, 2.1, 0.18, Color("ff9a3a"))
		if sh <= 0.0:
			sh = 0.0
			Sfx.play("shield_down")
			m.shake(0.4)
			m.comic("SHIELD DOWN!", pos, 1.0, Color("28e6ff"))
			line("shield")
		return
	super(d, p, knock, cls)

func line(k: String) -> void:
	var l = def.get("talk", {}).get(k)
	if l == null or m.state != "play" and k != "win": return
	if m.hud and m.hud.radio.talk.size() > 1: return
	m.say(l.pick_random() if l is Array else l, def.get("who", "boss"), def.name)
	talk_t = randf_range(7.0, 10.0)

func step(dt: float) -> void:
	super(dt)
	if dying > 0.0: return
	quiet += dt
	roll_cd -= dt
	roll_t -= dt
	if quiet > 3.0 and sh_max > 0.0 and hp > 0.0: sh = minf(sh_max * 0.6, sh + sh_max * 0.12 * dt) if sh < sh_max * 0.6 else sh
	if roll_t > 0.0 and body:
		body.rotation.z = roll_dir * (1.0 - roll_t / 0.38) * TAU
		m.fx.p(Fx.SPARK, position, Vector3.ZERO, 0.9, 0.2, 0.25, Color("ff8a3a"))
	if randf() < dt * 40.0: m.fx.p(Fx.SPARK, m.v3(pos + Vector2(0.5 if randf() < 0.5 else -0.5, -1.5)), Vector3(randf_range(-0.6, 0.6), 0, -13), 0.13, 0.04, 0.35, Color("ffd23a") if over else Color("ff5a2a"))
	if entering: return
	talk_t -= dt
	if m.tally.hits > hits_seen + 2:
		hits_seen = m.tally.hits
		line("hit")
	elif talk_t < 0.0: line("idle")
	if m.player.dead and not gloated:
		gloated = true
		line("win")
	if not over and hp < hp_max * 0.35:
		over = true
		tempo = 1.45
		m.comic("OVERTIME!", pos + Vector2(0, 2.5), 1.6, Color("ffd23a"))
		Sfx.play("fury_on")
		for k in 3: m.fx.p(Fx.RING, position, Vector3.ZERO, 0.5, 10.0 + k * 6.0, 0.7, Color("ff9a3a"), k * 0.08)
		line("low")

## Lines up with the player, keeps moving, and rolls out of the way of a volley.
func _sway(dt: float) -> void:
	var ag := float(def.get("agility", 0.5))
	think_t -= dt
	if think_t <= 0.0:
		think_t = randf_range(0.5, 1.1)
		goal_x = clampf(m.player.pos.x + randf_range(-5.5, 5.5), -12.0, 12.0)
	if roll_cd <= 0.0:
		for b in m.bullets.mine:
			if b.pos.y < pos.y or b.pos.y > pos.y + 6.0 or absf(b.pos.x - pos.x) > 1.5: continue
			roll_cd = randf_range(1.6, 2.8) - ag
			roll_t = 0.38
			roll_dir = -signf(pos.x) if absf(pos.x) > 9.0 else (1.0 if randf() < 0.5 else -1.0)
			goal_x = clampf(pos.x + roll_dir * 6.0, -12.5, 12.5)
			think_t = 0.7
			Sfx.play("ui_page", -8.0)
			break
	var v := (24.0 if roll_t > 0.0 else 6.5 + 5.0 * ag) * (1.25 if over else 1.0)
	at.x = lerpf(at.x, clampf((goal_x - pos.x) * 3.0, -v, v), 1.0 - exp(-dt * 9.0))
	pos.x += at.x * dt
	pos.y = lerpf(pos.y, base.y + sin(pt * 0.9) * 2.0, 1.0 - exp(-dt * 2.0))
