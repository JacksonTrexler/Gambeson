# w51-pack-and-compose (track G, wave 51)

Card G: AI opens with Pack Hunt; followers close in; wolf variants + Ranger wolf pet; Beasts ?? path; abstraction pass (docs/plans/w51-compose.md). Words: docs/agents/answers-2026-12-12b.md.
Baseline 14777 checks, 0 failed (1332 tests) on dc667b5. Final 14798, 0 failed (1335 tests).

## Calls (each a question for the host)
- Close in = a knob, not Pack Hunt's: `Battle.close_in()/closing()` (free steps, pure BFS over free, standable, trap-free, non-detrimental tiles, shortest first), `free_strike(u, foe, close)` and `grant_interrupt(..., aim, close)`; Pack Hunt feeds it `PackTuning.close_in` (2 tiles; 0 = sit out as before). The step is free (no movement or AP, as a push is), announced by `Battle.traveled`, arrives through `_arrive()`.
- AI opening: `PackHunt.forecasting()` adds, to the use's worth, P(a roll lands) x each would-be follower's expected blow (damage x its odds as the holder reads them); not inside an interrupt or a chase loop. `Behaviour.leads()` (new hook; Pack Hunt true) puts a holder ahead of the kin that follow it in `AI.in_groups()` (leaders keep their order).
- Pack Hunt itself bears the `pack` tag (its holder is a packmate of every other holder: a Ranger runs with wolves; Beasts monsters call each other in). Alternative was no tag; chosen so the Beasts path works with no extra skill.
- Wolf cast: `Alpha Wolf ??` (lvl 6, Pack Hunt II, `wolf_alpha`), `Wolf Pup ??` (lvl 1, pack tag only, `wolf_pup`), `Wolf` (`ranger_wolf`, the user's word, Ranger pet, loyal, Strike only). All use Units/Wolf.png. "A wolf pack" formation: [alpha, wolf, pup, wolf, pup], 3-5.
- Ranger wolf pet: Pet's `DOG_GROUND` became `KENNELS` {dog: tall, wolf: rough}: rough ground calls a Wolf (before the Beastshape forms, so rough ground no longer calls a Mole). Ground choice is a guess.
- Beasts ?? path: Trees/monster_beasts.tres (Pack Hunt as its opener) as a fifth..sixth Path tab on Monster. Side effect: Thesis of Theseus offers it and an NPC Monster side lacking paths may take it (thesis and monster tests updated: choices list, "one of the four", Beasts ?? in PATHS).
- Abstraction: see docs/plans/w51-compose.md (lifted 1-5, rest backlogged).

## Done (commits on the branch)
1 close in (+test_close_in; mutation: close not passed to the interrupt -> 3 fail). 2 AI forecasting + leads (+test_ai_opens; mutations: no forecasting bonus, leads false -> both fail). 3 wolves + Ranger pet + formation (+test_wolves). 4 Beasts ?? tab. 5 abstraction lifts (describe bridge x52, Prep.s x35, Behaviour.spans, AI._this_turn; text dump of every skill/behaviour at ranks 1-4 identical).

## Tests changed
pack_hunt_test: `_pack(r, close=0)` keeps the old sequence tests at close_in 0; +3 tests. monster_test: PATHS gains Beasts ??; the unpicked NPC now takes Beasts ??. thesis_of_theseus_test: choices list, "one of the four". No test deleted or weakened.

## Next
Backlog items under `## w51-pack-and-compose` in docs/plans/duet-backlog.md.
