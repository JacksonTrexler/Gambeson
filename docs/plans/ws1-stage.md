# ws1-stage: UnitStage ?? (card in docs/plans/soulforge-2.md)

## Facts
- R6/R62: one editor; the stage plays the edited unit's real battle animations (Unit.animate / Unit.wince only; no folk internals), so baked and live-tree (PR 18) both work.
- Hands off: folk_*.gd, uv_*.gd, Tavern, Bioforge*, FolkBuildUi, rigs/folk.d, uv. None touched.
- Edited unit never in the tree: the stage packs it (as Try it does) and instances a copy into a SubViewport (2x, nearest).
- Rebuild (M3, headless): baked 1.2-1.5 ms, live tree first build 17.5 ms (<= 30).

## Built
- `Scripts/Builders/UnitStage.gd`: `UnitStage.mount(box, unit)`; buttons Idle/Walk/Attack/Cast/Hurt (animate waiting/walk/attacking/cast/hit, Hurt adds wince hit_left); cycles every 1.6 s until one is picked; unit bars hidden.
- `ForgeTuning.stage_debounce_ms` = 150.
- One line each: `UnitBuilder.draw_preview` (top), `LookBuilder.draw_preview` (replaces the still `Sprite` TextureRect; `sprite_of` kept).
- `Util/ui_check.gd`: state `soulforge_stage` (folk dwarf warrior, walk; `STAGE_ANIM=attacking` env for other shots).
- Test: `soulforge_test.test_the_stage_plays_a_copy_of_the_unit_anew_as_it_changes` (baked and live tree).

## Calls
- [T0] debounce 150 ms, cycle 1.6 s, 2x view: knobs/consts.
- [T1] Debounce = a redraw makes a new stage (Builder._redraw frees the old); it builds at once if > debounce since the last build, else waits the remainder. A blank stage shows during that wait.
- [T2][taste] Name `UnitStage ??` kept per card; buttons toggle chips, cycling stops on a pick.
- [T1] Test starts from Prefab Duelist, Species Dwarf, Animation UV doll, then points the doll's figure at the Tavern's dwarf warrior preset (the UV sibling is not folk).

## Mutations
- play() not calling unit.animate: test fails (walk). Stage unit = the source (no copy): test fails.

## ui_check
- all 8 sizes soulforge/look/stage: only errors are window-size ones (OS window shorter than the 2532/1440 size, environment). New tap-small/text-small warnings on touch sizes are the Anim buttons, same class as the existing chips.
