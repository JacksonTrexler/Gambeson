# w79-ai-unused: skills the AI never casts (F289)

Goal: triage the 29 never-cast skills from the skill-use sim (30 seeds, 5v5 open field), fix the AI's real gaps generically (20/80), fix the harness where it is wrong, re-run.
Diagnostic: `Tests/sims/why_unused.gd -- <skill ids>` (one unit of a class offering it, that skill alone on its bar, 2 tiles from two foes, a hurt ally beside: prints the gates - afford, reach, fits, score - and one AI turn).

## Triage (29 never cast, held >= 30; baseline reproduces the sample exactly)
| Skill | Why | Group |
|---|---|---|
| Fireball | hostile on-tile area: `foe_actives()` drops on_tile, no AI path cast area blows | (a) area |
| Death | `kills`: score() had no damage, no effects: 0; hit_chance() said a sure 1 | (a) execute |
| Megaheal | `_heal` ranks by want() alone, size-blind: Heal (first) won every tie | (a) heal |
| Stun, Interdict | cc worth = share x ONE foe blow: a whole lost turn undersold | (a) cc |
| Heckle, Jape, Haluca, Pratfall, Lurch | hostile effect debuffs: flat 1.0 whatever they do | (a) debuff |
| Mirror Image | self-only buff: `_gives()` excluded self_only | (a) self-buff |
| Starbridge, Starpanel, Starnest, Generator, Startile, Starway | Power skills: no funding without the star lattice (fund null) | (c) harness: never payable; (b) an astral map (Startile/Starbridge already cast over void by `_span`) |
| Snare | lays a trap: no AI trap-laying path | (b) chokepoints / a defensive hold |
| Gank | needs an ally beside the foe, at disadvantage unless it ambushes | (b) concealment / ambush maps |
| Shields Up! | guard facing a tile, a defensive stance | (b) a defensive order (`_defend` intent skill), ranged pressure |
| Darkstone | darkness zone (stealth) | (b) stealth / hiding maps |
| Fogbank, Well Up, Flamewall | terrain/zone shaping | (b) chokepoints, ranged duels |
| Pray | per-god (Unit.deity()); sim units have none: does nothing | (b)/(c) a unit with a deity |
| Beastshape | self transformation | (b) |
| Clairvoyance | scouting; `_scry` casts it with no foe in sight; sight is full here | (b) fog/hiders (hunt sims) |
| Humble | caps a foe's max HP: worth vs healers | (b) foes with healing |
| Brain Drain | memories: worth vs scouts/readers | (b) stealth fights |

Counts: (a) 11, (b) 12 (+ Pray partly c), (c) 6 (Star skills, also b).
Below 30 held, also never cast: Solar, Wildfire (area: covered by the area fix), Flamecharm, Flamedance, Switcheroo, Meditate, Ramut's Ire, Burning Bag, Coordinate (not triaged: under the floor).

## Fixes (shared paths)
- Area: `AI._blast()` from `_strike()`: every hostile on-tile skill whose behaviour's tile_target is `area` (Fireball, cones, future ones), aimed at each located foe's cell in reach, worth = sum of score() over foes in its footprint - friendly_fire x that over allies (and the caster where a behaviour's foresee() says it hits it: Solar) x area_odds, less wear; cast when it beats the best one-foe blow (`_pick` now returns [skill, foe, worth]). Cone (plain) gets a `foresee()` (d20 a rank + wisdom) so Solar has a worth.
- cc: `_turn()` = turn_blows x the foe's best blow (cap: own HP) replaces one blow (`_threat`, removed) in `_afflicting()`.
- debuff: `_debuff()` = debuff_worth x _turn() x harmful effects x turns (<= debuff_turns), floor the old 1.0.
- execute: score() takes `kills` as all the foe's HP; `Battle.death_odds()` (the _death contest via odds()) in hit_chance() (the forecast reads it too).
- heal: `_fit()`: x (1 - heal_fit + heal_fit x share of the loss mended).
- self-buff: `_self_buff()` joins `_gives()`; `_support()` casts it on itself when a foe could reach it within a walk (`_onslaught(.., 2)[1]`).
- harness (c): `skill_use.gd` draws as before but does not learn a skill the unit can't fund at full pools.

## Calls
- [T1] reading: Star skills never cast is the harness (no Power), not the AI; dropped from what the sim holds, draws kept so the rest of the seed is unchanged.
- [T1] reading: Solar hits its caster (d20 a rank + wisdom); the area path prices that, so a frail caster rarely fires it. Design, not AI.
- [T0] turn_blows 2.0, debuff_worth 0.15, debuff_turns 3, area_odds 0.75, friendly_fire 1.0, heal_fit 0.5 (Tuning via AiTuning defaults).
- [T1] the forecast's Death odds now real (was 100%): a visible but truthful change.
- [T2][taste] self-buffs only when threatened within a walk, not every turn a foe is in sight.

- [T1] reading: Stun, Interdict and the debuffs are now priced right but still lose to Strike at level 1 (diag: Stun 2.40 vs Strike 3.30: its -5 roll lands 30%; Interdict 2.86 vs 3.30). A balance reading, not an AI gap; left for a tuning pass (turn_blows / debuff_worth are the knobs if the AI should lean on them more).
- [T1] reading: Gank cast once in 92 held turns: needs an ambush to be worth it, as designed.

## As built
- Skill-use sim, 30 seeds, same draws: never cast (held > 0) 38 -> 25; of the 29 triaged (held >= 30): 6 Star skills no longer held (harness), now cast: Fireball 6, Death 15, Megaheal 1, Mirror Image 27, Heckle 1, Gank 1 (+ Wildfire 1, under the floor). Still never: Snare, Pratfall, Shields Up!, Darkstone, Stun, Jape, Interdict, Pray, Lurch, Fogbank, Beastshape, Well Up, Flamewall, Clairvoyance, Brain Drain, Humble, Haluca (17: the (b) set plus the level-1 balance reading above). Newly over the floor and never cast: Switcheroo, Flamecharm, Disturbance (untriaged). Heal 1 -> 4 casts.
- Timing (busy_fight 10v10 n=3, two runs each, both on merged main): unit turn mean/p95 ms before 27.7/68.3, 27.3/65.3; after 27.4/69.6, 27.2/63.0; skill turns 38.0, 37.4 -> 37.2, 37.0. Within noise. DIGEST moves (2139966876 -> 687409969): skills now cast (Mirror Image, area, Death, heal choice).
- Tests: ai_tactics_test.test_prices_a_cc (a turn is turn_blows blows; _threat -> _turn), test_wear_weighs_heals_and_supports (a loss both heals mend whole: hp 95), new test_debuff_and_death_worth, test_area_blow; ai_support_test.test_heal_fits_and_self_buffs. Mutations, each failed its test: turn_blows dropped; _debuff 0; death_odds branch off; _blast off; friendly fire counted as gain; _fit off; self-buff threat gate off.
- Diagnostic kept: Tests/sims/why_unused.gd (not in the suite).
