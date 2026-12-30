# Balance: what it means here, and how it is found

Decided with Maro on 2026-12-30, in a grilling of three rounds.

## What "balanced" means
- Measured on FREELANCER (normal), with Maro as the player it has to fit. UNPAID INTERN is for beginners, SENIOR PARTNER for those who find that slow. Which of them Maro is, three flights will tell (Earth, Moon, Mars, MAKE IT FAIR).
- Lost flights, first try, sensible ship: Earth almost none, Moon and Mars 1 of 4, Ledger 1 of 3. Never more than 3 in a row.
- A great ship may crush a few wars. Enemies catch up only when it would get boring.
- Guns: shop guns of one stage about equal, each good at something else. Found ones up to 25% better, legends up to 50%. None useless.
- **No bullet hell** (neither Tyrian nor Raptor felt like one). Enemy shots on the screen in busy moments (the busiest tenth of a flight): Earth 20, Moon 25, Mars 30, Ledger 35. Bosses more for a few seconds, SENIOR PARTNER a quarter more.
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
