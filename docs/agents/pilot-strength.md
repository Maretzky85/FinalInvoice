# Pilot strength: what moved, and a known discrepancy

Written 2026-12-31. Status: **open, waiting for a balance decision by the maintainer.** Do not "fix" it in passing: it changes how hard flights are.

## What was changed

Everything that measures the pilot moved to `core/pilot.gd`. Behaviour did not change: 36 seeded flights (`tools/same.sh`) were the same before and after.

| Before | Now | Meaning |
|---|---|---|
| `Jobs.strength()` | `Pilot.strength()` | what the pilot can do: `{dps, tough}` |
| `Jobs.tough(ship, shield)` | `Pilot.tough(ship, shield)` | how much a ship with that shield can take |
| `Game.power()` | `Pilot.power()` | what the gear is worth, 0 to 1 |

The old names are gone. Tests: group `pilot` in `tools/test.gd`.

Just before that, the rules for each kind of flight moved to `core/flight.gd` (commits `5e325fd` and `31e485a`).

## The discrepancy

Damage per second of a loadout is worked out in two places, and they disagree:

| | `Pilot.strength()` in `core/pilot.gd` | `UiEcon.budget()` in `ui/econ.gd` |
|---|---|---|
| Used for | enemy strength, advice, the lab, logs | the numbers the player sees |
| Rear gun | counts 40% | counts in full |
| `drone_boost` (sidekicks fire 40% faster) | **ignored** | included |

- **Rear gun:** probably deliberate, because a rear gun rarely hits what is in front. This is inferred; no comment or commit says so.
- **`drone_boost`:** probably an oversight. The boost is real in flight (`play/guns.gd`, `pl.can("drone_boost")`), so the pilot shoots harder than `Pilot.strength()` says, and enemies are not scaled up for it.

A pilot has `drone_boost` from the ship The Committee (its talent) or from the module "Motivational Poster" (15,000 credits, fits any ship).

## How much it matters

Measured with the test pilots of `Dev.career(n)`, with the module fitted. "Missing" is what `Pilot.strength().dps` leaves out:

| Pilot | Ship | `Pilot.strength().dps` | Missing |
|---|---|---|---|
| 1 | sparrow | 106 | 13 (13%) |
| 2 | pickpocket | 178 | 23 (13%) |
| 3 | mule | 326 | 52 (16%) |
| 4 | stiletto | 718 | 149 (21%) |

The Committee was not measured. It has no front gun, so nearly all its damage comes from sidekicks and the gap should be close to 40%.

## If it is to be fixed

In the loop of `Pilot.strength()`, multiply `left` and `right` by 1.4 when `Module.has("drone_boost", ship)`, as `UiEcon.budget()` does. The factor 1.4 would then stand in three GDScript files (and in `tools/balance.py`), so give it one home.

What will change for pilots with the boost, and only for them:

- Tougher enemies wherever strength is compared: `core/challenge.gd`, `core/rifts.gd`, `core/recipe.gd`, the Founder in `core/jobs.gd`, and The Endless Shift (`play/jobs/endless_job.gd`).
- A co-pilot who hits harder (`play/copilot.gd` takes a share of the pilot's dps).
- Advice (`core/advice.gd`), the lab's fair ships (`core/lab_fit.gd`, `core/dev.gd`) and the dps written to logs. Older log entries are then not comparable for these pilots.

Check with `tools/test.sh` and `tools/same.sh`: flights without the boost must stay the same. Add a case to the `pilot` test group. Read `docs/BALANCE.md` first.

Do not simply replace one function with the other: `UiEcon.budget()` counts the rear gun in full, so every pilot with a rear gun would meet stronger enemies.

`tools/career.gd` has a third formula of its own (`dps()`, rear gun at 50%, second main gun at 35%). It steers the simulated pilot's shopping. It was not examined further.
