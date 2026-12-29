# wt19-chrome (w-forge-chrome-taps, ?972)

Goal: one shared fix for the small taps and small text in the builder chrome (tab strip, top bar, bottom bar) of every forge tab.

## Files
- `Scripts/Builders/Chrome.gd` (new): fits a list of bars for a finger on the mobile scheme; puts them back on desktop.
- `Scripts/Builders/ForgeShell.gd`: `chrome = Chrome.watch(self, _chrome_bars)` (tabs, donor top and bottom, a tool tab's own top); `fit()` after a tab change and after `lend`.
- `Scripts/Builders/Builder.gd`: a lone builder (no shell) watches its own top and bottom. `IconBuilder.gd`: same when not embedded.
- `Scripts/ScreenFit.gd`: `ppp` (device px per point, 0 = ask the display) and `points_per_px(win)`.
- `Scripts/HudTuning.gd`: group "Builder chrome on a touchscreen": `chrome_text_pt` 8, `chrome_tap_pt` 44, `chrome_share` 0.2.
- `Util/ui_check.gd`: sets `ScreenFit.ppp` per size (the check's fake device).
- `Tests/forge_shell_test.gd`: `test_the_chrome_fits_a_finger_on_the_mobile_scheme`.

## How
On `Controls.scheme == MOBILE`: text in the chrome is at least `ceil(chrome_text_pt / pt)` design px (pt = points per design px: 0.67 at portrait, 1.33 landscape); buttons, line edits and the tab strip are at least `min(ceil(chrome_tap_pt / pt), floor(chrome_share * view_h / visible_rows))` high, buttons that wide too; a button's own min width scales with its text. Own sizes are kept in meta and restored off mobile. Refit on window size, scheme change, tab change.

## Calls
- [T0] chrome_share 0.2: at 0.36 (full 44 pt on landscape, 33 design px a row) the icon editor tab overflowed 4 px below the screen (its pixel canvas needs 198 px). At 0.2 portrait gets the full 66 design px (44 pt); landscape gets 19 px (25 pt, from 20 px/15).
- [T1] Reading: "chrome" is the tab strip and the shell's top and bottom bars (and a lone builder's two, the icon editor's top). The tab bodies (Pages, 1000+ hits each size) keep their design sizes: the 480x270 design draws at 2x on a phone (F292), a body-wide fix is a different job.
- [T1] Reading: points per design px come from `ScreenFit` scale over device px per point; in game `DisplayServer.screen_get_scale()`, in the UI check the size's own ppp.
- [T2][taste] Status notes (clip labels) are bumped like other text, even where that cuts them (below).
- [T2][taste] Autoloads reached by `/root/` path in `Chrome`: a script run with `-s` (ui_check, tests) compiles it before they exist.

## Shots (.ui-check/before, .ui-check/after, 25 forge states, all 8 sizes, 200 captures; local)
- before: `UI-CHECK 25 errors, 4697 warnings, 48 notes` (25 `window`: the Mac screen gives portrait 1170x2104, not 2532).
- after: `UI-CHECK 25 errors, 4265 warnings, 48 notes` (same 25 window errors; no new offscreen, spill, overlap, covered).
- Chrome rows only (Tabs, Top, Bottom): text-small at portrait 222 -> 0; tap-small at portrait 209 -> 0; tap-small at landscape 209 -> 204 (rows 15 -> 19 design px, 20 -> 25 pt, short of 44 pt: more would crowd the icon editor tab).
- All: tap-small 2960 -> 2748, text-small 1737 -> 1516 (the rest is tab bodies).
- UI Top bar at portrait, every forge: 7-8 px text drew 4.7-5.3 pt; now 8 pt, buttons 66 design px. Fixed. Seen: .ui-check/after/skillforge-portrait.png, soulforge_look-portrait.png
- UI Tabs/Top/Bottom at landscape, every forge: taps 20-25 pt tall, under 44. Left: 44 pt rows take a third of a phone held wide and push the icon tab off screen. Seen: .ui-check/after/worldforge-landscape.png
- UI icon tab Top at portrait, allforge_icon_pick: the hint "Name it first, or pick one ??" is cut (158 px of 36: four 66 px buttons share a 312 px page). New text-cut warn. Left: the note clips by design; the icon page's width is its own.

## Test
`forge_shell_test.test_the_chrome_fits_a_finger_on_the_mobile_scheme`: mobile bars take text and share-height; a tab body's button untouched; desktop restores. Mutation: `touch = false` in Chrome fails it.
