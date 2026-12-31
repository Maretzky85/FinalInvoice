# Balance: what it means here, and how it is found

Decided with Maro on 2026-12-30, in a grilling of three rounds. Since 2026-12-31 the same loop covers the whole game, area by area: `docs/balance/README.md`.

## What "balanced" means
- Measured on FREELANCER (normal), with Maro as the player it has to fit. UNPAID INTERN is for beginners, SENIOR PARTNER for those who find that slow. Which of them Maro is, three flights will tell (Earth, Moon, Mars, MAKE IT FAIR).
- Lost flights, first try, sensible ship: Earth almost none, Moon and Mars 1 of 4, Ledger 1 of 3. Never more than 3 in a row.
- A great ship may crush a few wars. Enemies catch up only when it would get boring.
- Guns: shop guns of one stage about equal, each good at something else. Found ones up to 25% better, legends up to 50%. None useless.
- **No bullet hell** (neither Tyrian nor Raptor felt like one). Enemy shots on the screen in busy moments (the busiest tenth of a flight): Earth 20, Moon 25, Mars 30, Ledger 35. Bosses more for a few seconds. A quarter more only with BULLET HELL (OPTIONS, GAME), which the player may switch on at any difficulty.
- Strong guns never bring more shots, only tougher targets.
- Late wars get hard through tougher and smarter enemies, ones to kill first, attacks from the sides and from behind, targets on the ground, and few heavy shots one can see coming.

## Who decides
Bots find what is broken. Maro flies and says whether it is fun. Nothing about other players is needed for that.

## The loop
1. Bots fly all wars; the three worst go to Maro.
2. Maro flies them in the test lab and answers: too easy, right, too hard; fun or not. The flight is written down (`play/black_box.gd`), read it with `tools/flights.py --story`.
3. The bot is set to fly like Maro: reaction time and dodging, until it is hit about as often, in the same places.
4. Changes in small steps, steered like a PID controller: how far off, for how long, and is it getting closer. With hysteresis: a war inside its band is left alone, and one that has left it has to come back to the middle, not to the edge.
5. A stage is done when the bot that flies like Maro loses as often as above, every war keeps its limit of shots, and Maro has flown each war once and said "right" and "fun". Then a test locks it.

One session: one stage, about 30 minutes of Maro's time. Order: recorder, no more shots for strong guns, Maro's three flights, the bot, then the stages, the Ledger first. Side jobs, prices and guns against each other come after the wars, the same way.

## Later: a session on guns (Maro, 2026-12-30)
After the wars have their baselines. "Overpowered guns swiping all enemies across the whole level" (the Moon, Wave and Scatter at level 6).
Look at a usual playthrough of Tyrian and of Raptor first: what a pilot flies at which point. Maro remembers: homing came only after a while and was never the best one could get; Raptor had several systems next to the main gun, some automatic, some to switch between.
To decide then: when homing may appear and what it costs, how wide a gun of each stage may reach, what is automatic and what is switched.

## Later: a game that adapts to the pilot (Maro, 2026-12-30)
Enemies get stronger or weaker by how well the pilot has been doing. After the baselines: it needs a normal to move around. Half of it exists (a lost try makes the war easier, `Game.mercy`).

## To check: the sidekick boost (2026-12-31)
Enemies now scale up for pilots with `drone_boost` (The Committee, or the module Motivational Poster). Measured with bots only, nobody has flown it. What to fly and the numbers: `docs/agents/pilot-strength.md`.

## Where the flights go
`user://lab_flights`, always. If the computer has `user://lab_key.json` and recording was agreed to, also to the server, through a door of its own (`/api/v1/lab`). That key is in no build. Players' flights are never in there.

## Measured
Shots on the screen, typical ship, normal, bot, three flights each (2026-12-30, before any change): usual / busy / worst

| | 1 | 2 | 3 | 4 | 5 |
|---|---|---|---|---|---|
| Earth | 0/11/33 | 5/20/31 | 7/21/46 | 7/21/40 | 5/29/50 |
| Moon | 4/16/48 | 5/15/33 | 4/25/59 | 3/25/66 | 5/25/57 |
| Mars | 6/30/77 | 3/26/52 | 6/20/43 | 6/45/83 | 7/35/77 |
| Ledger | 8/38/88 | 8/35/84 | 11/46/83 | 18/60/100 | 16/52/111 |

Over the limit: Earth 3, 4, 5; Mars 4, 5; all of the Ledger.

A ship far too strong for the war, busy moments, before and after strong guns stopped bringing more shots: moon_2 36 to 18, moon_4 62 to 24, mars_4 63 to 37, ledger_2 59 to 44, ledger_4 84 to 65.

### Session 1, 2026-12-30: Maro on FREELANCER, MAKE IT FAIR
Earth 4, Moon 1, Moon 2, Mars 2: all won, hull never below 74%, "far too easy" four times, fun 3, 2, 2, 3. 15, 29, 22 and 38 hits, 84 to 98% of the enemies shot. Shots in busy moments 20, 23, 18, 31: about right.
The bot is hit about as often on Earth and the Moon with a reaction time of 0.6 s (`tools/demo.gd walk=1 lag=0.6`); on Mars Maro is hit more. Used from here on instead of 0.35. `walk=1` always flies on FREELANCER.

**Maro was right, the ship was overpowered.** The "typical pilot" of MAKE IT FAIR came from the ready-made ships of the lab. In careers pilots reach the Moon in the Sparrow with a shield of 80; the lab gave them a Pickpocket with 250. Now ship and shield come from careers (`Challenge.FLOWN`), and enemies measure the pilot against the same table. The verdict also says when a shield is far too good.

First step: `Tuning.PUSH`, health and damage of the story wars: Earth +15%, Moon +35%, Mars +50%. Not on UNPAID INTERN, not in New Game+, not the Ledger (not flown yet), not Earth 1, 2 and 5 (`Tuning.GENTLE`: those are at their edge already), and Mars 1, the hardest of its region, has a `foe` of 0.8.
Bot of 0.6 s, honest ships, lost flights: Moon 1 of 10 with +25%, 5 of 10 with +50%; Mars 1 of 10 and 2 of 10; Earth as it is now 2 of 16.
Before the ships were corrected +60% looked right in the lab, and in careers the bot lost 18 of 25 first tries on the Moon. So: never trust the lab alone, always fly careers as well.
Six whole careers with it (bot of 0.35 s): all finish. First tries lost: Earth 0 of 30, Moon 9, Mars 8, Ledger 1. Never more than 2 in a row.
Still over their limit of shots: Mars 4 and 5 (about 50), Moon 3 to 5 a little.

Where does bullet hell start? The lab has ENEMY SHOTS x1 to x4 (`Mission.crowd`: more shots, each weaker, so that only the crowd changes), also in the pause menu, and counts them on the screen. Bot, busy moments at x1.5 / x2 / x3 / x4: Earth 4 37/53/75/85, Moon 2 27/48/64/75, Mars 2 57/73/115/149.

### Session 2, 2026-12-30: Maro on SENIOR PARTNER (by accident), fewer shots
Three flights, all lost early: Moon 2 at 1:06 (fun 5, "just right"), Mars 2 at 0:41 (fun 4, a bit hard), Moon 2 with ENEMY SHOTS x1.5 at 1:44 (fun 3, "too much bullets"). Maro thought it was FREELANCER: probably SENIOR PARTNER is Maro's level. Collisions did a quarter of the damage.
Busy moments of 25 and 27 shots were fine, 36 (immortal) to 64 was too much. The limits above stay.

The crowds came from few enemies with rings of 18 to 20 and spirals that are almost walls. Those shoot less now, each shot as much stronger and a bit bigger, so that the harm per second is the same: cube, spinner, balance, popup, copy, shredder; foundry, saw, valve, arbitrator; the late phases of Severance, Steward, the twins, Compound and the Auditor.
Bot of 0.6 s, FREELANCER, busy moments before and after, in brackets without the boss: Mars 4 53 to 33 (29), Mars 5 50 to 34 (34), Ledger 1 38 to 23, 2 40 to 27, 3 55 to 35, 4 62 to 38 (35), 5 63 to 40 (37). Lowest hull about as before.
A test keeps ordinary enemies under 10 shots a second from one gun. ENEMY SHOTS in the lab no longer changes how much a collision hurts (`Mission.crowd`). `tools/demo.gd` prints the crowd and whose shots it is (CROWD), and `walk=1` now obeys `diff=`.
Six whole careers with it: all finish. First tries lost: Earth 0 of 30, Moon 9, Mars 7, Ledger 4. Never more than 2 in a row.
On SENIOR PARTNER (limits 37 and 44): Mars 4 43, Mars 5 44, Ledger 3 47, 4 51, 5 52. Still a little over.

Then on the new version, very tired (four hours of sleep):
- Moon 2, FREELANCER: won, lowest hull 35%, busy 22, fun 5, "not easy, not too hard, like normal". The first war that is right, as far as Maro goes.
- SENIOR PARTNER: Mars 2 lost three times (0:57, 1:14, 1:11, busy 36, 50, 42; fun 5 each time), Mars 4 lost at 1:34 (busy 56, fun 5), Ledger 3 lost at 1:11 (busy 49, fun 4, a bit hard). Never reached a boss.
- "A feeling of bullet hell at later levels: I looked for openings between the shots, not at the enemies. But it does not say too much yet."
So the edge is where one starts looking for gaps instead of targets: about 40 to 50 in busy moments. The bot sees fewer shots than Maro in the same war (Mars 2 on SENIOR PARTNER 23 against 36 to 50): its numbers are too low there.
The answers about bosses before this day are worth nothing when the flight was lost early: the question came also without a boss. Now it only comes when one arrived.

SENIOR PARTNER no longer shoots more often, each shot is a quarter stronger instead (`DIFF.shot`). The crowd it had is an option now, at any difficulty: BULLET HELL (Maro: "so player can decide what goes harder, or how"; `Mission.crowd`, `Mission.HELL`). On SENIOR PARTNER it gives exactly what was there before. The lab ignores it, it has ENEMY SHOTS.
Bot of 0.6 s on SENIOR PARTNER, busy moments with BULLET HELL and without: Mars 2 23 and 20, Mars 4 46 and 36, Ledger 3 48 and 42, Ledger 5 54 and 41. Won 12 and 9 of 30.

Mars 2 four more times, the same evening. Twice in a ship made fair for a later war (guns 1.49x, just under the warning at 1.5x): FREELANCER won ("overpowered most of the time", the boss a bit too hard), SENIOR PARTNER won ("felt balanced for me here"). Then in one that fits (guns 0.9x, shield and hull 1.1x): FREELANCER won, lowest hull 64%, busy 34, fun 5, war and boss just right; SENIOR PARTNER lost at 1:10, fun 5, just right.
**Right on FREELANCER, as far as Maro goes: Moon 2, Mars 2.** SENIOR PARTNER is Maro's level: hard, fair, fun.
"A bit too much bullets from my ship": the second note of that kind. For the session on guns.
MAKE IT FAIR now goes along to the next war until a part is changed by hand (`LabFit.follow`), and the lab warns from 1.25x.

**Maro does not fly the Ledger: no spoilers, it is there to be played.** Bots only. It got `Tuning.PUSH` 1.2 (1.3 and 1.45 were too much: 11 and 14 of 25 first tries lost), and Ledger 4 and 5 a `foe` that takes most of it back, because those were lost most and got crowded again.
Ten whole careers with the final settings: all finish, never more than 2 lost in a row. First tries lost, of 50 each: Earth 1, Moon 16, Mars 11, Ledger 12 (goal about 17; left a little under it, because nobody but the bots has flown it).
