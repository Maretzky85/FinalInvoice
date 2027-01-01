# Test list: the game sets up each test, Maro only flies and answers

Status: approved by Maro on 2027-01-01 (1 and 2, no buttons on the web page). Nothing is built. Folders as on branch `ui-folders`; the new screen goes into `lab/`.

## Why
Testing the balance takes too long for the wrong reasons. The plan (`docs/balance/areas.json`) says in words what to fly; Maro reads it on a web page, looks for the mission, guns and levels in the lab by hand, flies, and goes back to the page to answer.

## Goals
- From starting the game to flying the next test: one press, or none with the start command.
- Nothing to look up: mission, ship, parts, levels and rules come with the test.
- The answer is given in the game, right after the flight, to that test's own question.
- Made for the Steam Deck first (Maro, 2027-01-01): pad only, no typing needed, readable at 1280x800. The same on the PC.
- Goes out as release 0.62, which the Deck downloads by itself.

## Not goals
- No separate version of the game: a test must fly the code that players get.
- No rebuilt lab. Putting a flight together by hand stays as it is, for free play.
- No UI for writing tests. Claude writes them as data.
- Shrinking the UI is a job of its own.

## Would be a failure
- Another menu tree to search.
- Tests for things a bot or a script can check.
- A test that changes the lab's pilot, or any of the three files.

## Approaches
1. **A list in the lab (picked by Maro).** One small screen; works on the Deck.
2. **A start command (picked too, on top of 1).** Almost no code, but alone it needs the name of the test, and answers would go elsewhere.
3. **FLY buttons on the web page.** PC only, and needs a link handler in the system. Left out for now; it could call the command of 2 later.

## What Maro sees
TEST LAB has a new first entry, NEXT TEST:

    NEXT TEST   2 of 11: GUNS THAT SWEEP THE LEVEL
    Flight 1 of 2: Moon 2, Ripple Effect level 6
    Watch for: do you still have to aim?
    [FLY]   [SKIP FOR NOW]   [ALL TESTS]

- After each flight: fun and how hard, as now. Then FLY THE SECOND ONE, if there is one.
- After the last: RIGHT, LEAVE IT / NEEDS WORK / FLY IT AGAIN, and the test's own question with three ready answers, or own words. Then the next test, or ENOUGH FOR TODAY.
- SKIP puts a test at the end. ALL TESTS is one flat list with the state of each.
- Start command: `./play.sh test` opens the next test, `./play.sh test=guns-sweep` a certain one. An unknown name opens the list and says so.

## How it works
- `data/tests/*.json`, read by `DB` like all other data. A test: `id`, `item` (`<area>-<item>` of `areas.json`), `name`, `watch`, `ask`, `order`, `round`, `flights`.
- A flight: mission (as in `Dev.setup.mission`), difficulty, and either `fair` (the typical pilot of that war) with changes, or the whole ship: every slot it does not name is empty. Places instead of flights (the job board) were dropped while planning: none of the first tests needs one.
- Starting works like `Dev.walk`: rules honest, `Dev.trial` on, nothing of the lab is saved over.
- Raising `round` puts a test back on the list after a change to the game.
- What is done is kept in `user://tests.json`, on each computer by itself.
- Answers go the way of the lab's flights (`BlackBox`, `Courier`, `tools/flights.py`), with the test, its round and the flight in them.
- The list shows only on computers with `user://lab_key.json`, where it is switched on in the lab (MORE, TEST LIST), or when started with the command: friends should not find it.
- The web page stays as a report. Old answers there still count.

## First tests
Only items that need a person and can be set up: gun comparisons, ship ladder, crowded wars, jobs of three skulls, small print, rift 2, cargo run. Not in the list: whole careers, and "note the day you find a legend". No Ledger, no spoilers.

## Checks
- A test in `tools/test.gd` starts every flight of every test and compares ship, parts, levels and mission with the file. A renamed gun or mission fails there, not in front of Maro.
- Lab pilot, lab choices and files 0 to 2 are the same before and after a test.
- `tools/ui_nav.gd` goes through one test with two flights, by keys only.

## Left to the builder
- Names of classes, and how much of `journey/results.gd` the questions can share.
- Settled: the answer goes into the existing `rate` event; the server keeps unknown keys.
- Today `tools/quick.gd` starts a flight from the command line, but the exported game reads no arguments: that is new.
