# w54-ai-and-rules (track G, builder, branch w54-ai-and-rules from 4d73e53)

Start: `14851 checks, 0 failed (1350 tests)`. Questions from ?740 (the floater numbers them).

## Readings
- Card items 1-7 (see brief). Standing approval: improve code/game without asking; names get ` ??`.

## Calls
- units_in(cell, r, where, exact): Battle method, units.values() order (riders in `inside` are not in it, same as the loops it replaces; members() keeps its own pool). `exact` = straight line <= r + 0.0001, else Command.tiles rounded; both rules existed in the loops.
- Left inline (not a pure range test): lure_cost (per-unit radius), evaluators (per-unit radius), _link (or follows), trap blast (`x == by or`), _share ($Units children incl. riders), Perception brood (per-unit k), pack_hunt followers (packmate predicate + sort), AI _reads/_scan (radius differs for ally vs foe).

## Done
1. units_in: Battle (_wary_check alerted, search seen, eros suspects, ping), AI (transmit, starve), aura, gank, kick, molothrus, peel, command pool, paranoia false positive, Blast.blow.
2. F234: Mirage.weight(o,c,l) (fooled 1.0, unmasked IllusionTuning.known_share 0.5 [new knob], immune 0), Battle.hazard owes it as hp, Mirage.worth() drops the illusion's `detrimental` for a viewer immune to all of them (Perception.tile). Test mirage_test.test_walkers_weigh_what_they_know (mutation: immune weight 1.0 -> fails).

3. F238/F239: AnxietyTuning.craven_hp_per_unease 0.05 and fear_reach_per_unease 0.1 (Anxiety.craven_hp / fear_reach, used in AI._herded and _flee); AiTuning.reserve_worth 0.25 and reserve_unread 0.5, AI.score adds `_reserve_worth` of foresee().taken (mid of the loss band, bounded by the Energy it reads, unread: reserve_unread of max). Tests: anxiety_test.test_craven_reach_grows, ai_tactics_test.test_true_colors (+3 checks), books_test.test_hungry (+1). Mutations on both fail.

4. F230 Battle half: Battle.with_riders(pool) (a unit's `inside` riders on its tile follow it); units_in(..., riders) used by Blast.blow and the charged blast (Battle), with_riders in cone.gd's two loops. Test battlestack_test.test_area_hits_every_rider (mutation: riders off -> [0, 8, 8] fails). HUD stack height is U's (backlog).

5. F268: Battle.PLANES [astral, void]; Battle.portitis(u) tags a living unit with either (has_tag: role/faction tags too, so every Olent) `planar` before the save; called from Incursion.arrive and Meadows._arrived (squads exploding mid-fight), not ArmyCamp (battle-start camps) or the plane's own demons. Test incursion_test.test_phases (+1 check; mutation: call removed -> fails).

6. F260: Scenes/garbulon_priest.tscn via Util/unit.py ("Garbulon Priest ??", cleric, Nemes, level 11, brave, tags evil, skills strike 2, dread 2, torment 3, catharsis 2, doom 2; placeholder sprite Units/GarbulonPriest.png #7a4a8c). The AI plan for Dread already exists (w48: Valuation price of unease via Torment, AI._radiate, no new branch); verified by dread_test.test_garbulon_priest_plans_dread (mutation: Torment rank 0 -> fails). Placement: Army.scenes() scans Scenes/*.tscn, so the priest joins Bedlam's, Arena's and armies' Nemes pools by faction (as a report: not tagged general) with no scene edit.
7. Tests/sims/flow_watch.gd (+ .uid): baseline in docs/plans/w50-battle-flow.md Round 4. Deterministic per seed.

## Calls (F234)
- Reading: the status quo was a flat 1-tile dread (the composed tile's `detrimental`) for EVERY reader, even the caster's side that sees through it. Now what a walker avoids follows what still bites it: "allies who know" (immune) cross it free, unmasked ones avoid it at half the damage, fooled at all of it. Card said "allies avoid"; the card's own reading kept for unmasked/fooled, immune no longer detour. known_share 0.5 a guess (knob).

- F238: unease RAISES the craven HP line and the fear reach (an anxious craven flees sooner and sees danger farther); the existing damp on the ally-seeking reach (Social.weigh) stays. Sycophant reports not touched (card).
- F239: only the AI half built. The HUD's Energy bar loss band is HUD.gd (track U): foresee().taken {lo,hi} is the data; backlog line added. The AI's "band" = the middle of lo..hi.

## Next
full suite, tool checks, launch log, report.

## More calls
- Garbulon Priest on Nemes (the foe side of the museum tests and Bedlam's third party), not a new faction: no faction row for one unit; `evil` as the card asks.
- Not `general`-tagged: it fills reports in Bedlam's Nemes party, never leads one, so the marshal still leads.
