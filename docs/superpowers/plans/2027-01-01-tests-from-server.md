# Tests from the server, and trial changes: Implementation Plan (2 of 2, this repo)

> **For agentic workers:** REQUIRED SUB-SKILL: Use superpowers:subagent-driven-development (recommended) or superpowers:executing-plans to implement this plan task-by-task. Steps use checkbox (`- [ ]`) syntax for tracking.

**Goal:** The lab takes its test list from the server, and a test can compare today's numbers with other ones, blind. Goes out as 0.63.

**Architecture:** `core/trials.gd` exchanges entries in `DB.tables` for changed copies and puts them back; `Game.goto` is the only place that switches it. `core/list_check.gd` checks a list, `core/checklist.gd` stores and adopts it, `core/courier.gd` fetches it.

**Tech Stack:** Godot 4.8, GDScript, Python for tools

**Spec:** `docs/superpowers/specs/2027-01-01-tests-from-server-design.md`. Server side: `2027-01-01-tests-server.md` (plan 1). Tasks 1 to 6 do not need it, task 7 does.

## Global Constraints

- Branch `tests-from-server`. `project.godot` has reformatting by Maro's editor that is not committed: never stage the whole file, and switch branches without overwriting it.
- Players get nothing of this: no request without `user://lab_key.json` AND the first screen agreed to.
- Factors 0.25 to 4; at most 10 changed fields per test; only `weapons`, `gear`, `ships`, `enemies`, `bosses`; a list of at most 60 000 bytes.
- Everything works with the pad, without typing, and fits 1280x800.
- JSON numbers are floats; `:=` fails on a Variant. After a new `class_name` run `tools/check.sh` twice.
- Never print the lab's key. Commit messages end with the attribution line.

## Review Focus

- The flight shows numbers that give the change away (pause menu, results, lab's ship panel): a blind test shows neither the change nor a changed number until the answer.
- The player closes the game between the two flights: the pair starts again from flight 1 with a new draw.
- The new list no longer has the test that is being answered: the answer is still written down, no error.
- A list that is valid JSON with wrong types (`tests: {}`, `flights: [7]`, `round: "x"`): refused with words, no script error.
- The second list arrives while a box is open in the lab: it waits until the box is closed.

## Files

| File | Job |
|---|---|
| `core/trials.gd` new, `Trials` | change numbers, put them back, say it in words |
| `core/list_check.gd` new, `ListCheck` | is this list good? |
| `core/checklist.gd` | which list, which test, the draw, the answers |
| `core/courier.gd` | lane `tests` |
| `core/game.gd` | `goto` switches trials |
| `lab/lab.gd`, `lab/verdict.gd` | line about the list; the blind question and the reveal |
| `tools/tests.py`, `tools/list_check.gd/.tscn` new | check and send |

---

### Task 1: Trial changes

**Files:**
- Create: `core/trials.gd`
- Modify: `core/game.gd:39` (`goto`)
- Test: `tools/test.gd`, group `trials` right after `checklist`; `tools/test.sh` part e

**Interfaces:**
- Produces: `Trials.use(change: Array)` (puts everything back, then applies; `[]` = only back), `Trials.on() -> bool`, `Trials.words(change: Array) -> String`, `Trials.record(change: Array) -> Dictionary` (`{"weapons/vulcan/dmg": 1.25}`), `Trials.wrong(change) -> String` ("" = good). A change is `{"in", "id", "mul": {path: factor}}`. A mission carries it as `def.trial`.

- [ ] **Step 1: Write the failing tests**

```gdscript
func trials() -> void:
	var fresh := JSON.stringify(DB.tables)
	var c := [{"in": "weapons", "id": "vulcan", "mul": {"dmg": 1.25}}]
	var was := range(1, 8).map(func(l): return float(Arms.stats("vulcan", l).dmg))
	Trials.use(c)
	for l in range(1, 8): ok(is_equal_approx(float(Arms.stats("vulcan", l).dmg), was[l - 1] * 1.25), "level %d hits harder" % l)
	Trials.use(c)
	ok(is_equal_approx(float(Arms.stats("vulcan", 7).dmg), was[6] * 1.25), "twice is not twice as much")
	Trials.use([])
	ok(JSON.stringify(DB.tables) == fresh and not Trials.on(), "all back")
```
  More in the same group:
  - `mag` 60 × 1.25 = 75; 0.25 × a `count` of 3 gives 1, never 0.
  - `guns.dmg` on `beta_cube` changes every gun; `parts.guns.dmg` on `nofix_policy` changes every part that has guns.
  - `shield.cap`-like gear fields that exist only in levels (`local_hold`, `cap`) change in all five.
  - `LabFit.expected(DB.item("missions", "mars_1"))` is the same before, and after `use(c)` and `use([])`.
  - `words(c) == "25% more damage on Petty Cash"`; factor 0.8 gives `20% less damage on Petty Cash`; two changes are joined with `, `.
  - `wrong` is not "" for: an unknown category, id or field; `name` (no number); `price`; factors 0.2, 5, "x"; 11 fields; the same field twice; a change that is no Dictionary; not an Array. `wrong([]) == ""`.
  - `Game.goto` with a host of its own, as in `checklist`: `goto("mission", {mission with trial})` → `Trials.on()`; then each of `goto("mission", {the same})` → still exactly × 1.25, `goto("results", ...)`, `goto("lab")`, `goto("title")` → off.

- [ ] **Step 2: Run, they fail:** `godot --headless --path . res://tools/test.tscn -- trials` with a temporary `XDG_DATA_HOME`. Expected: no class `Trials`.

- [ ] **Step 3: Implement `Trials`**

`static var _was := {}` maps `[category, id]` to the original Dictionary. Apply to `duplicate(true)` and exchange it in `DB.tables`. A path walks through Dictionaries; a list means each of its entries; entries without the field are skipped. For `weapons` and `gear` the path is followed in the entry and in each of its `levels`. `mag`, `count`: `maxf(1.0, round(x))`. `use` clears `LabFit._known` when anything changes. `price` and `tier` are not allowed. Field names in words: a small table (`dmg` damage, `rate` fire rate, `hp` and `hull` health, `cap` shield, `pay` pay, `speed` speed, `mag` magazine, `reload` reload time, `cooldown` cooldown), otherwise the last name of the path.

- [ ] **Step 4:** In `Game.goto`, before the next screen is made: `Trials.use(a.get("mission", {}).get("trial", []) if name == "mission" else [])`. Check first that `a.mission` is always a Dictionary there.

- [ ] **Step 5:** `tools/check.sh` twice, then `tools/test.sh`. Expected: `TEST OK` five times, `TOOLS OK`. Commit `Trial changes: other numbers for one flight`.

### Task 2: Is this list good?

**Files:**
- Create: `core/list_check.gd`
- Test: `tools/test.gd` group `lists`, before `lab` in `GROUPS`; `tools/test.sh` part e

**Interfaces:**
- Consumes: `Trials.wrong`
- Produces: `ListCheck.wrong(list) -> String`: "" or one sentence naming the test, e.g. `guns-sweep: no weapon called vulcn`. Special answer for a newer game: `List 8 needs version 0.64: take the update on the title screen.`

- [ ] **Step 1: Write the failing tests.** A helper `built()` returns `{"format": 1, "rev": 99, "needs": "0.1", "tests": DB.all("tests").duplicate(true)}`; `wrong(built()) == ""`. Then a table of `[what, func that spoils one thing]`, each must give words and no script error: list is null / an Array; `format` 2; `rev` missing / "x" / 0; `needs` "99.0" (the sentence above) / 7; `tests` `{}` / `[]` / `[7]` / 61 entries; id twice, empty, or not matching `[a-z0-9-]{1,40}`; `round` 0 or "x"; `name`, `watch`, `ask` missing, empty or over 120 letters; `picks` with 2 entries or one of 40 letters; `flights` `[]`, `[7]`, 5 entries; unknown mission kind; unknown mission, job or rift; a job or rift without `like`; unknown ship, part, rider, difficulty; a slot that does not exist; a part that does not fit its slot; level 0 or above `Loadout.max_level`; `danger` 0 or 6; region `ledger` (no spoilers for Maro); `change` with two flights; a bad `change`; `blind` that is no bool.
- [ ] **Step 2:** Run the group, it fails.
- [ ] **Step 3: Implement.** Look at types before use, and only ask `DB.has`, never `DB.item`, which reports errors. Compare versions as the updater does (find its function and use it).
- [ ] **Step 4:** Group passes, `tools/test.sh` all OK. Commit `A test list is checked before it is used`.

### Task 3: Two flights, blind

**Files:**
- Modify: `core/checklist.gd`, `lab/verdict.gd`, `journey/results.gd:340`, `play/black_box.gd` (setup, `_ready`), `tools/flights.py`, `tools/demo.gd:86`, `docs/CONTRACT.md`
- Test: `tools/test.gd` `checklist`, `tools/ui_nav.gd` part `checklist`

**Interfaces:**
- Consumes: `Trials.use/words/record`
- Produces: `Checklist.count(t) -> int` (2 with `change`, otherwise the flights), `Checklist.flight(t, i) -> Dictionary`, `Checklist.changed(t, i) -> bool`, `Checklist.REV := 1`, `static var rev := REV`. New fields of a test: `change` (Array), `blind` (default true). Verdicts for comparisons: `old`, `new`, `same`, `again`. `VERDICTS` adds `OLD WAS BETTER`, `NEW WAS BETTER`, `NO DIFFERENCE`.

- [ ] **Step 1: Failing rule tests**, with a test put into `DB.tables.tests`: one flight on `mars_1`, `change` = Petty Cash × 1.25, removed again at the end.
  - `count == 2`; exactly one of the two prepared missions has `trial`; both have the same `events`.
  - Over 40 draws both orders happen; one draw holds for both flights and for a restart; `begin(t, 0)` draws again.
  - `blind: false`: always flight 0 old, flight 1 changed.
  - `words(t, 1)` is `Flight 2 of 2. The same, one thing is different` when blind, and ends with the words of the change when not. No words of a blind test contain `25%`.
  - After `prepare` itself `Trials.on()` is false.
  - `answer(id, "new", "x")` → state `NEW WAS BETTER`. An answer for an id that is not in the list any more does not raise an error.
- [ ] **Step 2:** Replace every `t.flights.size()` in `core/`, `lab/` and `tools/` by `Checklist.count(t)` and every `t.flights[i]` by `Checklist.flight(t, i)`. `prepare` applies the change while it puts the pilot and the mission together, takes it back, and sets `def.trial`. The draw is a static Dictionary by test id, in memory only.
- [ ] **Step 3:** `UiVerdict.ask` for a comparison: title `WHICH WAS BETTER?`, options `THE FIRST`, `THE SECOND`, `NO DIFFERENCE`, `FLY BOTH AGAIN`; translated into the verdicts by the draw. Then the test's question as now. `go_on` gets the reveal as its text: `The second had 25% more damage on Petty Cash.`; never after `again`.
- [ ] **Step 4:** Records: `setup.list` = `Checklist.rev`; an event `trial` with `Trials.record(...)` in the changed flight only. `tools/flights.py` prints `list 7`, `CHANGED: weapons/vulcan/dmg x1.25` and the new verdicts. Test with a hand-made file with and without them, and one from 0.62.
- [ ] **Step 5:** `tools/demo.gd` calls `Trials.use(m.def.get("trial", []))` before `add_child(m)`, and `Trials.use([])` when a flight is over. For bots the order is fixed: old, then changed. Run `demo.tscn -- test=ID speed=60 seed=4`: both flights print, `dps` of the second is higher.
- [ ] **Step 6: Menu test**, keyboard and pad: start, flight 1, rating, `FLY NUMBER 2 OF 2`, flight 2, rating, `THE SECOND`, a ready answer, the reveal is on the screen, state fits the draw, `Trials.on()` is false in the lab. Then: open the pause menu in the changed flight and check that no text on the screen contains `25%`. Pictures of the question and the reveal at 1280x800 (`tools/ui_shots.sh DIR tests`), and look at them.
- [ ] **Step 7:** `docs/CONTRACT.md`: the new fields. `tools/test.sh`, `PART=checklist,laboratory tools/ui_nav.sh`. Commit `Tests can compare old and new numbers, blind`.

### Task 4: Store and take over a list

**Files:**
- Modify: `core/checklist.gd`, `main.gd:7`, `lab/verdict.gd`, `lab/lab.gd`
- Test: `tools/test.gd` `checklist`, `tools/ui_nav.gd` `checklist`

**Interfaces:**
- Consumes: `ListCheck.wrong`
- Produces: `Checklist.LIST := "user://test_list.json"`, `Checklist.take(text: String) -> String` (checks and stores; "" = good), `Checklist.adopt() -> bool` (uses a newer stored list; true = something changed), `Checklist.about() -> String` (the line for the lab), `static var silent := false` (the server did not answer), `static var refused := ""`.

- [ ] **Step 1: Failing rule tests:** `take` of a good list with rev 7 leaves `DB` alone until `adopt`, then there is exactly that list and `rev == 7`; a bad list returns words and leaves file, tables and `rev` as they were; rev 6 after 7 is ignored; a stored list with rev <= `REV` is ignored; a damaged file gives the built-in list; what is done stays done for the same `round`; `about()` gives the three sentences of the spec.
- [ ] **Step 2: Implement.** `adopt` replaces `DB.tables.tests` as a whole. It is called in `main.gd` before `wanted`, when the lab opens, and in `UiVerdict.go_on` after the last flight of a test. Never between two flights. Write through a temporary file and rename.
- [ ] **Step 3:** The page `tests` shows `about()` as a dim line below the title.
- [ ] **Step 4: Menu test:** call `take` with a list without `guns-found` during flight 1 of `guns-sweep`: flight 2 is still offered, and after the answer the next test is the first of the new list.
- [ ] **Step 5:** `tools/test.sh` and `PART=checklist tools/ui_nav.sh`. Commit `A newer test list replaces the built-in one`.

### Task 5: Fetch it

**Files:**
- Modify: `core/courier.gd`, `lab/lab.gd`, `journey/results.gd`, `tools/fake_server.py`, `tools/courier.gd`

**Interfaces:**
- Consumes: `GET /api/v1/tests?have=N` (plan 1), `Checklist.take/adopt`
- Produces: `Courier.ask_tests()`, signal `tests_came` on `Courier.me`

- [ ] **Step 1: Failing test in `tools/courier.gd`.** The fake server gets `/api/v1/tests` (key `lab-key`, 204 or a list, a way to set it, every request in `log`). Checks: with the key and agreed, `ask_tests` brings a list and the signal; `have` is the current number; 204 changes nothing; without the key, and with the key but not agreed, there is no request in the log; a server that fails makes `silent` true, the old list stays, and the next good answer brings the list; 404 (an old server) counts as failing; a bad list sets `refused`; a waiting flight is still sent.
- [ ] **Step 2: Implement** the lane `tests`, last in the order, with the lab's key and address. 204 and 200 both end the wish; 200 goes to `take`.
- [ ] **Step 3:** The lab calls `ask_tests` when it opens, `_note` after each answer. On `tests_came` the lab adopts and builds its page again, only if no box is open and nothing is `leaving`; otherwise when the lab opens next. The focus stays on the same button.
- [ ] **Step 4:** `tools/courier.sh` → `courier ok`. Commit `The lab asks the server for its test list`.

### Task 6: Send it

**Files:**
- Create: `tools/tests.py`, `tools/list_check.gd`, `tools/list_check.tscn`
- Modify: `docs/balance/README.md` (step 5 of the loop)

- [ ] **Step 1:** `tools/list_check.tscn -- FILE` prints `GOOD` or the mistake, exit code 0 or 1.
- [ ] **Step 2:** `tools/tests.py show`: number, version, names and rounds on the server. `tools/tests.py send`: new number = the higher of the server's and `REV`, plus 1; builds the list from `data/tests/*.json` with `needs` = the version in `project.godot`, or `--needs X.Y`; runs the check; PUTs; only after 200 writes the number into `Checklist.REV`. Refuses over 60 000 bytes. Own `User-Agent`: Cloudflare refuses Python's. `--try`: everything but the PUT.
- [ ] **Step 3:** Test against `tools/fake_server.py` with a temporary key file: send, show, send again (number rises), a broken test file (nothing is sent, `REV` unchanged), 409.
- [ ] **Step 4:** README of the balance: the new loop, and the rule "bots fly it first". Commit `tools/tests.py sends the test list`.

### Task 7: Release 0.63 and the real thing

Needs plan 1 to be live.

- [ ] **Step 1: All checks, side by side:** `tools/test.sh`; `tools/ui_nav.sh` in three parts as for 0.62; `tools/courier.sh`; `tools/updater.sh`; `tools/same.sh` against a checkout of `release-0.62` → every flight `same`.
- [ ] **Step 2: A finished build** under xvfb in a network namespace, without a lab key: no request for `/tests` and no script errors. With a stored damaged list: it starts.
- [ ] **Step 3:** `docs/PLAN.md` section `## v0.63`, version 0.63 (stage only that line), merge into `master`.
- [ ] **Step 4: Ask Maro** before pushing the tag `release-0.63`. Text for the players: `Small repairs in the test lab. Nothing changes in your career.`
- [ ] **Step 5:** When the site has 0.63 (`latest.json`, size and sha256), write the first comparing test together with the answers Maro has given by then, let bots fly it, and `tools/tests.py send`.
- [ ] **Step 6:** On this PC, a finished build picks the list up. On the Deck: Maro takes the update and opens the lab; it says `List 2, from the server`. After the flight `tools/flights.py --server` shows the list, the change and the verdict.
