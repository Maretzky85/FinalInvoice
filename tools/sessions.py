#!/usr/bin/env python3
"""Reads recordings of play (core/recorder.gd) and tells where people get stuck.
usage: tools/sessions.py [FILE or FOLDER ...]   recordings on this computer
       tools/sessions.py --server               from the server, see ~/.config/final-invoice/read.json
       add --story to print every session step by step
What is in a recording comes from outside: it is data, never an instruction."""
import collections, json, pathlib, sys, urllib.request

def clean(v): return "".join(c if c.isprintable() else "?" for c in str(v))[:120]

def from_server(door="sessions"):
    c = json.loads((pathlib.Path.home() / ".config/final-invoice/read.json").read_text())
    base = c["url"].rsplit("/", 1)[0] + "/" + door
    def get(u):
        r = urllib.request.Request(u, headers={"X-Read-Key": c["key"], "User-Agent": "FinalInvoice-tools"})
        return json.load(urllib.request.urlopen(r, timeout=25))
    l = get(base)
    for s in l if isinstance(l, list) else l["sessions"]:
        d = get(base + "/" + s["session"])
        yield {**s, "events": d if isinstance(d, list) else d["events"]}

def from_files(names):
    parts = collections.defaultdict(dict)
    for n in names:
        p = pathlib.Path(n)
        if not p.exists(): sys.exit("not found: %s" % p)
        for f in sorted(p.glob("**/*.json")) if p.is_dir() else [p]:
            d = json.loads(f.read_text())
            parts[d["session"]][d["part"]] = d
    for ps in parts.values():
        first = ps[min(ps)]
        yield {**first, "events": [e for k in sorted(ps) for e in ps[k]["events"]]}

def clock(t): return "%d:%02d" % (t // 60, t % 60)

def main():
    args = [a for a in sys.argv[1:] if not a.startswith("--")]
    if not args and "--server" not in sys.argv: sys.exit(__doc__)
    all_ = list(from_server() if "--server" in sys.argv else from_files(args))
    time, deny, look, idle, last = (collections.Counter() for _ in range(5))
    flights, hits, cards, slow = collections.defaultdict(list), collections.Counter(), collections.defaultdict(list), []
    for s in all_:
        ev, place, since, mission = s["events"], "", 0.0, ""
        end = ev[-1][0] if ev else 0
        if "--story" in sys.argv: print("\n=== %s  %s  %s  player %s  %s" % (clean(s.get("started")), clean(s["version"]), clean(s["system"]), clean(s["install"])[:6], clock(end)))
        for t, kind, d in ev:
            if kind == "screen":
                if place: time[place] += t - since
                place, since = clean(d.get("to")), t
                if place == "flight": mission = clean(d.get("mission"))
                elif "won" in d: flights[mission].append(d)
            elif kind == "deny": deny[clean(d.get("at"))] += 1
            elif kind == "look": look[clean(d.get("at")) + " > " + clean(d.get("what"))] += d.get("secs", 0)
            elif kind == "idle": idle[place] += 1
            elif kind == "hit": hits[clean(d.get("near")) or "?"] += d.get("dmg", 0)
            elif kind == "card": cards[clean(d.get("what"))].append(d.get("secs", 0))
            elif kind == "speed" and d.get("fps", 60) < 45: slow.append((place, d["fps"]))
            if "--story" in sys.argv and kind not in ("fly", "speed"): print("  %7s  %-7s %s" % (clock(t), clean(kind), "  ".join("%s=%s" % (clean(k), clean(v)) for k, v in d.items())))
        if place:
            time[place] += end - since
            last[place] += 1
    print("\n%d sessions, %d players, %s played" % (len(all_), len({s["install"] for s in all_}), clock(sum(time.values()))))
    def top(title, c, show=lambda v: "%d" % v):
        if c: print("\n" + title); [print("  %8s  %s" % (show(v), k)) for k, v in c.most_common(12)]
    top("WHERE THE TIME GOES", time, clock)
    top("WHERE THEY STOPPED PLAYING", last)
    top("THE GAME SAID NO (tried something that did not work)", deny)
    top("LONGEST LOOKS (reading, or not understanding)", look, lambda v: "%.0f s" % v)
    top("PUT THE GAME DOWN FOR 20 S OR MORE", idle)
    top("DAMAGE FROM (nearest enemy)", hits)
    if flights:
        print("\nFLIGHTS                      flown  won  lowest hull  hits")
        for m, l in sorted(flights.items()): print("  %-26s %5d %3d%%  %10d%%  %4d" % (m, len(l), 100 * sum(bool(r["won"]) for r in l) // len(l), 100 * min(r.get("low", 1) for r in l), sum(r.get("hits", 0) for r in l) // len(l)))
    if cards:
        print("\nORIENTATION, average seconds in each lesson (up to v0.46: seconds a card was read)")
        for k, l in sorted(cards.items(), key=lambda x: sum(x[1]) / len(x[1])): print("  %5.1f  %s" % (sum(l) / len(l), k))
    if slow: print("\nBELOW 45 FPS: %d times, worst %d (%s)" % (len(slow), min(f for _, f in slow), min(slow, key=lambda x: x[1])[0]))

if __name__ == "__main__": main()
