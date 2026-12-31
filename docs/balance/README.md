# Balance, area by area

How the whole game gets balanced, with Maro in the middle. What "balanced" means and what was agreed for the wars is in `docs/BALANCE.md`; this folder applies the same loop to everything else.

- `areas.json`: eight areas (story, guns, ships, money, shipping, side jobs, hazard, luck) and the items in each. Every item has a name for what the game does now, the numbers that show it with the band they should be in, what Maro should fly, what to ask afterwards, and where to change it.
- `measured.json`: what the bots and the rules say, written by `tools/measure.py`. `was` is the value before the last run.
- `page.html`: the page Maro answers on. Published: see "The page".

`"agreed": true` on a number means that Maro agreed to the band (`docs/BALANCE.md`). All other bands are Claude's guesses: when the game feels right and the number is outside, change the band, not the game.

## The loop, one item at a time
1. **Read** Maro's answers (below) and `tools/measure.py --show`.
2. **Pick one item**: first those that Maro marked "Needs work", then agreed bands that are broken, then guesses that are far out.
3. **Propose one change**, big enough to be felt, in one of the files the item names. Say what else it will move.
4. **Measure** that area again, and `story` and `money` too, because everything ends up there. `tools/test.sh` as always.
5. **Maro flies** what the item says and answers on the page. A number inside its band is not enough, a good feeling with a number outside is.
6. Right: write the decision here under "Decided" and leave the item alone. Not right: back to 3, half the step if the direction changed.

Numbers find what is broken. Only Maro says what is fun. Do not tune the Ledger by asking Maro to fly it: no spoilers.

## In which order
Before any of this: what the game is about (three pillars) and what to keep, merge or cut. Maro decides both in the report "What Final Invoice is about, and how to balance it", https://claude.ai/artifact/QKP1QuiqVrD5AcG5HTLDBc (a Claude Doc, private to Maro; read it with the docs tools). He has answered: see "Decided" below, which wins where the two differ. Do not balance what is going to be cut or merged. The full order of work is in it too.

Each area by itself first, the story as the fixed point: the wars are the measure for guns, ships and pay. Then the areas together, because they push each other (better guns make jobs easier, easier jobs bring money, money buys guns).

## Commands
    tools/measure.py              everything, about ten minutes, longer when the computer is busy
    tools/measure.py guns trade   some areas; guns, trade and luck take under a minute
    tools/measure.py --show       the last numbers against their bands
    tools/measure.py --check      does areas.json only name files and numbers that exist?
    tools/measure.py --try        a short run of every measuring tool; part of tools/test.sh
    tools/measure.py --page       builds build/balance/index.html from the three files

An area with a script error or a run that hangs is not saved.

## What the numbers cannot say
- The bot reacts in 0.35 s, never gets tired and sees fewer shots than Maro does in the same war.
- `guns` measures against targets that never die, with endless energy. "Power" compares a gun with the middle of the shop guns of its slot, stage and level. Infinite Hold pulls targets together, so its crowd number is too high. Guns that take a share of the target's health have no number.
- `trade` knows every price in advance: it is the most a day can bring, not what a player gets.
- `ships` puts the same guns on every ship and flies the wars of Mars. Holds, prices and talents outside a flight are not in it.

## The page
https://claude.ai/artifact/EbMet3Eanjr1hUuiLJhgK7 (slug `6e12d195-7584-4b25-973d-3b7b03618906`, private to Maro, declares `db`).

Answers are documents in its database, collection `answers`: `{item, answer: right | work | again | note, note, at, version, by}`; `item` is `<area>-<item>` as in `areas.json`. Read them with the artifact tools (`db_list`, slug and collection). After a change, write one of your own with `by: "claude"`, `answer: "again"` and a note that says what changed: the item is Maro's turn again. After new measurements build the page and publish it to the same address; the answers stay.

In Tududi (project "Final Invoice (game)") the flights to do next are the tasks "Balance 1", "Balance 2", ... in the sections. Keep them few.

## Decided
Maro's answers in the report, 2026-12-31. Nothing of it is built yet.
- **Keep:** streak bonuses, extra goals, small print (retune), rifts (fix the fourth), encounters and passengers, odd guns and modifications (all of them), The Endless Shift, crazy missions (lab only).
- **Merge:** contraband and patrols into jobs, companies and reputation (keep the clients and the jokes), bounties with extra goals.
- **Cut:** company gifts.
- **Fly first:** module bay, co-pilot.
- **Direction: a shooter with a garage, plus freedom.** Maro: "in Privateer I liked freedom, evolving main character and missions, not trading". So companies should open different missions rather than change prices by a few percent.
- **Trade: remove the market, keep cargo in jobs and encounters.** This replaces the "Keep" in the table. Plan: https://github.com/Maretzky85/FinalInvoice/issues/1. Contraband becomes a job in the same go.
- **Open:** the three pillars in Maro's words, the budget for the extras. Drafts for the pillars: I choose where I go and who I work for; my pilot and ship grow with every flight; war is paperwork.
