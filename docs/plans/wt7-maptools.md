# wt7-maptools: Map tab tools, side-in-water mark, worldforge help

Requirements met: R5 (Worldforge map/set piece), R11 (composable parts), R17 (live preview, undo), R18 (no instruction slop in menus), R19 (problems as a mark + count, a word or two), R20-R25 (every gesture is one recipe line).
User, 2026-12-27: "players can use tiles to create their own setpieces, maps, scenarios, campaigns"; "agents should be able to use similarly to humans: use hooks that both ui editor humans and agents can call similarly under same though process".

## Facts
- Already there at start: `paint`/`line`/`rect`/`fill`/`height`/`stamp`/`anchor` verbs on WorldOps, WorldStroke (brush/line/rect/fill chips, brush 1-3) shared by Map and Set piece tabs; strokes were previewed by painting the real ground live (no history), restoring it on release.
- Press-only anchor (a click) was one verb; callers that only `_press` an anchor (ui_check, worldops_test) now `_release` too.

## Card 1 w97-map-tools (as built)
- `BRUSH_MAX` 3 -> 5. `rect <ground> a z [outline] [brush n]` (filled by default; `outline` the border, brush its thickness); `line ... brush n` already took it. `rect` stroke now carries the brush.
- WorldStroke shape chips: Brush, Line, Rect, Outline, Fill; sizes 1-5. Shared by both tabs (one class).
- Anchor drag: press begins, drag moves, release says `anchor <side> <cell>` once (tool `anchor` in WorldStroke).
- Ghost: the thing is untouched while a gesture runs. `WorldOps.ghost(verb, words)` = the plan's `cells` (every plan of paint/line/rect/fill/height/stamp/anchor now returns `cells`), shown on `RowsView.ghost` (faint ground `ghost_look`, gold edge, `ghost_text` a height's digit). Release says the verb into the log.
- Tests: `worldops_test.test_every_painter_tool_is_a_verb_with_a_ghost_and_one_undo` (table of 9 gestures vs their lines).

## Card 2 w97-side-in-water
- `ScenarioBuilder.check()` adds `Problem("sides", "side in water", "warn")` when a side's plan anchor sits in a flooded tile (Arena.plan depths).
- Tests: `worldops_test.test_a_side_in_water_is_flagged`.

## Calls
- [T1] Brush ceiling 5 as the card says; even sizes (2, 4) reach right and down, odd are centred.
- [T1] Outline is a word on `rect`, not a new verb (`rect ... outline`): one verb, the recipe line says what it did. Chip label "Outline".
- [T1] Water is a warn, not a bad: a painted height is the author's choice and the battle plays.
- [T2][taste] Ghost over the live ground replaces painting the real ground mid-gesture: cheaper (no recompose per drag), and shows height digits and anchors too.
- [T0] Ghost tint: the ground's own look at 0.7 alpha with a gold 1px edge.

## Card 3 wt-help-worldforge (as built)
- `docs/help/worldforge.md`: Outline, brush 1-5, ghost, anchor drag, side-in-water mark, the new words. Share section already covered (wt4-share): skipped.
- `docs/help/journeyforge.md`: Start from, saved journeys, the Journey verbs (step, unstep, move, party, level, carry) and `god build journey`.
- help.py check ok; tile.py, skill.py check ok; `known-tags` was stale on main: refreshed (+2 lines).

## Checks
- Mutations (each failed its test, reverted): outline border (edge row) -> border check; BRUSH_MAX 3 -> 6 failures; water check off -> 1; ghost off -> 9.
- Existing tests updated: `worldforge_test.test_a_painted_map_plays_with_its_ground`, `worldops_test.test_god_map...` (an anchor is dragged: `_release`), `Util/ui_check.gd` (anchor drag; a ghost left under way in the map shot).
- ui_check (wide, portrait, four_three; worldforge_map, worldforge_piece): before 2 errors / 252 warnings, after 2 / 264. The 2 errors are the machine's (portrait window 1170x2104 not 2532). The 12 more warnings are tap-small on the 3 new chips (Outline, 4, 5) at 4 captures, the same class every chip row has.
