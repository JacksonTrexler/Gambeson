# wt10-loadcal (queue card wt-load-budget-calibration, ?955)

## Facts
- `load_factor()` calibrated once, away from the measurement; contention changes between them (75.9-82 ms vs 75 budget under 4 suites).
- Idle composes of flooded_ruins: 65-68 ms vs a 75 budget: only ~10% slack, so any wall-clock check is noisy.

## As built
- `Test.timed(work, prep, runs := 3)` in `Tests/test.gd`: per run, calibrate (best of 2 loops) right before and after, divide the run's ms by the larger factor, return the best over `runs`. Result is idle-equivalent ms: compare to the M3 budget directly.
- `load_factor(rounds := 5)` gained a rounds arg. Other users of `load_factor()` unchanged (their budgets are loose; moving them is not cheap to prove).
- `dress_test.test_flooded_load_budget` and `groundlayer_test.test_load_budget` (atlas compose best of 8, disk load once) use `timed`.

## Calls
- [T0] runs 8 (3 failed under load at 78 ms); larger-of-two factor (smaller-of-two failed 2 of 4 under load at 76-77 ms; mean failed too).
- [T1] a dict-loop calibration is a weak proxy for image work, so exact tracking is impossible; best-of-8 with max factor is the compromise.

## Mutations
- idle, +25 ms `OS.delay_usec` at the top of `GroundLayer.over`: FAILS (102.7 ms). Reverted.
- under 4 concurrent suites, +40 ms delay: passes (59-68 ms idle-equivalent): known limit, a constant delay hides inside the load scaling when load factor >= ~2. Reverted. Work-count assertions (cache misses) would close this; not built.
