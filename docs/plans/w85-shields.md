# w85-shields: why a bar holding Shields Up! wins 82% of level-1 3v3 duels (card w84-shields-up-baseline)

## Finding
Cause: `AI._reach()` (longest `Battle.skill_reach()` of any active) counted Shields Up!'s `radius = 8` (the aim of its facing tile, not a strike reach). `_reach` feeds the herd plan (`_plan`: walk + reach picks the herd's goal foe), `_drill`'s foe window, the `_far`/`_prowl` and ally read windows. A fighter holding the shield therefore planned and engaged at walk + 8 against a Strike-only side's walk + 1. Not a kit change (Defense, item, passive), not `mitigate [guard]` outside a cast, not the turn-end guard (guard up only 38 of 500 A turn ends; casts 0.37/fight, the counter was right).

## Method (scratch duel S/duel84.gd + guard-up counter; 3v3 level-1 fighters, n=60, A also holds X, A/B alternate)
| A holds | A wins | note |
|---|---|---|
| nothing (ctrl) | 53% | |
| Shields Up! | 82% | casts 0.37/fight, guard up 38/500 |
| copy, no behaviour, no effects (inert; tags martial+defensive, radius 8) | 82% | identical survivors: the cast is not the cause |
| inert, no tags, no radius | 53% | = ctrl |
| inert, tags only | 53% | |
| inert, radius 8 only | 82% | radius is the whole effect |
| Warcry | 55% | any other held skill: ctrl |
| Shields Up!, `_reach` skips guard skills | 53% | casts 0.22, guard up 19/471 |
Unit-level properties (hp, AP pools, stats) identical held vs not.

## Fix
`AI._reach()` skips guard skills (`_guards(s)`); `_drill` used its own copy of the same loop, now calls `_reach()`. `_guard()` reads foes unfiltered (only allies are windowed), so the shield is still raised (suite test_guards_when_threatened unchanged).
Test: `ai_tactics_test.test_a_guard_skill_adds_no_reach` (reach 1.1 held 8.2 before; equal after). Mutation: reverting the `_guards` skip fails it.

## Calls
- [T1] Reading: a guard's radius is an aim range, not a reach to act from; excluded in `_reach` rather than lowering Shields Up!'s radius (8 is what `_guard` needs to face a foe that can strike next turn).
- [T0] Balance note: with the fix a Shields Up! holder is 53% = control at level 1; the skill is not dominant. Duel casts count is right (the `used` signal), the guard is raised ~8% of turn ends.
- [T3] ASK: none.
- Other long-radius skills that are not strikes (a heal, a far buff) still widen `_reach`: intended (they act at that range).

## Results
- Duel (n=60): Shields Up! holders 82% -> 53% (ctrl 53%).
- Suite: 15981 checks, 0 failed (1536 tests). (One earlier run failed ideas_test budget twice only while another godot ran alongside; passes alone and in the clean full run.)
- Digests: combat 1964445086 (unchanged); busy_fight 15v15 n=2 rounds=8 2238026440 -> 200131214 (bars holding Shields Up! plan with a shorter reach).
