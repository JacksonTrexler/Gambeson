# w101-tests
## Requirements
- sweep_test.test_actives reads Skill.lasts(r, u) (rank-impact, stat-impact), not a re-derivation.
- gods_test blessing tests each fail under a mutation of the rule.
## Calls
- [T1] use `s.lasts(r, u)` directly (the real function) instead of a spelled-out copy; `e.turns` override kept as in the game's per-effect turns.
- [T1] no bug found in blessing.gd / pray.tres; no code change there.
## As built
- Proof 1: Haluca + `cohen_up` tag: old sweep "scrambled lasts 28 turns, not 27" (1 failed); new passes. Tag reverted.
- Mutations (gods_test, 66 checks, 9 tests, 0 failed baseline):
  - on_foes ignored: 2 fail (blessing_by_god worth, Garbulon)
  - `_serves` god gate -> true: 2 fail (urlo rank 2, Ramut no blessing)
  - reach +1: 1 fail (rank I reaches 1 tile)
  - foresee worth x2: 1 fail
  - describe_as god gate dropped: 1 fail
  - a.total = turns+1: 4 fail
