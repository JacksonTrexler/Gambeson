# w86-timing-tests
Goal: wall-clock asserts robust to machine load, still catching regressions.
## As built
- `Test.load_factor()` (Tests/test.gd): fixed dict loop, best of 5, over idle 1500 us (>= 1). Budgets scale by it.
- ideas_test.test_ideas_budget: median frame (not worst) < (ms*2+3)*lf; frames>=5 stays (slicing structure).
- ideas_test desk frame: bound x lf x2; mark strictly between 0 and 1 (sliced) is the structural check.
- sight_test.test_fog: median of 20 moves < 1 ms * lf.
- stats_test event cost: budget * lf.
- autoend idle-units: took < 0.15 + 0.1*lf (a sleeper pause is 0.15). pace hurry: < min(0.4*lf, 0.55) (unhurried is 0.6).
- Left: combat paced_budget (lower bound only), autoend `until` waits (timeouts, not asserts), clock_test (fake time).
## Mutation spot-checks
Ideas.step budget x6: ideas budget + desk frame fail (24 ms median). Overlay.fog_of_war +6 ms delay: sight fails (9.3 ms). Both reverted.
## Calls
[T1] Median over worst: a regression that slows every frame shows in the median; unsliced search shows in frames>=5.
