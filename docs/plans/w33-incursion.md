# w33-incursion (Wave 33 card 4): Olentian Incursion
User: "building off army squad used for astral envoy, nee scenario Olentian Incursion to test out squads / armies ... players defend, then return to material portals in the void. The void has no stars, it creates gravity throughout the astral: astral platforms orbit around clouds of void. No light escapes the void: sky / pit tiles are nebulous and shapeless."
## Plan
1. Tag `gravity` (mechanic.py), tiles Void Sky + Void Pit (tile.py, `--human`: the user's words), nebulous starless art.
2. `Scripts/VoidTuning.gd` + `Tuning/void.tres` (knobs), `Faction.stance()` (per-scenario override of neutral/aloof on a copy).
3. `Armies/olent_vanguard.tres` (Olent template; martial), general `Olent Warden ??` (unit.py).
4. `Scripts/Incursion.gd` (child of Battle; lays rings round clouds, musters the army, gravity, phases, exit portals) + `Scenes/olentian_incursion.tscn`, `_play.tscn`, Entry scenario.
5. Glossary (docs/g-glossary.md), test, screenshots, encounter-feature rows.
## Calls (guesses; each a question for the user)
1. **Gravity (the host's guess):** tag `gravity` (the user's word, no ??) on Void Pit. As a side's turn opens, each of its units that is *loose* (standing on a void tile, or carrying a tag in `loose`: `floating`) and within `radius` 9 tiles of a gravity tile is drawn `pull` 1 tile toward the nearest one by `Battle.displace()` (tag `gravity` rides on `driven`), onto the core and not beside it (the aim is a tile past it); a unit already on a gravity tile stays. Reading of "loose": the `loose` tag list (floating), over footing too. A flier is not loose unless it is over void. Fall-through is the existing `_fall_through()`: a pulled unit with no footing where it ends dies. Knobs: `Tuning/void.tres` (pull, radius, loose).
2. **Darkness:** one permanent `dark` Zone (turns 99999, faction null: no side's turns wear it) over every void tile, level `sky_dark` 1 over Void Sky and `pit_dark` 3 over Void Pit; map `gloom` 1.4. Void ground reads "Unknown ground: hard to make out" (concealment), the Overlay washes it black (Overlay.weather_shade). Prayer to Sol clears dark zone cells as it does elsewhere.
3. **Tiles:** Void Sky (open void between platforms) and Void Pit (a cloud's core: also tags `pit`, so Kick can send a foe into it, and `gravity`); both `void`, `detrimental`, enter 99. User's words, no ??. Placeholder art drawn by a script: smooth periodic noise, deep violet-black, no stars. `pit` had no colour (`mechanic.py color pit "#3a2a70"`).
4. **Layout** (all `VoidTuning`): map 50x32; 3 clouds (core radius 2 of pit, moat 1 of sky, ring 2 wide of stone), centres (10,16) (26,9) (41,21), joined in a chain by 1-wide causeways; the party lands on the first ring on the side away from the next cloud, with its companions (the Envoy's 7 roles, Wayfarers) round it; the army arrives on the last ring; the portals lie on the last ring, the side far from the army's arrival, 5 tiles apart.
5. **Olent as attackers:** `Faction.stance(neutral, aloof)` returns a copy; `Incursion` fields a copy with both false for its squads and `lasting`; `Factions/olent.tres` untouched (neutral and aloof, as in the Envoy). Generic, so another scenario can field a side in another stance.
6. **Army:** `Armies/olent_vanguard.tres` "Olent Vanguard ??" (martial focus, 1/3 outside; Olent Warden general, Olent Knight commanders; spearman, shieldbearer, archer, mage, scout troops). New unit `Olent Warden ??` (fighter 8, void hammer, strike / shields up / tenacity 2; placeholder sprite). `army_scale` 0.8 of squad budget at difficulty 1 (squads of 4-6; 20 heads incl. general at seed 3). Squads muster at the start, one entity each off screen, close on the party 2 tiles a turn on the Olent's turns and explode where one of the player's side perceives them, on the platform nearest (units the offsets left on void are moved to footing). Scried squads explode too. The Olent initiative is 0 in the order (nobody standing when it was rolled), as the Meadows' demons: they go last.
7. **Phase 1 to 2:** phase 2 starts when no army head is left (squads off screen plus units alive; a Downed unit counts until it succumbs). The Olent stay in `lasting`, so beating the army does not end the battle. The portals are dormant marks (PortalMark turns -1) from the start and open at once (no delay knob). A unit of the player's side (or an ally) on an open portal, or walking over one, calls `Battle.escape()`: one is enough, as in the Meadows. Reused: `Battle.objectives`, `Battle.escape`, `PortalMark`; no new generic hook.
8. Names: user's, no ??: Olentian Incursion, Void Sky, Void Pit, gravity, void. AI-made with ??: Olent Vanguard ??, Olent Warden ??. The objective lines ("Hold against the Olent: n / N down", "The portals are open", "Reach a material portal") are plain words.
9. No difficulty wiring (Game.difficulty / Gamut's Tower): the scenario runs at difficulty 1 unless the scene's `difficulty` is set.

## As built
Files: Scripts/{Incursion,Gravity,VoidTuning}.gd, Tuning/void.tres, Scenes/olentian_incursion{,_play}.tscn, Terrain/void_{sky,pit}.tres + Tiles, Armies/olent_vanguard.tres, Scenes/olent_warden.tscn (+Units/OlentWarden.png), Scripts/Faction.gd (`stance`), Scripts/Entry.gd (scenario "Olentian Incursion"), Tags/Glossary (`gravity`, pit colour), docs/g-glossary.md (The void).
Test: Tests/incursion_test.gd (test_field, test_gravity, test_phases; 18 checks). Mutations: Gravity.pull made a no-op -> test_gravity fails; Faction.stance forcing neutral -> test_field, test_phases fail.
Suite: 13395 checks, 0 failed (1201 tests). Launch log: only "resources still in use at exit".
Screenshots (movie maker, driver-incursion.gd): scratchpad/shots-w33-incursion/{landing,overview,arrived,gravity,open,exit-overview,won}.png. Looked at: the rings and cloud, the dark ground reading "Unknown ground", the objective panel changing, 20 Olent arriving as squads, a floater drawn onto the core, the portals open line.
Undone: no Game.difficulty wiring; the Envoy still places its Olent by hand; sprites placeholders; portals open instantly; the whole-map overview is cut by the fog of war (unseen ground black); `Gravity.sources()` scans once (no rescan on terrain change); no HUD readout of gravity.

## Encounter-feature table rows (docs/plans/w32-encounter-polish.md audit; new column Olentian Incursion)
| System | Olentian Incursion |
|---|---|
| Hybrid checks | - (Olent are martial / magic by class) |
| Fog looks / fog of war | Y (limited sight is off, but the void is dark: ground reads Unknown) |
| Brainfog | - F |
| Evasion, Rest | Y (default) |
| Memories / Locales | - F (no Locales on the rings yet) |
| Squads | Y NEW (an Army's 3-5 squads, off screen, explode on perception) |
| Armies | Y NEW (Olent Vanguard: general, commanders, strength-scaled squads) |
| Bellows | - |
| Scout | Y (Olent Scout in the squads) |
| Sting (Venomous) | - (no brute or jelly in the Vanguard) |
| Olent (aloof void) | Y NEW (as attackers: a stance copy of the faction) |
| Darkness / light | Y NEW (permanent dark zone over the void, gloom 1.4) |
| Forced movement / fall-through void | Y NEW (gravity pull, Kick into a pit) |
| Objectives / exits | Y (Battle.objectives, Battle.escape, PortalMark) |
| Reeds / brush screen | - |

## Fix (w33-incursion-fix, ?506 to ?508)
- ?506 Olentian Incursion: army count never negative (w33-incursion-fix): The objective read '-1 / 20 down' (a screenshot): the army's heads still to beat were counted as every unit on the Olent's side, so one more Olent (the screenshot driver's floater) made it exceed the muster. `Incursion.heads` now lists the units its squads exploded into and `left()` counts those, plus squads off screen; a unit that finds no room to stand when a squad explodes is taken off `total`. An Olent that is not of the army (a reinforcement) does not count. Test `incursion_test.test_phases` (mutation: counting every Olent fails it).
- ?507 Olent initiative shows the army (w33-incursion-fix): The side list read 'Olent 1' with 20 on the field: the Olent rolled no d20s (nobody standing at the roll), so its figure was only a unit's bonus. New `Battle.reserves` (per lasting side: heads still off screen); `roll_initiative()` rolls a d20 a head for them, and `Incursion` sets it to the army's head count. The side's figure now reflects the army (about 77 to 205 by head count), so the Olent can now go FIRST in the order (they used to go last, ?505): they close in at the start of round 1 instead of after the party. Reverting: drop the `battle.reserves[invaders] = total` line. A guess for you to confirm.
- ?508 Army arrives at a distance (w33-incursion-fix): 'A defence should open with distance.' New knob `VoidTuning.standoff` (6 tiles, `Tuning/void.tres`): when a squad explodes, it anchors on the nearest platform at least standoff + 1.5 x its offset spread + 1 from every unit of the party, and a unit left on void is moved to footing at least standoff from them (the nearest footing if none is). The army was already mustered about 30 tiles away; the adjacency in the screenshot came from the driver forcing arrival next to the party (a scried or perceived squad close by). Test: an arrival forced beside the party stands at least the standoff away. Screenshot scratchpad/shots-w33-fix/arrived.png (army across the cloud, 'Olent 77', '0 / 12 down'). Open: the ring is narrow, so a squad forced to explode in a small area can lose units that find no room (now not counted).
