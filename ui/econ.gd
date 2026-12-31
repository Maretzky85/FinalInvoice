class_name UiEcon
extends RefCounted
## Words and numbers about parts for the menus.

## Stats worth comparing: [label, value, better_up]
static func stats(part: Dictionary) -> Array:
	var s := Arms.of(part)
	match str(s.slot):
		"shield": return [["CAPACITY", float(s.cap), true], ["RECHARGE", float(s.regen), true], ["WAIT AFTER HIT", float(s.delay), false]]
		"generator": return [["POWER", float(s.power), true], ["BATTERY", float(s.store), true]]
		"missile":
			var m := 0.0
			for sh in s.shots: m += float(sh[2])
			return [["DAMAGE, LOCKED" if s.has("lock") else "DAMAGE", float(s.dmg) * m * (1.5 if s.has("lock") else 1.0), true], ["TUBES", float(s.rack), true], ["RELOAD PER TUBE", float(s.reload), false]]
		"special":
			var m := 0.0
			for sh in s.get("shots", [[0, 0, 1]]): m += float(sh[2]) if sh.size() > 2 else 1.0
			var hit := float(s.dmg) * m
			if s.kind in ["beam", "orbit"] or s.has("gravity"): hit = float(s.dmg) * float(s.rate) * float(s.get("life", 1.0))
			return [["DAMAGE PER USE", hit, true], ["USES PER JOB", float(s.get("ammo", 1)), true], ["COOLDOWN", float(s.get("cooldown", 3)), false]]
	return [["DAMAGE / S", Arms.dps_of(part), true], ["ENERGY COST", Arms.drain_of(part), false], ["SHOTS / S", float(s.rate), true]]

## What the damage type means, for the detail panel.
static func rule(part: Dictionary) -> String:
	var s := Arms.of(part)
	if s.slot == "special" or not s.has("kind"): return ""
	var t: String = {"energy": "Strong on shields, weak on armour.", "kinetic": "Strong on armour, weak on shields.", "explosive": "Works the same on shields and armour.", "ion": "Eats shields. Tickles everything else."}[Arms.cls_raw(s)]
	if s.has("adapter"): t = "Good on both shields and armour."
	return t + (" %d rounds, %s s reload." % [int(s.mag), Ui.dec(float(s.reload))] if s.has("mag") else (" No ammunition to buy: the tubes refill." if s.slot == "missile" else ""))

## Short traits of a weapon, for the detail panel.
static func traits(part: Dictionary) -> String:
	var s := Arms.of(part)
	var a := PackedStringArray()
	if s.has("odd"): a.append("ODD")
	if s.slot != "special" and s.has("kind"): a.append(Arms.cls_raw(s).to_upper())
	if s.has("kind"): a.append({"bullet": "Projectile", "homing": "Homing", "beam": "Beam", "lightning": "Chain lightning", "wave": "Wave", "mine": "Mines", "orbit": "Orbiting blade", "bomb": "Bomb"}.get(s.kind, str(s.kind).capitalize()))
	if int(s.get("pierce", 0)) > 0 and s.kind != "lightning": a.append("pierces %d" % int(s.pierce) if int(s.pierce) < 20 else "pierces everything")
	elif s.get("kind", "") == "lightning": a.append("%d jumps" % int(s.get("pierce", 0)))
	if float(s.get("splash", 0)) >= 30.0: a.append("hits the whole screen")
	elif float(s.get("splash", 0)) > 0.0: a.append("explodes")
	if s.has("bounce"): a.append("bounces")
	if s.has("split"): a.append("splits into %d" % int(s.split))
	if s.get("return", false): a.append("comes back")
	if s.get("block", false): a.append("eats bullets")
	if s.has("stun"): a.append("stuns %s s" % Ui.dec(float(s.stun)))
	if s.get("unique", false): a.append("ONE OF A KIND")
	return ", ".join(a)

## What makes a find special: [[name, description, colour]]. Clauses, or the rule a legendary part breaks.
static func extras(part) -> Array:
	if part == null: return []
	var a := Arms.clauses(part).map(func(c): return [str(c.name).to_upper(), c.desc, Ui.col_of(c)])
	var b := DB.part(part.id)
	if b.has("odd"): a.append(["ODD", b.odd, Ui.col_of(b)])
	if b.has("quirk"): a.append(["ONE OF A KIND", b.quirk, Rarity.LEVELS[4].col])
	return a

static func extras_text(part) -> String: return " ".join(extras(part).map(func(x): return x[1]))

## Rarity for finds, else the part's own colour.
static func part_color(part) -> Color:
	return Rarity.info(part).col if Rarity.has(part) else Ui.col_of(DB.part(part.id))

## Found and boss parts cannot be bought back at any price.
static func irreplaceable(part) -> bool:
	return part != null and (part.get("found", false) or DB.part(part.id).get("unique", false))

static func sale_text(part) -> String:
	var v := Loadout.value(part)
	if v <= 0: return "sentimental value"
	return "%s %s" % [str(Rarity.info(part).name).to_lower() + ", scrap value" if irreplaceable(part) else "sells for", Ui.num(v)]

## A mission's outro as comic panels; it may be a plain text or a list of {who, text}.
static func outro(m: Dictionary) -> Array:
	var o = m.get("outro", "")
	if o is Array: return o.map(func(x): return x if x is Dictionary else {"who": "accounts", "text": str(x)})
	return [] if str(o) == "" else [{"who": "accounts", "text": str(o)}]

## Gossip about a place not visited yet; the same all day.
static func rumour(station: String) -> String:
	var gs := Game.goods_here(station)
	if gs.is_empty(): return ""
	var h := hash("%s%d%d" % [station, int(Game.p.day) / 3, int(Game.p.seed)])
	var g: Dictionary = gs[h % gs.size()]
	return "Rumour has it %s goes for about %d here." % [g.name, int(round(float(g.prices[station]) / 10.0)) * 10]

## What a station does better than others, in one line; "" for ordinary ones.
static func specialty(l: Dictionary) -> String:
	var a := PackedStringArray()
	for w in DB.all("weapons") + DB.all("gear"):
		if l.id in w.get("only_at", []): a.append("sells the %s" % w.name)
	var p: Dictionary = l.get("house_rules", {})
	if p.has("repair"): a.append("repairs at %d%% of the price" % int(round(float(p.repair) * 100.0)))
	if p.has("cut"): a.append("takes no cut of sales")
	if p.get("no_police", false): a.append("no police")
	for k in p.get("fee", {}): a.append("%s jobs pay +%d%%" % [{"chase": "train"}.get(k, k), int(round((float(p.fee[k]) - 1.0) * 100.0))])
	if a.is_empty(): return ""
	var s := ", ".join(a)
	return s.left(1).to_upper() + s.substr(1) + "."

static func story_target() -> Dictionary:
	for r in DB.all("regions"):
		if r.id in Game.p.regions:
			var m := Game.next_story(r.id)
			if not m.is_empty(): return m
	return {}
