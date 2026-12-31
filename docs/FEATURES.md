# Final Invoice: everything you asked for, and what became of it
State: version 22, 2026-12-26. Table 1 describes version 10; later versions follow below. IN = done, CHANGED = done differently, OUT = dropped, OPEN = waiting.

## 1. Your requests, in order
| You asked for | Result |
|---|---|
| A game like Tyrian 2000 / Raptor, top down, maybe 2.5D | IN. 3D low-poly models seen from above, drawn like a comic |
| Stages with mini-bosses, bosses at the end of chapters | IN. 20 story missions, a boss closes each chapter; 25 bosses and mini-bosses in the whole game |
| 4 places with own graphics and enemies | IN. Earth, Moon, Mars, the Ledger. Later six small systems with their own enemies and scenery |
| "Miodność" first | OPEN. Bots can say it is winnable, only you can say it is fun |
| A few ships to buy | IN. 7 ships, each with a different trait |
| Privateer buying and selling | OUT since v0.61 (Maro never used it). Cargo stays: crates pay on landing, smuggling and deliveries are jobs |
| Godot or Love2D | Godot. Love2D OUT: it has no 3D |
| Separate agents for graphics, sound, worlds | IN for the first versions |
| Ready by 22:00 | OUT. You dropped the deadline |
| Star map with bases | IN. 10 systems, 17 stations, jumps |
| Juicy destruction, tinkering with the ship, big bosses | IN. 56 weapons with levels, 20 modifications, 11 clauses on found weapons |
| Lose some, keep going | IN. You pay for repairs and carry on. Each lost attempt at a story mission makes it slightly easier |
| 3 to 4 minutes per mission, about 5 per world | IN. Mostly 2.5 to 3.5 minutes, the last Mars boss up to 5 |
| Dark humour, mercenary | IN. You are chased for invoices instead of glory |
| Tron mood | IN. The world's grid shows through; strongest in the Ledger |
| Tracker music like Lotus 3 / Tyrian | IN. Own music for each world and small system, the story and the menus |
| Combo and bonuses like Fury Unleashed | IN. Combo at 10, 30, 60, 100, 150 wrecks gives a bonus; a hull hit costs one |
| Privateer bases, jump systems | IN. Dock, bar, jobs, outfitter, ship dealer, exchange |
| Black hole missions | IN. 5 of them, with gravity that bends shots |
| Shots that do not all look the same; energy and kinetic | IN. Energy is good against shields, kinetic against armour; also explosive and ion |
| Weapons with upgrades | IN |
| Missiles | IN. 7 launchers with target lock |
| Missiles without ammunition | CHANGED at your request: tubes refill by themselves |
| Enemies with different shots | IN. Different looks and behaviour per world |
| Enemies from the sides and from behind | IN, with warning arrows |
| Story, characters, intro like UFO | IN. Drawn intro, scenes between worlds, ending, guests in bars |
| Intro too fast | CHANGED. A third of the words; the later scenes wait for a button |
| Remapping buttons, Steam Deck, 8BitDo | IN. OPEN: never tested on a real pad or Deck |
| Dock too full at first | CHANGED. Lights come on one building at a time; everything is open anyway |
| Mission 2 too easy after upgrades | CHANGED in version 10. Earth missions 2 to 5 are stronger; the first mission and the other worlds are untouched |
| Tutorial, explanations | IN. Tips from Dolores, six-page handbook, lessons on the radio |
| Readable HUD, shield as a whole-screen bar | IN. Shield = left edge, hull = right edge |
| Sounds for shield down and hull hit, like Tyrian | IN. They are never drowned out |
| Several parallax layers, like Trine | IN. Clouds, near shapes at the edges, a world below |
| Destructible ground, like Raptor | IN. Buildings break, tanks explode in chains. Wrecked buildings pay nothing (OPEN: should they?) |
| Improvements outside gameplay (all eight) | IN. Boss entrances, music that follows the fight, weather, visible damage, radio voices, invoice photo, calmer dock, new intro rhythm |
| Oversized comic POWs | IN |
| Story pass, code review, optimisation | IN, version 9, see below |
| The "5 factions" | CHANGED. There are four companies; now they are explained |
| Enter pays for something unknown | FIXED. See below |
| What overtime is | FIXED. See below |

## 2. New in version 9
- **Receipts.** Every payment shows "PAID 400 CR" and what it was for, at the bottom right.
- **Company gifts ask first.** Enter now opens an explanation; paying is a second, separate choice.
- **Overtime is explained** the first time the bar is full, and a hint returns every flight until you have used it once.
- The special and the first combo bonus are explained the first time they matter.
- Four different things were called Overtime. Now only the yellow bar is (plus the rider that charges it). The endless job is The Endless Shift.
- **Story:** the unpaid bridge now runs from the intro to the ending, with clues on the way.
- **Fixed:** a second life left most bullets on the screen; closing the pause menu could also swap your gun; low graphics switched itself back after a change of scene; a boss that died after you did took away the sad music; shop buttons slowly drifted; missions could end late while you kept firing.
- **Code:** the big classes are split into small ones with one task each, and every kind of job is its own class. 36 recorded flights are identical before and after the split.

## 3. How things work
**Overtime:** wrecks fill the yellow bar (bottom right). When it is full, press C (Y on a pad). All enemy bullets vanish. For 6 seconds you fire 1.8 times as fast with 35% more damage, use no energy and take half damage.

**Companies:** four own ports and give out extra jobs: Parcel & Peril, Grave & Sons, Mandatory Wellness, The Fine Print. Each has an opinion of you from -100 to 100.
- Jobs for a company raise it; its rival likes you a little less.
- Friends sell cheaper. At 50 you get one extra: safe cargo, no repair bill after a crash, half an overtime bar at the start, or fewer ambushes.
- At -30 and below: higher prices and ambushes.
- A gift buys 8 points, up to 40. Nothing in the story depends on any of this.

**Jobs:** story missions, and contracts: escort, salvage, demolition, train robbery, duel, bounty hunt, courier and patrol. 14 kinds of small print make them harder for more money.
**After Earth:** The Endless Shift. **Secret:** a sealed envelope.
**On the way:** 50 encounters between stations, passengers, ambushes.
**Difficulty:** easy, normal, hard. **Graphics:** three levels, lowered automatically if the picture stutters.

## 4. Never done, or waiting
- Balance outside Earth 2 to 5; the first job board with a very hard job on it, all waiting for your verdict.
- Real pad, Steam Deck, text size on the Deck, frame rate on a real graphics card.
- Pay for destroyed buildings.
- "Swoop" enemies fly slightly differently depending on the side they come from. Fixing it changes difficulty, so it stayed.
- A scene on the Moon still takes about half a second to load.
- The largest remaining classes in the code (enemy movement, star map) work but could be split further.

## 5. Version 10
Prices without signs (red = pay, green = get), "BUY NEW" instead of "ON SALE", lesson cards that stop the game, radio voices you can hear (with their own volume), stronger Earth missions 2 to 5.

## 6. Version 11
Autofire for the missile launcher (outfitter, missile slot), slimmer shots, and no more crash when you quit.

## 7. Version 12
Pay and get icons next to every price, and free gun modifications that open directly instead of hiding in the list.

## 8. Version 14
Radio voices are off by default (annoying). The outfitter has a YOUR STASH row with every stored part and the cargo.

## 9. Version 15
Price tags with a word (PAY / GET) instead of icons, and separate BUY and SELL sections.

## 10. Version 16
Item cards side by side, as in Borderlands: what is fitted against what you could fit.

## 11. Version 17
Rarity colours with light beams and sounds, named elites with traits that always drop a briefcase, and a loot screen after the mission. The rest of the wish list is in docs/IDEAS.md.

## 12. Version 18
Eleven legendary parts that break the rules, two bonuses on epic finds, film names for elites.

## 13. Version 19
Surprises in the middle of missions (audit, convoy, looter) and second forms for all big bosses.

## 14. Version 20
Bounty board, better loot and records in The Endless Shift, New Game+ ("Another Year").

## 15. Version 21
Twelve paint jobs named after 80s films and shows, and shops that open one at a time for new pilots.

## 16. Version 22
Review: handbook page "Loot and extras", bounty goals that take more than one flight, a question before a bounty is swapped, a scrolling loot screen after long shifts, your paint on the title screen, and 15 fixes from a code review.

## 17. Version 23
Close calls, your own small print on any job, three optional goals per story mission, and a customs patrol for smugglers. Handbook page "Asking for trouble". Large cleanup of the code without any change in play.

## 18. Version 24
Nine strange modifications (energy rounds for kinetic guns, kinetic rounds for energy guns, fire, frost, three viruses, homing scraps, a lottery) and eleven odd guns sold in ordinary shops: popcorn, bowling balls, bananas, paper planes and worse. Handbook page "Strange things".

## 19. Version 25
Test lab (F12: any part, any flight, any start, immortality, damage meter), Dolores answers "What should I do now?" in every port, a handbook page that explains the whole game, and a flight log for balancing.
Balance walk: fly a war with a typical ship, answer two questions, and the war adjusts until it is right. Crazy missions: by your own language model, by paste from any chat, or by dice.

## 20. Port menu, module bay, co-pilot (v30)
PORT | MISSIONS: story, side jobs | SHIP: upgrades, ships, extras, paint | TOWN: news, bar. Module bay after Earth: one talent of another ship. Co-pilot after two Moon wars: Nanny Darn, Grandma Vortex or the Goose, for a cut of the pay.

## 21. Version 27
Every kind of gun has its own flash, trail and impact. Five rock tracks with guitars (four worlds and the mini-bosses) play in every second story mission and about half of the jobs; OPTIONS → MUSIC STYLE: mixed, synth or rock. (Version 26, the new menu, waits on its own branch.)

## 22. Version 28
26 guns got their own shot sound, and special shots are heard where they land (plasma splashes, ice tinkles, the bowling ball knocks over pins).

## 23. Version 29
Enemies die by what they are made of (fuel burns, letters scatter, files fall into squares), every world's guns have their own sound, big bosses end with slow motion and a last chord, and other people's convoys and battles pass far below.

## 24. Version 31
Longer bosses that survive overtime. B (R3 on a pad) turns rear gun or sidekicks. Bigger display, size in the options. Dolores explains everything once, not during bosses, and can be told to stop. Combo bonuses say what they do. Better questions after a balance flight: five answers, the boss separately, a note. Your guns are louder. Start with ./play.sh to use the strong graphics card.

## 25. Version 33
Question boxes stay open, with what was typed, when the window changes its size.

## 26. Version 34
CREDITS on the title screen, with all licence texts. The game can be shared.

## 27. Version 36
Sell key for upgrades, and a 1 that does not look like a 7.

## 28. Version 0.37
Feedback button everywhere, MY NOTES on the title screen.

## 29. Version 0.38
Feedback can be sent over the internet, only after the player says yes.

## 30. Version 0.39
Players who agree help with recordings of how they play. A red dot on the FEEDBACK tab shows that it is on.

## 31. Version 0.41
A test version starts with one screen: what is sent, agree or quit.

## 32. Version 0.42
A question before every mission, a menu on every screen, the small print enlarged, and a Mac version.

## 33. Version 0.43
Choose the slot for a found part, side jobs that take a strong ship seriously, and hunts with changing targets.

## 34. Versions 0.44 and 0.45
Gates show the system before you jump. Arrival banners wait for you. The workshop has pages.

## 35. Version 0.46
The workshop shows the way: from an empty slot to the shelf, and back out of a level. Dolores told you so. Every note is sent.

## 36. Version 0.47
ORIENTATION: a flying lesson instead of cards that stop the war. In a real flight Dolores only talks.

## 37. Version 0.48
The game says when a newer version is out. On Windows and Linux it fetches it while you play and restarts as the new one; on a Mac a button leads to the download page.

## 38. Version 0.49
The first screen no longer comes back when a gamepad's "back" button is pressed, and says which button chooses.

## 39. Version 0.50
Variable difficulty: story missions answer a ship that is stronger than usual, and the briefing warns you. Legendary parts start on the Moon, and finds on Earth are level 1. CONTROLS has SWAP A AND B for gamepads where OK and back feel the wrong way round.

## 40. Version 0.51
The update is a wide bar on the title screen that fills up while it is fetched, and the question says what is new. OPTIONS has four tabs: SOUND, PICTURE, CONTROLS, GAME. Every gamepad keeps its own buttons. On Linux with two graphics cards PICTURE lets you choose one.

## 41. Version 0.52
In menus one push of the stick is one step.

## 42. Version 0.53
A fetched update installs itself when you quit. New buttons on the pad: shoulders change guns, B fires a missile. A small picture of the pad in flight and in the pause menu shows what each button does.

## 43. Upgrades one can see
Each of the six upgrades of every weapon adds something to its shots and to the gun on your ship. The last one is gold. Only looks: no numbers changed.

## 44. A shop you can try things in
The workshop shows levels, modifications, your own parts and the shop for one slot on one page. Every gun and level fires in front of you before you pay. SELL sells marked junk in one go and gives it back until you fly. New things bring all your money back until takeoff, 70% afterwards. When a gun fits two places, your ship shows both. All 17 shopkeepers have opinions.

## 45. A shield alarm one cannot miss
When the shield is gone, its bar pulses red and the left edge of the screen glows until a quarter of it is back.

## 46. A calmer workshop, flights one can watch
The slots come in systems (WEAPONS, DEFENSE, STASH), the part in action is in the middle, and the level bar stops at what you can pay for. A flight to another system takes about five seconds; a press hurries it, a double press does not.

## 47. The update says everything that is new
Whoever skipped some versions reads what each of them brought, newest first.

## 48. Balanced wars
The wars on the Moon, on Mars and on the Ledger are stronger, and they fit the ships pilots really have there. Strong guns no longer bring more enemy shots. Late wars have fewer enemy shots, each of them heavier: look at the enemies, not for gaps. SENIOR PARTNER hits harder instead of shooting more. Whoever wants the crowd switches on BULLET HELL (OPTIONS, GAME), at any difficulty. The pause menu and the options say which war it is and how hard.

## 49. Voices
Everybody on the radio has a voice of their own: calm or wild nonsense, or robots who read their real lines (OPTIONS, SOUND, VOICE STYLE). VOICES is at 0% until somebody turns it up.

## 50. Shopkeepers who talk, long flights that do not take long
Shopkeepers comment on what you look at. On a flight over several systems only the last jump is shown in full, and the tunnel says where it goes.

## 51. Honest numbers
The advice, the hangar and "Total earned" count right: upgrades you can pay for together, damage of the guns a ship can really carry, refunds are not income. In jobs, enemies take stronger sidekicks into account. Nothing interrupts a train robbery, and rifts are no contracts for the Founder.
