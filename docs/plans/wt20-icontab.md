# wt20-icontab (w-icon-hint-cut, w-forge-landscape-taps, ?975)

Goal: the Icon tab's hint no longer cut at portrait; the forge chrome reaches a finger size (44 pt) at landscape too. Builds on `docs/plans/wt19-chrome.md`.

## Files
- `Scripts/Builders/IconBuilder.gd`: `set_anchors_and_offsets_preset` (page and its backdrop); `top` is a member.
- `Scripts/Builders/ForgeShell.gd`: `head` (HBox: the tab strip's row), `_arrange()`.
- `Scripts/Builders/Chrome.gd`: rows counted by row, not by bar.
- `Scripts/HudTuning.gd`: `chrome_share` 0.2 -> 0.24.
- `Tests/forge_shell_test.gd`: one new test, two asserts added.

## Causes
- Hint cut: `set_anchors_preset` (no offsets) on a Control not yet sized leaves offsets of minus the parent's size, so the IconBuilder was 0x0 and its Column took only its minimum (312 px of a 577 px page at portrait, 418 of 625 at landscape, a strip of empty page beside it even on a desktop). The Top row had no room for the hint. `Builder.gd` already uses `set_anchors_and_offsets_preset`.
- Landscape taps: tab strip, top bar and bottom bar were three rows; 44 pt each (33 design px) is 99 of 292 and the icon editor's canvas needs 198.

## How
1. IconBuilder fills its page. The hint fits at portrait (and landscape gets the full width).
2. On the mobile scheme held wide (viewport wider than tall) the tab up's top bar moves into `head` beside the tab strip (donor's top for a Builder tab, the icon editor's own Pick/Undo/Redo/Save for the tool tab); everywhere else it is back in its own row (`head_home` meta). Tabs stop clipping and shrink to their text beside it. `_arrange` runs on tab change, window size and scheme change, before Chrome's fit. Chrome counts a row once per HBox parent, so tabs + top are one row: two rows at `chrome_share` 0.24 give 33 design px = 44 pt at 1170 px tall.

## Calls
- [T1] Reading: "side rail / icon-only tabs / body scrolling" were the brief's examples; a shared head row needs none of `TabBar`'s API changed (UiFeel's shoulder buttons, Pad focus, tests use `tabs.current_tab`), and spends the empty right half of the tab row (ui-design.md 6.3: nothing crowded beside empty space).
- [T0] chrome_share 0.24 (was 0.2): landscape rows are 2 now; at 0.24 landscape hits the full 44 pt (33 px). Portrait is capped by `chrome_tap_pt` (66 px), unchanged.
- [T1] Only the mobile scheme, only landscape; desktop and portrait layouts as before (tab row, then bar).
- [T2][taste] The shared top bar's own title label ("Skill builder", "Soulforge") stays in the bar, so beside the tabs it reads as a second title; left, not cut.
- [T2][taste] No new visible labels.

## Shots (`.ui-check/before`, `.ui-check/after`; 25 forge states, 8 sizes, 200 captures; local)
- before: `UI-CHECK 25 errors, 4246 warnings (2678 tap-small, 1502 text-small, 1 text-cut), 40 notes`
- after: `UI-CHECK 25 errors, 3997 warnings (2495 tap-small, 1502 text-small, 0 text-cut), 40 notes`. The 25 errors are `window` (Mac gives portrait 1170x2104, not 2532), same as before. No new offscreen, spill, overlap, covered, cut.
- Chrome (Tabs/Head/Top/Bottom, bars of the shell) tap-small at landscape: 180 -> 0.
- UI icon tab Top at portrait, allforge_icon_pick: hint "Name it first, or pick one ??" now 158 px in a 577 px page; cut gone. Fixed. Seen: .ui-check/after/allforge_icon_pick-portrait.png
- UI Tabs/Top/Bottom at landscape, every forge: 44 pt (33 px) rows; tabs and top bar share one row. Fixed. Seen: .ui-check/after/skillforge-landscape.png, worldforge-landscape.png, soulforge_look-landscape.png, allforge_icon_pick-landscape.png
- Left: tab bodies' own taps and small text (F292), the Icon tab canvas in portrait leaves a tall empty History list (it fills the page now).

## Test
`forge_shell_test.test_the_top_bar_joins_the_tab_strip_on_a_phone_held_wide` (wide and tall SubViewports, mobile and desktop). Mutation: `wide` forced false in `_arrange` fails it. `test_the_chrome_fits...` now also checks the bar's row and that desktop puts it back.
