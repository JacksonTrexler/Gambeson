# w37-estimation (card D)

The user, 2026-12-08 (answers-2026-12-08c): Modest "habitually somewhat over reports how much AP they will spend from an action, leaving them with some left over"; Insolent "will underestimate other units"; Arrogant "overestimates self"; Bleeding heart "perceives allies as more wounded"; "over/under estimations have bearing on cost, outcome prediction". Sycophant's reporting skew (w35) to use the same hook.

## Built
- **One hook** `Perception.skew(who, what, rel, told)` = max(1 + `Bio.modifier(who.bio, "<told_><what>_<rel>")`, 0). `what` power / defense / wounds / cost; `rel` self / ally / foe (`Perception.relation()`). The numbers are rows of `TemperTuning.modifiers` (already rank-scaled and summed over the tempers a bio holds, w36): a new skewing temper is a data row, no code.
- Applied through four funnels, no per-temper branches:
  - `Perception.skew_read(who, t, r, to, told)`: a Read's stats and judged hexagon (power), Defense, HP (wounds: hp / factor, `healthy` recomputed). Called at the end of `Perception.unit()` (what a unit believes: AI and HUD both read it, so the hit chance, `_threat`, mends follow) and by `Perception.report()` (Sycophant's tale, `told`, reader's side as the relation). `JudgementTuning.sycophant_skew` removed; same numbers now in the table (`told_power_ally` +0.25, `told_power_foe` -0.25); `Memories.shared()` reads `skew(from, power, FOE, told)`.
  - `Perception.judge(..., of)`: a read dodge (`Battle.dodge_stakes`) skews by `of`'s power.
  - `Prediction.read(..., what, of)`: a forecast's range by `what` (HUD `_hurt`: `power`, the viewer's own blow: Arrogant).
  - `Battle.can_afford(..., believed)` -> `Unit.can_afford_after(..., margin)`: the AP it thinks it must hold (Modest). AI `_strike`, `_striking`, `_steadying` ask `believed`; the cast pays the true price. HUD `drain()` shows planned AP (and walk, and on-hit) times the same `cost_self` skew.
  - AI: `score()` own damage x power (Arrogant); `_blow()` a foe's known blow x `skewed(u, t, power)` (Insolent). Stat-read path of `_blow` already skewed through the Read (no double count).
- Behaviours `modest`, `insolent`, `arrogant`, `bleeding_heart` (the user's names, no ??): `Bio.BEHAVIOURS`/`TEMPERS`, `Util/unit.py`, Glossary terms, Tags colours (mechanic.py color).
- Test: `Tests/estimation_test.test_skews`, one probe x temper table (foe/ally stats, foe Defense, foe/ally HP, own blow, afford) plus rank scaling and "another's habit leaves me alone". `judgement_test.test_sycophant` follows the new API (skew via the hook).
- Mutation checks (failed, reverted): `Perception.unit` without `skew_read` -> 5 fails; `can_afford` ignoring `believed` -> modest fail.
- Suite: 14023 checks, 0 failed (1236 tests) vs 13991 (1235). Launch log: only the 9-resources note.

## Calls (guesses; for ?-questions)
1. Numbers (rank 1; `TemperTuning.modifiers`): modest cost +0.20, insolent power/defense -0.15, arrogant own power +0.15, bleeding heart wounds +0.25 (HP read / 1.25), sycophant tale +/-0.25 (as before). Rank steps via `steps.modifier` 0.25.
2. Insolent reads *all* other units short (allies too: "other units"), stats and Defense; no skew of HP or reach.
3. Arrogant: only its own blow (AI score, forecast range) is read stronger, not its Defense, HP or dodge; its own dodge read is clamped at 1 anyway.
4. Bleeding heart: wounds read at full HP too (a hale ally seems 80%), so it mends / guards allies earlier. Foes unaffected.
5. Modest: a unit that has spent no AP yet reads true costs (idle()), so it always makes its first action; once it has begun it holds back `cost x 1.2`. Only the AI's strike checks use it; every other `can_afford` (utility skills, HUD gating) stays exact. The HUD's planned-AP bar shows the over-reported number, incl. walks.
6. Sycophant now uses the Read's Defense/HP too? No: its tale rows are power only (as w35), so only stats skew; the hook could skew a tale's Defense by adding `told_defense_*` rows.
7. Touches `Unit.can_afford_after` (one new `margin` arg) in the athlete sibling's file: a one-line signature change.

## Undone
- No Modest/Insolent/Arrogant/Bleeding heart unit placed anywhere (the behaviours are available: `unit.py --behaviour modest`). No screenshot (the HUD changes only a number for a Modest viewer).
- AI-level outcome shift not simulated beyond the suite (no soak run).
