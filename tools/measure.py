#!/usr/bin/env python3
"""Measures the balance of the whole game, area by area (docs/balance/README.md). Bots and rules only; what is fun, Maro says.
usage: tools/measure.py [story guns ships money cargo jobs hazard luck]   default: all of them, about ten minutes; most areas take one, money takes the longest
       tools/measure.py --show     what was measured last, against the bands of docs/balance/areas.json
       tools/measure.py --page     writes build/balance/index.html, the page Maro answers on (docs/balance/README.md)
       tools/measure.py --check    does areas.json only name files and numbers that exist?
       tools/measure.py --try      does every tool still run, and print what is read here? One short run each, saves nothing (part of tools/test.sh)
Writes docs/balance/measured.json. "was" is the value before this run, so that a change can be seen."""
import collections, datetime, json, os, re, shutil, statistics as st, subprocess, sys, tempfile
from concurrent.futures import ThreadPoolExecutor
ROOT = os.path.abspath(os.path.join(os.path.dirname(os.path.abspath(__file__)), ".."))
OUT, AREAS = f"{ROOT}/docs/balance/measured.json", f"{ROOT}/docs/balance/areas.json"
REGIONS = ("earth", "moon", "mars", "ledger")
KIT = {"earth": 1, "moon": 2, "mars": 3, "ledger": 4}
LIMIT = {"earth": 20, "moon": 25, "mars": 30, "ledger": 35}          # docs/BALANCE.md
load = lambda c: [x for f in sorted(os.listdir(f"{ROOT}/data/{c}")) if f.endswith(".json") for x in (lambda q: q if isinstance(q, list) else [q])(json.load(open(f"{ROOT}/data/{c}/{f}")))]
# What the tools print, line by line. --try reads them with the same expressions.
WAR = r"^((\w+?)_\d)\s+(WIN|DIED).*?t=\s*([\d.]+)\s+pay\s+(-?\d+)\s+purse\s+(\d+).*?dps ([\d.]+)"          # tools/career.gd
GUN = r"^(\S*)\s+(\d)\s+(\d+) \|.*?\|\s+(\d+)\s+(\d+) \|.*?\|\s+(\d+)"          # tools/range.gd
VALUE = r"^VALUE (\S+) (\S+)"          # tools/measure.gd
values, tables, counts, trouble = {}, collections.defaultdict(list), {}, []

def run(a, limit=900):
    home = tempfile.mkdtemp(prefix="measure-")
    try:
        p = subprocess.run(["timeout", str(limit), "godot", "--headless", "--path", ROOT, *a], env={**os.environ, "XDG_DATA_HOME": home}, capture_output=True, text=True)
        out = p.stdout + p.stderr
        if "SCRIPT ERROR" in out or p.returncode == 124: trouble.append(" ".join(a) + ": " + (re.search(r"SCRIPT ERROR.*", out) or ["took too long"])[0][:200])
        return p.stdout
    finally: shutil.rmtree(home, ignore_errors=True)

def demo(*a): return ["res://tools/demo.tscn", "--", *a, "speed=60", "lag=0.35"]
def flights(out):
    """One dictionary per flight of tools/demo.gd."""
    res = []
    for q, c in zip(re.findall(r"MISSION (.*)", out), re.findall(r"CROWD (.*)", out)):
        f = dict(re.findall(r"(\w+)=([\w.-]+)", q)) | {"id": q.split()[0], "fee": int(re.search(r"with fee (-?\d+)", q)[1])}
        c = dict(re.findall(r"(\w+)=([\d.]+)", c))
        res.append({"id": f["id"], "won": f["win"] == "true", "low": max(0, int(f["low"].rstrip("%"))), "t": float(f["t"]), "money": int(f["money"]), "pay": f["fee"], "busy": int(c["busy"]), "calm": int(c["calm"]), "cases": int(f["cases"]), "boss": float(f["boss"].rstrip("s"))})
    return res
mean = lambda a: st.mean(a) if a else 0.0
share = lambda a: 100.0 * sum(a) / max(1, len(a))
def put(key, v, n=0): values[key], counts[key] = round(float(v), 3), n

def story():
    jobs = [(r, s) for r in REGIONS for s in (3, 7, 11)]
    def done(outs):
        for r in REGIONS:
            fl = [f for (q, _), o in zip(jobs, outs) if q == r for f in flights(o)]
            wars = collections.defaultdict(list)
            for f in fl: wars[f["id"]].append(f)
            put(f"story.busy.{r}", max(mean([f["calm"] for f in w]) for w in wars.values()), len(fl))
            put(f"story.low.{r}", mean([f["low"] for f in fl]), len(fl))
            put(f"story.minutes.{r}", mean([f["t"] for f in fl if f["won"]]) / 60, len(fl))
            put(f"luck.cases.{r}", mean([f["cases"] for f in fl if f["won"]]), len(fl))
            for i, w in wars.items(): tables["story"].append({"war": i, "won": f"{sum(f['won'] for f in w)}/{len(w)}", "lowest hull %": round(mean([f["low"] for f in w])), "busy shots": round(mean([f["busy"] for f in w])), "without boss": round(mean([f["calm"] for f in w])), "limit": LIMIT[r], "boss s": round(mean([f["boss"] for f in w]))})
    return [demo(f"all={r}", "walk=1", f"seed={s}") for r, s in jobs], done

def money():
    seeds = range(1, 9)
    def done(outs):
        first, row, minutes, left, gains = collections.defaultdict(list), [], [], [], []
        for o in outs:
            seen, streak, worst, dps = set(), 0, 0, []
            for q in re.finditer(WAR, o, re.M):
                if q[1] not in seen: first[q[2]].append(q[3] == "DIED"); dps.append(float(q[7]))
                seen.add(q[1]); streak = 0 if q[3] == "WIN" else streak + 1; worst = max(worst, streak)
            row.append(worst); gains += [b / a for a, b in zip(dps, dps[1:]) if a]
            if "CAREER DONE" in o:
                minutes.append(float(re.search(r"time=([\d.]+)", o)[1]))
                last = re.findall(r"pay\s+(-?\d+)\s+purse\s+(\d+)", o)[-1]; left.append(int(last[1]) / max(1, int(last[0])))
        for r in REGIONS: put(f"money.lost.{r}", share(first[r]), len(first[r]))
        put("money.row", max(row), len(outs)); put("money.finished", share([1] * len(minutes) + [0] * (len(outs) - len(minutes))), len(outs))
        put("money.minutes", mean(minutes), len(minutes)); put("money.left", mean(left), len(left)); put("money.still", share([g < 1.02 for g in gains]), len(gains))
    return [["res://tools/career.tscn", "--", f"seed={s}"] for s in seeds], done

def guns():
    """Power = damage in the firing range against the middle of the shop guns of the same slot, stage and level (1 = as good as they are)."""
    ws = {w["id"]: w for w in load("weapons") if w["slot"] in ("front", "rear", "side")}
    ids = list(ws); parts = [ids[i::11] for i in range(11)]
    def done(outs):
        rows, name = [], ""
        for o in outs:
            for q in re.finditer(GUN, o, re.M):
                name = q[1] or name; w = ws[name]
                rows.append({"gun": name, "slot": w["slot"], "group": "legend" if w.get("legend") else "found" if w.get("unique") else "shop", "stage": int(w.get("tier", 1)), "level": int(q[2]), "one": float(q[4]), "crowd": float(q[5]), "own shots": int(q[6])})
        same = lambda r, k: [x[k] for x in rows if x["group"] == "shop" and all(x[f] == r[f] for f in ("slot", "stage", "level"))]
        power = collections.defaultdict(list); front = []
        for r in rows:
            if max(r["one"], r["crowd"]) > 1e5: tables["guns"].append({"gun": r["gun"], "slot": r["slot"], "group": r["group"], "stage": r["stage"], "level": r["level"], "one target": None, "crowd": None, "power": None, "own shots": r["own shots"]}); continue          # takes a share of the target's health: the range cannot say
            one, crowd = (r[k] / max(1.0, st.median(same(r, k) or [r[k]])) for k in ("one", "crowd"))
            q = {"gun": r["gun"], "slot": r["slot"], "group": r["group"], "stage": r["stage"], "level": r["level"], "one target": round(one, 2), "crowd": round(crowd, 2), "power": round((one + crowd) / 2, 2), "own shots": r["own shots"]}
            tables["guns"].append(q)
            if r["slot"] == "front": front.append(q); power[r["group"]].append(q["power"])
        for g, a in power.items(): put(f"guns.{g}", st.median(a), len(a))
        put("guns.odd", share([not 0.75 <= x <= 1.33 for x in power["shop"]]), len(power["shop"]))
        top = [q for q in front if q["level"] == 7]
        put("guns.sweep", sum(q["crowd"] > 1.5 for q in top), len(top)); put("guns.shots", sum(q["own shots"] > 25 for q in top), len(top)); put("guns.shots_usual", st.median(q["own shots"] for q in top), len(top))
    return [["-s", "tools/range.gd", "--", *p] for p in parts], done

def ships():
    all_ships = sorted(load("ships"), key=lambda s: s["price"]); jobs = [(s, n) for s in all_ships for n in (3, 7)]
    def done(outs):
        lows = []
        for s in all_ships:
            fl = [f for (q, _), o in zip(jobs, outs) if q is s for f in flights(o)]
            lows.append((mean([f["low"] for f in fl]), share([f["won"] for f in fl])))
            tables["ships"].append({"ship": s["name"], "price": s["price"], "hull": s["hull"], "speed": s["speed"], "hold": s["cargo"], "won": f"{sum(f['won'] for f in fl)}/{len(fl)}", "lowest hull %": round(lows[-1][0])})
        put("ships.worse", sum(any(b[0] < a[0] - 5 for a in lows[:i]) for i, b in enumerate(lows)), len(lows))
        put("ships.spread", max(x[0] for x in lows) - min(x[0] for x in lows), len(jobs) * 5)
    return [demo("all=mars", "kit=3", f"ship={s['id']}", f"seed={n}") for s, n in jobs], done

def jobs():
    kinds = ("patrol", "hunt", "raze", "courier", "escort", "salvage", "duel", "chase", "smuggle"); todo = [(k, r) for r in REGIONS for k in kinds]
    extra = [demo(f"all={r}", "walk=1", "seed=3") for r in REGIONS]
    def done(outs):
        base = {r: mean([f["pay"] / f["t"] for f in flights(o)]) for r, o in zip(REGIONS, outs[len(todo):])}
        for r in REGIONS:
            every = []
            for (k, q), o in zip(todo, outs):
                if q != r: continue
                fl = flights(o); every += fl
                tables["jobs"].append({"job": k, "region": r, "won": f"{sum(f['won'] for f in fl)}/{len(fl)}", "lowest hull %": round(mean([f["low"] for f in fl])), "busy shots": round(mean([f["calm"] for f in fl])), "limit": LIMIT[r], "pay a minute, war = 1": round(mean([f["pay"] / f["t"] for f in fl]) / base[r], 2)})
            put(f"jobs.busy.{r}", mean([f["calm"] for f in every]), len(every)); put(f"jobs.won.{r}", share([f["won"] for f in every]), len(every))
            minute = lambda k: mean([f["pay"] / f["t"] for (x, q), o in zip(todo, outs) if q == r and (x == "smuggle") == k for f in flights(o)])
            put(f"jobs.smuggle.{r}", minute(True) / minute(False), 4)
            put(f"jobs.pay.{r}", mean([f["pay"] / f["t"] for f in every]) / base[r], len(every))
    return [demo(f"job={k}:{r}:3", "n=4", f"kit={KIT[r]}", "seed=3") for k, r in todo] + extra, done

def hazard():
    riders = [None] + load("riders"); todo = [(q, s) for q in riders for s in (3, 7)]; rifts = [(n, KIT[r]) for n, r in ((1, "moon"), (2, "mars"), (3, "mars"), (4, "ledger"), (5, "ledger"))]
    def done(outs):
        got = {(q or {"id": "none"})["id"]: [f for (x, _), o in zip(todo, outs) if x is q for f in flights(o)] for q in riders}
        plain = mean([f["low"] for f in got["none"]]); free = useless = 0
        for q in riders[1:]:
            fl = got[q["id"]]; cost = plain - mean([f["low"] for f in fl])
            free += cost < 3 and q["pay"] >= 0.4; useless += cost > 25 and q["pay"] < 0.4
            tables["riders"].append({"rider": q["name"], "pay": f"+{q['pay']:.0%}", "won": f"{sum(f['won'] for f in fl)}/{len(fl)}", "hull it costs": round(cost)})
        tables["riders"].insert(0, {"rider": "(none)", "pay": "", "won": f"{sum(f['won'] for f in got['none'])}/{len(got['none'])}", "hull it costs": 0})
        put("hazard.free", free, len(todo) * 4); put("hazard.useless", useless, len(todo) * 4)
        every = []
        for (n, _), o in zip(rifts, outs[len(todo):]):
            fl = flights(o); every += fl
            tables["rifts"].append({"rift": n, "won": f"{sum(f['won'] for f in fl)}/{len(fl)}", "lowest hull %": round(mean([f["low"] for f in fl])), "busy shots": round(mean([f["calm"] for f in fl]))})
        put("hazard.rift_won", share([f["won"] for f in every]), len(every)); put("hazard.rift_busy", mean([f["calm"] for f in every]), len(every))
        amb = [f for o in outs[len(todo) + len(rifts):] for f in flights(o)]
        put("hazard.ambush_won", share([f["won"] for f in amb]), len(amb))
    return [demo("job=patrol:mars:3" + (f":{q['id']}" if q else ""), "n=4", "kit=3", f"seed={s}") for q, s in todo] + [demo(f"rift={n}", "n=4", f"kit={k}", "seed=3") for n, k in rifts] + [demo(f"job=ambush:{r}:2", "n=4", f"kit={KIT[r]}", "seed=3") for r in REGIONS], done

def rules(name):
    def make():
        def done(outs):
            for k, v in re.findall(VALUE, outs[0], re.M): put(k, v)
            for t, d in re.findall(r"^ROW (\S+) (.*)", outs[0], re.M): tables[t].append({k: round(v, 1) if isinstance(v, float) else v for k, v in json.loads(d).items()})
        return [["res://tools/measure.tscn", "--", name]], done
    return make
ALL = {"story": story, "guns": guns, "ships": ships, "money": money, "cargo": rules("cargo"), "jobs": jobs, "hazard": hazard, "luck": rules("luck")}

def verdict(m, v):
    return "?" if v is None else "low" if v < m.get("low", -1e9) else "high" if v > m.get("high", 1e9) else "ok"
def show():
    old = json.load(open(OUT))["values"]
    for a in json.load(open(AREAS))["areas"]:
        print(f"\n{a['name']}")
        for i in a["items"]:
            print(f"  {i['name']}")
            for m in i["metrics"]:
                q = old.get(m["key"]); v = q and q["v"]
                band = f"{m.get('low', '')}..{m.get('high', '')}"
                print(f"    {verdict(m, v):4} {'-' if v is None else format(v, 'g'):>8} {m.get('unit', ''):3} wanted {band:12} {'agreed ' if m.get('agreed') else 'guess  '} {m['label']}" + (f"   (was {q['was']:g})" if q and q.get("was") not in (None, v) else ""))

def check():
    d, bad = json.load(open(OUT))["values"], []
    for a in json.load(open(AREAS))["areas"]:
        for i in a["items"]:
            bad += [f"{i['id']}: no number {m['key']}" for m in i["metrics"] if m["key"] not in d]
            bad += [f"{i['id']}: no file {k}" for k in (re.match(r"[\w/.]+", x)[0] for x in i["knobs"]) if not os.path.exists(f"{ROOT}/{k}")]
    print("\n".join(bad) or "areas ok"); sys.exit(bool(bad))
def try_tools():
    """A tool that stopped working, or prints something else, would give wrong numbers without a word."""
    keys = {m["key"] for a in json.load(open(AREAS))["areas"] for i in a["items"] for m in i["metrics"]}
    rules_keys = lambda n: len([k for k in keys if k.startswith(n + ".") and not k.startswith("luck.cases")])
    found = lambda n: lambda o: len(keys & {k for k, _ in re.findall(VALUE, o, re.M)})
    todo = [("range", ["-s", "tools/range.gd", "--", "vulcan"], lambda o: len(re.findall(GUN, o, re.M)), 3),
        ("career", ["res://tools/career.tscn", "--", "seed=3", "wars=1"], lambda o: len(re.findall(WAR, o, re.M)), 1),
        ("demo, a war", demo("mission=earth_1", "seed=3"), lambda o: len(flights(o)), 1),
        ("demo, a job", demo("job=patrol:earth:1", "n=1", "kit=1", "seed=3"), lambda o: len(flights(o)), 1)] + [
        (n, ["res://tools/measure.tscn", "--", n], found(n), rules_keys(n)) for n in ("cargo", "luck")]
    with ThreadPoolExecutor(3) as ex: outs = list(ex.map(lambda t: run(t[1], 60), todo))
    bad = trouble + [f"{n}: {read(o)} of {want} results could be read" for (n, _, read, want), o in zip(todo, outs) if read(o) != want]
    print("\n".join("TOOLS FAILED " + b for b in bad) or "TOOLS OK"); sys.exit(bool(bad))
def page():
    d = json.load(open(OUT)); version = re.search(r'config/version="([^"]+)"', open(f"{ROOT}/project.godot").read())[1]
    data = {"version": version, "areas": json.load(open(AREAS))["areas"], "values": d["values"], "tables": d["tables"]}
    html = open(f"{ROOT}/docs/balance/page.html").read().replace("/*DATA*/null", json.dumps(data, ensure_ascii=False, separators=(",", ":")).replace("<", "\\u003c"))
    os.makedirs(f"{ROOT}/build/balance", exist_ok=True); open(f"{ROOT}/build/balance/index.html", "w").write(html)
    print(f"{ROOT}/build/balance/index.html")

def main():
    for word, f in (("--show", show), ("--check", check), ("--page", page), ("--try", try_tools)):
        if word in sys.argv: return f()
    names = sys.argv[1:] or list(ALL)
    if bad := [n for n in names if n not in ALL]: sys.exit(f"no such area: {bad}. There are: {' '.join(ALL)}")
    sha = subprocess.run(["git", "-C", ROOT, "rev-parse", "--short", "HEAD"], capture_output=True, text=True).stdout.strip()
    failed = False
    for n in names:          # one after the other: each of them keeps the whole computer busy
        for x in (values, tables, counts, trouble): x.clear()
        start = datetime.datetime.now(); args, done = ALL[n]()
        with ThreadPoolExecutor(max(2, (os.cpu_count() or 4) * 2 // 3)) as ex: outs = list(ex.map(run, args))
        if trouble: failed = True; print(f"{n}: NOT SAVED\n  " + "\n  ".join(trouble), flush=True); continue
        done(outs)
        d = json.load(open(OUT)) if os.path.exists(OUT) else {"values": {}, "tables": {}}
        for k, v in values.items(): d["values"][k] = {"v": v, "was": d["values"].get(k, {}).get("v"), "n": counts[k], "date": str(datetime.date.today()), "commit": sha}
        d["tables"].update(tables); json.dump(d, open(OUT, "w"), indent=1, ensure_ascii=False); open(OUT, "a").write("\n")
        print(f"{n}: measured in {(datetime.datetime.now() - start).seconds} s", flush=True)
    if os.path.exists(AREAS): show()
    sys.exit(failed)
if __name__ == "__main__": main()
