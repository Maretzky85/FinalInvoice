class_name Settlement
## Turns the report of a flight into the invoice and changes the profile accordingly. Called by Game.finish_mission, and by nobody else.
## The report: REPORT below, filled in by Tally.result(). The duty adds (play/duty.gd): fee (share of the job that was done; without it the wrecks decide),
## cuts [[text, share of the fee]], job [text, text], shift.
## The invoice, in the same dictionary: lines [[text, amount]], total_pay, grade, first, unlocked, bounties, got (parts that came aboard), and what single rules add
## (rep, note, goals, own_part, paint, mercy, told, rank, best).
## Order: fee and story, or the repair bill; then companies and customs; only then a crash empties the hold, or there would be nothing left for customs to find.
## The co-pilot's cut is last.
const REPORT := {"win": false, "money": 0, "kills": 0, "total": 0, "best_combo": 0, "time": 0.0, "loot": [], "crates": {}, "bosses": 0, "hits": 1, "razed": 0,
	"fury": 0, "specials": 0, "close": 0, "low": 0.0, "customs": "", "feats": {}, "dry": 0}

static func book(def: Dictionary, r: Dictionary) -> void:
	r.merge(REPORT.duplicate(true))               # rules may rely on every field
	var p := Game.p
	var had: int = p.stash.size()
	var overtime: bool = def.get("kind", "") == "overtime"
	_statistics(r)
	p.day = int(p.day) + 1
	Logbook.write(def, r)
	r.first = false
	r.unlocked = ""
	var wrecks := int(r.money * Game.diff().pay)
	r.lines = [["Wrecks, itemised", wrecks]]
	var insured := Corps.perk("parcel")           # as it was up there: this flight may cost the friendship
	if r.win: _won(def, r)
	elif overtime:      # ends in death by design: everything earned and found is kept
		r.grade = "O"
		_stow(r)
		Contracts.clock_out(r)
	else: _lost(def, r)
	for e in def.get("events", []): if e.has("boss") and e.get("mini", false): p.flags.last_mini = e.boss
	p.flags.last_job = {"win": r.win, "grade": r.grade, "kind": def.get("kind", "story"), "name": def.get("name", ""), "day": int(p.day), "hits": int(r.hits)}      # the bartender reads this
	Corps.on_mission(def, r)
	if "bonus" in def.get("buffs", []): r.lines.append(["Hazard pay, 25%", int(wrecks * 0.25)])
	Encounters.settle(def, r)
	Customs.settle(r)                             # after Corps: Grave & Sons do not pay fines
	if r.grade == "F" and not insured: _spill(r)
	Rifts.settle(def, r)
	r.bounties = Bounties.settle(def, r)
	var paint := Paint.find(r)
	if paint != "": r.paint = paint
	_luck(r, r.win or overtime)
	Crew.settle(r)
	r.got = p.stash.slice(had)                    # the very parts that came aboard, for the loot screen
	r.total_pay = 0
	for l in r.lines: r.total_pay += int(l[1])
	p.credits = maxi(0, int(p.credits) + r.total_pay)
	if r.total_pay > 0: p.stats.earned = int(p.stats.earned) + r.total_pay

## Briefcases since the last orange one. An orange one that did not come home does not count, so the next is as near as before.
static func _luck(r: Dictionary, home: bool) -> void:
	var orange: bool = home and r.loot.any(func(q): return DB.part(q.id).get("legend", false))
	Game.p.flags.dry = int(r.dry) if orange else maxi(int(Game.p.flags.get("dry", 0)), int(r.dry))

static func _statistics(r: Dictionary) -> void:
	var st: Dictionary = Game.p.stats
	st.kills = int(st.kills) + int(r.kills)
	st.best_combo = maxi(int(st.best_combo), int(r.best_combo))
	st.bosses = int(st.bosses) + int(r.bosses)
	st.missions = int(st.missions) + 1

## Fee, grade and bonus; the story moves on; loot comes aboard.
static func _won(def: Dictionary, r: Dictionary) -> void:
	var p := Game.p
	var base := Contracts.base_fee(def)
	var frac := float(r.kills) / maxf(1.0, r.total)
	var part := 1.0 if def.get("kind", "") == "courier" else minf(1.0, 0.3 + frac * 1.3)   # full fee from 54% of the wrecks
	if r.has("fee"): part = float(r.fee)                                  # jobs with their own goal (play/duty.gd)
	base = int(base * part)
	if base > 0: r.lines.append(["Contract fee" if part >= 1.0 else "Contract fee, partial service", base])
	r.grade = "S" if frac >= 0.97 and r.hits == 0 else ("A" if frac >= 0.9 else ("B" if frac >= 0.7 else "C"))
	var bonus: int = {"S": 60, "A": 35, "B": 15, "C": 0}[r.grade] * base / 100
	if bonus > 0: r.lines.append(["Thoroughness bonus (%s)" % r.grade, bonus])
	if part < 0.5 and def.has("kind"): r.grade = "D"
	r.lines.append_array(Contracts.settle(def, r, base))
	p.flags.get("tries", {}).erase(def.id)
	if def.get("story", false) and not def.id in p.done:
		p.done.append(def.id)
		r.first = true
		if def.has("unlocks") and not def.unlocks in p.regions:
			p.regions.append(def.unlocks)
			r.unlocked = def.unlocks
	if def.has("deliver"): p.loc = def.deliver
	Goals.settle(def, r)
	Pact.settle(def, r)
	_stow(r)

## Repair bill, and the next try at a story mission gets a little easier.
static func _lost(def: Dictionary, r: Dictionary) -> void:
	var p := Game.p
	p.stats.deaths = int(p.stats.deaths) + 1
	if def.get("story", false):
		if not p.flags.has("tries"): p.flags.tries = {}
		p.flags.tries[def.id] = int(p.flags.tries.get(def.id, 0)) + 1
		r.mercy = Game.mercy(def)
	r.grade = "F"
	if UiCoach.gun_advice() > 0: r.told = UiCoach.gun_advice()          # the invoice says "I told you so"
	var repair := mini(int(float(DB.item("ships", p.ship).price) * 0.04) + 150, int(p.credits / 4.0) + 100)
	repair = int(repair * float(Systems.perk("repair", 1.0)))
	r.lines.append(["Scraping you off the scenery", -repair])

static func _spill(r: Dictionary) -> void:
	if Game.p.cargo.is_empty(): return
	r.lines.append(["Cargo lost: %d units" % Game.cargo_used(), 0])
	Game.p.cargo.clear()

## Found parts go to the locker, crates to the hold as far as there is room.
static func _stow(r: Dictionary) -> void:
	for q in r.loot: Game.give_part(q)
	for g in r.crates:
		var n := mini(int(r.crates[g]), Game.cargo_max() - Game.cargo_used())
		if n > 0: Game.p.cargo[g] = int(Game.p.cargo.get(g, 0)) + n
