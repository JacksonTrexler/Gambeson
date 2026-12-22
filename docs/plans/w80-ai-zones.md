# w80-ai-zones: shared AI paths for the skills it never cast (F289)

Goal: the 15 skills the w80-sim-maps scenarios showed never cast get cheap shared scoring paths (20/80), not per-skill branches.

## Readings (verified in AI.gd)
- Snare, Fogbank, Well Up, Flamewall, Darkstone: no path. `_blast` takes hostile `area` skills only; tile zones (Fogbank, Well Up, Flamewall) had no footprint(); Darkstone is kindly; Snare is `Skill.lays`.
- Shields Up!: cast only by `_defend` (a DEFENSIVE order). No self-directed path.
- Pray: no Behaviour; `_radiate` (self-only, effectless) already admits it but nothing priced it (value 0).
- Beastshape: `_self_buff` needs no behaviours and `_gives` needs effects; `_radiate` admits it, worth 0.
- Clairvoyance: `_scry` gated on `last_seen` empty: once sighted, never again.
- Humble, Brain Drain: no effects, no damage, not cc: score() value 0.
- Starpanel/Starnest/Generator: build a Power grid; Starway: portal pair, a void crossing.

## Shared paths (as built)
- Zone/trap: `Behaviour.leaves(c)` -> {turns, worth/turn/unit} (fog_bank, well_up, flamewall, zone) + `footprint()` for fog_bank, well_up, flamewall (apply_at now walks it; also the HUD's aim preview). `AI._lay()` from `_strike()` after `_blast()`: candidates = the zone_foes nearest foes' cells and their approach lanes (Battle.line to the nearest of u's side) within reach; worth = worth x (foe-turns in footprint, up to zone_turns, + zone_lane x turns per foe whose lane crosses it) - friendly_fire x own side's; kindly zones the other way; x area_odds, less wear; `laid` meta: no re-laying live cells. Traps (`Skill.lays`) priced in `_leaves()` (dice x times x rank + bonus + mod + a wound tick, one turn). `Suggestion.aim_for()` picks zone/trap tiles through it (only/probe as `_blast`).
- Guard: `AI._guard()` at turn end: skills with a `guard` behaviour (found once a skill), faced at the foe with the biggest blow; worth = guard cut x a turn of blows (turn_blows x _blow) of each foe that reaches it before its next turn in the 90-degree cone; cost = cost points + wear (leftover AP free). A version weighed against its last blows (an extra _pick) cost 0.7 ms a turn and spent prediction guesses: dropped. `_foe_reach()`/`_first_turn()` lifted out of `_onslaught()`.
- Prayer: `Battle.pray_worth(u, r, target)` beside `pray()` (one match per god: what it would act on now); `_radiate` adds pray_worth x it for `prays` skills. `_radiate(.., spare)` runs again as the turn ends with AP unpriced, only when the first pass found a skill priced out by its AP alone (meta `spare_radiate`).
- Self form: `beastshape.foresee()` worth (traits x turns x FORM_WORTH - LOST per hostile skill locked); `_radiate` prices it.
- Scry: `_scry` casts whenever no foe is in sight and no clue (lost or hidden foes too), then the unit still hunts.
- Debuff role: `foresee()` key `harms` (Battle._foresee sums it): Humble (share cut x its turns), Brain Drain (fail odds x rank); `_debuff(.., more)` adds them (cap debuff_turns); x `_role()`: 1 + debuff_role per healer (`_mends`) and per caster (magical/divine skill) it reads.
- Star: `star_place.spans()` = &"pair" for Starway; `_span` opens a starway from its startile to the first startile past the gap.

## Calls
- [T0] AiTuning: debuff_role 0.5, pray_worth 3.0 (2.0 never paid Pray's 2 AP + 2 cost at rank 1), zone_turns 3, zone_lane 0.5, zone_foes 3. Behaviour guesses: FOG_WORTH 0.5/rank, WATER_WORTH 0.5/rank, Flamewall 4.5 + wis mod, LEVEL_WORTH 1.0/level (Darkstone), FORM_WORTH 2.5, LOST 0.5.
- [T1] reading: the acceptance line "guards a threatened ally": Shields Up! is the only guard skill and guards its user; tested as "guards when threatened".
- [T1] reading: the role factor applies to every debuff (Heckle etc. too), as (6) asks.
- [T1] reading: Starpanel, Starnest, Generator stay player-only: they build a Power grid the AI has no model of; not a small `_spans` extension. Starway was (pair).
- [T2][taste] Beastshape goes through `_radiate` (self-only foresee worth), not `_support`'s effect-based self-buff gate: it has no effect to check for.
- [T2][taste] guard raised at turn end with leftover AP, not weighed against blows: blows first, shield after.
- [T2][taste] after scrying, the unit still walks toward the last sighting (was: scry instead of walking).
- [T1] the laid meta lasts 2 x the zone's turns of `turns_begun` (two sides); a guess past more sides.

## Tests (seam, each mutation-checked: broke the rule, saw it fail, reverted)
- ai_tactics_test.test_lays_across_a_lane (+ aim_for picks the same tile): lane count zeroed -> fails.
- ai_tactics_test.test_guards_when_threatened: guard cut 0 -> fails.
- ai_tactics_test.test_prays_when_it_helps: pray worth dropped -> fails.
- ai_tactics_test.test_debuffs_the_healer_first (+ Humble on a hurt healer > 0): role factor 0 -> fails.
- ai_support_test.test_scries updated to the new rule (sighted then hidden: scries again; a foe in plain sight: doesn't): old gate restored -> fails.
- Sim: `skill_use.gd` gives a Pray holder a pantheon god by its name's hash (was Eros for all: nothing to calm); draws unchanged.

## Calls (later)
- [T1] reading: Shields Up! still 0 casts: units spend their AP on blows (3 AP guard, ~1 left); a guard at rank I (30%) only beats a blow against 2+ threats. Balance, not a gap.
- [T1] reading: Pray still 0 casts (120 held): at rank I most gods act on 0-1 things (Sol: no darkness, Eros: no suspicion, Drael: cap r); priced and cast in its test. Organic.
- [T1] reading: Humble, Brain Drain still 0: priced now (diag: Humble 0.72 vs Strike 0.40) but the warlock's Hex wins; Humble is melee reach (1.2). Balance.
- [T1] reading: Starway 0: needs its caster on a startile with another past the gap in sight; rare in the stars map.
- [T1] reading: Haluca, Judgement, Nadira, Send Off, Smite, Sting went from 1-3 casts to 0: seeds shifted (zones cast, gods), counts within noise.

## As built: results (skill-use sim, all 6 scenarios, 3 seeds; before = origin/main tip)
| Skill | before held/cast | after |
|---|---|---|
| Snare | 128/0 | 174/61 |
| Fogbank | 70/0 | 103/4 |
| Well Up | 46/0 | 47/3 |
| Flamewall | 159/0 | 196/21 |
| Darkstone | 80/0 | 123/33 |
| Beastshape | 26/0 | 31/7 |
| Clairvoyance | 64/0 | 78/5 |
| Shields Up!, Pray, Humble, Brain Drain, Starway, Starpanel, Starnest, Generator | 0 | 0 (readings above) |
Never cast overall: 36 -> 33.

Timing (busy_fight 10 n=3, interleaved with origin/main on a loaded machine, 4 pairs): unit turn mean main 27.7/27.1/29.1/28.8 (28.2) vs branch 28.1/30.2/28.0/29.6 (29.0); p95 63-70 both. Within run-to-run spread. Profiled: _lay 0.26 ms a turn, _guard 0.1.
DIGEST (busy_fight 10 n=3): 687409969 -> 3766902015 (zones, guards, scries, form cast).
Suite: 15732 checks at start (before merge) -> 15771, 0 failed.
