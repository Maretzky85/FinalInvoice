# FINAL INVOICE: shared rules for contributors
Personal-use vertical shooter: Raptor/Tyrian combat + Privateer trading. Godot 4.8, GDScript, GL Compatibility, must hold 60 fps on a Steam Deck.
**What Maro wants ("miodność")**: juicy destruction, build tinkering, big boss fights. Power trip, not bullet hell. Missions last 3-4 minutes.
**Look**: comic book + Tron. 2.5D low poly, black ink outlines, flat bold colours; dark hulls with glowing neon circuit lines and light trails; neon-on-dark comic panels in the UI.
Player side = cyan/teal neon (#28e6ff) with white. Enemy side = orange/red/magenta neon. Enemy BULLETS are always hot pink/orange/yellow, never cyan or green. Pickups are gold/green.
**Tone**: dark humour, like Fury Unleashed. You are a freelance mercenary paid per wreck, and everything in war is an invoice line. English, short (1-3 sentences), actually funny, deadpan bureaucracy. No real people, brands or film quotes.
**Story**: Earth → Moon → Mars → The Ledger. Your invoices come from "Accounts", a client nobody ever met. Each region is a bit more digitised (neon grid patches in the terrain, wireframe glitches). The Ledger is the inside of the machine: a Tron-like neon accounting system that has been running the wars to balance its books. The final boss is THE AUDITOR.

## Rules
- Own only the files you are told to own. Need a change elsewhere? Say so in your final report. Never run git. Never edit project.godot.
- No external assets, no .tscn files: models via `Kit`, UI in code, audio from the synth scripts.
- Never open a window on the user's screen: use `--headless` or `xvfb-run -a`, always with `timeout`. In shell scripts use /bin/ls, not ls (the alias can hang). Temporary files go in your scratch directory, not the project.
- GDScript trap: `:=` fails on Variant values (dictionary/array items). Use `var x: float = d.x` or plain `=`. JSON numbers are floats: use int() for indices.
- After adding a `class_name`: `timeout 100 godot --headless --path ~/projects/final-invoice --import`.

## Space
Gameplay is 2D: `Vector2(x, y)`, x right, y DOWN the screen; the 3D position is `Vector3(x, height, y)`. Flying things are at height 0, the ground is at `Terrain.GROUND` = -8.
Playfield: x -15..15, y -13 (top) .. 9 (bottom). Spawns happen at y = -17. The camera looks down with a slight tilt. The player's ship is about 2.6 wide with its nose to -z. ENEMY NOSES POINT TO +z (down the screen).
Enemy sizes: popcorn 1.5-2, medium 3-4, large 5-7, mini-boss 8-10, boss 14-22 wide.

## Models: `models/<file>.gd`
`static func build(name: String) -> Node3D` with a match on name, built with Kit (read models/kit.gd, its header explains everything). Id used in data = "file/name". Child parts may spin. Aim for 20-80 pieces for a small enemy, up to 400 for a boss: silhouettes must be distinct and readable at 60-100 px. Use neon lines (thin glow boxes) generously but keep the hull darker than the bullets.

## Data: `data/<category>/<anything>.json` = one entry or an array; each has a unique "id"
All fields not marked * are optional.
**ships**: id*, name*, desc*, price*, tier*(1-4), hull*, speed*(13-22), cargo*, model*, no_slots[], energy (generator multiplier, 1), fire (fire-rate multiplier), talent (id, see player.gd), talent_text
**weapons**: id*, name*, desc*, slot*(front|rear|side|special), price*, tier*, color*, kind*(bullet|homing|beam|lightning|wave|mine|orbit|bomb), dmg*, rate*(shots/s), energy*(per shot), speed, size, life, pierce(extra targets), splash(radius), knock, sfx,
 levels*: array of up to 7, each a dictionary of overrides, normally {"shots": [[x offset, angle deg, damage mult], ...]} (angle 0 = up, 180 = backwards), plus any of dmg/rate/...; levels accumulate (level 3 = base + L1 + L2 + L3).
 specials: also ammo (per mission) and cooldown (s). unique:true = boss loot only. only_at:[station ids]
**gear**: id*, name*, desc*, slot*(shield|generator), price*, tier*, levels*; shield: cap, regen (/s), delay (s after a hit); generator: power (/s), store
**enemies**: id*, name*, model*, hp*, r*(hit radius), pay*, move*{}, guns[], ground(bool), blast{r,dmg}(explodes and hurts neighbours: chain reactions!), drop{"kind":chance}(coin|repair|shield|energy|overtime|crate), armor(flat damage reduction, at most 60% of a hit; keep it below 3), size("s"|"m"|"l": explosion), turret(model id of a part that turns to the player), collide(damage when rammed)
 move: {"type": ...}: straight{speed} | sine{speed,amp,freq} | dive{speed,turn} | swoop{speed,side} | hover{y,speed,drift,stay} | chase{speed,turn} | strafe{y,speed} | orbit{y,rad,speed,stay} | kamikaze{speed,turn} | path{points[[x,y]..],dur} | ground{} (scrolls with the terrain) | ground_drive{vx,vy}
 gun: {"type": "aimed|fan|ring|spiral|rain|homing|laser|mine|wall", every*, delay, count, spread(deg), speed(7-14), dmg(6-20), size(0.3-0.8), burst, gap(s between burst shots), at[x,y], color, spin(deg/s), accel}
  laser{every, warn, dur, width, angle, sweep(deg/s), dmg per second}
**bosses**: id*, name*, title*(funny subtitle), model*, hp*, r*, hits[[x,y,r],...](extra hit circles), enter[x,y], pay*, music, loot(weapon/gear id),
 parts[]: {id*, name, model*, at*[x,y], hp*, r*, guns[], pay, turret(bool: turns to the player), height},
 shielded_by[part ids] (the core takes no damage while any of them lives),
 phases*[]: {until(core hp fraction where the phase ends, last = 0), move{type: sway{amp,speed} | figure8{ax,ay,speed} | charge{every} | hold}, guns[], say(text), adds{enemy,n,every}}
**regions**: id*, name*, order*, color*, terrain*, music*, boss_music, pool{small[],medium[],large[],ground[],mini[]} (used by jobs), scenes[] (terrain variants)
**stations**: id*, name*, region* (whose pools, music and story it uses), tech*(1-4), pos*[x,y] (0-1, inside the system view), system* (data/systems), company, desc*, keeper{name,lines[]} (shopkeeper), look (data/looks + art/backdrop.gd or art/skyline.gd), bar*{name, drink{name, cr, line, buff}, tender}, house_rules{repair, cut (share), no_police, fee{kind: factor}}, loves[goods]. Neighbours come from the jump lanes: Game.neighbours(), core/systems.gd
**systems** (core/systems.gd): id*, name*, music (missions flown there; default: the region's), main (one of the four story regions), region, pos*[x,y] (galaxy), star (art/celestial.gd), color, tagline, desc, only (what it alone has), lanes[{to, hint, open{rumour, chart: credits, rep{company: n}, done: region}}]; a lane without `open` is always there. A jump costs a day; inside a system an empty hold flies free, cargo costs a day (customs). Encounters and ambushes happen only on flights that cost a day. The story never needs a hidden lane.
**looks**: id*, wall, trim, glow (colours), roof, folk, prop, signs{jobs, outfit, hangar, news}: how art/station_art.gd draws a station.
**people** (core/people.gd, format in its header): who sits in the bar; kinds rumour, fixer, dealer, story, chat, tender. Rumours are always true. Weapons, gear and goods with `only_at`[station ids] are sold only there.
**goods**: id*, name*, desc*, base* (the fixed price of one unit), illegal, color
**missions**: id*, region*, order*, name*, story(true), scene(terrain variant), music, reward*, brief*[{who, text}...] (2-4 comic panels), outro, unlocks(region id), speed(scroll, default 7), events*[]
 event: {"t": seconds*, one of:
  "spawn": enemy id, n, form(line|v|col|arc|rand|pair|wall|sides), x, gap(s, for col), y, side("top"|"left"|"right"), move{override}, hp(mult), guns[override], elite(true: golden, 3x hp, drops a briefcase; use once or twice per mission)
  "boss": boss id, "mini": true for a mini-boss (the timeline stops until it is dead)
  "say": text, "who": character id
  "warn": big banner text  |  "drop": pickup kind (case = briefcase with a random found part), x  |  "speed": new scroll speed  |  "scene": change of terrain variant  |  "music": name }
 gravity events ("well", "rift") work in any mission: see the header of play/gravity.gd. Rifts: core/rifts.gd, "kind": "rift", numbers written for a Moon pilot and scaled on entry. Test: tools/demo.gd rift=1..5[:level] kit=N.
**tests** (core/checklist.gd; what Maro flies for the balance): id*, item* (`<area>-<item>` of docs/balance/areas.json), name*, watch*, ask* (one plain question), picks*[3 short answers to exactly that question], about ("this gun": SHOULD I CHANGE THIS GUN?), order*, round* (one more = to be flown again), flights*[{mission*{kind*: story_mission|job|hole, id*, sd}, like (the story mission whose typical pilot flies; needed for jobs and rifts), difficulty, ship, bare (only shield and generator stay), late (starts just before the boss, story missions only; needed to compare a boss), parts{slot: [id, level] or null}, riders[], danger(3)}], change[{in(weapons|gear|ships|enemies|bosses)*, id*, mul*{field: factor 0.25-4}}] (core/trials.gd: exactly one flight, flown twice, with and without it), blind(true)}. `a.b` = field b in a, in every entry if a is a list. The list on the server: {format 1, rev, needs, tests}, core/list_check.gd
**characters** (data/characters): id*, name*, color*, role; drawn by art/portraits.gd

## Terrain: `terrain/<region>.gd extends Terrain` (read play/terrain.gd)
`func look(scene: String) -> Dictionary` (colours for sky, fog, sun, ambient) and `func build_chunk(scene: String, rng: RandomNumberGenerator, index: int) -> Node3D`; chunks are Terrain.LEN long and WIDTH wide; use MultiMesh through `scatter()`.

## API you may call
`DB.item(cat, id)`, `DB.all(cat)`; `Game.*` (core/game.gd: profile `Game.p`, shop, travel, jobs, finish_mission); `Sfx.play(name, db, pitch)`, `Sfx.play_music(name)`; `Pad.glyph(action)`; `Kit.model(id)`.

## Sound names (audio/<name>.wav)
UI: ui_move ui_ok ui_back ui_buy ui_sell ui_deny ui_equip ui_page ui_travel ui_stamp
Player: shot_pulse shot_vulcan shot_spread shot_laser shot_plasma shot_missile shot_wave shot_rail shot_lightning shot_mine shot_flame shot_scatter shot_ion shot_twinwire shot_autocannon shot_stapler ms_rocket ms_seeker ms_swarm ms_emp ms_torp lock_tick lock_on gun_swap mag_empty mag_ready special_bomb special_beam special_emp overtime_ready overtime_on overtime_off hit_shield hit_hull shield_down low_hull player_die engine
Enemy: eshot_small eshot_big eshot_laser_warn eshot_laser flank_warn hit_metal hit_armor boom_small boom_mid boom_big boom_huge boom_ground part_break boss_warn boss_enter boss_phase
Game: coin crate powerup combo_up combo_lost warn go win lose text_blip glitch
Story: phone typewriter stamp_big rain(4 s loop) power_down tape
## Music names (music/<name>.ogg, loops)
title base map earth moon mars ledger boss_mini boss_earth boss_moon boss_mars boss_ledger win lose intro(13 pictures of 4 bars, 140 BPM) tale ending lost nofix queue sunset haven beta

## Who does what in flight (since version 9)
`Mission` only runs the timeline and connects the parts. Reach them through the mission (`m`) or the player (`m.player`):
- `m.stage` (Stage): camera, light, sky, weather, shaking. `m.stage.cam`, `m.stage.look(scene)`
- `m.spawner` (Spawner): formations, elites. `m.tally` (Tally): money, kills, combo, hits, loot, the result
- `m.band` music, `m.bullets`, `m.pickups`, `m.streak`, `m.hud`; `m.pending` = delayed calls the end of the mission waits for, `m.later` = the same, but it does not wait
- `player.guns` (Guns), `player.rack` (Rack, null without missiles), `player.special` (Special), `player.trail`
- `m.cues` timeline events (one method per key), `m.spoils` what wrecks leave, `m.surprise`, `m.scan` customs patrol, `m.graze` close calls
- Enemy: `e.moves`, `e.battery`, `e.armour`, `e.elite`. Numbers per region: core/region.gd
- `Threat.of(def)` (core/threat.gd): how strong the enemies of a flight are, with difficulty, lost tries, tuning, small print and the pilot already in it. In flight: `m.threat`. A new influence on enemy strength goes there.
- `Loadout` (core/loadout.gd): the pilot's ship, parts and stash, with every rule about fitting, buying, selling, upgrading and refunds. `Pilot` measures the result.
- `Takeoff.of(offer)` (core/takeoff.gd): the flight as it is flown, with small print, buffs and passenger. Every way into a flight goes through it.
- `Catalogue` (core/catalogue.gd): facts about parts as such; `Loadout` is what the pilot owns. `Region.ORDER`: the regions in the order of the story.
- `Flight.of(def)` (core/flight.gd): story mission, job, ambush, rift or training, and the rules that come with it. Ask it instead of comparing `kind` or `story` when a rule depends on the type of flight.
- `m.duty` (Duty, null in story missions without small print of the pilot's own): small print of a job. `m.duty.job` (play/jobs/*.gd): what has to be done. A new kind of job is a row in `core/flight.gd`, a class there, a line in `Job.make()` and its events in core/jobs.gd
- Things drawn over the flight extend `HudPart` and implement `paint()`

- A weapon hurts an enemy: always through `player.guns.deal(w, enemy, damage, place)`, never `e.hurt` plus effects by hand. Whom weapons touch at all: `Enemy.solid()`. Test: `hits`

Cargo: always through `Cargo.add(good, n)`, `remove`, `clear` (core/cargo.gd), never by writing to `Game.p.cargo`. There is no market: `Cargo.pay_out` puts the fixed price of everything aboard on the invoice when the pilot comes home.

Enemy shots: find them with `Bullets.near(place, reach)`, take them away with `Bullets.remove(list)` or `clear_foe()`, at any moment. Never assign `bullets.foe` from outside: a flight that ends meanwhile has cleared it. Lasers: `cut_lasers(who)`. Test: `shots`.

Where the screens are:
- `ui/`: elements only, they know nothing about guns, ports or money rules: theme, button, panel, list, questions, the base of every screen.
- `art/`: pictures drawn by code: faces, stations, skylines, backdrops, story scenes.
- `port/`: the pages of a station and what belongs only to them. How a station looks is in `art/`.
- `parts/`: cards and words about guns and gear, shared by the port, the loot screen and the lab.
- `journey/`: star map, encounters, briefing, invoice, loot, story scenes.
- `menus/`: title, options, controls, handbook, pause, feedback, tips.
- `lab/`: the test lab.
- Over a flight: `play/hud*.gd`.

Whatever lies on top of a page (questions, options, handbook) extends `UiSheet` (ui/sheet.gd): fields for the state, `open()` calls `lay()`, `build()` makes the controls and may run again. Layers, focus, menu buttons and a changed window are done there. "Is something open?": `UiSheet.over(stage)`. Test: `PART=reshape tools/ui_nav.sh`

Money: always through `Game.pay(n, what)`, so that the receipt says what it was for.
After a flight: `core/settlement.gd` lists the fields of the report and says in which order the rules book it. A new rule is a line in `Settlement.book`; it may rely on every field.
What a job pays: `Jobs.quote(job)` on every screen; the invoice starts from the same `Jobs.base_fee`. Goals: `Goals.pay`. Test: `quote`
Words: GLOSSARY.md. A saved name that changes needs a step in `core/migrate.gd` (saves, settings, recipes). Test: `migrate`
Seeded flights: `tools/same.sh OTHER_CHECKOUT` proves that a clean-up changed nothing.
