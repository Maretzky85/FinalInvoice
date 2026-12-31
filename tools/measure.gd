extends Node
## Numbers that need the rules but no flight: cargo and luck. Run by tools/measure.py; prints VALUE key number and ROW table {json}.
const DAYS := 40
const ROLLS := 4000

func _ready() -> void:
	seed(5)
	Game.slot = 97
	if "cargo" in OS.get_cmdline_user_args(): cargo()
	if "luck" in OS.get_cmdline_user_args(): luck()
	get_tree().quit()

func value(key: String, v: float) -> void: print("VALUE %s %.4f" % [key, v])
func row(table: String, d: Dictionary) -> void: print("ROW %s %s" % [table, JSON.stringify(d)])
func middle(a: Array) -> float:
	a.sort()
	return float(a[a.size() / 2]) if not a.is_empty() else 0.0

## What the hold is good for: a delivery in the ship with the largest hold against one in the ship of that region, and what an average crate brings.
func cargo() -> void:
	var goods := DB.all("goods")
	var legal := goods.filter(func(g): return not g.get("illegal", false))
	var honest: float = legal.reduce(func(a, g): return a + float(g.base), 0.0) / legal.size()
	var crate: float = honest + (goods.reduce(func(a, g): return a + float(g.base), 0.0) / goods.size() - honest) * 0.3          # play/pickups.gd: three in ten may be contraband
	for i in [1, 2, 3, 4]:
		var reg: String = Region.ORDER[i - 1]
		Game.p = Dev.career(i)
		var job := Jobs.make("courier", reg, 5, Pilot.power(), 2)
		var own: String = Game.p.ship
		var fee := Jobs.quote(job)
		var hold := Game.cargo_max()
		Game.p.ship = "mule"
		value("cargo.mule." + reg, float(Jobs.quote(job)) / Jobs.quote(Jobs.make("patrol", reg, 5, Pilot.power(), 2)))
		value("cargo.crate." + reg, crate / fee * 100.0)
		row("cargo", {"region": reg, "ship": DB.item("ships", own).name, "hold": hold, "delivery pays": fee, "in the Mule": Jobs.quote(job), "average crate": int(crate)})

## What briefcases hold, and whether the pilot of that region has a use for it.
func luck() -> void:
	for i in [1, 2, 3, 4]:
		var reg: String = Region.ORDER[i - 1]
		Game.p = Dev.career(i)
		var use := 0
		var rare := [0, 0, 0, 0, 0]
		for k in ROLLS:
			var q := Arms.roll(Region.of(reg).tier)
			rare[Rarity.of(q)] += 1
			var better := false
			for sl in Loadout.SLOTS:
				if not Loadout.has_slot(sl) or not Loadout.fits(q.id, sl): continue
				var now = Game.p.loadout[sl]
				if now == null or _worth(q) > _worth(now) * 1.02: better = true
			if better: use += 1
		value("luck.useful." + reg, 100.0 * use / ROLLS)
		value("luck.orange." + reg, 100.0 * rare[4] / ROLLS)
		row("luck", {"region": reg, "white %": 100.0 * rare[0] / ROLLS, "green %": 100.0 * rare[1] / ROLLS, "blue %": 100.0 * rare[2] / ROLLS, "purple %": 100.0 * rare[3] / ROLLS, "orange %": 100.0 * rare[4] / ROLLS, "better than fitted %": 100.0 * use / ROLLS})
	var met := 0
	Game.p = Dev.career(3)
	for k in ROLLS:
		if Encounters.pick() == "": continue
		met += 1
		Game.p.flags.enc_last = int(Game.p.flags.hops)          # as Encounters does when one is shown
	value("luck.meet", 100.0 * met / ROLLS)
	var good := 0
	var bad := 0
	for e in DB.all("encounters"):
		for c in e.choices:
			for o in c.out:
				var fx: Dictionary = o.get("fx", {})
				var v := signf(float(fx.get("cr", 0)))
				if fx.has("part"): v += 1
				if fx.has("fight") or fx.has("lose_illegal"): v -= 1
				var b = fx.get("buff", [])
				for x in (b if b is Array else [b]): if DB.has("buffs", x): v += 1.0 if DB.item("buffs", x).good else -1.0
				if v > 0: good += 1
				elif v < 0: bad += 1
	value("luck.good", 100.0 * good / maxf(1.0, good + bad))

func _worth(q: Dictionary) -> float:
	var s := Arms.of(q)
	return float(s.get("cap", 0.0)) + float(s.get("regen", 0.0)) * 4.0 if s.slot == "shield" else (float(s.get("power", 0.0)) if s.slot == "generator" else Arms.dps_of(q))
