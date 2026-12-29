# wt23-othertaps (w-forge-other-taps, ?980)

Goal: the Icon tab and the Crucible keep small taps/text on the mobile scheme (F292). Size them with `Chrome` (wt21-bodytaps, wt22-preview).

## As built
- `IconBuilder`: `Chrome.sweep(canvas)`: the PixelCanvas tool buttons (Pen, Fill, Line, Pick, Mirror, Grid, -, +) and the zoom label get 8 pt text and the `body_tap_pt` tap. Covers the standalone editor and the Icon tab of Skillforge/Allforge (same class).
- `PixelCanvas`: the tool column is a 2-wide GridContainer (was 7 rows in a VBox; with 33 px taps it stuck out of a landscape forge's Icon tab, 31 px with the owner chips). The zoom label sits below the grid.
- `Crucible`: `Chrome.watch` + `Chrome.sweep(col)` (Back, title, recent drafts, drafts added later); the hosted lab's Back is swept too. Tiles were already past 44 pt.
- Test: `forge_shell_test.test_the_icon_tools_and_the_crucible_fit_a_finger`.

## Calls
- [T1] Two-wide tool grid over a VFlowContainer: VFlow wrapped to 3 columns at portrait (row height is the canvas's 198), spilling 38 px right; a 2-wide grid fits every size.
- [T1] Palette swatches (PixelCanvas.Swatches) are one drawn control with hit-testing, not Buttons: left at design size. History ItemList left.
- [T1] Standalone icon_builder portrait still warns text-small on its Top bar (5 hits, `Chrome.watch` there fits before the tab bar shows?): left, was 14.

## Shots (`.ui-check/before`, `.ui-check/after`; states icon_builder, skillforge_icon, allforge_icon, allforge_icon_pick, crucible x 8 sizes)
- before: `UI-CHECK 5 errors, 109 warnings, 0 notes`
- after: `UI-CHECK 5 errors, 5 warnings, 0 notes` (the 5 errors are `window`, Mac portrait 1170x2104, as before).
- UI Crucible at portrait: Back 66 px, recent draft 66 px, text 8 pt. Fixed. Seen: .ui-check/after/crucible-portrait.png
- UI Icon tab at portrait, skillforge: tool buttons 66 px in two columns, zoom row, palette beside. Fixed. Seen: .ui-check/after/skillforge_icon-portrait.png
- Intermediate failure fixed: landscape offscreen (7 rows) and portrait spill (VFlow), see Calls.

## Hand-off (not edited)
- Bioforge/Tavern/FolkBuildUi: could take the same `Chrome.sweep` on their body containers; owned elsewhere.
