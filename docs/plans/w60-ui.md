# w60-ui (track U): end screen, float collision, outside-battle audit round 3

Goal (user 2026-12-12): streamline how info reaches players; fix UI best-practice violations; screenshots before/after.
Shots: S/shot_w60ui/ (floats_before/after, over_base/ui). Driver: S/driver-w60ui.gd (modes floats, over, then audit modes).

## 1. End screen (done)
- Reading: the red X in S/shot_w59_after_victory/v3.png is `Overlay._caltrop` (a known foe trap drawn low in its tile, 4 spikes at 45 deg = an X), not an aim marker. Also under the window: the hover square, and anything aimed/foreseen if the fight ends mid-aim.
- Call: at OVER `HUD._clear_markers()` (aim, prep_aim, picked, hover, focus, charge, plan, hovered, hurt, spend, aspect, reach, marked, caught, traps, suspect, dubious, suggestion); `_refresh` skips traps/suspect at OVER; `hover_cell` pins NOWHERE at OVER. Known traps mean nothing after the fight: drop, not dim.
- Spoils chips: `UnitCard.item_row(named)` was icon + trim banner (a flag, read as a second icon) + name, and an untrimmed item kept a blank 7px banner placeholder = the wide gap. Now icon, name, banner after the name only if it has one; separation 12.
- Test: hud_test.test_over_clears_markers (markers; chip children). Mutation: dropping `_clear_markers`/the hover pin/the refresh skip fails 2 checks.

## 2. Floating text (done)
- Old: `top = -28 - 6n`, rise 10 (stack lines 6 px apart over 9 px text: they overprinted; n=3 reached the bars of a unit in the tile above).
- New (Overlay `float_room/float_slot`): a unit's floats go flush over its bars (FLOAT_BASE 28); room = distance up to the nearest unit above in its column (the foot of ITS floats' first line, or its bars if lower); lines FLOAT_LINE 9 apart as many as fit with the full climb (>=1), one shared climb per burst (so lines keep their gaps), then a column to each side (width/2 + 14), then overflow waits (FLOAT_WAIT 0.4 s per full set, hidden till then: `_paced`). Floats never cover a bar above or another unit's float line (both start at their own unit's top, the column is disjoint by construction).
- Calls: durations unchanged (0.9 s; stacks are bounded by lines/columns, not time); the wait is the only extra lifetime. Side columns may cross a tile edge for wide text (accepted: overflow only).
- Test: ui_small_test.test_floats_keep_clear (bars, overlap, wait). Mutations: float_room -> constant fails 3; wait -> 0 fails 2.

## 3. Off-battle audit, round 3 (shots S/shot_w60ui/audit1 before, audit2 after; driver S/driver-w60ui-audit.gd)
Fixed (3, cut short by budget):
- Skills window: Adventurer's 9 tabs wrap to 2 rows + a 196 px wheel = 320 px in a 264 px window, so the picked skill's text and its Unlock button sat below the fold. `SkillTree._fit()` gives the tree the height left after head/tabs/detail/foot (floor BODY_MIN 150; wheel and grid minima lowered 196/176 -> 150/100); detail height reserved so the tree does not jump per pick. Unlock is now on screen; the wheel is smaller (a tight window scrolls the foot row). Clicks to buy: tab, click a skill, Unlock (3, unchanged).
- Sheet/unit card ties: one line per rung ("Gets on with Fighter, Paladin and Rogue.") instead of one per pair (`HUD._ties`): 2 lines less above the equipment.
- Spellbook rows: no lone rank I (`SkillEntry`), as the hotbar already does.
Left (clear, not done): Party drawer title "PARTY 3/3 (?)" hides its help in a tooltip (a pad has no hover); Spellbook passive rows all say "Passive · Always on" (say only the exception); Stats tab is a wall of 14 prose lines (no table/headings; "Scenario win rates: play 80% of 10"); Settings Stats dropdown "My games this week" has no summary line; skill wheel circles still show two-letter codes (Gr, FE, TS) with no label until hover; Party screen after-battle spoils log line duplicates the chips; Gamut's Tower not captured.
Tests: existing ties/numeral tests unchanged. No new test for _fit (layout, shot-verified).
