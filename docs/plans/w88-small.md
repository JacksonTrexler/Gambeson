# w88-small: Level Down duel balance; timing-test mutation checks

## 1. Level Down (duel: S/duel88.gd = duel86 + leveled-hit counts; 3v3 cleric holds it, n=40-60; control (no skill) wins 60% at L1 and L5)
- Base (amount -1, "high ap, high sweet nothings only"): L1 10-13%, L5 2-3%. AP 5 / 4 Energy (strike 3 AP); 2.3-3.4 casts/fight.
- Cost is not the cause: low ap / 1 energy gave 6.8 casts/fight and still 10% (L1) / 5% (L5). Effect size is: hits ~0.65/cast,
  a hit lasts rank-misses turns (1-3), one level each. amount -2: L5 12%; -3: L3/L5 33%; -5 high cost: L3 15%, L5 32%;
  -4 or -5 with low costs: L5 63%, L7 52%, L1 10%. (-4 = -5 at L5: lv() floors at 1, 4 levels is all L5 holds.)
- Built: Effect_level amount -1 -> -4 (levels per hit); costs "high ap, high sweet nothings only, flat rank" ->
  "low ap, low sweet nothings only, flat rank". Both T0 knobs. Still cast (6-7/fight). Needs both: -4 alone at high cost 32%.
- Content note [T1]: at level 1 there is nothing to drain (lv() floors at 1, HP/slots/skills are the whole effect), so L1 stays ~10% =
  pure lost tempo; the AI recasts it on a level-1 or already-drained foe. Not forced. A "skip foes with lv()==1" AI rule would be the fix (not numbers).
- Test: last_stand_test.test_level_down reads the effect's amount (per hit) instead of one level; foe level 20 (was 8).

## 2. Timing mutations (each reverted)
- stats_test event cost: Stats._tick + OS.delay_usec(1000) -> "an event costs under its budget (1519 us each)" fails.
- pace_test hurry: HUD._wait ignores speed() -> "held, a 0.6 s wait is over in a quarter of it (0.61 s)" fails.
- autoend_test idle sleepers: HUD._act_alone drops the `showed` guard -> "two sleepers show nothing ... (0.33 s)" fails.
- No test needed tightening.

## Calls
- [T0] amount -4, low/low costs, per duel above. [T1] L1 content note above; no AI change (card says numbers only).
