# Pilot strength: what moved, what was fixed, and what to check

Written 2026-12-31.

## TO CHECK LATER

Status: **fixed in code, not yet flown by a person.** Enemies now scale up for pilots with the sidekick boost (`drone_boost`). Nobody has judged whether that feels right.

- [ ] Fly **The Committee** (its own talent is the boost) in a Ledger job of three skulls and in a Ledger story mission. Fair, or too hard?
- [ ] Fit the module **Motivational Poster** (15,000 credits) and fly a Ledger job of three skulls with it and without it. **Is the module still worth buying?** This is the main doubt, see the numbers below.
- [ ] Fly The Endless Shift with the boost. It takes its strength from the pilot too, and was not measured.
- [ ] Write the verdict in `docs/BALANCE.md`, then delete this section.

If it is too hard: in `Pilot.strength()` (`core/pilot.gd`) divide the dps of `left` and `right` by the boost, wholly or in part; divided by `Module.DRONE_BOOST` it is the old behaviour. The menus keep showing the full number. Leave `Module.DRONE_BOOST` alone, because it also sets how fast the sidekicks really fire.

## What was wrong

Sidekicks fire 40% faster with `drone_boost`. The guns and the numbers in the workshop counted that, `Pilot.strength()` did not. Enemies are matched to `Pilot.strength()`, so they were too weak for these pilots.

Now all three use `Module.DRONE_BOOST` (`core/module.gd`). `tools/balance.py` still has its own 1.4.

One difference between `Pilot.strength()` and `Pilot.budget()` (formerly `UiEcon.budget()`) is left on purpose: the rear gun counts 40% in the first and in full in the second, probably because it rarely hits what is in front (inferred, nobody wrote it down). So do not replace one function with the other.

## What it does

Pilots without the boost: no change, 36 seeded flights (`tools/same.sh`) are the same.

Enemies with the boost, before and after, for the test pilots of `Dev.career(n)`. Job: patrol, three skulls, newest region.

| Pilot | dps counted | Job: enemy health | Job: enemy damage |
|---|---|---|---|
| 1, module | 106 to 119 | x1.08 to x1.20 | x1.11 to x1.29 |
| 2, module | 178 to 201 | x1.00 to x1.07 | x1.00 to x1.10 |
| 3, module | 326 to 379 | x1.08 to x1.23 | x1.11 to x1.34 |
| 4, module | 718 to 868 | x1.18 to x1.39 | x1.25 to x1.59 |
| 5, module | 1688 to 1999 | x2.54 to x2.95 | x3.50 to x3.84 |
| 4, The Committee | 373 to 501 | x1.00, same | x1.00, same |
| 5, The Committee | 1113 to 1411 | x1.74 to x2.16 | x2.17 to x2.91 |

The last story mission of each region changes only for pilot 5: health x1.23 to x1.41 with the module, x1.00 to x1.06 in The Committee.

The doubt about the module: pilot 4 gets 21% more damage from it, and in jobs meets enemies with 18% more health that hit 27% harder. Every better gun is answered this way in jobs (`Challenge.JOB`), but this is a bought upgrade that may now do little there.

Bot flights (`tools/demo.gd`, seed 11, `lag=0.35`), won before and after:

| Flights | Before | After |
|---|---|---|
| 5 Mars jobs, kit 3, module | 5 | 5, the same flights |
| 5 Ledger jobs, kit 4, module | 2 | 1 |
| 5 Ledger jobs, kit 4, The Committee | 2 | 2, the same flights |
| 5 Ledger story missions, kit 5, The Committee | 5 | 4 |

These are few flights by a bot: they show the direction, not the size.

## What moved the same day

Everything that measures the pilot is in `core/pilot.gd`. The old names are gone.

| Before | Now | Meaning |
|---|---|---|
| `Jobs.strength()` | `Pilot.strength()` | what the pilot can do: `{dps, tough}` |
| `Jobs.tough(ship, shield)` | `Pilot.tough(ship, shield)` | how much a ship with that shield can take |
| `Game.power()` | `Pilot.power()` | what the gear is worth, 0 to 1 |

Tests: group `pilot` in `tools/test.gd`. The rules for each kind of flight moved to `core/flight.gd` just before (commits `5e325fd` and `31e485a`).

Also changed by the fix, for boosted pilots only: rifts, own recipes, the Founder, advice, the lab's verdict on a ship, the co-pilot who shoots a share of the pilot's dps, and the dps in logs. Older log entries of these pilots are not comparable.

`tools/career.gd` has its own `dps()` for the simulated pilot's shopping. It ignores the boost and was left alone.
