# Tests from the server, and trial changes

Status: approved by Maro on 2027-01-01, with blind comparisons. Nothing is built. Builds on the test list of 0.62 (2027-01-01-test-list-design.md). Two repos: this one (release 0.63) and `homelab-iac`, apps/invoice (Maro deploys).

## Why
Since 0.62 the game sets up every test, and the answers reach the server. The way back is missing: after a few flights Claude wants to drop, change or add tests, and each time that needs a release and an update on the Deck. And most balance questions are "is it better with other numbers?", which today needs a release before Maro can even try it.

## Goals
- A changed test list reaches the Deck without a release and without Maro doing anything but opening the lab.
- A test can fly the same mission twice, with the numbers of today and with other ones, and ask which was better.
- Offline, or with a broken list, everything works as before with the last good list.
- Players get none of this: no list, no changed number, not one request.

## Not goals
- New guns, enemies, missions or mechanics from the server. Those need a release.
- Prices and shop questions: a test flight never visits a port. (Pay can be tested, the invoice shows it.)
- Sharing between devices what is already flown.
- A page for writing tests. Claude writes them in `data/tests`, as now.
- Claude noticing new flights by itself. Maro says "check out latest flights".

## Would be a failure
- A trial change that is still there after its flight, in the lab or in a real career.
- A list that changes under a test that is being flown.
- A list that stops the game from starting.

## Approaches
1. **List and changes from the server (recommended; Maro asked for the design of both).** One small store on a server that is there already, with a key that is on the Deck already.
2. List from the server, changes only by release. Half the work, but leaves the slow half slow.
3. Copying files to the Deck over ssh. No server work, but the Deck has to be on and at home, and Claude has to be asked each time.

## What Maro sees
In TEST LAB, on the page of NEXT TEST, one line says which list it is: `List 7, from the server`, or `List 6. No answer from the server.`, or `List 8 needs version 0.64: take the update on the title screen.`

A comparing test:

    PETTY CASH, OLD OR NEW?
    Flight 1 of 2: Mars: Seed Capital, Petty Cash level 5
    Flight 2 of 2: the same, one thing is different

    WHICH WAS BETTER?
    [THE FIRST]  [THE SECOND]  [NO DIFFERENCE]  [FLY BOTH AGAIN]

    Then the test's own question, and after it:
    The second had 25% more damage on Petty Cash.

**Blind (Maro, 2027-01-01).** The game draws which flight has the change and says so only after the answer, because whoever knows which one is "new" judges that, and the second flight of a mission is always a little easier. A test can switch it off (`"blind": false`) where the change is obvious anyway.

## The loop
1. Maro flies and answers. 2. "Check out latest flights": Claude reads them. 3. Claude edits `data/tests`, has bots fly the new ones, and sends the list. 4. The Deck has it the next time the lab opens. 5. A winning change goes into the real data and out with the next release.

`data/tests` in git stays the one source. What is sent is what the next release has built in.

## The server (homelab-iac, apps/invoice)
One more address, `/api/v1/tests`, with the lab's key (`X-Lab-Key`), the existing limits, and no new secret. No lab key set = door shut, as for flights.
- `GET ?have=7`: 200 with the list, or 204 if there is none or none newer than 7.
- `PUT`: the whole list. At most 60 000 bytes (the game reads at most 65 536). A JSON object with a whole number `rev` higher than the stored one, otherwise 409; anything else 422.
- Kept as one file in the data volume, replaced in one step, the one before it kept beside it. The server does not look into the tests: only the game knows what is valid.
- Its own route, not below `/lab/`, where `{session}` would catch it.

Anybody with the lab's key can write the list. It is on Maro's own computers only, and the worst it can do is a silly test.

## The list
    {"format": 1, "rev": 7, "needs": "0.63", "tests": [ ...entries as in data/tests... ]}
It replaces the built-in list as a whole, so tests can be removed. `Checklist.REV` is the number of the built-in list; the higher number wins, so an old list on the disk never hides the newer one of a release. What is flown is remembered by test and `round`, as now.

## The game
**Fetching (core/courier.gd).** One more lane, `tests`: only with the lab's key and after the first screen was agreed to. Asked when the lab opens and after each answered test. Failing is silent, tried again like the others.

**Checking (core/checklist.gd).** `check(list) -> String`, "" = good. Everything is looked at before anything is used: types, lengths, every id against this version's data, parts in slots they fit, the trial changes. One mistake refuses the whole list and the old one stays. The list on the disk (`user://test_list.json`) goes through the same check at every start.

**Taking over.** A new list is stored at once but used only in the lab or between two tests, never between the flights of one.

**Trial changes (new, core/trials.gd).** A test can carry a change. It then has exactly one flight, which the game flies twice, with and without it:

    "change": [{"in": "weapons", "id": "vulcan", "mul": {"dmg": 1.25}}]

- In `weapons`, `gear`, `ships`, `enemies`, `bosses`. Only factors from 0.25 to 4, only on fields that exist and are numbers, at most 10 per test.
- A weapon or gear field is changed in the base and in every level that has it: levels replace the base, so anything less would change nothing from some level on.
- `"guns.dmg"` means that field of every entry in the list `guns`; `"parts.guns.dmg"` the guns on all parts of a boss.
- `mag` and `count` are rounded, never below 1.
- In words for the reveal and the records: "25% more damage on Petty Cash".

**How it stays inside its flight.** The entry in `DB.tables` is exchanged for a changed copy; the original is never touched and is put back. `Game.goto` is the one door between screens: each time it puts everything back first, then applies what the next mission carries. So flying again keeps the change, and leaving in any way ends it. It lives only in memory, so a crash ends it too. What was calculated from the numbers and kept (`LabFit._known`) is forgotten on both occasions.

A ship that is stronger than expected meets tougher enemies (core/challenge.gd), which takes back most of the difference. In a comparison they are as tough as with today's numbers, in both flights: otherwise two things would be different and neither could be felt. (Changed while building, 2027-01-01. After such a change is released the enemies do react to it, so bots measure it again then.)

**Recording.** `setup` gets the number of the list; a `trial` event lists the changes of this flight; the answer says `old`, `new` or `same`, never "first" or "second". `tools/flights.py` prints all three.

## Tools
- `tools/tests.py send`: runs the game's own check on `data/tests`, raises `Checklist.REV`, sends. `tools/tests.py show`: what the server has. Uses the lab's key of this computer and never prints it.
- `tools/demo.tscn -- test=ID` flies the changes too, so bots can measure a change before Maro spends an evening on it.

## Proof that it works
- Server: with and without key, too large, older number, nothing there yet, a restart.
- Game rules: each way a list can be wrong is refused and the old list stays; a level 7 gun really hits 25% harder; after win, loss, restart, leaving from the pause menu and the lab, all tables equal a fresh load.
- Menus: a comparing test from the lab to the reveal, with the pad only. A new list arriving during a flight changes nothing until it is over.
- `tools/same.sh`: ordinary flights are the same as in 0.62.
- A finished build without the lab's key never asks for the list.
- Then really: one list sent to the real server and picked up by the Deck.

## Order
Server first (Maro deploys), then the game as 0.63. Either way round nothing breaks: the game keeps its list while the address is missing. Two plans, one per repo.

## Left to the builder
Names of functions, wording of the small lines, how the drawn order is kept between the two flights.
