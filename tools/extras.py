#!/usr/bin/env python3
"""How much does each module and each co-pilot help? Bots fly the wars of the Moon and the Ledger with a typical pilot (about a minute and a half).
usage: tools/extras.py [strength]   strength 1.4 = wars 40% stronger, so that there is something to lose"""
import json, os, re, subprocess, sys, tempfile, shutil
from concurrent.futures import ThreadPoolExecutor
ROOT = os.path.abspath(os.path.join(os.path.dirname(os.path.abspath(__file__)), ".."))
NAME = re.search(r'config/name="([^"]+)"', open(f"{ROOT}/project.godot").read()).group(1)
K = float(sys.argv[1]) if len(sys.argv) > 1 else 1.4
ids = lambda c: [e["id"] for e in json.load(open(f"{ROOT}/data/{c}/{c}.json"))]
SETS = ["nothing"] + [f"module={i}" for i in ids("modules")] + [f"crew={i}" for i in ids("crew")]
tmp = tempfile.mkdtemp(prefix="extras-")
def fly(job):
    s, region, seed = job
    home = f"{tmp}/{s}-{region}-{seed}"; user = f"{home}/godot/app_userdata/{NAME}"; os.makedirs(user)
    json.dump({f"{region}_{i}": {"k": K} for i in range(1, 6)}, open(f"{user}/tuning.json", "w"))
    out = subprocess.run(["timeout", "100", "godot", "--headless", "--path", ROOT, "res://tools/demo.tscn", "--", f"all={region}", "walk=1", "speed=60", "lag=0.35", f"seed={seed}"] + ([s] if "=" in s else []),
                         env={**os.environ, "XDG_DATA_HOME": home}, capture_output=True, text=True).stdout
    return s, [(m[1] == "true", int(m[2])) for m in re.finditer(r"MISSION \S+ win=(\w+).*? low=(\d+)%", out)]
res = {}
with ThreadPoolExecutor(max(2, (os.cpu_count() or 4) - 2)) as ex:
    for s, a in ex.map(fly, [(s, r, n) for r in ("ledger", "moon") for s in SETS for n in (3, 7)]): res.setdefault(s, []).extend(a)
shutil.rmtree(tmp)
for s in SETS: print(f"{s:22} won {sum(x[0] for x in res[s]):2}/{len(res[s])}   mean lowest hull {sum(x[1] for x in res[s]) / max(1, len(res[s])):3.0f}%")
