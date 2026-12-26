# Weapon data: exact meaning of the fields
Nominal DPS = dmg × rate × sum(shot mults). Energy/s = energy × rate (once per volley, not per pellet).
Levels accumulate: a level only lists what changes.

| kind | how the ordinary fields are read |
|---|---|
| bullet | each shot = one projectile. `life` s (default: until off screen), `pierce` extra targets, `splash` radius: full damage to the target, half to others |
| homing | bullet that steers to the nearest enemy; keeps flying straight without one |
| wave | bullet that widens while it flies: half-width = `size` × (1 + 1.5 × age in s); hits each enemy once |
| lightning | each shot hits the nearest enemy within ±35° of its angle (range about 14), then jumps `pierce` times to the nearest enemy not yet hit within 6 units, 80% damage per jump |
| beam | one line per shot from the ship to the edge; `rate` = damage ticks/s, `dmg` per tick to everything in it, `size` = half-width. Special beams last `life` s |
| mine | flies at `speed` in its angle, slows to a stop within 1 s (reach = speed / 2), then stays there; explodes (`splash`, full damage to all) on contact or after `life` |
| orbit | each shot is a blade: [orbit radius, start phase deg, mult]. `speed` = deg/s (negative = other way), `size` = blade radius. An enemy touched by a blade takes `dmg` at most `rate` times/s per blade. Always on while firing or not; upkeep = energy × rate per s. Special orbits last `life` s |
| bomb | special. `splash` 40 = whole screen: `dmg` to everything and all enemy bullets removed |

Specials: one use = one volley, costs 1 `ammo`, no energy, then `cooldown` s.

## New fields (6)
- `return`: true. The projectile flies out for `life`/2 s, slowing to zero, then flies back to the ship accelerating to `speed` and disappears there. Its hit list is cleared at the turning point, so every enemy can be hit once per direction.
- `bounce`: n. The projectile reflects off the left, right and top playfield edges up to n times instead of leaving.
- `split`: n. On its FIRST hit a projectile spawns n small bullets (45% `dmg`, 70% `size`, `life` 0.5 s) evenly spread over ±50° around its direction, starting at the hit point and ignoring the enemy just hit. Children do not split.
- `gravity`: strength (units/s²). For kind bomb: instead of an instant blast, a ball flies up at `speed` for 1 s and stops. For `life` s everything within `splash` is pulled to it (small enemies fully, medium half, large and bosses not at all) and takes `dmg` `rate` times/s; enemy bullets within `splash`/2 are eaten. It ends with a blast of 6 × `dmg`.
- `block`: true. For kind orbit: blades remove enemy bullets they touch.
- `stun`: s. For kind bomb: every enemy hit stops moving and shooting for that long (bosses 40% of it).

## Visual only
- `model`: the sidekick pod shown next to the ship ("pods/<weapon id>", sides only).
- Projectile models in models/pods.gd: missile, rocket, mine, saw, blade (boomerang), goldblade, plus hole/moon for the gravity bombs. Noses point to -z.

## Gravity fields (rift loot, play/gravity.gd)
- `curl`: k. Shots curve back over the ship's axis and meet about 2 / k seconds away.
- `tug`: {r, pull}. The projectile drags enemies along (small fully, medium 45%, large and bosses not).
- `stop`: s. For kind bomb: time stands still for everything but the player; frozen enemy bullets are pocketed as coins.

## Damage types (`class`; default by kind, see Arms.cls)
| class | shields | armour (`plate`) | feeds on |
|---|---|---|---|
| energy | x1.5 | x0.75 | generator |
| kinetic | x0.5 | x1.25, ignores flat `armor` | magazine: `mag` volleys, `reload` s, no energy (orbits still use energy) |
| explosive | x1 | x1 | generator |
| ion | x3 | x0.5 (bare hull x0.6) | generator |

Nominal DPS of magazine guns includes the reload pauses (Arms.uptime). A gun also reloads after 0.7 s without firing; Overtime reloads three times as fast.
Enemies: `"shield": 0.35` = that share of the hp is a shield (blue bubble); `"plate": true` = armour (steel corners; default for `armor` > 0). Rivals: `shield` in points.

## Looks
`skin` = projectile picture (play/skins.gd, play/shot.gdshader). It also picks the family of effects: muzzle flash, trail and impact (play/flair.gd); `fx` = another family, by name. `sfx` = shot sound, `land` = landing sound (audio/land_<name>.wav; default: the family, silent if there is no such file). Purely looks and noise: hits use `size`. Enemy guns take the look of their world (Skins.HOUSE) unless the gun has its own `skin`.
Colours: energy cyan to violet, kinetic brass and white, enemies warm with a dark outline.

## Main guns, modifications, missiles
- Slots `front` and `front2` both take front guns; only `Player.active` fires, the other one reloads (Player._holster). Pay and strength count the stronger one only.
- data/mods: `tier` 3/5/7, `mul`/`add`/`set` on weapon fields, filters `kinds`, `classes`, `mag`. Arms.mods_for picks the same three per gun and tier; stored in the part as `mods: {"3": id}`; free to change.
  Extra fields: `crit` chance of triple damage, `again` strength of an echo volley, `vamp` share of damage returned as shield, `adapter` no weak side.
- Slot `missile` (missile.json): `rack` tubes, each refills in `reload` s, no ammunition. `lock` s until full lock (x1.5 damage), `spray` = one target per missile, `accel`/`top` speed, `turn`, `stun` s within `splash`.

## Enemy shots
The picture decides the behaviour (Skins.WAY): shell, dart, skull go partly through shields; moon and swirl curve; star hangs back, then hurries; bit: one in eight stops and darts at you; stamp stop and go; button bounces off the sides; bingo weaves; letter slows the ship; checker may split; arrow is worse for shields, better for hull. Per gun: `skin`, or `way` for another behaviour ("" = plain).

## Legendary parts (legends.json, gear/legends.json; rules in play/quirks.gd)
`legend`: never sold or offered, always orange. `quirk`: the text on the card. `worth`: real damage on one target / nominal damage.
Rules: `chill` s + `shatter` n, `copies` n, `rampup` + `fee` (chance of a coin), `wrap` n, `gamble`, `payer` (most kills counted), `leash`, `reflect`, `dance` deg; shield `nova` s, generator `surge` s.

## Odd guns (odd.json) and what hits leave behind (play/plague.gd)
`odd`: the text on the card; the gun is sold and found like any other. Rules: `soak` n (swallows n bullets, +25% each), `pop` n (ends in a ring of n), `pyramid` n (each hit recruits two, n deep), `strike` (stronger per enemy hit).
On the enemy, from guns or modifications: `burn` / `venom` share of damage over time, `volt` share to two neighbours, `chill` s, `virus` spread | bug | turn, `bits` n homing scraps on death, `lucky` a random one per hit.
