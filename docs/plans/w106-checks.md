# w106-checks: ui_check states (?919), drafts leak (?920)

## Facts
- `ui_check` STATES gain `aim_tile` (Hop: tile skill, no footprint -> brackets on the hovered tile), `aim_area` (Fireball footprint), `sheet_tonic` (sheet in battle, Fibrous Tonic [instils] has no Use; Libranium beside it keeps its Use). Play order: after `docked`, `sheet_tonic` after `sheet`.
- Hover must come from a real motion event: `Input.parse_input_event` in window pixels (`_point()`); `HUD.hover_cell()` is cleared by `_process` while `gui_get_hovered_control()` is set (the OS pointer sits over the card), `root.push_input` / `warp_mouse` did not fix that. The pointer follows the tile after each resize (camera moves).

## Calls
- [T1] Hop = the no-footprint tile skill (jump behaviour); Fireball = the footprint skill (flamewall draws the same `_levels` path).
- [T1] Fixed a real bug the state exposed: `BattleCamera._process` passed `Array[Rect2] + Array` to `edge_vec(Array[Rect2])` (script error every frame with a mouse over the map and a bottom bar). Typed array built first.
- [T1] Portrait `window` ERROR (OS gives 1170x2104) is the Mac screen height: same on the existing `turn` state; not mine.
- [T1] `Drafts.wipe()` at the end of ui_check logs "Couldn't open directory user://forge_uicheck_<pid>" when no forge state ran: harmless, left.
