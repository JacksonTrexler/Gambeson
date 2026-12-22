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
- Guard: `AI._guard()` at turn end: skills with a `guard` behaviour, faced at the foe with the biggest blow; worth = guard cut x blows of foes that reach it before its next turn in the 90-degree cone; cost = cost points + wear (leftover AP free). `_foe_reach()`/`_first_turn()` lifted out of `_onslaught()`.
- Prayer: `Battle.pray_worth(u, r, target)` beside `pray()` (one match per god: what it would act on now); `_radiate` adds pray_worth x it for `prays` skills.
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
