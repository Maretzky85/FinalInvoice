class_name Band
extends RefCounted
## The music of a flight: which tune, and how much of it is playing.
var m: Mission
var melody := 0.0

## Flight music: the mission's own, else that of the small system it is flown in (data/systems), else the region's.
func tune() -> String:
	if m.def.has("music"): return styled(m.def.music)
	var place: String = m.def.get("terrain", "")
	if DB.has("systems", place) and DB.item("systems", place).has("music"): return styled(DB.item("systems", place).music)
	return styled(DB.item("regions", m.def.get("region", "earth")).get("music", "earth"))

## Some tunes have a second version with guitars, <name>_rock. Setting MUSIC STYLE: mixed = every second story mission and about half of the jobs.
func styled(name: String, nr := -1) -> String:
	if not ResourceLoader.exists("res://music/%s_rock.ogg" % name): return name
	if nr < 0: nr = int(m.def.order) + 1 if m.def.get("story", false) and m.def.has("order") else absi(hash(str(m.def.get("id", ""))))
	var how: String = Game.settings.get("band", "mixed")
	return name + "_rock" if how == "rock" or (how == "mixed" and nr % 2 == 1) else name

## Drums and bass at first; the melody comes in with the combo and stays a while. Bosses get all of it. Overtime and a boss on its last legs add the top layer.
func step(dt: float) -> void:
	var goal := clampf(float(m.tally.combo - 3) / 14.0, 0.0, 1.0)
	var boss := m.bosses.any(func(b): return b != null and not b.entering)
	if boss or m.state in ["outro", "dead"]: goal = 1.0
	melody = maxf(goal, melody - dt * 0.05)
	var last := m.bosses.any(func(b): return b != null and not b.entering and b.def.phases.size() > 1 and b.phase == b.def.phases.size() - 1)
	Sfx.drive(melody, 1.0 if m.player.overtime_t > 0.0 else (0.6 if last or m.tally.combo >= 100 else 0.0))
