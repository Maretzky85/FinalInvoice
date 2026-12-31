class_name Tally
extends RefCounted
## The bill of a flight: wrecks, pay, combo, loot. It becomes the result that Game.finish_mission() books.
const KEEP := 3.6           ## seconds until a combo is lost
var m: Mission
var money := 0.0
var wage := 1.0             ## pay per wreck multiplier
var kills := 0
var total := 0
var bosses := 0             ## shot down
var met := 0                ## and those that arrived
var combo := 0
var combo_t := 0.0
var best_combo := 0
var hits := 0
var razed := 0              ## buildings, see Props
var overtime := 0               ## times overtime was used
var specials := 0           ## and the special
var close := 0              ## bullets that just missed, see Graze
var low := 1.0              ## the least hull there was, 0..1
var customs := ""           ## how the scan went, see Scan
var dealt := 0.0
var loot := []              ## parts {id, lvl, clause, found}
var crates := {}
var feats := {}             ## what bounties count: elite, convoy, audit, looter, ground, large, cases
var dry := int(Game.p.flags.get("dry", 0)) if not Game.p.is_empty() else 0       ## briefcases since the last orange one, see Pickups.drop()

func step(dt: float) -> void:
	low = clampf(m.player.hull / maxf(1.0, m.player.hull_max), 0.0, low)
	if combo <= 0: return
	combo_t -= dt * (0.0 if m.state != "play" else (0.35 if not m.bosses.is_empty() else 1.0))
	if combo_t <= 0.0: break_combo(true)

func feat(what: String, now := -1) -> void:
	if m.preview: return
	feats[what] = now if now >= 0 else int(feats.get(what, 0)) + 1
	var done := Bounties.reached(what, int(feats[what]))
	if done == "" or m.hud == null: return
	m.hud.banner("%s: DONE. COME HOME ALIVE" % done, 2.4, Color("ffd23a"))
	Sfx.play("loot_good")

func multiplier() -> float: return 1.0 + minf(1.0, combo / 100.0)
func earn(n: float) -> void: money += n
func pay_of(def: Dictionary, fallback: float) -> float: return float(def.get("pay", fallback)) * wage

func wreck() -> void:
	combo += 1
	combo_t = KEEP
	best_combo = maxi(best_combo, combo)

func break_combo(timeout := false) -> void:
	if not timeout and (m.player.can("combo_keep") or m.streak.v("tenure") > 0.0): return
	if combo >= 15:
		Sfx.play("combo_lost", -4.0)
		if not timeout: m.comic("STREAK CUT", m.player.pos + Vector2(0, 3), 0.8, Color("ff5a6a"))
	combo = m.streak.fall(combo)
	combo_t = KEEP

## The part a boss leaves behind, once per career. Returns its name, or "" if you have it already.
func trophy(id: String) -> String:
	var same := func(x): return x != null and x.id == id
	if Game.p.stash.any(same) or Game.p.loadout.values().any(same) or loot.any(same): return ""
	loot.append({"id": id, "lvl": 1})
	return DB.part(id).name

func result(win: bool) -> Dictionary:
	return {"win": win, "money": int(money), "kills": kills, "total": maxi(total, kills), "best_combo": best_combo, "time": m.clock,
		"loot": loot, "crates": crates, "bosses": bosses, "met": met, "hits": hits, "razed": razed, "overtime": overtime, "specials": specials, "close": close, "low": low, "customs": customs, "feats": feats, "dry": dry}
