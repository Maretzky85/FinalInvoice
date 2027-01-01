class_name Challenge
## How much stronger the enemies are because of who is coming: the only place that compares a pilot with a mission. Mission multiplies its numbers with the answer.
## Only upwards, and only part of the way, so that a better gun still feels better. A lost try takes half of it away, a second one all: nobody may be stuck because of good guns. Below that there is Game.mercy().
## Every answer is {hp, dmg, pay}, or {} for "as written". Never more shots: a good ship must not fill the screen (docs/BALANCE.md).

## Damage per second that a pilot who spends every credit well has before each story mission: medians of six to eight whole careers, tools/career.gd, v25.
const MEASURED := [24, 150, 225, 305, 370, 450, 515, 585, 645, 710, 735, 865, 880, 1200, 1330, 1480, 1570, 1645, 1665, 1865]
## Ship and shield they have there: medians of five careers, 2026-12-30. Pilots spend on guns first and arrive on the Moon in the ship they started with.
const FLOWN := [["sparrow", "shield_1", 1], ["sparrow", "shield_1", 1], ["sparrow", "shield_1", 2], ["sparrow", "shield_1", 3], ["sparrow", "shield_1", 4],
	["sparrow", "shield_1", 5], ["pickpocket", "shield_1", 5], ["pickpocket", "shield_3", 2], ["pickpocket", "shield_3", 2], ["pickpocket", "shield_3", 3],
	["pickpocket", "shield_3", 4], ["pickpocket", "shield_3", 5], ["mule", "shield_3", 5], ["mule", "shield_3", 5], ["mule", "shield_3", 5],
	["mule", "shield_3", 5], ["mule", "shield_3", 5], ["mule", "shield_3", 5], ["mule", "shield_5", 5], ["mule", "shield_5", 5]]
const HUMAN := 0.7                      ## people do not shop like calculators
const MOST := 8.0                       ## a ship counts as at most this many times too strong

## Share of the difference that the enemies get, as exponents. Strong guns meet tougher targets that hit harder; only who can take more is hit harder.
## Otherwise good guns behind a thin shield would be a death sentence. tough: from the pilot's hull and shield; the others from the guns.
static var story := {"hp": 0.8, "dmg": 0.3, "tough": 1.0}
const JOB := {"hp": 0.6, "dmg": 0.25, "tough": 0.7}
const PER_SKULL := {"hp": 0.1, "dmg": 0.1}                  ## more skulls, less mercy
const GIVES_UP := 2                    ## lost tries after which a story mission is as written again
static var on := true

## For tools: story=HP,DMG,TOUGH, or story=off.
static func tune(words: String) -> void:
	var v := words.split_floats(",")
	for i in 3: story[["hp", "dmg", "tough"][i]] = v[i] if v.size() == 3 else 0.0

static func of(def: Dictionary) -> Dictionary:
	if Game.p.is_empty() or def.get("walk", false): return {}
	if Game.year() > 0: return _year(def)
	if not on: return {}
	if def.get("story", false): return _story(def)
	return _job(def) if def.has("danger") and Jobs.KINDS.has(def.get("kind", "")) else {}

## Which of the story missions, -1 = none of them.
static func _nr(def: Dictionary) -> int: return Tuning.story_missions().find_custom(func(m): return m.id == def.get("id", ""))

## What a typical pilot shoots with before this story mission, 0 = not one of the story missions.
static func typical(def: Dictionary) -> float:
	var i := _nr(def)
	return 0.0 if i < 0 else MEASURED[i] * HUMAN

## Ship and shield of the typical pilot of a story mission: {ship, shield: [id, level]}.
static func flown(story_mission: Dictionary) -> Dictionary:
	var q: Array = FLOWN[_nr(story_mission)]
	return {"ship": q[0], "shield": [q[1], q[2]]}

static func body(story_mission: Dictionary) -> float:
	var q := flown(story_mission)
	return Pilot.tough(DB.item("ships", q.ship), {"id": q.shield[0], "lvl": q.shield[1]})

## The first story mission is everybody's first: it stays as it is.
static func _story(def: Dictionary) -> Dictionary:
	var want := typical(def)
	if want <= MEASURED[0]: return {}
	var left := maxf(0.0, 1.0 - float(Game.mercy(def)) / GIVES_UP)
	var share := {}
	for k in story: share[k] = story[k] * left
	var s: Dictionary = Trials.plain(Pilot.strength)
	var guns := clampf(s.dps / want, 1.0, MOST)
	var frame := float(s.tough) / float(Trials.plain(body.bind(def)))
	var press := maxf(1.0, guns * minf(1.0, frame))          # a thin shield is not asked to carry what the guns have earned: a better gun must never make a story mission harder
	return _answer(pow(guns, share.hp), pow(press, share.dmg) * pow(clampf(frame, 1.0, minf(guns, 4.0)), share.tough))

## Side jobs know a pilot who outgrew the region: the price of the ship says little, a lucky find can shoot like the next planet.
static func _job(def: Dictionary) -> Dictionary:
	var reg := Region.of(def.region)
	var share := JOB.duplicate()
	for k in PER_SKULL: share[k] += PER_SKULL[k] * float(def.danger)
	return _grow(reg.dps * maxf(1.0, float(def.get("hp", 1.0))), reg.tough, share)

static func _grow(dps: float, tough: float, share: Dictionary) -> Dictionary:
	var s: Dictionary = Trials.plain(Pilot.strength)
	var guns := clampf(s.dps / dps, 1.0, MOST)          # how many times stronger than expected
	var body := clampf(s.tough / tough, 1.0, minf(guns, 4.0))
	return _answer(pow(guns, share.hp), pow(guns, share.dmg) * pow(body, share.tough))

static func _answer(hp: float, dmg: float) -> Dictionary: return {"hp": hp, "dmg": dmg, "pay": 1.0} if maxf(hp, dmg) > 1.02 else {}

## New Game+: a region meets the pilot at the strength they really have.
static func _year(def: Dictionary) -> Dictionary:
	if Flight.of(def).sets_own_strength: return {}
	var reg := Region.of(def.get("region", "earth"))
	var s: Dictionary = Trials.plain(Pilot.strength)
	var more := Game.year() - 1
	return {"hp": clampf(s.dps / reg.dps * 0.7 / maxf(1.0, float(def.get("hp", 1.0))), 1.0, 20.0) * pow(1.2, more), "dmg": clampf(s.tough / reg.tough * 0.7, 1.0, 4.0) * pow(1.1, more), "pay": Jobs.year_pay(def)}
