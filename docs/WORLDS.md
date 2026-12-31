# Making a region (region authors)
You own, for region R: `models/R.gd`, `terrain/R.gd`, `data/enemies/R.json`, `data/bosses/R.json`, `data/missions/R.json`, `data/pools/R.json`. Prefix enemy/boss/mission ids with R (e.g. `moon_hopper`, `moon_3`). Nothing else; report engine wishes at the end (the lead owns play/, core/, models/kit.gd).
Read first: docs/CONTRACT.md, models/kit.gd, play/terrain.gd, play/enemy.gd (moves and guns, exact fields), play/boss.gd, play/mission.gd (events, spawn forms), data/regions, data/characters (radio voices), models/ships.gd (quality bar).
## Deliver
- **Terrain**: 3+ scene variants, visually different (place, time of day, palette). Rich, dense, recognisable from above, layered heights (up to y=5 above the ground), moving bits (tick). Calm enough in contrast and saturation that bullets and enemies stay readable: ground darker and less saturated than the actors. Include increasingly more digitised "neon grid" patches the later the mission. Use MultiMesh scatter; max ~60 draw calls and ~120k triangles visible.
- **Enemies**: 10-12 flying/ground types: at least 4 popcorn, 3 medium, 2 large, 3 ground (one of them an explosive with `blast` so chains happen: fuel tanks, domes; place them in clusters), one signature oddity. Distinct silhouettes AND distinct behaviour.
- **Mini-bosses**: 2 (30-45 s fights). **Chapter boss**: 1 with 6+ destroyable parts, 3-4 phases, 90-120 s fight, memorable, funny title and phase lines; its `loot` = loot_<region>. Give mini-bosses pay, no loot. Parts must be separate visible models placed where `at` says; the core model leaves room for them.
- **Missions**: 5 story missions (order 1-5), 3-4 minutes each including bosses: mission 2 or 3 and mission 4 end with/contain a mini-boss, mission 5 has the chapter boss and `unlocks` the next region (order: earth, moon, mars, ledger). Hand-made pacing: teach an enemy, combine, breather with a radio joke, crescendo. Around 90-170 enemies each. An idea per mission (canyon run, convoy, blackout, minefield, chase with higher `speed`...). Brief = 2-4 panels, funny, dark. No dead air longer than 5 s, never spawn ordinary waves on top of a boss.
- **Pool**: `{"id":"R","small":[..],"medium":[..],"large":[..],"ground":[..],"mini":[..],"scenes":[..]}`
## Numbers (normal difficulty)
| | earth | moon | mars | ledger |
|---|---|---|---|---|
| player's nominal DPS, start → end | 24 → 90 | 90 → 200 | 200 → 420 | 420 → 800 |
| popcorn hp | 8-18 | 25-50 | 60-110 | 120-220 |
| medium hp | 45-90 | 150-280 | 350-650 | 700-1300 |
| large hp | 180-350 | 500-1000 | 1200-2400 | 2500-4500 |
| mini-boss hp (total with parts) | 900-1600 | 2800-4500 | 7000-11000 | 14000-22000 |
| boss hp (total with parts) | 4500 | 12000 | 27000 | 55000 |
| bullet dmg small / big | 6 / 14 | 9 / 20 | 13 / 28 | 17 / 38 |
| mission income (kills + reward) | 1500-3500 | 5000-7500 | 10000-14000 | 20000-30000 |
Reward is about 45% of the income; popcorn : medium : large pay about 1 : 4 : 12. Combos raise kill pay by ~1.5x on average.
Bullets: readable, fair. Region 1 peaks at ~40 on screen, region 4 at ~150. Destruction first.
## Test
- `tools/shots.sh DIR mission=ID kit=N [from=SECS] [god=1]` renders screenshots every 3 s of game time: LOOK at them, critically, and iterate on models, terrain, readability.
- Headless: `timeout 100 godot --headless --path ~/projects/final-invoice res://tools/demo.tscn -- all=R kit=N speed=60` prints a result line per mission. Kits: 0 start, 1 mid-earth, 2 moon, 3 mars, 4 ledger start, 5 ledger end. The bot (skill 0.8) should win most runs with the fitting kit and lose with a kit two steps lower. Leak messages at exit are harmless; `SCRIPT ERROR` is not.
- `python3 -m json.tool` your JSON.
Keep each command around a minute; run independent checks at the same time, but at most 2 renders at once (other agents share this machine).
