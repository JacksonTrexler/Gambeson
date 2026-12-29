# wt22-preview (w-picker-ui-check, w-forge-preview-taps, ?978)

Goal: (1) the Picker popup in ui_check, opened from a forge, at all 8 sizes; (2) the forge Preview card's text, hand-built rows and SpinBox taps sized on the mobile scheme. Builds on `wt21-bodytaps.md` (`Chrome.body`/`keep`, `HudTuning.body_tap_pt`).

## Task 1: Picker state
- `Util/ui_check.gd`: state `skillforge_picker` (Skillforge, Ember Ring, the tag Picker opened from the Damage tags `+ tag`); `POPUPS` (picker, picker_tags, skillforge_picker): the popup is closed and opened again after each resize, since it sizes itself when it opens (before: opened once at 480x270, then the window resized under it, so the old `picker` states showed a desktop-sized popup at every size).
- Found at portrait (1170 wide, 3x): the card kept CARD_H 240 design px, so with 66 px rows and a 66 px filter it showed 2 rows. Fix: `Picker.TOUCH_H` 0.8 (a knob): on the mobile scheme the card's height may reach 0.8 of the screen (portrait 842 design px: 10 rows); landscape unchanged (0.8 x 292 < 240). `Chrome.touch(node)` public accessor.
- No offscreen, spill, overlap, cut text from the popup at any size.
