extends Node
## Numbers that need the rules but no flight: trade and luck. Run by tools/measure.py; prints VALUE key number and ROW table {json}.
const DAYS := 40
const ROLLS := 4000

func _ready() -> void:
	seed(5)
	Game.slot = 97
	if "trade" in OS.get_cmdline_user_args(): trade()
	if "luck" in OS.get_cmdline_user_args(): luck()
	get_tree().quit()

func value(key: String, v: float) -> void: print("VALUE %s %.4f" % [key, v])
func row(table: String, d: Dictionary) -> void: print("ROW %s %s" % [table, JSON.stringify(d)])
func middle(a: Array) -> float:
	a.sort()
	return float(a[a.size() / 2]) if not a.is_empty() else 0.0

## The best deal between two stations, for a pilot who knows every price: what a day of trading can bring at most, against a day with a job of two skulls.
func trade() -> void:
	for i in [1, 2, 3, 4]:
		var reg: String = Region.ORDER[i - 1]
		var legal := []
		var smuggled := []
		var risks := []
		var best_goods := {}
		for sd in 3:
			Game.p = Dev.career(i)
			Game.p.seed = 1000 + sd * 77
			for day in range(3, DAYS, 3):
				Game.p.day = day
				var best := [0.0, 0.0]
				var risk := 0.0
				var what := ""
				for a in DB.all("stations"):
					if a.region != reg or not Systems.station_open(a.id): continue
					Game.p.station = a.id
					for g in Game.goods_here(a.id):
						Game.p.station = a.id
						var n := Trade.affordable(g.id, Cargo.room())
						if n == 0: continue
						var cost := Trade.buy_cost(g.id, n)
						for b in DB.all("stations"):
							if b.id == a.id or not g.prices.has(b.id) or not Systems.station_open(b.id): continue
							var took := maxi(1, Systems.days_total(a.id, b.id))
							var got := (Trade.sell_value(g.id, n, b.id) - cost) / float(took)
							var k := 1 if g.get("illegal", false) else 0
							if got > best[k]:
								best[k] = got
								if k == 0:
									risk = clampf(0.08 + n * float(g.base) / 25000.0, 0.0, 0.55)
									what = g.id
				legal.append(best[0])
				smuggled.append(best[1])
				risks.append(risk)
				best_goods[what] = int(best_goods.get(what, 0)) + 1
		var job := Jobs.quote(Jobs.make("patrol", reg, 5, Pilot.power(), 2))
		value("trade.share." + reg, middle(legal) / job)
		value("trade.smuggle." + reg, middle(smuggled) / job)
		value("trade.risk." + reg, middle(risks) * 100.0)
		row("trade", {"region": reg, "purse": int(Game.p.credits), "hold": Game.cargo_max(), "best deal a day": int(middle(legal)), "contraband a day": int(middle(smuggled)), "job fee": job, "usual good": best_goods.keys().reduce(func(x, y): return x if best_goods[x] >= best_goods[y] else y)})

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
