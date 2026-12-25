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
