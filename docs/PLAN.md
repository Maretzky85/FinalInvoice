# Plan and state (2026-12-25)
Spec from Maro: Tyrian/Raptor combat + Privateer trade; 4 worlds; mini-bosses and chapter bosses; ships/weapons to buy; 2.5D low poly; comic + Tron vibe, dark humour (Fury Unleashed); 3-4 min missions; death = lose repair bill and cargo; keyboard, gamepad, Steam Deck; tracker-demo music (Lotus 3, Tyrian 2000). Open structure so a fuller Privateer mode (factions, free travel) can be added.
Fun priorities: juicy destruction, build tinkering, big boss fights.
Approach: Godot 4.8 (installed, reused know-how), everything data-driven in data/, models and UI made in code. Alternatives rejected: Love2D (no 3D), sprites (no image generator).
1. [x] Core: data registry, economy, saves, input, sound, Kit models
2. [x] Combat engine (play/)
3. [ ] Agents: audio | UI | ships+weapons | earth | moon | mars | ledger
4. [ ] Integration, full-campaign bot runs, balance
5. [ ] Upgrades: polish, extra content, Deck build
Rules for contributors: docs/CONTRACT.md. Weapon semantics: data/weapons/README.md.

## State 14:10: version 1 complete, exported and committed (all 20 missions, 7 ships, 35 weapons, 4 worlds, UI, audio)
Phase 2 (in progress): bug review | contracts 2.0, endless mode, secret boss | travel encounters and corporations (Privateer layer) | visual review of all missions | lead: performance options, onboarding, unused sounds
Tests: `res://tools/test.tscn` (data, economy), `tools/campaign.sh` (bot flies all missions), `res://tools/career.tscn` (whole economy), `tools/ui_nav.sh` (menus), `./build.sh`.

## State 14:45
Done: bug review, contracts 2.0 + Overtime Shift + the Founder, encounters + corporations + news, streak levels (core/streak.gd, data/streaks).
In progress: mission polish | black hole missions (core/rifts.gd, play/gravity.gd) | bases as places + jump systems (core/systems.gd, data/systems, data/people)
After that: balance difficulty and pay together (career.tscn contracts=2: 0-1 deaths on normal, 365-445k earned: both too generous), full recheck, export.

## State 18:35: version 2 complete, exported, committed (tag v2)
Added since v1: streak levels, encounters, corporations, news, contracts 2.0 with small print, Overtime Shift, the Founder, five black hole missions, ten systems with seventeen stations, bases as places, bars, sympathy discount, graphics levels.
Checks at this point: test.tscn OK, campaign 20/20 won, ui_nav clean, careers seeds 1-3 finished with 6/4/4 deaths and 325-400k earned.
Nobody has tested yet: a person playing, gamepad, mouse, Steam Deck, real-GPU frame rate (./bench.sh), sound and music by ear, reputation lines on the invoice.
Possible later: own scenery for the independent systems, fewer HUD draw calls, coins as MultiMesh, distinct colour for enemy homing missiles, preloading a mission's second return to a scene.

## Version 3 (2026-12-25, evening)
- Own scenery (2 scenes each), enemies and mini-boss for lost, nofix, queue, sunset, haven, beta: data/pools/<system>.json + terrain/<system>.gd, used by Contracts.make.
- Energy, kinetic, explosive and ion weapons; enemy shields and armour; magazines; five new guns (scatter, ion, twinwire, autocannon, side_stapler). See data/weapons/README.md.
- Every world throws its own projectiles; own look, trail and impact per player gun; brass casings; red enemy missiles; coins in one draw call; slimmer beams.
- Later ideas: own music and own rival per small system.
- Untested by a person: all of it. Watch: is the swap between gun types worth it, can bullets be read on every ground.

## Version 4 (2026-12-25, night)
Second main gun with swap, missile racks with lock (7 types, tubes refill, no ammunition: Maro's wish), 20 weapon modifications at gun levels 3/5/7, enemy shots with behaviours, mixed shot types per enemy and boss. Details in data/weapons/README.md.
Controls: Z / LB / B swap, V / RB missile, X / LT special, C / Y overtime.
Untested by a person: all of it, especially button layout on a pad and whether swapping feels worth it.
- Enemies from every side: core/flanks.gd turns about 20% of the small flying waves into side entries and 12% into attacks from behind (sides from the second mission, behind from the third), with warning arrows. Event keys `side`, `flank`.
- Balance after the new arsenal: Normal hp 1.34, dmg 1.32 (Hard 1.7/1.6, Easy 0.88/0.65); each lost story try -12% damage, -8% hp, up to 4. Six bot careers: 0-7 deaths, average 2.7, none stuck.

## Version 5: story and sound (no gameplay changes)
- Story scenes: `journey/tale.gd` (player), `art/tale_art.gd` (drawings, one function per picture), `data/tales/tales.json` (script). A scene with `bpm` follows the music's position: 4 bars per picture. Started by the title (new game, STORY, 45 s idle), `journey/results.gd` (`to_<region>`, `ending`).
- Plot: one unpaid bridge, eleven years ago; everybody was billed for it once a year; the one line that keeps the Ledger from balancing.
- `data/people/story_chats.json`: bar guests who follow the plot, conditions `done` / `not_done` (story mission ids).
- Music: intro, tale, ending and one track for each small system (`music` in data/systems, chosen by `Mission.tune()`). New sounds for missiles, lock, swap, magazines, flank warning.
- Controls: `menus/controls.gd` (Options > CONTROLS), `Pad.bind/apply/reset`, saved in settings.json (`keys`, `pads`, `pad`). Buttons are numbered by position; `Pad.LABELS` holds what is printed on Xbox, Steam Deck and 8BitDo/Switch pads. Tested with simulated presses only, no real pad yet.

## Version 6: readable (Maro's first play, 2026-12-25; no balance changes, on Maro's request)
- HUD: shield = the whole left edge, hull = the whole right edge (`Hud._draw_edges`), small copies under the ship after a hit, everything else moved inward by `Hud.EDGE`. The bottom right panel holds only energy, overtime and special.
- Sound: `Sfx.alert()` has its own bus and players, is never dropped and turns the rest down for a moment. Used for hull hit, shield down, shield full again, low hull.
- Tips: `menus/coach.gd` (Dolores, one tip at a time, marker on the thing she means, first 12 missions, `flags.tips`); radio lessons in `Mission.LESSONS`.
- Handbook: `menus/handbook.gd`, five pages, from the base menu and the pause menu; shots are drawn with the code of shot.gdshader.
- Intro with a third of the words; the other story scenes wait for a button.
- Maro said: very weak at the start (expected), "dont change balance yet". Known: a new pilot's first job board always has one job of danger 4.

## Version 7: things that break, more depth (Maro's idea after Raptor and Trine; no balance changes)
- `play/props.gd` (rules, table LAND per scene) and `models/props.gd` (27 models + rubble): buildings on the ground break under your shots. Shots fly on through them, no pay, no combo. Red tanks take their neighbours along, a dead boss and the bomb special flatten the area, ground units crush what is in their way. Scenery from `Terrain.scatter` breaks by itself if it is solid and of a sensible size; `set_meta("break", [radius, height, hp])` sets it by hand. Ledger blocks and single hand-built meshes do not break. Results show "Buildings you flattened".
- `play/layers.gd` (table SKY per scene): clouds between ships and ground, blurred shapes at the screen edges above everything, and a world below (sunken city under water, data blocks under the Ledger's floor, by ray in the shader). Off on GRAPHICS low.
- Checked: loop time close to v6, 10 to 27 more draw calls, win rate the same (12 flights of moon_5 and mars_5: 8 before, 7 after). Real GPU and Steam Deck frame rate not measured.

## Version 8: presentation (Maro picked all eight; no gameplay or balance changes)
- [x] 1 Boss entrance and break-up
- [x] 2 Music follows the fight
- [x] 3 Calmer dock on the first visits
- [x] 4 Weather and time of day
- [x] 5 The ship shows its damage and its guns
- [x] 6 Radio voices
- [x] 7 Photo of the wreckage on the invoice
- [x] 8 Intro rhythm
- [x] 9 Oversized comic POWs (Maro, 2026-12-25)
Waiting for hardware (Maro has a Deck and pads from about 2026-12-27): real pad, Deck frame rate, text size.

How it works:
- 1 `Mission._omen` (silhouette on a sheet, play/omen.gdshader), `Hud.present` (card), `Mission.wide` (camera, view only), play/shatter.gd (model cut into lumps, they flatten buildings).
- 2 fight tracks are three files that play in step: name, name_tune, name_heat (`SPLIT` in tools/gen_music.py, `Sfx.drive`, `Mission._music`). Volume of base + tune = the old track.
- 3 `page_dock._open_now`: one building per finished mission; dark ones still open. `flags.dock_lit`.
- 4 play/weather.gd `DAYS`: story missions take the first entry, contracts vary by id.
- 5 models/mounts.gd: guns by kind and shot colour, soot shader `wear`.
- 6 `Sfx.talk`: one syllable per vowel; table `VOICE`.
- 7 play/snap.gd: second camera, one frame; best burst of wrecks, a dying boss or your own crash.
- 8 `bars` and `cuts` in data/tales; the same bar numbers are in `intro()` of gen_music.py.
- 9 play/pow.gd: words lie under the ships and are drawn before enemy shots.

## Version 9: story pass, clean code, nothing unexplained (2026-12-25/26; no balance changes)
Feature list for Maro: docs/FEATURES.md. Structure: end of docs/CONTRACT.md.
- Maro did not understand the companies, what Enter paid for, or overtime: receipts (`Game.receipt`, ui/receipt.gd), gifts ask first (ui/corp_list.gd), `Mission.LESSONS` for overtime, special and combo.
- Next clean-ups if wanted: Enemy._move into movement classes, starmap split, Moon loading time (0.4-0.7 s per scene).
- Left alone because it changes difficulty: "swoop" enemies turn differently depending on their side.

## Version 10: after Maro's second play (2026-12-26)
- Money has no signs: red = you pay, green = you get. `UiBtn.price` (below 0 = pay), `Ui.cash()`. "ON SALE" is now "BUY NEW".
- (Until v0.46: lessons stopped the flight. See v0.47.) Text on the radio during a fight is flavour only: never put anything there that the player must read.
- Voices have their own bus, players and slider; everything else gets quieter while somebody speaks. They were 20 dB below the explosions before. `Sfx.BUSES`.
- Earth 2-5 have `foe` {hp, dmg, fire} in data/missions/earth.json: mission 2 was easier than mission 1. Everything else in the balance is untouched.

## Version 11 (2026-12-26)
- Missile launcher can fire by itself: outfitter > missiles > AUTOFIRE (`flags.auto_missile`, `Rack._worth_it`): waits for the lock, or for an enemy ahead.
- Shots are drawn slimmer (`Bullets._slim`, `_slim_foe`); hit areas are unchanged, and an enemy shot is never drawn smaller than what hurts.
- Crash on every exit fixed: core/caches.gd releases everything kept in static variables. Only release builds crashed, so test the exit with an export.

## Version 12 (2026-12-26)
- Every price has an icon: red coin with an arrow leaving it = pay, green coin with an arrow coming in = get (`Ui.cash_icon`).
- Modifications: OK on a gun with a free one opens the choice at once; it also opens when an upgrade reaches level 3, 5 or 7.
- `build.sh` waits for the running game to close and then replaces build/FinalInvoice.x86_64. That name is always the newest version.

## Version 13 (2026-12-26)
- Map: jump gates say "GATE TO ...", the title says "... SYSTEM", the station Lost Luggage is now Baggage Claim (id unchanged). Maro thought Earth and Lost & Found existed twice.
- The title screen shows the version: `config/version` in project.godot, raise it with every build.

## Balance note (2026-12-26)
Maro: "last mission super easy, the found weapon might be the reason, super enjoying tho" (Rush Hour, earth_3, with a found Punitive Ripple Effect level 3 and the fire rate mod).
Bot with the same ship (2 flights each): hits taken in earth_3 v9 5-8, v13 6-14, v13 with a Pulse Popper instead 27-28; earth_4 v13 16-19. Decision: the gun stays as it is, wait for feedback on earth_4 in v13.
tools/demo.gd can now fit found guns: front=ID:LEVEL:CLAUSE:MOD3:MOD5:MOD7.

## Version 14 (2026-12-26)
- Outfitter: tenth row YOUR STASH lists every stored part and the cargo; Enter fits a part (asks where if two slots are taken), alt sells it. Slots show a crate and a number when stored parts fit them.
- Radio voices are off by default (Maro: more annoying than fun). Options > VOICES turns them on.

## Version 15 (2026-12-26)
- Prices: no arrow icons any more (Maro did not like them). `Ui.price_tag`: solid red PAY or green GET, number, wallet coin; grey when too expensive. Same tag in shops, bar, encounters, market and the receipt (PAID / GOT).
- As in Borderlands, buying and selling are separate: the outfitter list ends with a SELL section (downgrade, sell the part), the market has a red BUY half and a green SELL half.
- After selling a fitted part the focus returns to its slot, so a second OK buys nothing.

## Version 16 (2026-12-26)
- Outfitter: another part than the fitted one is shown as two cards side by side (`parts/compare.gd`): fitted now / the other one, both firing, green arrow = better, red = worse. For stored and new parts.
- A stored main gun or sidekick: Right switches which slot it is compared with.

## Version 17 (2026-12-26): loot
- `core/rarity.gd`: part.rare 0..4 (white, green, blue, purple, orange). Blue +10%, purple +20%, orange +30% to damage, shield, recharge, power; scrap value 30..50%. Finds from older saves count as green and keep their numbers. Boss trophies are orange.
- `Pickups.drop(p, luck)`: the content of a briefcase is decided when it falls; its light has the colour of the rarity, blue and better make a sound (loot_good, loot_top).
- `play/elite.gd`, `data/elites`: named enemies with one of six traits, 3x health, always a briefcase. One or two per mission, none in earth_1, at most one in boss missions, none during a boss. They come back twice instead of leaving.
- `journey/loot.gd`: loot screen after the invoice (fit, sell, keep), with the cards of `parts/compare.gd`.
- Bot, same seeds: 49 of 57 elite briefcases caught; boss missions 15 of 24 won with elites, 18 of 24 without (measured before the limit of one).

## Version 18 (2026-12-26): legendary
- 11 legendary parts (data/weapons/legends.json, data/gear/legends.json, play/quirks.gd). Every orange find is one of them; the seventh briefcase without an orange one is orange for sure (flags.dry).
- Epic finds have a second bonus (part.clause2). `Arms.clauses(part)`, `Arms.key(part)`, `UiEcon.extras(part)`.
- Elites have names and last words from 80s and 90s action films, slightly audited.
- Fixed: market pressure below 0.02 was dropped, which could earn 2 credits out of nothing.

## Version 19 (2026-12-26): surprises and second forms
- `play/surprise.gd`: in about 70% of missions one of three: tax audit from all sides, payroll convoy (three vans), looter who steals pickups. Each pays a briefcase. `"surprise": "convoy"` in a mission forces one.
- `Boss._second_form()`: at half health up to two parts tear off and fight alone, the core gets the attack in "form2", drops one repair and one shield. Everything fires slower then, so the fight stays as hard as before: 17 of 24 bot wins, 18 of 24 before.
- `tools/test.sh`: all tests in three processes at once (about 20 s).

## Version 20 (2026-12-26): reasons to keep playing
- `core/bounties.gd`, `data/bounties`: three standing goals on the job board, counted in every job that is survived, paid with a part shown beforehand (rare or better, every fifth legendary). One swap a day. `Tally.feat(name)` counts things in flight.
- The Endless Shift: the boss of each shift drops a better briefcase, every fifth shift a legendary one; elites and surprises per shift; the record is shown while flying.
- New Game+: `Game.new_year()`, `Contracts.year_scale(def)`: health and damage follow the pilot's real strength, pay like at the Ledger, luck +0.2 per year. Demo: `year=1`.

## Version 21 (2026-12-26): paint and a simpler start
- `core/paint.gd`, `data/paints`, `models/paint.gdshader`: 12 paint jobs, one for all ships. Eight for sale, three found on elites (20% per won mission with an elite), one for the ending. Seven patterns.
- Shops open one at a time for new pilots: `UiCoach.open_now(place)`: jobs after 1 flight, exchange 2, ship dealer 3, bar 4. Tabs, buildings and Q/E follow the same rule.
- Idea 13 (balance pass) is open: it waits for feedback on missions 4 and 5.

## Version 22 (2026-12-26): review of features and code
- An independent review of v16..v21 found 15 points; all are fixed. The two that mattered: a boss could not die when its loose parts had been gone for 10 s (`Boss.loose` held freed enemies), and demolition jobs shared the event key "mark" with surprises (now "guest").
- Rule: whoever keeps an Enemy for longer than 10 s must ask `is_instance_valid` (`Mission.graves` frees it). Tests that depend on this must let a real frame pass.
- Rule: flight code does not write to the profile. `Tally.dry` carries the briefcase luck, `Game._luck()` books it.
- Bounty counts go through `Tally.feat()`. Goals were measured with 40 bot flights: razed 26 to 2592, ground 48 to 130, overtime 3 to 8 per mission.
- Not done: one shared table for "tier by region" (bounties, contracts, pickups and encounters each have their own).

## Version 23 (2026-12-26): cleanup, and asking for trouble
Cleanup (proved with `tools/same.sh`: 36 recorded flights identical to v22):
- An enemy is put together from parts: `play/moves.gd` (how it flies), `play/battery.gd` (how it shoots), `play/armour.gd` (shield and plates), `play/elite.gd`. A rival is no longer a kind of Boss but a pilot in one: `play/duelist.gd`.
- `core/region.gd`: one table for everything that scales with the place (pay, health, loot tier, fees). It replaces eleven tables in eight files.
- Out of `Contracts`: `core/score.gd` (writes the waves). Out of `Mission`: `play/cues.gd` (timeline), `play/spoils.gd` (what wrecks leave), `play/warmup.gd` (loading). The jobs page is split into blocks.
- `tools/check.sh`: does everything parse? Three seconds; run it before any flight.
New, each in a class of its own:
- Close calls: `play/graze.gd`. A bullet counts once, when it is past the ship. 0.7 overtime each; bots get 10 to 60 per mission and use overtime about as often as before.
- Own small print: `core/pact.gd`, `port/pact_sheet.gd`. Up to three riders on any normal or story job, from the third flight on. Sum of their pay = trouble: from 0 green, 0.6 blue, 1.1 purple, 1.8 orange every third time. A lost job keeps the small print.
- Goals: `core/goals.gd`, `data/goals`. Three per story mission, 30% of the fee each, once; all three = a blue part or better; all 60 = paint "Employee of the Month". Numbers taken from bot flights.
- Customs: `play/scan.gd`, `play/hud_scan.gd`, `core/customs.gd`. With contraband, 65% of the missions that can have a surprise get a patrol instead. Only 1.5 s of steady fire starts the fight; homing shots spare it (`Enemy.spared`). Demo: `contraband=6`.

## Version 24 (2026-12-26): strange ammunition, viruses, eleven odd guns
- `play/plague.gd`: everything a hit leaves on an enemy (burn, venom, volt, chill, virus spread / bug / turn, bits, lucky). Works for bullets, beams, lightning and blades. Bosses only burn and get poisoned.
- `data/mods`: nine modifications marked `odd`. `Arms.mods_for` offers the same three as before plus up to two odd ones, so nothing chosen earlier changes. Kinetic guns are offered energy rounds first, energy guns kinetic ones.
- `data/weapons/odd.json`: eleven ordinary guns (tiers 1 to 4, in shops and briefcases) with a rule each: soak, pop, return, strike, lucky, virus, chill, burn, pyramid. `odd` is the text on the card. Rules in `play/quirks.gd`.
- Balance: measured with tools/range.gd, index 0.8 to 1.2 like the ordinary guns (the banana gun is lower at high levels, it lays traps).
- `tools/same.sh` against v23: 36 of 36 the same without odd.json. With it, only flights that open a briefcase differ, because the loot pool is bigger.

## Version 25 (2026-12-26): test lab, flight log, "what now?"
- Test lab: `core/dev.gd` (state and rules), `lab/dev_sheet.gd` (menu), `play/dev_flight.gd` (switches and damage meter in flight). F12 or the button on the title. Its pilot lives in `save_90.json`; files 1 to 3 are only read. Loadout kits moved here from tools/demo.gd.
- `core/logbook.gd`: one line per finished flight in `user://flights.csv` (mission, result, time, hits, lowest hull, loadout). Lab flights are marked. For the balance pass. Nothing leaves the computer.
- `core/advice.gd`: up to four next steps for the pilot, compared with `Region.dps`. Port menu: WHAT SHOULD I DO NOW? Handbook page 1: HOW THIS GAME WORKS.
- Balance walk: `core/tuning.gd` (one strength per story war, moved by answers, step halves when the direction changes), `Dev.walk()` (typical pilot, no cheats), questions in `journey/results.gd`. `tools/tune.py` = report, `check` (bots before and after, 70 s), `keep` (into data/tuning for the next build).
- Measured with tools/career.gd (real purse, 6 to 8 careers): a pilot who shops well has 370 dps at the Earth boss, 710 at the Moon's, 1330 on Mars, 1865 at the end; `Region.dps` says 55, 140, 300, 600. The bot wins all 20 wars at the first try with no death. That is why the story feels easy. Not changed yet: the walk decides.
- Mission recipes and language models: `core/recipe.gd`, `core/muse.gd`, docs/RECIPES.md. Tried with a local Qwen 27B: 33 to 47 s per mission, corrects itself after the checker's answer.

## v30 (merged from branch port-menu, first built as v26)
- Port in four sections: `port/port.gd` (UiPort) is the only list of pages; pages are known by id. New: `page_paint`, `page_extras`, `page_news`; `page_jobs` serves "story" and "jobs". Dock: town, ship, keeper, next job, nothing else. Below a page is one thing: a tip or the keeper (`base._below()`).
- Module bay: `core/module.gd`, data/modules, `Player.can()`. Co-pilot: `core/crew.gd`, `play/copilot.gd`, data/crew. One choice each, no button, no levels. Keep it that way.
- `tools/extras.py`: bots with each of them, wars 40% stronger: 12 to 18 of 20 won, 15 with nothing. All small helps, differences are within the noise.
- `./build.sh NAME` builds next to the real one.

## Version 27 (2026-12-26): guns that look different, and a rock band
Version 26 is the new menu on the branch `port-menu`; it is not merged yet.
- `play/flair.gd`: muzzle flash, trail and impact for 20 families of guns. The family comes from the projectile picture, or from `fx` in the data. Ammunition (chill, burn, volt, venom, virus) changes the impact. Budget per step: 44 / 28 / 14 particles at high / medium / low graphics. Seven new particle shapes in play/fx.gdshader.
- `Fx.dice`: effects have their own random numbers. `tools/same.sh` proves that looks do not change a flight (36 of 36 the same before and after flair).
- Rule: no pink or orange in effects that fly about on their own; those colours belong to enemy shots.
- Music: five tracks with guitars (`<name>_rock`: earth, moon, mars, ledger, boss_mini) next to the old ones, chosen by `Band.styled`, setting `band` = mixed / synth / rock. tools/gen_music.py: voices solo, power, palm, organ, pick; `rockkit()`. The old tracks are untouched.
- tools/test.sh skipped the groups added since version 23; it runs all of them now (five processes). `tools/preview_shots.tscn -- DIR ids` shows chosen guns close up.
- Not heard by anybody yet: the rock tracks were only measured (loudness, balance of bass and treble, notes against chords).

## Version 28 (2026-12-26): guns that sound different
- 19 new shot sounds: 26 guns that borrowed the sound of an ordinary gun have one that fits them (popcorn pops, the banana slides, the helpdesk dials). 14 landing sounds (audio/land_*.wav), played by `Flair._land`: quiet, at most every 120 ms per kind, only for special families; plain guns keep the enemy's clank. `land` in the data picks another one (bowling ball: pins).
- Sounds only: no numbers changed.

## Version 29 (2026-12-26): wrecks, enemy voices, boss finale, far background
Looks and sounds only; 36 of 36 recorded flights are the same as in version 28.
- `play/wreckage.gd`: 13 kinds of wreck (metal, fuel, lava, ammo, paper, cloth, bit, gas, glass, spark, feather, coin, void), each with pieces and a sound (audio/die_*.wav). `"wreck"` in data/enemies; else the world decides (`HOME`), else metal. `Fx.explode(..., fire)`: less fire for things that do not burn.
- `Skins.voice`: enemy guns sound like their world (audio/eshot_<world>_small/_big); earth and rivals keep the plain ones. The laser warning is the same everywhere: it is learned.
- `play/finale.gd`: big bosses only. Music steps back (`Sfx.calm`), light flows in, time almost stops for 1.25 s, last blast with a power chord. Slow motion is real time only, the game seconds are unchanged. Mini-bosses: a small version without the pause.
- `play/far.gd`: convoys and battles between ground and clouds, own dice, off at low graphics, never pink or orange.
- `tools/show_shots.tscn -- DIR wrecks | boss=ID | far=REGION:SCENE | real=BOSS`: photographs or times these.

## v31 (Maro's playtest of v30, 2026-12-27)
- Bosses last longer (health of three chapter bosses, `boss` per war in data/tuning/story.json) and take 65% damage during overtime (`Boss.BRACED`). Only earth_5 got +20% pressure: with Maro's real ship (159 dps) the bot lost every Moon war at +20%, so Moon and later stay as they were.
- `play/stance.gd`: one button (B / R3) turns the rear gun forward or the sidekicks back.
- Balance walk: five answers, the boss asked separately, a note. Log columns boss and note. `tools/tune.py` prints the notes.
- Dolores: cards once per player (settings.cards), never during a boss, pause on a card = no more of them; OPTIONS: DOLORES explains / chats / silent. No port tips in the test lab.
- HUD: `HudPart.fit()`, OPTIONS: SIZE OF DISPLAY (large by default). Combo bonuses say what they do.
- `play.sh` starts the build with DRI_PRIME=1: the laptop gave the game the weak card. Medium graphics render at most 1080 lines, low 810; less smoke below high.
- Your shots have ten sound players of their own and are 8 dB louder: before, explosions took all places and shots were dropped.

## v32
- `build/FinalInvoice.x86_64` is `tools/launcher.sh`, the game is `build/game/FinalInvoice.x86_64` (to_deck.sh copies that one). SHOW FPS says "WEAK built-in card" or the model.

## v33
- A question box survives a change of the window (`UiScreen._rebuild`); before, going back to full screen threw it away and the answers were lost. No key gets past `UiAsk` to the page behind it.

## Windows (2026-12-27)
`./build_windows.sh` makes `build/windows/FinalInvoice.exe` (one file, not signed). The Windows export templates of Godot 4.8 are installed in ~/.local/share/godot/export_templates. Start-tested in Wine only.

## v34
- `menus/credits.gd`: CREDITS on the title. Licences of the fonts and of Godot travel with every build (`include_filter` in export_presets.cfg).

## v35
- New wording on the first credits page.

## v36 (first feedback from a friend)
- `fonts/InvoiceTitle.ttf`: Bangers with a foot under the 1 (1 and 7 looked the same), made by tools/gen_font.py.
- Sell key (R / Y) on the UPGRADES page, SELL section above BUY NEW, focus never falls from SELL onto something to buy. `Pad.MENU` is the one list of menu actions.

## v0.37 (from now on 0.x, before launch)
- Feedback: F1 / VIEW / tab at the right edge / pause and port menu (`menus/feedback.gd`), notes in user://feedback (`core/notebook.gd`), MY NOTES on the title (`menus/notes.gd`), collected with `tools/feedback.py [deck@...] [zip ...]`. `UiFeedback.ON = false` removes it for a release.

## v0.38
- Notes can go to a server: `core/courier.gd`, off until `server.json` exists (not in git, exported). The player is asked once, with address and contents (`Courier.terms()`); OPTIONS > SEND FEEDBACK. Contract and prompt for the server: docs/feedback-server-prompt.md. Test: tools/courier.sh with tools/fake_server.py.

## v0.39
- Recording of play: `core/recorder.gd`. Read with tools/sessions.py (--server, --story).

## v0.40
- Sending: deleted notes, notes and recordings wait each on their own, the least tried first; a delete counts only when our server confirms it. tools/feedback.py --server.

## v0.41
- One first screen (AGREE or QUIT) instead of two questions: `Courier.terms()`, `settings.agreed`; raise `Courier.TERMS` when more is sent. OPTIONS > MY REPORTS: read it again, delete, or delete and stop. Sessions are told apart by random numbers (session, install), no fingerprint of the computer.

## v0.42 (Maro's notes from the Deck, 2026-12-28)
- START opens a menu with FEEDBACK and OPTIONS on every screen (`UiScreen.menu()`); it no longer skips conversations.
- A mission asks before it starts and shows its small print (`base.sign_on()`); the results repeat it in large letters. Coming back to the dock, the focus stays at the building.
- Backspace deletes letters in every text box (`ui/ask.gd`); B goes one step back in the feedback box and writes nothing.
- One text at a time at the bottom of a flight: a hint waits for the radio. One big comic word at a time.
- Bounties say what to do (nothing) and what a swap costs.
- The first screen: joke first, then the facts. A joke must never replace a fact.
- `build_mac.sh`. Only finished builds read server.json: tests must never reach the real server.

## v0.43 (Maro's notes after 0.42)
- Loot screen: a part that fits two full slots asks "FIT IT WHERE?" (as the outfitter does).
- Side jobs match a strong pilot (`Contracts.match_scale`): enemy health and damage follow the real DPS, only upwards. Story missions are untouched. Checked with Maro's save: `tools/demo.gd save=FILE`.
- Hunts in small systems also use the mini-bosses of their region; never the same one twice in a row (`flags.last_mini`).

## v0.44
- Star map: a gate shows the system behind it; the jump happens when a station there is chosen.

## v0.45
- Arrival banner (`port/arrival.gd`): stays as long as its text needs (about 7 seconds), any button closes it and does nothing else.
- The workshop is three pages with one job each, Maro's idea after Borderlands: UPGRADES (level, modification, swap for an own part), BUY (the shelf), SELL (everything owned, with its price; asks "only the last level or all of it"). One script, `ui/page_outfitter.gd`, by page id. Trade-in is gone: sell first, then buy.

## v0.46 (Maro's notes from 0.45, 2026-12-29)
- Notes: every note is sent once the player agreed, old ones too (`Notebook.waiting()`, TERMS 2). The box for new words lies above MY NOTES.
- UPGRADES: an empty slot leads to BUY and is no longer called welded; a fitted part offers BUY A DIFFERENT ONE and SELL LEVEL n.
- Red brackets: a line at the bottom of the flight when a missile first takes aim (`hud.lock_hint`), not on the first card: Cold Call has no lock.
- Shot down with a gun upgrade in reach: Dolores says "I told you so" on the invoice (`UiCoach.gun_advice()`, `r.told`).
- FPS counter: bottom right outside of a flight. `PART=tour,feedback tools/ui_nav.sh` runs parts of the menu test.
- Open: EXTRAS should open as a surprise, with a reason in the story, and not announce when.

## v0.47 (Maro: a card that stops the flight breaks the mood)
- ORIENTATION, `play/school.gd`: seven lessons by doing (move, shoot, dodge, missile, steel, blue shield, overtime). Offered to every new pilot, again from the title. Own pilot (`School.mine`), the real one is put back; nothing is paid or saved. Pause: SKIP THE REST.
- Nothing stops a flight any more except the pause menu. `play/lessons.gd`: Dolores says it once on the radio, a button to press follows as a line at the bottom (the radio alone is easy to miss). Customs and elites first. ui/lesson.gd and Mission.hold() are gone.
- Elites: new line "ring", also for those who had read the old card.
- tools/sessions.py: seconds in each lesson of ORIENTATION (event "card", "orientation_...").

## v0.48
- Updater, `core/updater.gd` (design: docs/superpowers/specs/2026-12-29-updater-design.md): reads latest.json of the site, asks on the title screen, swaps its own file and restarts. TERMS 3 names it. Finished builds only. Test: `tools/updater.sh`.
- 0.47 and older cannot update themselves. Never rename the files or `latest.json` on the site without changing `Updater.read()`: every version out there depends on them.

## v0.49 (Maro, Deck with an 8BitDo pad: the first screen came back whatever was pressed)
- The right-hand button is "back" by position but says A on Nintendo and 8BitDo pads. Back closed the agreement, which then asked again. `UiModal.must`: back only shakes the box. A box that has to be answered must use it.
- The second in which a press does not count runs from the first showing, not from each new one (`UiFeedback.since`, `title._update(since)`).
- A virtual pad (/dev/uinput) reaches every running test: never run one beside tools/ui_nav.sh or tools/courier.sh.

## v0.50 (Maro after a run on the Deck: guns, above all Wax On, Write Off, far too strong on Earth)
- `core/challenge.gd`: the only place that compares a pilot with a mission. Story wars now answer a strong ship too (`Challenge.story`: exponents of "times stronger than a typical pilot", `Challenge.typical`. Guns raise health and fire rate; damage follows hull and shield, or good guns behind a thin shield are a death sentence); side jobs and New Game+ are as before, moved out of Contracts. The first war, the flying lesson and the balance walk never change. The briefing says so.
- A lost try halves it, two remove it. Without that, whole careers got stuck at ledger_4: better guns after a loss made the war harder again. Check changes with `tools/career.gd` (story=off to compare), several seeds, not only with one ship. Final rule: eight careers of eight finish, 5 to 14 lost flights each; without it (four careers) 2 to 5.
- Health and damage alone changed nothing in bot flights (few hits, the shield absorbs them): fire rate does. Tune with `tools/demo.gd save=FILE mission=ID story=HP,FIRE,DMG,TOUGH`, compare with `walk=1`.
- Finds: level 1 on Earth, up to 2 from the Moon, 3 at the Ledger (`Arms.best_level`). Legendary parts only where the tier is 3 or more (`Arms.legends_at`): never on Earth, half the briefcases on the Moon, all from Mars. The "seventh is orange" counter stands still where none can drop.
- The saws themselves are unchanged: on Mars they are strong, not silly. Their strength is the bullets thrown back, which the DPS number does not show.
- CONTROLS: SWAP A AND B (as in Tiny Racers), for pads with Nintendo letters. `Pad.swap_ab`: menus, flight, the player's own buttons and the prompts together. The swap waits until the press is over, or the same press would close the page.

## v0.51 (Maro: in Tiny Racers one sees the update, here it hides)
- `menus/update_bar.gd` (UiUpdateBar): a wide button above the files, fills up while the new version is fetched. Button and question moved out of the title screen.
- The question shows what is new: `notes` in latest.json, plain text, 500 letters at most. Without them the old joke. The site has to send them (homelab-iac, latest.json/route.ts: `notes: release.notes`).
- OPTIONS in four tabs: SOUND, PICTURE, CONTROLS, GAME (`UiOptions.TABS`). Left and right or the shoulder buttons; opens where it was left.
- Every gamepad keeps its own buttons, swap and letters (`core/pad_book.gd`, by GUID and name; what 0.50 saved for all is where a pad starts). Each pad has its own events in the input map, so two may be used in turn.
- PICTURE: GRAPHICS CARD on Linux with more than one (`core/gpu.gd`, `menus/gpu_box.gd`): written to user://gpu, read by tools/launcher.sh, then the game starts again. Not during a mission. Not on Windows: there it is Settings, System, Display, Graphics.

## v0.52 (Maro on the Deck: menus jump)
- One push of the stick was several steps in a menu: it sends many events, several per frame, and `is_action_just_pressed` is true for all of them. `core/menu_stick.gd` turns the stick into single presses of ui_left/right/up/down (out at 0.55, back at 0.35, only the stronger direction). The stick is no longer in the ui_ actions. Flying is untouched. Test: `PART=chapters,stick tools/ui_nav.sh`, with movements as a real pad sends them; the old tests pressed only the d-pad.

## v0.53
- A fetched update is installed when the game is quit (`Updater._exit_tree`); the next start is the new one. "LATER" is now "WHEN I QUIT". If it did not work, or Steam ended the game the hard way, RESTART TO UPDATE is there again at the next start. Tiny Racers gets the same.
- Pad defaults with a logic (Maro got lost): shoulders change guns (left: main gun, right: side and rear guns), B is the missile, the click on the right stick is free. Buttons somebody has set stay.
- `menus/pad_map.gd` PadMap: a picture of the pad with an icon on each button. In flight beside the ship panel (`play/hud_pad.gd`, dark: not yet, blinking: overtime is full), OPTIONS, GAME switches it off. Large in the pause menu.

## Release files
- `tools/package.sh` makes `build/release/final-invoice-<version>-{windows.exe,linux.AppImage,mac.zip}` and SHA256SUMS for sikoramarek.com. No screen, no questions; needs server.json, Godot's export templates and mksquashfs. Nothing in build/release changes if a step fails.
- Linux is one AppImage (`tools/appimage.sh`): the official starter, pinned by checksum, in front of a compressed image. `tools/launcher.sh` is its AppRun. A browser saves it without the right to run: players have to allow that once (Properties, or chmod +x).
- `build.sh` waits only for the very file it wants to replace, not for any running copy of the game.

## v0.54 Every upgrade can be seen (Maro's wish)
- `play/growth.gd` Growth: the level goes to the picture only, never to the rules (`Arms.stats` puts it in `look`; tools/same.sh must stay "same").
- Shots, one thing per upgrade in `play/shot.gdshader` grown(): glow, rim, side sparks, tail, two moons, gold crown. Waves and blades are large, so marked() stays inside their shape. Flames burn whiter. Specials send one ring more per upgrade.
- Ship: `models/mounts.gd` _trim (bands, fins, lamp, side barrels, gold muzzle), rows of lamps for missiles, specials and side pods.

## v0.55 (the shop, Maro's picks from eleven drawn ideas)
- Two pages instead of three: WORKSHOP (`port/page_workshop.gd`: levels, modifications, your parts, the shelf) and SELL (`port/page_sell.gd`). Shared: `parts/part_view.gd` (the part in action, numbers, energy), `parts/slots.gd`.
- From Tyrian: trying on. `port/level_bar.gd`: left and right try a level, the price and what stays in the purse are shown, OK makes the deal (`Game.set_level`).
- Refunds (`core/refund.gd`): everything back until takeoff (a job or a flight to another port), 70% afterwards (Maro: full refunds upset trading and planning). A part remembers the level it flew with (`flown`). Finds keep their scrap value. Parts from older files have no `flown` yet, so they can be given back in full once more.
- No automatic trade-in: the old part goes to the stash and the keeper says what SELL gives for it.
- From 7 Days to Die: modifications are places on the gun: LOCKED (level needed), EMPTY (free choice), ALWAYS ON. Not to be confused with combo bonuses, which last only as long as the combo; both texts say so.
- From Privateer: `parts/mount_ask.gd` asks "where does it go?" on a picture of the ship, when a part fits two places.
- From Borderlands: mark junk, sell it all in one go, buy back until takeoff (`Game.sell_parts`, `buy_back`, `mark_junk`).
- From Raptor: every keeper has opinions (`data/keepers`, `core/keeper.gd`): look, buy, sell, dear. A keeper never talks over a tip of Dolores.
- To try: SHORT SHELF in the test lab (`core/shelf.gd`), six things a slot, others every day. Off by default. Undecided.
- Left out: offer of the day, best-upgrade button.

## v0.56 (Maro: the bar should glow when the shield is gone)
- There was an alarm, but only a thin frame, and only while the shield stood at exactly 0 (one to two and a half seconds after a hit). Now it lasts until a quarter is back (`Hud.SAFE`): the whole bar pulses and the left edge of the screen glows red. Low hull: the bar pulses, the red frame around the picture is as before. Pictures: `tools/show_shots.tscn -- DIR edges`.
- EXTRAS and the handbook no longer say what unlocks the module bay and the co-pilot.

## v0.57 (Maro on the workshop of 0.55: too crowded on the left; flights too fast)
- Slots in systems, one group at a time: WEAPONS, DEFENSE, STASH (`UiSlots.SYSTEMS`, `port/system_bar.gd`; sell key or left and right on the bar). A new system is one line in the table.
- The part in action is in the middle, the choices on the right.
- The level bar stops at the highest level the purse can pay for (`UiLevelBar.reach`) and says what is missing for the next one.
- Flights are a journey now (Maro: "looked like 1 second"): the ship waits for the page turn, legs take 0.7 to 1.1 s, the gate 2.8 s, a short stop on arrival. A press hurries 3 times, not 8 to 12, and not in the first 0.7 s: a double press used to skip nearly everything.

## v0.58 (Maro: the update should say what every skipped version brought)
- latest.json has `history` (the last 20 releases, homelab-iac `historyOf`); `Updater.gains` takes what is newer than the player's own, `notes` alone still works. Older games ignore the new field.
- `UiModal`: a text too long for the screen scrolls, left and right on any button or the wheel. Pictures: `HISTORY=file tools/ui_shots.sh DIR update`.
- Feedback from the Deck (0.56): the cards with the fine print lay over the ship while the first enemies shot, and the picture of the pad over the hint. The cards stand in the left column now (`Duty._card`), the hint ends before the pad (`Hud._hint`). Pictures: `tools/show_shots.tscn -- DIR card=union,fumes`.

## After v0.58 (architecture review: one place for hits, one for the fee)
- `Guns.deal`: bullets, lightning, beams, blades and the stream of Who You Gonna Bill? used to repeat fire, frost, viruses and Kickback by hand, and had drifted. Now Kickback works on blades and the stream, frost on the stream, everything on beams bent by a gravity well (which also have their damage class there now). The stream's two jumps carry effects too. Overtime and streaks count for frost and Kickback on beams.
- Hired enemies (Career Change) are left alone by every weapon, not only by bullets (`Enemy.solid`).
- `Contracts.quote`: dock, briefing, bar and encounters left out difficulty, New Game+ or small print. The invoice itself pays what it always did.
- `core/settlement.gd`: what was `Game.finish_mission` and its helpers, with the report of a flight written down once. A crash empties the hold after customs, not before: who shot the cutter or was caught, and then died, used to get away without the bad name or the fine. Test: `smuggler`.
- `ui/sheet.gd` (UiSheet): one base for everything on top of a page. A stack, not a state machine: the tree is the stack. When the window changes its shape, whatever is open is laid out anew with its tab, page, text and focus (Maro: rebuild, but remember); before, most of it vanished. Also in the pause menu of a flight.
- `Bullets.near` and `remove`: six places had their own loop that took enemy shots away and wrote the list back. When the client of an escort died, that brought back shots that had just been cleared (only to look at: they could not hurt any more). A bubble of the bubble gun now grows after it has swallowed, not in between. With 400 shots on the screen a step with that gun takes 1.5 ms instead of 3.4 (desktop); the others are as fast as before.
- `core/cargo.gd`: what was paid for the goods was kept by the market page, which did not hear of crashes, customs and gifts: free crates found after a crash were "Paid 40 each". Free ones count in the average now (four at 40 and four found: 20 each). An auction bid in an encounter is not counted as paid. Remembered prices are written in one place (`Trade.note`), not three. Only labels change; no money does.
- To playtest (balance): is Who You Gonna Bill? too strong now that its jumps carry fire, frost and Kickback? Without modifications it measures 1.6 to 2.0 in tools/range.gd (1.0 = fair). If so: effects on the first target only (`Quirks.leash`).
- `Enemy.lay_off`: hired enemies are left alone by every weapon now, so many flew away before their six seconds were over and were not paid (bot on Mars: 60% of the wrecks instead of 95% with Who You Gonna Bill?, 68% instead of 88% with Red Tape Cutter; Headhunter had it before). Whoever leaves while hired, or is out of the picture when the contract ends, is a wreck like any other. Test: `hired`.
- The test lab is a screen of its own (`lab/lab.gd`): it used to open on top of a port, with the banner of a landing behind it that took the first press. Flights chosen in the lab end there (`def.lab`), VISIT THE PORT is a choice, and that port says TEST LAB in its header. Test: `PART=laboratory tools/ui_nav.sh`.
- Flights over several systems (Maro: "shows couple times flying animation"): only the last jump is shown in full, a system on the way is passed from gate to gate in about two seconds (`UiJump.BRIEF`). Every jump is still a day with its own risk. Test: `PART=trip tools/ui_nav.sh`.
- The tunnel says what is going on (Maro): LEAVING, PASSING THROUGH or ARRIVING AT with the name, and the whole way below with the ship on it (`UiJump.make(parent, way, i)`). Pictures: `tools/ui_shots.sh DIR jump`.
- The test lab, second try (Maro: "choose what and where, it stays highlighted, and I hit play"): left the setup (PILOT, SHIP, MISSION, RULES) and FLY, right the choices of one page; what is chosen stays lit (`UiBtn.on`). `Dev.setup` and the switches are kept in `user://lab.json`, the pilot in his own file. A test is a `Dev.trial`: `Game.save` writes nothing, and the lab loads the pilot again afterwards, so every flight starts the same. A job keeps its number (`sd`) until ANOTHER. The balance walk borrows its pilots and switches. THE PORT is a career of its own: what is bought or flown there stays. `lab/dev_sheet.gd` is only the pause menu now. Tests: `lab`, `PART=laboratory tools/ui_nav.sh`; pictures: `tools/ui_shots.sh DIR lab`.
- Shopkeepers were nearly silent (Maro): for the first 12 flights the tips of Dolores kept them from saying anything about the shelf, afterwards they spoke at most every 7 seconds, and upgrades got a word only 2 times in 5. Now: a tip has 6 seconds for itself, then the keeper talks (and the tip comes back), at most every 4 seconds, also about levels one tries, and about every upgrade; with a sound and a small jump of the face, and everything once before a line comes again. 340 lines now instead of 136 (look 7, buy 5, sell 4, dear 4 for each keeper). Tests: `keepers`, `PART=keeper tools/ui_nav.sh`.
- Choosing guns in the lab without knowing their names (Maro): a slot opens a page of its own (`lab/lab_parts.gd`): parts in groups by damage, found ones and legends last, each with one number and a few plain words (`parts/gist.gd`, worked out from the data; odd guns and legends say their rule), and the one in focus fires next to the one on the ship. Left and right change the level. SHIP also has READY-MADE SETS and SURPRISE ME (`core/lab_sets.gd`) and one level for all parts.
- The switches of the lab are written down once, in the table of `core/lab_rules.gd`; the lab, the pause menu, the flight, the balance walk and the file read it. Before, a new one had to be added in seven places. Tests: `lab`, `PART=laboratory tools/ui_nav.sh`.
- Ten user stories played in the lab with real keys (Maro: "I feel lost of what is chosen and if that is balanced"). Out of it: a verdict above FLY (`core/lab_fit.gd`: guns, shield and hull against the typical pilot of that war), MAKE IT FAIR, the names of the guns on the left, a stage (EARTH, MOON, MARS, LEDGER) on every part, a question before another pilot takes away a ship put together by hand, pilots who come with what their first war takes, jobs in the region of the pilot (they were always on Earth). Still open from the stories: comparing two flights, keeping a part that was swapped in flight, marking the next war of a copied file, stopping a test without the invoice of a crash, modifications in the lab, fewer presses.
- Better guns could make a war harder (`Challenge`): enemies answered strong guns with more and harder shots whatever the shield was. The Moon pilot of the lab won the train war 8 of 8 times (bot), with his guns at level 7 0 of 8. Now the pressure grows only as far as hull and shield carry it (`Challenge.BODY`, what typical pilots have; the old measure said 210 on the Moon, it is 549): 7 of 8. With the thinnest shield 4 of 8 instead of 0, on Mars 7 instead of 1; the best shield and all legends stay as they were. Side jobs still use the old measure (`Region.tough`).
- Balance has a plan of its own now: docs/BALANCE.md. First two steps built: flights of the lab are written down (`play/black_box.gd`, `tools/flights.py`; enemy shots know who fired them, `Bullets.B.by`), and strong guns no longer make enemies shoot more often (`Challenge` has no `fire` any more).
- Session 1 of the balance: stronger wars on the Moon and Mars (`Tuning.PUSH`), ENEMY SHOTS in the lab, and what was measured: docs/BALANCE.md.
- The pause menu and the options say which war it is and on which difficulty (`Game.level_name`; Maro flew three wars on SENIOR PARTNER without knowing). The questions after a flight are numbered, name the difficulty, and ask about a boss only if one arrived (`Tally.met`).

## New voices (2026-12-30)
- Replaces the vowel mumble (`vox_*`, Maro: irritating). One sound per line, then silence: `Sfx.talk` -> `voice_for` -> audio/voices.
- OPTIONS > VOICE STYLE (`voice_style`): `wild` = overacted nonsense (`<id>_w0..w9`), `calm` = the first version, approved by Maro (`<id>_0.._5`), `robots` = everybody reads their real lines (`line_<md5 of the text>`). Only the money words of the nonsense are clear. Machines (`Sfx.MACHINES`) read their lines in every style.
- `tools/gen_voices.py`: how everybody acts is the table `ACT` (pitch swing, throat, wobble, growl, ending). After a new or changed line: `tools/gen_voices.py lines`; the test group `voices` complains about missing ones in missions. Do not regenerate `calm`: Piper never reads the same way twice.
- VOICES (the volume) is 0.7 for new players since v0.61, the style stays `calm`; saved settings keep their own value. Planned: recordings by Maro and friends (Tududi 251) under the same file names; after that do not run the generator for those people.

## v0.59 (released 2026-12-30): balance and voices
- Everything since v0.58: the sections above, docs/BALANCE.md (sessions 1 and 2) and "New voices".

## v0.60 (released 2026-12-31): one language, honest numbers
- GLOSSARY.md has the words for code, data and docs; the code follows it. Saves have a new format (`core/migrate.gd`): a file of 0.59 is converted when it is opened, and a copy of the old one stays beside it (`.v1.json`).
- Rules have one home each: `Flight`, `Pilot`, `Threat`, `Loadout`, `Takeoff`, `Rookie`, `Catalogue`, `Tape` (docs/CONTRACT.md).
- Enemies in jobs answer the sidekick boost: docs/agents/pilot-strength.md says what to look at when playing.
- Tested, but not seen on a screen before the release: workshop, sell page, hangar, star map, part list of the lab.

## v0.61 (released 2026-12-31): the market is out
- No trading market (issue #1): cargo is paid out on landing, smuggling is a side job, deliveries pay by the size of the hold, a newsstand in the port. Details: docs/balance/README.md, "Decided". e728824 is the last commit with the market.
- Petty Cash does 25% more damage at every level, after Maro's flights on Earth 3.
- New players hear VOICES (70%, calm).

## v0.62 (2027-01-01): the test list
- `core/checklist.gd`, `data/tests`, page "tests" of `lab/lab.gd`, `lab/verdict.gd`: what Maro should fly for the balance, set up and asked about by the game itself. Design and plan: docs/superpowers. Only with the lab's key, TEST LIST in the lab (MORE), or `./play.sh test`. All of it works with a pad and without typing.
- Bots fly the list with `tools/demo.tscn -- test=all`. Pictures: `tools/ui_shots.sh DIR tests`. Tests: `checklist`, `PART=checklist tools/ui_nav.sh`.
- Company gifts are gone. `ui/` is split by what it is for: docs/CONTRACT.md.

## v0.63: tests from the server, old or new numbers
- The lab fetches its test list (core/courier.gd, lane "tests"; only with the lab's key), looks at all of it (core/list_check.gd) and uses it between two tests. Sent with `tools/tests.py`. The server: homelab-iac, apps/invoice, /api/v1/tests.
- `core/trials.gd`: other numbers for one flight, switched only by `Game.goto`. Blind comparisons, lab/verdict.gd. Design and plans: docs/superpowers.
- Tests: `trials`, `lists`, `compare`, `tools/courier.sh`, `PART=checklist tools/ui_nav.sh`.

## v0.64: plain questions
- Maro did not understand the questions of the test list, and died before the boss that was asked about. Every test has one plain question now, then SHOULD I CHANGE ...? (`about`). A flight can start just before the boss (`late`), again too; then only the boss is rated. core/list_check.gd refuses to compare a boss without it.
- Tests: `checklist`, `lists`, `PART=checklist tools/ui_nav.sh` (from_boss).
