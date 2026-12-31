class_name Advice
## "What should I do now?": the most useful next steps for this pilot, best first. Each: {title, text, go}.
## go = where it is done: "story", "jobs", "outfit", "" (nothing to press).
const START_DPS := 20.0          ## what a new ship does

static func steps() -> Array:
	var a := []
	var story_mission := _story_mission()
	var weak := _weak()
	var up: int = UiEcon.temptation().can
	if weak and up > 0: a.append({"title": "MAKE THE SHIP STRONGER", "text": "Your guns are weak for the next war. You can pay for %d upgrade%s right now." % [up, "" if up == 1 else "s"], "go": "outfit"})
	elif weak: a.append({"title": "EARN SOME MONEY FIRST", "text": "Your guns are weak for the next war. Fly a job with one or two skulls, then buy upgrades.", "go": "jobs"})
	if not story_mission.is_empty(): a.append(story_mission)
	else: a.append({"title": "THE STORY IS DONE", "text": "Jobs, black holes and the Endless Shift go on. Or sign for another year at the jobs office.", "go": "jobs"})
	var b := UiEcon.budget()
	if b.draw > b.power * 1.15: a.append({"title": "BUY A BETTER GENERATOR", "text": "Your guns use %d energy, the generator makes %d. Long fights end in weak fire." % [int(b.draw), int(b.power)], "go": "outfit"})
	var mods := _mods()
	if mods != "": a.append({"title": "PICK A FREE MODIFICATION", "text": "%s has one waiting. It costs nothing." % mods, "go": "outfit"})
	if not weak and up > 0: a.append({"title": "SPEND SOMETHING", "text": "%d upgrade%s in reach. Money does nothing in your pocket." % [up, " is" if up == 1 else "s are"], "go": "outfit"})
	if a.size() < 4 and UiCoach.open_now("jobs") and not a.any(func(q): return q.go == "jobs"): a.append({"title": "OR FLY A JOB", "text": "Optional. Money, and companies that like you sell cheaper.", "go": "jobs"})
	return a.slice(0, 4)

static func done() -> int: return DB.all("missions").filter(func(m): return m.get("story", true) and m.id in Game.p.done).size()

static func _story_mission() -> Dictionary:
	var stop := Systems.story_stop()
	if stop == "": return {}
	var m := Game.next_story(DB.item("stations", stop).region)
	return {"title": "FLY WAR %d OF 20: %s" % [done() + 1, str(m.name).to_upper()], "text": "This is the way through the game. Everything else is optional." if stop == Game.p.station else "It waits at %s. This is the way through the game." % str(DB.item("stations", stop).name).capitalize(), "go": "story"}

## Compared with what pilots have at that point: from the end of the last region up to the end of this one.
static func _weak() -> bool:
	var stop := Systems.story_stop()
	if stop == "": return false
	var m := Game.next_story(DB.item("stations", stop).region)
	var i := Dev.REGIONS.find(str(m.region))
	var from: float = START_DPS if i < 1 else float(Region.of(Dev.REGIONS[i - 1]).dps)
	return float(Jobs.strength().dps) < 0.7 * lerpf(from, float(Region.of(m.region).dps), clampf((float(m.get("order", 1)) - 1.0) / 4.0, 0.0, 1.0))

static func _mods() -> String:
	for sl in Game.SLOTS:
		var it = Game.p.loadout[sl]
		if it != null and not Arms.open_mods(it).is_empty(): return Arms.title(it)
	return ""
