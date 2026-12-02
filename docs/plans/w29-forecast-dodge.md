# w29-forecast-dodge (F135)
Goal: HUD hit odds account for the dex dodge, as the viewer judges it.
## Built
- `Battle.dodge_stakes(u, s, t)`: [P(caught moving), P(can't Evade), dex part] via the same `evasion_for`/`plan_evasion`, DC = standard at s's rank, `Battle.odds` of the dex check (caught = fails under 0.75 DC, as `evade()`); scaled by the viewer's read.
- `Battle.attack_odds`/`hit_chance` take `seen := false`; true blends outcomes at Defense, Defense - dex (caught) and Defense - floor(dex*dex_lost) (unable). HUD (hover odds, glance, odds word) pass true. AI and Behaviour.Forecast stay unaware (queue.md follow-up; passing it to the AI broke ai_tactics and starmen no-stall: emergent shifts).
- Read = `ForecastTuning` (`Tuning/forecast.tres`): `read_floor` 0, `read_curve` 1: share = floor + (1-floor) * judge^curve, judge = `Perception.judge(u, 1.0)`; a poor judge's odds blur toward the old unaware ones.
## Calls (guesses)
- Linear read of judgement, no floor. Viewer = the attacking unit. Opt-in `seen` flag rather than default, to keep AI unchanged.
- No HUD marker for "dodge assumed".
## Tests
- `dex_dodge_test.test_forecast_reads_the_dodge` (stuck > unaware; room between; poor judge between). Mutation: read forced 1 -> fails.
- Suite: 12399 checks, 0 failed (1168 tests).
## Undone
- AI still unaware; no HUD marker.
