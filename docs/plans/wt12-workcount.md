# wt12-workcount (?957 wt-load-workcount)
Goal: budget tests also assert work counts, so a regression fails at any load.
## As built
- `TileCompose.composes` (compose_frames calls) and `TileCompose.dress_builds` (dress() cache misses): plain static int increments.
- `groundlayer_test.test_load_budget`, `dress_test.test_flooded_load_budget`: counted inside the last timed run. Assert `0 < composes <= signatures` (once per signature, never per cell) and `dress_builds == 0` (dressed-look cache survives forget()).
- Observed: flooded_ruins 576 composes / 963 sigs; ground arena 352 / 713 (some slots are washes/rims/alts without compose); cells 1200+.
## Calls
- [T1] counters on TileCompose (static) not GroundLayer: the composer is the expensive work; GroundLayer.composed already counts slot misses per instance.
- [T1] bound `<= signatures` is loose vs observed, but per-cell composing (1200+ calls) still exceeds it; a tighter bound would flake on content changes.
- [T1] "look cache" read as the dressed-look cache (`_dressed`) plus the slot cache (`_slots`).
- [T0] residual gap: a pure injected sleep/delay does no countable work; only the timing check sees it, load-scaled.
## Mutations (4 concurrent full suites in background)
