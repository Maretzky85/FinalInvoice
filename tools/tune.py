#!/usr/bin/env python3
"""The other half of the balance walk (core/tuning.gd).
  tools/tune.py          what the pilot said so far: strength, answers, fun, and what the flights looked like
  tools/tune.py check    bots fly every war, as it was built and as it was tuned (about a minute)
  tools/tune.py keep     writes the tuned strengths into data/tuning/story.json, for the next build
The bot is not the judge of fun. It only warns when a war became impossible or a walk in the park for it."""
import csv, json, os, re, shutil, subprocess, sys, tempfile
from concurrent.futures import ThreadPoolExecutor
ROOT = os.path.abspath(os.path.join(os.path.dirname(os.path.abspath(__file__)), ".."))
NAME = re.search(r'config/name="([^"]+)"', open(f"{ROOT}/project.godot").read()).group(1)
USER = os.path.join(os.environ.get("XDG_DATA_HOME", os.path.expanduser("~/.local/share")), "godot/app_userdata", NAME)
KEPT = f"{ROOT}/data/tuning/story.json"
WARS = [f"{r}_{i}" for r in ("earth", "moon", "mars", "ledger") for i in range(1, 6)]
SEEDS = (3, 7, 11)

def load(path): return json.load(open(path)) if os.path.exists(path) else {}
def tuned():
    t = {e["id"]: e for e in load(KEPT) or []}
    for k, v in load(f"{USER}/tuning.json").items(): t[k] = {**t.get(k, {}), **v, "id": k}
    return t

def report():
    t, log = tuned(), {}
    if os.path.exists(f"{USER}/flights.csv"):
        for r in csv.DictReader(open(f"{USER}/flights.csv")): log.setdefault(r["mission"], []).append(r)
    mean = lambda a: sum(a) / len(a) if a else None
    show = lambda v, f: "-" if v is None else format(v, f)
    print(f"{'war':10}{'strength':>9}{'state':>10}{'flights':>8}{'won':>5}{'lowest hull':>12}{'fun 1-5':>8}{'boss':>6}")
    for w in WARS:
        e, fl = t.get(w, {}), log.get(w, [])
        state = "-" if not e.get("n") else "right" if e.get("ok") else "too easy" if e.get("last", 0) < 0 else "too hard"
        fun = mean([int(r["fun"]) for r in fl if r.get("fun")])
        print(f"{w:10}{e.get('k', 1.0):>9.2f}{state:>10}{len(fl):>8}{sum(r['won'] == '1' for r in fl):>5}{show(mean([float(r['lowest_hull']) for r in fl]), '.0%'):>12}{show(fun, '.1f'):>8}{e.get('boss', 1.0):>6.2f}"
              + ("   <-- boring: needs an idea, not numbers" if fun is not None and fun < 2 else ""))
    for w in WARS:
        for r in log.get(w, []):
            if r.get("note"): print(f"  {w}: {r['note']}")
    print(f"\n{sum(bool(e.get('ok')) for e in t.values())} of 20 are right.")

def check():
    tmp = tempfile.mkdtemp(prefix="tune-")
    def fly(job):
        how, region, seed = job
        home = f"{tmp}/{how}-{region}-{seed}"
        user = f"{home}/godot/app_userdata/{NAME}"
        os.makedirs(user)
        json.dump({w: {"k": 1.0} for w in WARS} if how == "before" else tuned(), open(f"{user}/tuning.json", "w"))
        p = subprocess.run(["timeout", "110", "godot", "--headless", "--path", ROOT, "res://tools/demo.tscn", "--", f"all={region}", "walk=1", "speed=60", "lag=0.35", f"seed={seed}"],
                           env={**os.environ, "XDG_DATA_HOME": home}, capture_output=True, text=True)
        return how, p.stdout
    jobs = [(h, r, s) for h in ("before", "after") for r in ("ledger", "mars", "moon", "earth") for s in SEEDS]
    res = {}
    with ThreadPoolExecutor(max(2, (os.cpu_count() or 4) - 4)) as ex:
        for how, out in ex.map(fly, jobs):
            for m in re.finditer(r"MISSION (\S+) win=(\w+).*? low=(\d+)%", out): res.setdefault((m[1], how), []).append((m[2] == "true", int(m[3])))
    shutil.rmtree(tmp)
    t = tuned()
    print(f"{'war':10}{'strength':>9}   bot wins and mean lowest hull, before -> after ({len(SEEDS)} flights each)")
    for w in WARS:
        c = []
        for how in ("before", "after"):
            a = res.get((w, how), [])
            c.append(f"{sum(x[0] for x in a)}/{len(a)} {sum(x[1] for x in a) // max(1, len(a)):3d}%")
        a = res.get((w, "after"), [])
        note = "no result" if len(a) < len(SEEDS) else "bot cannot win" if not any(x[0] for x in a) else "bot is not even scratched" if all(x[1] >= 95 for x in a) else ""
        print(f"{w:10}{t.get(w, {}).get('k', 1.0):>9.2f}   {c[0]} -> {c[1]}   {note}")

def keep():
    t = tuned()
    if not t: return print("Nothing to keep yet: fly the balance walk first.")
    os.makedirs(os.path.dirname(KEPT), exist_ok=True)
    out = [{k: t[w][k] for k in ("id", "k", "step", "last", "boss", "boss_step", "boss_last", "ok", "fun", "n") if k in t[w]} for w in WARS if w in t]
    open(KEPT, "w").write("[\n" + ",\n".join("  " + json.dumps(e) for e in out) + "\n]\n")
    print(f"{len(out)} wars written to data/tuning/story.json. Build with ./build.sh.")

{"check": check, "keep": keep}.get(sys.argv[1] if len(sys.argv) > 1 else "", report)()
