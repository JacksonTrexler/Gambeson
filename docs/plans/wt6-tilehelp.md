# wt6-tilehelp

Goal: (1) robust load budgets, (2) tile powers + sigil legend in generated Help, (3) powered-tile tooltip shows its effect once.

## Calls
- [T0] Card 1: reuse `Test.load_factor()` (exists: best-of-5 calibration loop, >=1) instead of a new helper; dress budget = 75 ms x load_factor, measured best of 3 cold-atlas composes. groundlayer_test.test_load_budget scaled the same way (same pattern, same 75 ms).
- Other wall-clock tests (autoend, pace, sight, stats, builders) already scale by load_factor; combat/ideas use work not clock.

## Done
- Card 1: Tests/dress_test.gd, Tests/groundlayer_test.gd. Mutation (compose twice in GroundLayer.over): dress 137.8 ms and groundlayer 77.1 ms both FAIL; reverted. Idle: 71.8 ms / 40.5 ms.
