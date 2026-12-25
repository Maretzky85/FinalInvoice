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
- Later ideas: a second main gun with a swap button (energy/kinetic in flight), own music and own rival per small system.
- Untested by a person: all of it. Watch: is the swap between gun types worth it, can bullets be read on every ground.
