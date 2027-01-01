#!/usr/bin/env python3
"""Reads flights of the test lab (play/black_box.gd) and tells where and why they got hard. See docs/BALANCE.md.
usage: tools/flights.py [FILE or FOLDER ...]    default: the flights kept on this computer
       tools/flights.py --server                from the server, see ~/.config/final-invoice/read.json
       add --story to print every flight in steps of ten seconds"""
import collections, pathlib, sys
from sessions import clean, clock, from_files, from_server

HOME = pathlib.Path.home() / ".local/share/godot/app_userdata/Final Invoice/lab_flights"
FLY = ("x", "y", "hull", "shield", "energy", "enemies", "shots", "near", "bosses")
STEP = 10

def share(values, q):
    v = sorted(values)
    return v[min(len(v) - 1, int(len(v) * q))] if v else 0

def flight(s):
    """One flight as a dictionary; None if it is only a piece of one."""
    by = collections.defaultdict(list)
    for at, kind, d in s["events"]: by[kind].append((at, d))
    if not by["setup"] or not by["fly"]: return None
    one = lambda k: by[k][0][1] if by[k] else {}
    looks = [(at, dict(zip(FLY, d["v"]))) for at, d in by["fly"]]
    hurt = collections.Counter()
    for _, d in by["hit"] + by["burn"]: hurt[clean(d["by"]) or "?"] += d["dmg"]
    return {"started": s["started"], "setup": one("setup"), "gear": one("gear"), "strength": one("strength"), "end": one("end"), "rate": one("rate"), "trial": one("trial"), "rules": by["rules"], "looks": looks, "hits": by["hit"], "hurt": hurt}

def head(f):
    s, e, r = f["setup"], f["end"], f["rate"]
    how = "WON" if e.get("won") else "left" if e.get("left") else "LOST" if e else "no end"
    shots = [l["shots"] for _, l in f["looks"]]
    print("%s  %-10s %-6s %-5s %s  hits %-3s lowest hull %3d%%  shots usual %d, busy %d, worst %d" % (clean(f["started"]), clean(s["mission"]), clean(s["difficulty"]), how, clock(e.get("secs", f["looks"][-1][0])), e.get("hits", len(f["hits"])), min(l["hull"] for _, l in f["looks"]), share(shots, .5), share(shots, .9), max(shots)))
    print("    ship %s, guns %d, hull and shield %d%s" % (clean(s["ship"]), f["strength"].get("dps", 0), f["strength"].get("tough", 0), "   RULES BENT: " + ", ".join("%s from %s" % (clean(d["are"]) or "none", clock(at)) for at, d in f["rules"]) if f["rules"] else ""))
    all_ = sum(f["hurt"].values()) or 1
    print("    hurt by " + ", ".join("%s %d%%" % (k, 100 * v / all_) for k, v in f["hurt"].most_common(5)))
    if r.get("test") or s.get("test"): print("    test %s%s%s" % (clean(r.get("test") or s["test"]), ", round %d, flight %d of %d" % (int(r["round"]), int(r["flight"]) + 1, int(r["of"])) if r.get("test") else "", ": " + {"right": "KEEP IT", "work": "CHANGE IT", "again": "FLY AGAIN", "old": "OLD WAS BETTER", "new": "NEW WAS BETTER", "same": "NO DIFFERENCE"}.get(r["verdict"], "?") if r.get("verdict") else ""))
    if s.get("list"): print("    list %d%s" % (int(s["list"]), "   CHANGED: " + ", ".join("%s x%g" % (clean(k), v) for k, v in f["trial"].items()) if f["trial"] else ""))
    if r: print("    the pilot: fun %s of 5, hard %+d%s" % (r.get("fun"), r.get("hard", 0), "  \"%s\"" % clean(r["note"]) if r.get("note") else ""))

def story(f):
    print("    time   hull shield  shots(busy) close  enemies  hits")
    for a in range(0, int(f["looks"][-1][0]) + 1, STEP):
        l = [q for at, q in f["looks"] if a <= at < a + STEP]
        if not l: continue
        by = collections.Counter(clean(d["by"]) for at, d in f["hits"] if a <= at < a + STEP)
        print("    %-6s %3d%%  %3d%%   %3d         %3d    %3d      %s%s" % (clock(a), l[-1]["hull"], l[-1]["shield"], share([q["shots"] for q in l], .9), share([q["near"] for q in l], .9), max(q["enemies"] for q in l), " ".join("%s x%d" % q for q in by.most_common(4)), "   BOSS" if any(q["bosses"] for q in l) else ""))

def main():
    names = [a for a in sys.argv[1:] if not a.startswith("--")]
    if "--help" in sys.argv: sys.exit(__doc__)
    if "--server" in sys.argv: found = from_server("lab")
    elif names or HOME.exists(): found = from_files(names or [HOME])
    else: sys.exit("no flights here yet: fly in the test lab")
    for f in sorted(filter(None, map(flight, found)), key=lambda f: f["started"]):
        head(f)
        if "--story" in sys.argv: story(f)

if __name__ == "__main__": main()
