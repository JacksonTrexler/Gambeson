# w78-controls: input schemes, hotbar layout (Default, Left, Bottom), slot numbers

Source: the user's 2026-12-21 words (`docs/agents/answers-2026-12-21.md`, last section), queue card `w78-controls`.
Baseline suite: 15331 checks, 0 failed (1439 tests). Final: 15340 checks, 0 failed (1441 tests).

## Files
- `Scripts/InputScheme.gd` (new, class_name InputScheme): the autoload `Controls` (project.godot) and the pure rules `start()`, `of()`, `next()`, `layout()`, `key_look()`.
- `Scripts/Pad.gd`: `Pad.note()` reads `InputScheme.of()` (one rule of which device an input is).
- `Scripts/HUD.gd`: `bar_layout`, `_relayout()` (setting, scheme change, window resize), `scheme()`, `_on_scheme()`, `key_look()`, `_click_slot()`, `_place_bottom()`, `_square_side()`, `_fit_left()` in bottom layout.
- `Scripts/SlotColumns.gd`: horizontal = square grid (`grid()`, `grid_size()`), up to `most_rows`, then shrink.
- `Scripts/SkillSlot.gd`: `card` became `square` (`set_square`, `_draw_square`), `key_look` (hidden, muted, full).
- `Scripts/SettingsPanel.gd`, `Scenes/UI/settings.tscn`: "Skills bar" picker (Default, Left, Bottom), pref `hotbar_layout`; `_pick_row()` shared with the Allied glow row.
- `Scripts/HudTuning.gd`: `square`, `square_touch`, `square_min`, `square_rows`, `key_muted` (the card_* knobs removed).
- `docs/help/hotbar.md`: "Where it stands".
- `Tests/skills_bar_test.gd`.

## Calls (each a question for the coordinator)
1. **A new autoload, `Controls`** (script `InputScheme.gd`, class_name `InputScheme`: an autoload can't share its class's name). Pad stays the glyph layer; its own "was it a pad" check now asks `InputScheme.of()`, so there is one device rule.
2. **A number key on mobile stays mobile.** The rules clash: "swap when a key is registered" vs "mobile: numbers hidden unless a number key is pressed (muted)". So a hotbar number key on the mobile scheme keeps mobile and shows the numbers muted; any other key switches to desktop.
3. **What counts as which input:** a key press or a mouse button or motion is desktop; a pad button press or an axis past `Pad.dead` + 0.1 (Pad's own threshold) is console; a screen touch or drag is mobile. These say nothing: key releases, a stick's drift, mouse events the OS makes from a touch (`DEVICE_ID_EMULATION`), and trackpad gestures (phones and laptops both send them).
4. **16:9 is measured on the real window**, with 0.01 of slack for windows a pixel short. A window smaller than 480x270 counts as 480x270, as ScreenFit draws it; headless tests (100x100) stay Left.
5. **The setting replaces the old "Skills bar along the bottom" toggle.** A saved `skills_bottom = true` becomes `hotbar_layout = "bottom"` once. The new default is Default.
6. **Bottom bar look:** square icons only, 22 px (30 on mobile, as a fingertip's target). The key sits bottom left, the rank bottom right, the badge top right. Rows are evened out (4 slots that need two rows go 2+2). Past 3 rows the squares shrink, down to 14 px. A multi-slot skill is one wide square kept to its row. A skill with no coloured art shows its placeholder icon (its initials). The left bar hides those, but a square has no name beside it.
7. **Bottom bar placement:** as wide as its squares and centred. It sits beside the left bar while that reaches down to it; otherwise it is centred across the whole width.
8. **With the bar at the bottom, the left block is as tall as its content** (the whole card unscrolled) rather than BAR_TALL, so there's no gap where the skills stood.
9. **Number styles:** muted is `HudTuning.key_muted` (0.35 opacity). Desktop starts in full. A click on a slot or band entry mutes it; a number key brings back full strength. Mobile shows the numbers muted once a number key is pressed this battle (`_key_seen`, kept per HUD). Pad slot steps (the triggers) leave the style alone.
10. **Fix:** Settings > Reset on Display never reset the Allied glow picker, because an OptionButton is a BaseButton and got `button_pressed`. The OptionButton branch now goes first.

## Tests
- `skills_bar_test.test_scheme_switch`: the event type → scheme rule. Mutation: dropping the mobile number-key exception fails 1 check.
- `skills_bar_test.test_default_layout`: scheme and aspect → Left or Bottom. Mutation: ignoring the mobile scheme fails 1 check.
- `skills_bar_test.test_bottom_bar` re-pointed from the toggle to the picker: squares, in a row.

## Shots
`S/w78-shots/<WxH>-<scheme>-<layout>.png`: 36 shots (4 sizes × 3 schemes × 3 layouts). Also `1920x1080-desktop-bottom-clicked.png` (numbers muted), `1920x1080-mobile-bottom-numkey.png` (numbers muted on mobile) and `1170x2532-mobile-bottom-wrap-demo.png` (squares forced large to show the rows wrapping). Contact sheets: `S/w78/sheet-<WxH>.png`. Driver: `S/w78/shot.gd`, runner `S/w78/all.sh`. The scheme is faked by sending events to `Controls._input()`.
Fixed after looking: the left card collapsed in the bottom layout (call 8), and the squares were small on mobile (call 6).

## Undone
- No real 3-row case in the shots: a starting leader has 4 slots, so the wrap shows only in the forced demo.
- The bottom bar can cover the map's lowest row; the camera's safe rect doesn't count it (it didn't before either).
