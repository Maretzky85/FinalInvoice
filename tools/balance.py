#!/usr/bin/env python3
"""Balance table for all weapons and gear. Usage: python3 tools/balance.py [weapon id ...]
DPS = dmg x rate x sum of shot multipliers (every pellet hits one target). EFF multiplies it by how much of that
realistically lands / how many targets it reaches. INDEX = EFF compared with the curve every weapon of that slot should
follow for the money sunk into it: 1.0 = fair, below 0.8 or above 1.4 is flagged.
Not flagged: pulse (cheap start), rear guns and orbiting blades (low DPS, they cover directions / block)."""
import json, glob, os, sys
ROOT = os.path.join(os.path.dirname(os.path.abspath(__file__)), "..", "data")
def load(cat):
    out = []
    for f in sorted(glob.glob(f"{ROOT}/{cat}/*.json")):
        j = json.load(open(f)); out += j if isinstance(j, list) else [j]
    return {e["id"]: e for e in out}
W, G, S = load("weapons"), load("gear"), load("ships")
cost = lambda price, l: price * (1 + 0.35 * sum(range(1, l)))
curve = lambda v: 48 * (v / 4000) ** 0.57
SLOT = {"front": 1.0, "rear": 0.95, "side": 0.7}
# Share of the paper DPS that really lands: mean of boss and crowd in tools/range.gd (measured in the real combat code).
REACH = {"pulse": 0.94, "vulcan": 0.95, "spread": 0.82, "wave": 1.58, "flame": 1.12, "rail": 1.16,
 "plasma": 0.97, "boomerang": 1.77, "lightning": 1.28, "loot_mars": 1.01, "beam": 1.14, "splitter": 1.06,
 "loot_ledger": 0.84, "rear_tail": 0.58, "rear_flank": 0.18, "rear_flak": 0.51, "rear_swarm": 0.99, "rear_halo": 0.32,
 "side_drone": 0.75, "side_missile": 1.02, "loot_earth": 0.57, "side_mine": 0.84, "side_gatling": 0.73, "side_saw": 0.08,
 "side_rocket": 0.78, "loot_secret": 0.08, "side_tesla": 1.27, "side_lance": 0.74}
def at(e, l):
    d = {k: v for k, v in e.items() if k != "levels"}
    for o in e["levels"][:l]: d.update(o)
    return d
def dps(e, l): d = at(e, l); return d["dmg"] * d["rate"] * sum(s[2] for s in d["shots"])
def eps(e, l): d = at(e, l); return d["energy"] * d["rate"]
def main():
    pick = sys.argv[1:]; bad = []
    for sl in ("front", "rear", "side"):
        print(f"\n== {sl.upper()} ==\n{'id':12}{'T':>2}{'lvl':>4}{'credits':>9}{'pellets':>8}{'dmg':>7}{'rate':>6}{'DPS':>7}{'en/s':>7}{'DPS/en':>7}{'DPS/kcr':>8}{'EFF':>6}{'INDEX':>7}")
        for e in W.values():
            if e["slot"] != sl or (pick and e["id"] not in pick): continue
            last = 0
            for l in range(1, len(e["levels"]) + 1):
                d = at(e, l); v = cost(e["price"], l); q = dps(e, l); en = eps(e, l); r = q * REACH.get(e["id"], 1); ix = r / curve(v) / SLOT[sl]
                flag = ""
                if not e.get("unique") and sl != "rear" and d["kind"] != "orbit" and e["id"] != "pulse" and not .8 <= ix <= 1.4: flag = " <-- index"
                if q <= last * 1.02: flag += " <-- no growth"
                last = q
                if flag: bad.append(f"{e['id']} L{l}{flag}")
                print(f"{e['id'] if l == 1 else '':12}{e['tier'] if l == 1 else '':>2}{l:>4}{v:>9.0f}{len(d['shots']):>8}{d['dmg']:>7.1f}{d['rate']:>6.1f}{q:>7.0f}{en:>7.1f}{q / en:>7.1f}{q / v * 1000:>8.1f}{r:>6.0f}{ix:>7.2f}{flag}")
    print(f"\n== SPECIAL ==\n{'id':12}{'T':>2}{'lvl':>4}{'credits':>9}{'per use':>9}{'ammo':>5}{'cd':>5}{'per mission':>12}  = seconds of a front gun of that price, per use")
    for e in W.values():
        if e["slot"] != "special" or (pick and e["id"] not in pick): continue
        for l in (1, 4, 7):
            d = at(e, l); n = d["dmg"] * sum(s[2] for s in d["shots"])
            if d["kind"] in ("beam", "orbit") or "gravity" in d: n *= d["rate"] * d.get("life", 1)
            v = cost(e["price"], l)
            print(f"{e['id'] if l == 1 else '':12}{e['tier'] if l == 1 else '':>2}{l:>4}{v:>9.0f}{n:>9.0f}{d['ammo']:>5}{d['cooldown']:>5}{n * d['ammo']:>12.0f}  {n / curve(v):.1f}s")
    print("\n== GEAR ==")
    for e in G.values():
        print(f"{e['id']:10} T{e['tier']} {e['price']:>6}  " + "  ".join(
            (f"{at(e, l)['cap']}/{at(e, l)['regen']}/{at(e, l)['delay']}s" if e["slot"] == "shield" else f"{at(e, l)['power']}/s,{at(e, l)['store']}") for l in range(1, len(e["levels"]) + 1)))
    print("\n== REFERENCE BUILDS == (EFF DPS; energy with the shield full / regenerating)")
    builds = [
     ("start (24)", "sparrow", {"front": ("pulse", 1), "shield": ("shield_1", 1), "generator": ("gen_1", 1)}),
     ("mid Earth", "sparrow", {"front": ("spread", 2), "left": ("side_drone", 2), "shield": ("shield_1", 1), "generator": ("gen_1", 2)}),
     ("end Earth (90)", "pickpocket", {"front": ("spread", 3), "left": ("side_missile", 2), "right": ("side_missile", 2), "rear": ("rear_tail", 2), "shield": ("shield_1", 3), "generator": ("gen_2", 2)}),
     ("end Moon (200)", "mule", {"front": ("flame", 4), "left": ("side_saw", 2), "right": ("side_gatling", 2), "rear": ("rear_flank", 4), "shield": ("shield_3", 2), "generator": ("gen_3", 2)}),
     ("end Moon B", "mule", {"front": ("rail", 4), "left": ("side_mine", 3), "right": ("side_mine", 3), "rear": ("rear_flank", 3), "shield": ("shield_2", 4), "generator": ("gen_3", 1)}),
     ("end Mars (420)", "stiletto", {"front": ("plasma", 4), "left": ("side_rocket", 2), "right": ("side_tesla", 2), "rear": ("rear_flak", 3), "shield": ("shield_4", 1), "generator": ("gen_4", 3)}),
     ("end Mars B", "dynamo", {"front": ("lightning", 4), "left": ("side_tesla", 2), "right": ("side_tesla", 2), "rear": ("rear_swarm", 2), "generator": ("gen_4", 2)}),
     ("end Ledger (800)", "bottomline", {"front": ("beam", 4), "left": ("side_lance", 2), "right": ("side_lance", 2), "rear": ("rear_halo", 2), "shield": ("shield_5", 2), "generator": ("gen_5", 2)}),
     ("Ledger, no ship", "stiletto", {"front": ("splitter", 3), "left": ("side_lance", 2), "right": ("side_rocket", 4), "rear": ("rear_swarm", 3), "shield": ("shield_4", 3), "generator": ("gen_5", 2)}),
     ("Committee", "committee", {"left": ("side_lance", 4), "right": ("side_lance", 4), "rear": ("rear_halo", 3), "shield": ("shield_4", 3), "generator": ("gen_5", 3)})]
    for name, ship, lo in builds:
        s = S[ship]; f = s.get("fire", 1); tot = en = v = 0
        for sl, (i, l) in lo.items():
            e = W.get(i) or G[i]; v += cost(e["price"], l)
            if i in W:
                m = f * (1.4 if s.get("talent") == "drone_boost" and sl in ("left", "right") else 1)
                tot += dps(e, l) * REACH.get(i, 1) * m; en += eps(e, l) * m
        g = at(G[lo["generator"][0]], lo["generator"][1])["power"] * s.get("energy", 1)
        sh = at(G[lo["shield"][0]], lo["shield"][1])["regen"] / 2 if "shield" in lo else 0
        print(f"{name:18}{ship:11} parts {v:>7.0f} + ship {s['price']:>6}   DPS {tot:>4.0f}   energy {en:>5.1f}/{en + sh:<5.1f} of {g:>5.1f}   guns run at {min(1, g / en) * 100:.0f}%")
    print("\nProblems: " + ("none" if not bad else "\n  " + "\n  ".join(bad)))
if __name__ == "__main__": main()
