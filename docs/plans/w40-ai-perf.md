# w40-ai-perf (Card A): AI hot paths

Goal: the Olent Brute "keeps away" turn (4.9 s in w39; 9-10 s here) and Bedlam / busy_fight p95 over the 200 ms target budget.

## Profile (profiling-godot method: temporary #PERF accumulators, stripped)
- Brute turn: `Opportunist` keep-away -> `_away` -> `_retreat(safe>0)` -> `_claimed`: one `_retreat` per ally still to move, each walking every tile of its (2r+1)^2 box (`b.walk(expected)` 2.9 ms each, 1 s per ally).
- Inside `walk(expected)`: `read(u, c)` per tile and `read(u, o).located()` per unit on the line, uncached; `_retreat` ran outside any `Unit.begin_read()` stretch (every `stat()` rebuilt effects); `gap` mapped a lambda over all foes for every `_room` neighbour.
- Rest of a turn (Bedlam, 640 turns, 19 s): `_strike` score 22% (`score()` 2.6 ms: `damage_range` 0.9, `hit_chance` + `attack_odds` 1.4 computed twice, `hit_tags` 0.7 of it `deity()` and `ambushes`), `b.cast` 23% (8.8 ms a Strike, spread over `_chain`, the checks before it and `lends()` scans outside a stretch), `_reads` 17% (49 reads a turn).

## Calls (all exact: same decisions, less work)
1. `_retreat` runs in a read stretch; `gap` memoised per tile (plain loop, not map/min).
2. `_retreat` asks the claim only on a tie of the four-part key (lazy: `tied` list, first unclaimed wins, else first), same pick as the eager 5-part key.
3. `_claimed` skips allies whose reach can't overlap u's (Chebyshev > both reaches), and runs the nearest `AiTuning.claim_allies` only. New knob `Tuning/ai.tres` (`Scripts/AiTuning.gd`): `claim_allies = 4` (a guess; the only non-exact change, bounds the worst case).
4. `Battle.walk(expected)` and `_route` use `_tile_read` (the stretch's tile cache) and a new `_located(u, o)` (stretch cache of `read(u, o).located()`, keyed by both cells) instead of fresh reads.
5. `Unit.deity()` kept for the stretch (`held`/`hold`): `hit_tags` asks it for every skill x target.
6. `AI.score`: one `attack_odds` gives the chance and the glance share (`hit_chance` is its first element for a plain attack roll); `_strike` finds its foes once, not per skill.

## Numbers (M3, this machine; target = x4; budget unit turn 200 ms target / 50 ms here)
Bedlam `n=3 rounds=8` (941 turns), here mean / p95 / max ms:
- before: 51.8 / 75.0 / 9312 (two Brute turns 9.3 s and 5.5 s)
- after:  25.5 / 66.9 / 190 and 25.8 / 67.2 / 594 (worst Brute turn 0.25-0.6 s)
busy_fight 15v15 / 20v20 unit turn, here mean / p95 / max:
- before: 28.2 / 68.5 / 125 and 32.9 / 77.1 / 129
- after:  27.6 / 67.4 / 94 and 31.0 / 75.3 / 114
p95 is still over budget (about 67 here = 270 target): it is the 3-4 Strike turns (score ~5 ms + cast ~9 ms each), not any one hot path; see "undone".

## Tests
Suite 14540 checks, 0 failed. `ai_tactics_test` already pins the claim rule ("an ally that has already moved claims nothing", the tie-break). No timing test added: the Brute case needs a Bedlam-sized crowd and wall-clock asserts are unstable; the sims print it (`Tests/sims/bedlam.gd` now prints the #PERF accumulators like busy_fight).

## Undone
- Strike turns: `b.cast` (9 ms: `_chain`, the pre-chain checks, `Unit.lends()` full scans for every `stat()` outside a stretch, ~250k a Bedlam run) and `score()` (`_use_ratio`, `damage_range`, `ambushes` reads) are the next targets for p95; a per-`Unit` structure-version counter to cache `lends()` would be the big one.
- `_reads` of all 49 units for non-plain units; `Battle.synergized()` re-scans per read and each partner re-reads the target.
- `_retreat` is still ~0.1 s a unit (walks of every tile in the box).
