# w77-lure-hotspot: lures found once per search, not per stride

Goal (queue): `Unit.lends` was the top loose cost; fix at Battle's caller, DIGEST unchanged.

## Readings
- The queue says `lends(&"lure")`; the call is `lends(&"placate")` in `Battle.lure_cost()` (IllusionTuning.lure_cost; Beautiful Boy), run by `stride()` once per stride: `units_in()` asked every unit `lends` + `stat`.
- Callers by stack (`busy_fight 20 n=2`, 6872 `lure_cost` calls): route's cost_of 4667 (in a stretch), travel->walk 1165 (loose), plan_evasion 1040, other 0.

## Calls
1. **A search scope, not a dirty list.** `_lure_open()/_lure_close()` (counted, nests) wrap `walk`, `route`, `reckon_reach`, `plan_evasion` (all only read units). Inside one, the list of living placate lenders with their rounded placate stat is built on first use (`_lure_list()`) and kept; outside one every call builds fresh (as before), so nothing is carried between searches: a lure that appears, dies or moves is seen by the next one. `_lure_close` at depth 0 drops it. Each wrapper has one exit (plan_evasion got a thin wrapper `_plan_evasion`).
2. Per stride still live: `o != u`, `o.is_alive()`, `hollow(u, o)` (depends on the walker), `o.cell` (so a lure moved within a scope is read where it is). Only the lender set and reach are held.
3. Scope not widened to a turn: a turn holds summons, deaths and moves; every mutation site would need to drop it (the w76 call 1 reasoning).
4. Test: one (`illusion_test.test_lure_found_per_search`) for the rule "found per search, dropped with it". Mutations: `_lure_close` not dropping the list fails "the list goes with the search"; keeping the list outside a scope fails "inside a search: its lure is found" (a lure that appeared after an earlier empty ask).

## Measured (`Tests/sims/busy_fight.gd -- 20 n=2`, M3, temporary counters, removed)
| | before | after |
|---|---|---|
| `lends(&"placate")` calls | 204834 | 38611 |
| `lure_cost` 6872 calls | 365-373 ms | 109-111 ms |
| unit turn mean / p95 | 34.0, 32.4 / 87.9, 76.1 ms (noisy) | 31.7, 31.3 / 81.2, 77.9 ms |
| DIGEST | 1536689579 | 1536689579 |
(DIGEST differs from the w76 plan's 3592098400: perception changes landed since.) ~260 ms of ~14 s AI time: ~2%, not the 169k/28% w76 read as the hotspot (w76's counts were all `lends`, whatever the stat).
Remaining 38.6k lends: each scope builds the list once (40 units).

## Suite / soak
See report (below once run).
