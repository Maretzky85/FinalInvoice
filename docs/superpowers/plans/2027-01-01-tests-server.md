# Test list on the server: Implementation Plan (1 of 2, repo homelab-iac)

> **For agentic workers:** REQUIRED SUB-SKILL: Use superpowers:subagent-driven-development (recommended) or superpowers:executing-plans to implement this plan task-by-task. Steps use checkbox (`- [ ]`) syntax for tracking.

**Goal:** The invoice server keeps one test list, which Maro's computers can send and fetch.

**Architecture:** One class `TestList` holds one JSON file in the data volume. Two handlers on a route of their own use it, behind a `Door` with the lab's key.

**Tech Stack:** Python, Starlette, pytest. Nothing new to install.

**Spec:** `~/projects/final-invoice/docs/superpowers/specs/2027-01-01-tests-from-server-design.md`, "The server"

## Global Constraints

- Work in `~/projects/homelab-iac`, all paths below are from there; read `AGENTS.md` first. Maro runs plan, apply and deploy commands, one at a time, each on one line.
- A push to `main` that touches `apps/invoice/src` makes TeamCity build and deploy. So: work on branch `invoice-tests`; merging and pushing only after Maro's yes.
- Key: header `X-Lab-Key`, the existing `INVOICE_LAB_KEY`. No new secret, no change to `app.yaml` or `compose.yml`. Never print a key.
- Body at most 60 000 bytes. Codes: 200, 204, 401, 409, 413, 415, 422, as in the spec.

## Review Focus

- `have` is missing, or no number (`?have=x`): missing counts as 0, nonsense is 422, never 500.
- `rev` is `true`, 7.5, 0 or negative: 422. 7.0 is 7, because Godot writes whole numbers that way.
- The file on the disk is damaged: GET says 204 and the next PUT repairs it; the server starts.
- Two PUTs at the same time: one wins, the file is never half of each.
- A flood of GETs must not use up the allowance for sending flights: its own `Door`.

---

### Task 1: Keep and hand out the list

**Files:**
- Create: `apps/invoice/src/invoice/testlist.py`
- Modify: `apps/invoice/src/invoice/web.py` (door next to `lab_door`, handlers after `post_flight`, routes after `/api/v1/lab/{session}`, docstring at the top)
- Test: `apps/invoice/src/tests/test_testlist.py`

**Interfaces:**
- Consumes: `Door.enter`, `Door.body`, `letter.json_object(body, ())`, `Refused(code, why)`
- Produces: `class TestList(file: Path)` with `newer(have: int) -> bytes | None` and `put(body: bytes) -> int` (the new rev; raises `Refused`); `MAX_LIST = 60_000`. Routes `GET /api/v1/tests?have=N` and `PUT /api/v1/tests` → `{"rev": N}`. Plan 2 relies on both.

- [ ] **Step 1: Write the failing tests**

```python
LAB = "l" * 64

@pytest.fixture
def lab(make): return make(lab_key=LAB)

def put(app, body, key=LAB): return app.http.put("/api/v1/tests", json=body, headers={"X-Lab-Key": key, "X-Forwarded-For": "203.0.113.5"})
def get(app, query="", key=LAB): return app.http.get("/api/v1/tests" + query, headers={"X-Lab-Key": key, "X-Forwarded-For": "203.0.113.5"})
def a_list(rev=7): return {"format": 1, "rev": rev, "needs": "0.63", "tests": [{"id": "a", "name": "ŻÓŁĆ"}]}
```
  - `test_nothing_there_yet`: `get(lab)` is 204 with an empty body.
  - `test_in_and_out`: `put(lab, a_list())` is 200 and `{"rev": 7}`; `get(lab)` and `get(lab, "?have=6")` are 200 and equal `a_list()`; `?have=7` and `?have=8` are 204.
  - `test_only_newer`: after rev 7, PUT of 7 and of 6 are 409, of 8 is 200; `tests.json.before` in `lab.data` then holds rev 7.
  - `test_odd_numbers`: PUT with `rev` `True`, `7.5`, `0`, `-1`, `"7"`, missing → 422; `7.0` → 200. `?have=x` → 422.
  - `test_not_a_list`: body `[1]` → 422; no JSON → 400; 60 001 bytes → 413; content type text/plain → 415.
  - `test_keys`: GET and PUT with GAME, READ, "" → 401; an app without `lab_key` → 401 for LAB too.
  - `test_damaged_file`: write `b"{"` to `lab.data / "tests.json"`: GET 204, PUT 200, GET 200.
  - `test_survives_a_restart(tmp_path)`: PUT with one `App(tmp_path, lab_key=LAB)`, GET with a second one gives the list.
  - `test_does_not_eat_the_flights_allowance`: GET until 429, then a flight (`POST /api/v1/lab`, as `fly` in test_lab.py) is still 201.

- [ ] **Step 2: Run them, they fail**

Run: `cd apps/invoice/src && ../../../.venv/bin/python -m pytest tests/test_testlist.py -q`. If that environment lacks the app's packages, make one in a temporary folder from `requirements-dev.txt`.
Expected: failures with 404.

- [ ] **Step 3: Implement `TestList`**

Read `tests.json` once at the start; damaged or absent = rev 0. `put` under a `threading.Lock`: check, write `tests.json.new`, fsync, copy the current file to `tests.json.before`, `os.replace`. Keep the bytes as they came. The server does not look into `tests`.

- [ ] **Step 4: Add door, handlers and routes in `web.py`**

`tests_door = Door(cfg, Limits(PARTS_ADDRESS), Limits(PARTS_INSTALL), MAX_LIST, "x-lab-key", ...)` with the same keys as `lab_door`. Both handlers call `enter` first and use `run_in_threadpool` for the file.

- [ ] **Step 5: All tests pass**

Run: `cd apps/invoice/src && ../../../.venv/bin/python -m pytest -q`
Expected: all pass, none of the old ones changed.

- [ ] **Step 6: Commit** `invoice: the game's test list, sent and fetched with the lab's key`

### Task 2: Smoke test, README, live

**Files:**
- Modify: `apps/invoice/src/tests/smoke.py`, `.teamcity/scripts/invoice-smoke.sh`, `README.md` (section invoice), `docs/invoice-design.md`

- [ ] **Step 1:** In `invoice-smoke.sh` add `-e INVOICE_LAB_KEY=lab-lab-lab-lab-lab-lab-lab-lab-lab-lab`. In `smoke.py` add three rows: PUT rev 1 → 200, GET → 200, GET `?have=1` → 204. This proves the read-only container may write the file.
- [ ] **Step 2:** Build the image locally and run `.teamcity/scripts/invoice-smoke.sh <image> test1` from the repo root. Expected: `smoke ok`.
- [ ] **Step 3:** README: one point after "Flights of the game's test lab": the address, both methods, `tests.json` and `tests.json.before` in the volume, sent by `tools/tests.py send` in the game's repo. Design doc: one line, same content.
- [ ] **Step 4:** Commit `invoice: smoke test and README for the test list`.
- [ ] **Step 5:** Show Maro the diff and ask for the merge to `main` and the push. TeamCity then builds and deploys.
- [ ] **Step 6: Check it live.** Without a key: `curl -s -o /dev/null -w '%{http_code}' -A FinalInvoice/check https://invoice.sikoramarek.com/api/v1/tests` → 401 (404 = the old version is still running). With the lab's key, read from its file and passed by `-H @<(...)` so it is not in `ps`: 204. Then `apps/invoice/src/tools/check_live.sh` → `all good`.
