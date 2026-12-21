# w77-one-bar: one bar, the log as a window, battle-HUD deslop, full screen

Source: the user's 2026-12-21 UI message (`docs/agents/answers-2026-12-21.md`, last section), F291, F292.
Baseline suite: 15816 checks, 0 failed (1439 tests).

## Goal
- No right bar: Round/Turn, the turn order and Begin/End turn join the left bar.
- The log is a window (like Help) from its own dock icon; Esc or the icon closes it. No LOG title toggle, no LogLine.
- Battle HUD deslop: no instruction or caption sentences.
- Full screen by default; the HUD holds at every listed size.

## Calls
(filled as built)

## Files
`Scenes/UI/hud.tscn`, `Scripts/HUD.gd`, `Scripts/IconButton.gd`, `Scripts/Spellbook.gd`, `Scripts/BattleCamera.gd`, `project.godot`, tests.

## Done / next
- [ ] scene + HUD.gd
- [ ] tests
- [ ] full screen + shots at every size
