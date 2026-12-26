# w106-checks: ui_check states (?919), drafts leak (?920)

## Facts
- `ui_check` STATES gain `aim_tile` (Hop: tile skill, no footprint -> brackets on the hovered tile), `aim_area` (Fireball footprint), `sheet_tonic` (sheet in battle, Fibrous Tonic [instils] has no Use; Libranium beside it keeps its Use). Play order: after `docked`, `sheet_tonic` after `sheet`.
- Hover must come from a real motion event: `Input.parse_input_event` in window pixels (`_point()`); `HUD.hover_cell()` is cleared by `_process` while `gui_get_hovered_control()` is set (the OS pointer sits over the card), `root.push_input` / `warp_mouse` did not fix that. The pointer follows the tile after each resize (camera moves).

## Calls
- [T1] Hop = the no-footprint tile skill (jump behaviour); Fireball = the footprint skill (flamewall draws the same `_levels` path).
- [T1] Fixed a real bug the state exposed: `BattleCamera._process` passed `Array[Rect2] + Array` to `edge_vec(Array[Rect2])` (script error every frame with a mouse over the map and a bottom bar). Typed array built first.
- [T1] Portrait `window` ERROR (OS gives 1170x2104) is the Mac screen height: same on the existing `turn` state; not mine.
- [T1] `Drafts.wipe()` at the end of ui_check logs "Couldn't open directory user://forge_uicheck_<pid>" when no forge state ran: harmless, left.

## ?920 drafts leak
- Cause: not a leaked file from another test. `Catalogue.DRAFTS` was a const `user://forge/drafts`, shared by every run and the player; only `Drafts.root` (autosave, logs) is per-pid. `Crucible.recent_drafts()` sorts all `.tres` there by mtime (ties: path, and `user://forge/...` sorts before `user://forge_test_...`), so any other process (a second suite, a builder, the game) writing a draft in the autosave's second put it first: "five drafts, the autosave first (5)" failed.
- Reproduced: `forge_shell_test.test_the_crucible` alone with a loop touching `drafts/skills/zz_concurrent_probe.tres` every 0.2 s -> 3 FAILs. Same loop after the fix -> `4 checks, 0 failed`.
- Fix [T1]: `Drafts.drafts()` = `root + "/drafts"`; `Catalogue.DRAFTS` / `Builder.DRAFTS` consts removed, all 19 users (Scripts, Tests) call it. In the game root is `user://forge`: same path as before. Tests' drafts now go to the per-pid `user://forge_test_<pid>` folder that `Tests/run.gd` already wipes; `ui_check` crucible state is isolated the same way. No new test: the existing test is the regression (it failed under the loop before).
- Left: `Drafts.mark` (`user://forge/migrated`) is still shared; `builders_test` Ctrl+S leaves `shortcut_probe.recipe.json` (now in the test folder, wiped).
- `reverse` found a second leak (order, not user://): `skillforge_test` set `IconBuilder.source = false` and its restore line sat after `return` in `fire_tagged` (dead code), so in reverse `forge_editor_test` icons went to the player's folder -> "placeholder icon" check failed. Restore moved to the end of the test. `reverse skillforge_test forge_editor`: 1 failed -> 0.
