# w78-controls: input schemes, hotbar layout (Default, Left, Bottom), slot numbers

Source: the user's 2026-12-21 words (`docs/agents/answers-2026-12-21.md`, last section), queue card `w78-controls`.

## Goal
- Input scheme state (desktop, console, mobile) switching on the last input; a signal HUD listens to.
- Settings "Skills bar": Default, Left, Bottom. Default = Left on a non-mobile scheme at 16:9 or wider, else Bottom.
- Bottom: square icons in rows along the bottom edge, up to 3 rows; names in the tip.
- Slot numbers: desktop full, muted once a skill is picked by click/tap (a number key restores); console none; mobile none until a number key, then muted.

## Files
- `Scripts/InputScheme.gd` (new, class_name InputScheme): the autoload `Controls` and the pure rules (`next()`, `layout()`, `key_look()`).
- `Scripts/HUD.gd`, `Scripts/SlotColumns.gd`, `Scripts/SkillSlot.gd`, `Scripts/SettingsPanel.gd`, `Scripts/HudTuning.gd`, `Scenes/UI/settings.tscn`, `Scripts/Pad.gd`, `project.godot`.
- Tests: `Tests/controls_test.gd` (two rules), `Tests/skills_bar_test.gd` (bottom bar re-pointed to the layout setting).

## Calls
(filled as built)

## Done / next
(filled as built)
