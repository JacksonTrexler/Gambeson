# wt21-bodytaps (w-icon-landscape-overflow, w-forge-body-taps, ?977)

Goal: (1) the landscape Icon tab with no owner picked must not overflow; (2) the forge tab bodies' shared helpers get Chrome's mobile sizes where each tab still fits (F292). Builds on `docs/plans/wt19-chrome.md`, `wt20-icontab.md`. Tab layouts are not redesigned.

## Files
- `Scripts/Builders/Chrome.gd`: `Chrome.body(c)` (group `chrome_body`; fits `c` when it enters the tree; `fit()` refits the group on window/scheme change, skipping a bar's own controls); `Chrome.keep(container)` (meta: helper controls under it keep design sizes); `_metrics()`, `_one`/`_walk` static; a body Label's min width scales with its text; a SpinBox grows its text only.
- `Scripts/HudTuning.gd`: `body_tap_pt` 44 (group "Builder chrome on a touchscreen").
- Helpers calling `Chrome.body`: `Form.label` / `chips` buttons / `section` heading / `button` / `spin`; `Fields._trigger`, `_small_button`, `_spin`, Options `pick`, Text `edit`; `Picker` filter and row buttons.
- `Scripts/Builders/Builder.gd`: `Chrome.keep(preview_card)`.
- `Tests/forge_shell_test.gd`: `test_the_chrome_fits_a_finger...` updated (was "the tab's body is left alone").

## Task 1: landscape Icon tab, no owner picked
Checked `allforge_icon`, `allforge_icon_pick`, `skillforge_icon` at all 8 sizes (before and after): no offscreen/spill finding; by a layout.txt scan only the palette's inner Control (inside its ScrollContainer, by design) passes the screen's bottom. At landscape (633x292 design) the pick state's canvas ends at y 278 of 292 after the change (was 260), 14 px to spare; the Back bar is left of it. No fix needed.

## Calls
- [T0] `body_tap_pt` 44 = chrome_tap_pt; no share cap (bodies scroll). At portrait that is 66 design px a row: forms run about twice as long (Persona tab: about half the rows per screen). Lower the knob if that reads as too much.
- [T1] "shared helpers" = the ones above. Hand-built controls in tabs (SkillBuilder's own rows, the Preview's stats, Look/Worldforge pickers) are not touched: not a helper, a per-tab job.
- [T1] The Preview card (`Builder.preview_card`, fixed-height, scrolls) is kept at design sizes: with grown rows its card text was pushed out of view (skillforge portrait: its inner scroll 111 -> 32 px).
- [T1] SpinBox: text only. A 66 px number field with stacked arrows made five-row number forms a wall; its tap stays small (left).
- [T1] A bar's own helper-made buttons (the shell's Back, etc.) stay Chrome's share-capped size: the body refit skips controls under a bar.
- [T2][taste] Row labels' 58 px title column scales with their text (else 24 text-cut warns at portrait).
- [T2][taste] Picker rows and filter use the same helper, so the popup's rows are finger-sized on mobile too (not in the forge ui_check states; Picker not screenshotted).

## Shots (`.ui-check/before`, `.ui-check/after`; 26 forge states x 8 sizes = 208 captures; local)
- before: `UI-CHECK 26 errors, 3998 warnings (2483 tap-small, 1515 text-small), 40 notes`
- after: `UI-CHECK 26 errors, 2155 warnings (1437 tap-small, 718 text-small), 40 notes`. The 26 errors are `window` (Mac gives portrait 1170x2104), as before. No new offscreen, spill, overlap, covered, text-cut. Body warnings cleared: 1843 (1046 tap-small, 797 text-small); the rest are the Preview card, hand-built rows, SpinBox taps.
- UI Icon tab (allforge_icon_pick) at landscape: Owner chips 33 px (44 pt), canvas ends 278 of 292, no spill. Fixed (none needed). Seen: .ui-check/after/allforge_icon_pick-landscape.png
- UI Form rows at portrait, skillforge/soulforge_persona: chips, pick buttons, line edits 66 px (44 pt), titles 8 pt; form scrolls, about half the rows per screen. Seen: .ui-check/after/skillforge-portrait.png, soulforge_persona-portrait.png
- UI Tile builder body at landscape, worldforge: chips and fields 33 px; fits. Seen: .ui-check/after/worldforge-landscape.png
- Left: Preview card text (4-6 px at portrait), hand-built rows, SpinBox taps, the stat blocks.

## Test
`forge_shell_test.test_the_chrome_fits_a_finger_on_the_mobile_scheme` now checks a helper button (8 pt, 44 tap), the Preview card's and a hand-built one untouched, desktop restores. Mutations: `Chrome.keep` commented out fails the Preview check; body fit forced to touch=false fails the helper check. Suite: 19332 checks, 0 failed (1894 tests).
