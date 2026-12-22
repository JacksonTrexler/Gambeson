# w79-ui-follow: camera and bottom bar, shot driver, Choice/Settings sizes, prep banner

Cards: docs/queue.md "Wave 76 to 78 follow-ups" (?810, ?811, ?814). Suite: 15463 checks, 0 failed (1469 tests) at the end; the start was 15457 (this branch adds 6 checks, 2 tests; not run separately before the edits).

## Calls
1. [T1] **Camera safe rect counts the bottom bar** (`BattleCamera.fit_panels(safe, panels, bar)`, static, pure): the bar's top (minus EDGE) cuts the safe rect's bottom for the whole width (the bar is centred, but a whole-width cut is simple and never shows a row half under it). Counted only while the bar is shown (`bottom_bar()`, empty when hidden or faded out). Also: edge-pan and scroll skip the bar (`_free_of_hud`, edge_vec clear list), as for the left bar.
2. [T1] **Real 3-row bug found and fixed:** `HUD._place_bottom` read the bar's height from its old width, so at 3440x1440 (84 squares) a stale row stood empty under the real 3. `SlotColumns.fit_width` (horizontal: the width its rows are planned for, ahead of its own size); `_place_bottom` runs two passes (height -> start -> width -> height).
3. [T1] **Shot driver in the repo: `Util/shot.gd`** (was a scratchpad file per branch). Turn shots wait until `my_turn()`, End turn lit, no initiative strip, no beat hold and `_opening` false for 60 frames in a row, then 120 more (the turn band), so End turn is never greyed and the band is gone. Args: `<out.png> <WxH> [turn] [log] [bottom] [mobile] [uses] [skills=N] [pan=x,y] [entry|settings:<Tab>|entrysave|party]`. Saves settings to `user://settings_shot.cfg`, never the player's.
4. [T1] **Choice and Settings at 1920x1080, 3440x1440, 1024x768, 1170x2532:** looked at entry, entrysave, Settings Gameplay/Camera/Controls/Display (all four sizes) and Stats (1024). No clipping or overflow: the class row scrolls with arrows by design, ultrawide caps the column, portrait is a small centred block at 2x. Gameplay is full to the pixel at 1024x768 with 8 rows (a ninth setting would need the tab to scroll). Nothing changed.
5. [T1] **3-row check:** the leader gets slots (`skills=N`: `extra_slots` and the first N hotbar-able skills). 1024x768: 36 squares = 2 rows, 50 = 3 rows, 80 = 4 rows shrunk (side 14); portrait mobile 40 = 3 even rows of 13 at 30 px; 1920x1080 56 and 3440x1440 84 = 3 rows. Panned to the map's far edge (`pan=`), the lowest row stands clear of the bar. Only the blank row (call 2) was wrong.
6. [T2][taste] **Prep banner = symbols and counts.** Each use is a row: its symbol (magnifier, ring and cross hairs for Survey, rising bars for Evaluate, "?" for Inquire, bubble for Gossip) then what it is spent on (ally head, skull, tile, glyph pairs for "foe or tile") and the count; a spent count shows a grey 0. Rows are left-aligned so the lead symbols line up. Study keeps its rule of leaving out a kind with none (ally 0 is not shown). No tooltip words (the box ignores the mouse). The use's symbol is `Prep.USES[id].glyph`, its targets are the existing `of`, so a new use adds one entry. The contract of `HUD.prep_uses` changed: a Callable returns a row (Array of chips `{glyph: [names], n}`), `[]` to leave it out. `PhaseBox.said()` now reports `[["study", "ally:1", "foe+tile:1"], ...]`.
7. [T2][taste] Symbols are drawn in code (`Scripts/PrepGlyph.gd`, like `IconButton`) plus the existing study and skull PNGs; no new art files.
8. [T3] none.

## Tests
- `skills_bar_test.test_bar_in_safe_rect`: the pure rule (side columns, bar rows, none shown, a bar that leaves no view) and the HUD's bar read by the camera. Mutations: dropping the bar cut fails 2; `bottom_bar()` returning empty fails 1.
- `skills_bar_test.test_bar_height_by_fit_width`: height by the planned width, not the old one. Mutation: ignoring fit_width fails 1.
- `prep_test` (test_hud, test_hud_uses) re-pointed from sentences to rows of chips. Mutation: swapping the ally/foe study counts fails test_hud "the row follows what's left".

## Shots
`docs/agents/img/w79-ui/`: `bar-<WxH>-3rows.png`, `bar-1024x768-4rows.png`, `bar-3440x1440-3rows-after.png`, `prep-banner.png`, Choice/Settings per size.

## Undone
- Skill icon art (w78-skill-icons) not in this card.
- Gameplay settings tab has no spare row at 1024x768.
- The opening view is not moved: at 1024x768 with 3 rows the camera's resting view can leave the map's last row a few pixels under the bar until panned (the bounds margin lets it be panned clear; the clamp only keeps the view from going past it).
