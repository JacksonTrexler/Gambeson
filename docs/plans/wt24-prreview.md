# wt24-prreview: trial merge of PRs 27, 28, 29 and their fixes

Goal: merge origin/claude/exhaustion-returns (27), rank-scaling (28), unit-judgement (29) onto ed064141; review; make 29 land-ready.

## Calls
- [T1] `AI._disposed()` runs its reckoning through `Battle.planned()`: `Disposition.daunted()` -> `Exposure.foes()` -> `AI._blow()` ->
  `Battle.dodge_stakes()` -> `plan_evasion()` flips line coins on `Battle.rng`, which stalled `astral_test.test_envoy` (80 turns).
  The leak in `_blow()` itself predates PR 29 (any caller outside planned() draws); it is fixed only on this path.
- [T0] `AiTuning.fall_back_tiles` = 12: a daunted unit's fall-back (`_keep_away` -> `_retreat(cap)`) prices only the 12 tiles in reach
  furthest from its foes (none nearer than where it stands). cap 0 (every other caller) keeps the old box order exactly.
- [T1] `AI._lean()`: `has_meta` before `get_meta` (a null default still logs an ERROR per missing key: 800 a busy_fight, 5744 a soak).

## As built
- Tests: `sweep_test.test_foresees_roll_nothing` gains a row: `AI._disposed()` and `AI._pick()` for a hopeless unit with a dex to
  dodge leave `Battle.rng` as found. Mutation: `_disposed` without planned() -> the row fails.
- busy_fight 20 n=2, x4, all unit turns p95/max: main 162/390; merge 239/852 (uncapped 227/820); fixed 153/385.
