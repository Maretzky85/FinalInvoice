#!/usr/bin/env python3
"""The test list of the lab, on its way to Maro's computers. What is sent is data/tests as it is here; the lab fetches it when it opens.
usage: tools/tests.py show                    what the server has
       tools/tests.py send [--needs X.Y] [--try]    checks the list, sends it, raises REV in core/checklist.gd. needs: the oldest version that can fly it (default: this one). --try: all but the sending.
The key: lab_key.json of this computer (LAB_KEY=FILE for another one). It is never printed. Let bots fly new tests first: tools/demo.tscn -- test=ID."""
import json, os, pathlib, re, subprocess, sys, tempfile, urllib.error, urllib.request

ROOT = pathlib.Path(__file__).resolve().parent.parent
KEY = pathlib.Path(os.environ.get("LAB_KEY") or pathlib.Path.home() / ".local/share/godot/app_userdata/Final Invoice/lab_key.json")
CODE = ROOT / "core/checklist.gd"
REV = re.compile(r"^(const REV := )(\d+)", re.M)
MOST = 60_000

def ask(method, body=None):
    c = json.loads(KEY.read_text())
    r = urllib.request.Request(c["url"].rsplit("/", 1)[0] + "/tests", data=body, method=method, headers={"X-Lab-Key": c["key"], "Content-Type": "application/json", "User-Agent": "FinalInvoice-tools"})
    try:
        with urllib.request.urlopen(r, timeout=25) as a: return a.status, a.read()
    except urllib.error.HTTPError as e: return e.code, e.read()
    except OSError as e: sys.exit("no answer from the server: %s" % e)

def there():
    code, b = ask("GET")
    if code == 204: return None
    if code != 200: sys.exit("the server says %d" % code)
    return json.loads(b)

def built():
    a = []
    for f in sorted((ROOT / "data/tests").glob("*.json")):
        d = json.loads(f.read_text())
        a += d if isinstance(d, list) else [d]
    return a

def check(body):
    with tempfile.TemporaryDirectory() as d:
        f = pathlib.Path(d) / "list.json"; f.write_bytes(body)
        r = subprocess.run(["godot", "--headless", "--path", str(ROOT), "res://tools/list_check.tscn", "--", str(f)], capture_output=True, text=True, timeout=60, env={**os.environ, "XDG_DATA_HOME": d})
    said = [l[5:] for l in r.stdout.splitlines() if l.startswith("LIST ")]
    return said[0] if said else "the check did not run: " + r.stderr[-400:]

def send(args):
    rest = [a for a in args if a != "--try"]
    if rest and not (len(rest) == 2 and rest[0] == "--needs" and re.fullmatch(r"\d+(\.\d+){1,2}", rest[1])): sys.exit("what is %s?\n%s" % (" ".join(rest), __doc__))
    code = CODE.read_text()
    old = there()
    rev = max(int(REV.search(code)[2]), int(old["rev"]) if old else 0) + 1
    version = re.search(r'^config/version="(.+)"', (ROOT / "project.godot").read_text(), re.M)[1]
    l = {"format": 1, "rev": rev, "needs": args[args.index("--needs") + 1] if "--needs" in args else version, "tests": built()}
    body = json.dumps(l, ensure_ascii=False, separators=(",", ":")).encode()
    said = check(body) if len(body) <= MOST else "%d bytes, at most %d" % (len(body), MOST)
    if said != "GOOD": sys.exit("not sent: " + said)
    print("list %d for version %s: %d tests, %d bytes" % (rev, l["needs"], len(l["tests"]), len(body)))
    if "--try" in args: return print("good, not sent")
    c, b = ask("PUT", body)
    if c != 200: sys.exit("not sent: the server says %d %s" % (c, b.decode(errors="replace")[:200]))
    CODE.write_text(REV.sub(lambda m: m[1] + str(rev), code))
    print("sent. REV in core/checklist.gd is %d now: commit it with the tests" % rev)

def show():
    l = there()
    if not l: return print("nothing there: the built-in list is flown")
    print("list %d for version %s" % (l["rev"], l["needs"]))
    for t in l["tests"]: print("  %-20s round %d  %s%s" % (t["id"], t["round"], t["name"], "   compares" if t.get("change") else ""))

if __name__ == "__main__":
    what = sys.argv[1:2]
    show() if what == ["show"] else send(sys.argv[2:]) if what == ["send"] else sys.exit(__doc__)
