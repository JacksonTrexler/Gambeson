# w36-counters (F164, F155, left card)

## Calls (guesses, record as ?-questions)
1. `TickCounter` (Scripts/TickCounter.gd, a Control): a circle with a count; a change drops the old number (and fades it) while the new one fades in from half the drop above; a change mid-tick leaves the number then showing to drop from its current alpha, so rapid uses stack ghosts. `hide_zero` (a badge: no circle at 0, the circle goes with the last number out) or off (the guesses left: 0 shows). 9+ from ten. Numbers in `Tuning/hud.tres` (HudTuning "Counters"): tick_out 0.22 s, tick_in 0.3 s, tick_drop 4 px, guess_ring 3.6, guess_gap 3. All guesses.
2. The w35 charge badge (SkillSlot) now holds a TickCounter child in place of its own `_draw_badge`. A count that changes under another unit or skill is shown, not ticked (tick only when [holder, skill] are the same as last set_badge). HUD's trait-band refresh now calls set_badge after set_state, for that check.
3. The guesses left by a forecast: HUD._hurt() adds `left` (Prediction.left() for the attacker's kind, after the hover's own soft guess) and `by` ([viewer, kind]); Overlay._guess_counter() draws a TickCounter just right of the target's HP bar (the forecast's bar). It is shown, not ticked, when it first appears or counts another viewer or kind.
4. Pan (F155): the Settings "Pan sensitivity" slider only moved a trackpad scroll before. It now also multiplies a mouse or pen drag, a one- or two-finger touch drag, a middle-drag and the glide after it: a new addon setting `PanZoomSettings.drag_sensitivity` (generic, default 1) that BattleCamera.feel() sets from the same CameraTuning.pan_mult(). Curve unchanged: geometric, x1 at slider 0 (the pre-w35 speed, "absolute least sensitive") to x16 (`pan_at_max`) at 100. Default raised 50 (x4) to 75 (x8) in `Tuning/camera_feel.tres` (CameraTuning.pan_default) and the scene's slider. A saved choice (Prefs `pan_sens`) is kept.
5. Left card at 1440x810 (the 480x270 design): HP, EN, RE, AP, MV, DF and the hexagon over a six-slot Skills column, no scroll. Reclaimed: the separator over SKILLS hidden (6 px); skill rows 13 to 11 px (SkillSlot.ROW; also the stale `Vector2(0, 13)` min in _init); the card's item icons 16 to 10 px (UnitCard.CARD_ICON, three to a row); the effects icons share the chips' row (UnitCard.effects is the chips flow); the sub line (level, kind) is a one-line MarqueeLabel; the panel's top and bottom padding 5 to 3 (HUD._ready, a duplicated stylebox). The card is 139 of 139 px.
6. Long skill names marquee at full size (SkillSlot.NAME_FS 7) rather than shrinking: `name_font()` and its hud_test assertion removed.
7. Weeds and Foliage Glossary terms added (`ground` kind, the user's names, no ??), with colours via mechanic.py color.
## Tests
- Tests/tick_counter_test.gd (new, one rule): a change ticks, rapid changes stack ghosts, they clear, a reset shows without a tick.
- hud_test.test_left_card_fits (new): HP..MV rows, the hexagon, and the column fits 270 design px beside six slots (mutation: ROW back to 13 fails it).
- pan_zoom_test.test_feel: drag sensitivity multiplies a drag; default slider is x8 (pan_mult(default) = 8). meadows_test.test_camera: the camera's drag expectations take its drag_sensitivity.
- hud_test: card.effects check reads the chips' flow; name_font assertion removed.
## Screenshots
scratchpad/shots-w36-counters: counter-mid-tick-contact.png (frames of 2 to 1 to 0), settings/settings.png, left/left-own.png, left/left-enemy.png.
## Undone
- The charge badge tick is not screenshotted (no unit with a charge in the driver); it shares the control.
- The unit card's hexagon is a little small at 36 to 40 px tall (unchanged).
