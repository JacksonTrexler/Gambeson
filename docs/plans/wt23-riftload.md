# wt23-riftload (?884 w95-rift-ranks, ?981 cold-load remeasure)

## Task 1: Rift ranks IV and V
- Found: `Battle.rift_difficulty` clamped 0.5 x rank at 1.5 (rank III) while Rift max_rank is 5; rank_impact past III bought nothing. Roster = Formation.count (3 units x d, rounded): rank III 5 demons, 3 turns x d ceil.
- Built: consts `RIFT_STEP` 0.5 and `RIFT_CAP` 2.5 beside the function; IV = d 2.0 (6 demons, 6 turns), V = d 2.5 (8 demons, 8 turns). Rift describe's "at most III" now reads the cap (RIFT_CAP / RIFT_STEP).
- Test: `pockets_test.test_rift_ranks` (difficulty and turns strictly rise 1..max_rank). Mutation: RIFT_CAP 1.5 -> 4 checks fail; reverted.
## Calls
- [T0] Raise the clamp (linear, cap 2.5) rather than cut max_rank: the data keeps its 5 ranks, the growth stays linear, and both numbers are knobs. No sim: the roster is count-only (same formation, repeated), so IV/V are a bigger undine-and-sirens pack, no new unit types.
- [T1] Cap = max_rank x step, so a rank-V Rift is the old rank-III one scaled 5/3; if V proves too hard it is one constant.

## Task 2: cold battle load, re-measured
- Method (?979, wt21-loadmem Task 2): `S/driver-firstload.gd -- noprewarm` windowed on this tree (busy_fight 40x30 field, fresh process, no disk atlas, no prewarm, one GroundLayer.over).
- Result: **612 ms M3 | 2449 ms target (x4)**, next frame 31 ms, 568 signatures. ?979: 638 | 2553. After `Scenario.terrains_in` the cold no-prewarm path is unchanged within noise (the driver paints its own field, so warm_first is not on its path; Entry/ArenaScreen call it before the load in the game).
- No code changed for it.
- Test updated to the new rule: `route_test.test_rift_look` (rank 4 via rho_up: difficulty 2.0, 6 turns, was 1.5 / 5).
