#!/usr/bin/env python3
"""Collects the notes players wrote with the feedback button and prints them by section.
usage: tools/feedback.py [deck@steamdeck.local] [some/FinalInvoice-feedback.zip ...]
Always reads this computer. Copies go to build/feedback/<source>/, pictures included; the originals are not touched."""
import json, os, shutil, subprocess, sys, zipfile
ROOT = os.path.join(os.path.dirname(os.path.abspath(__file__)), "..")
OUT = os.path.join(ROOT, "build", "feedback")
USER = ".local/share/godot/app_userdata/Final Invoice/feedback"
NAMES = dict(A="Flying and fighting", B="Upgrades", C="Ships", D="Loot", E="Story", F="Side missions", G="Town", H="Trade and travel", I="First steps and menus")
notes = []
def read(name, folder):
    p = os.path.join(folder, "notes.jsonl")
    if not os.path.exists(p): return print(f"{name}: no notes")
    for line in open(p, encoding="utf-8"):
        try: q = json.loads(line)
        except ValueError: continue
        if isinstance(q, dict): notes.append(dict(q, source=name, folder=os.path.abspath(folder)))
home = os.path.join(os.path.expanduser("~"), USER)
if os.path.isdir(home): shutil.copytree(home, os.path.join(OUT, "laptop"), dirs_exist_ok=True)
read("laptop", os.path.join(OUT, "laptop"))
for a in sys.argv[1:]:
    if "@" in a:
        d = os.path.join(OUT, "deck"); os.makedirs(d, exist_ok=True)
        r = subprocess.run(["ssh", "-o", "ConnectTimeout=6", a, f'cd "$HOME/{USER}" 2>/dev/null && tar cf - .'], capture_output=True)
        if r.returncode == 0: subprocess.run(["tar", "xf", "-", "-C", d], input=r.stdout, check=True)
        else: print("deck: nothing to fetch (asleep, or no notes yet)")
        read("deck", d)
    else:
        name = os.path.splitext(os.path.basename(a))[0]; d = os.path.join(OUT, name); os.makedirs(d, exist_ok=True)
        with zipfile.ZipFile(a) as z:             # somebody else's file: only plain names of the kinds we know
            for i in z.infolist():
                if os.path.basename(i.filename) == i.filename and i.filename.endswith((".jsonl", ".jpg", ".csv")) and i.file_size < 30_000_000: z.extract(i, d)
        read(name, d)
for s in sorted({str(q.get("section", "?")) for q in notes}):
    print(f"\n{s}. {NAMES.get(s, 'Other')}")
    for q in notes:
        if str(q.get("section", "?")) != s: continue
        print(f"  [{q.get('mood')}] {q.get('text') or '(no words)'}\n      {q.get('place')} | v{q.get('version')} | {q.get('source')} {q.get('date')}" + (f" | {q['folder']}/{q['picture']}" if q.get("picture") else ""))
print(f"\n{len(notes)} notes")
