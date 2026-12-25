# w90-cast-cues: the cast fill's cues and the reticle's layer (wave 2 of `docs/plans/cast-fill-feedback.md`)

Goal: `HUD.fill_event` plays the cues w89-feedback made (lock_fill, lock_ready, confirm, held, cancel, invalid, half_baked, fizzled); reticles draw above units.

## As built
- `Scripts/FillCues.gd` (class_name `FillCues`, HUD `fill_cues`, connected to `fill_event` in HUD `_ready`): `on_event(kind, ctx, now)`; progress -> lock_fill (gate `lock_audible()`, throttle `_last_fill`); every other kind through `FeedbackTuning.fill_cues` (ready -> lock_ready, committed -> confirm, held, cancelled -> cancel, invalid, half_baked, fizzled). ctx goes to the cue whole (confirm reads `stat`, lock_fill `progress`).
- `Scripts/FeedbackTuning.gd` (+ `Tuning/feedback.tres` default): group "Cast fill cues": `fill_cues`, `lock_fill_after` 0.08, `lock_fill_every` 0.1. Pitches, volumes and the 20 ms buzz are already exports on the cues (`Cues/*.tres`, w89-feedback); no cue file changed.
- `Scripts/Overlay.gd`: `_draw_reticles(on)` is called from `draw_top()` with `top` (the z 10 node, above units and bars, under the HUD CanvasLayer); `reticles_on` records the canvas drawn on (the test asks). `reticles`, `reticle_burst`, `reticle_cancel` unchanged.
- `Tests/fill_cues_test.gd` (4 tests, 26 checks): kind -> cue (+ lock_ready's 20 ms buzz behind Haptics), lock_fill gate (0.07 vs 0.09 s, seconds not charge, throttle, silent when full) and pitch 0.9 to 1.3, HUD events reach cues in order with the confirm carrying the skill's stat and pitched by it, reticle drawn on `top` above the units.
- `docs/direction/tuning-log.md`, `decisions-log.md`: Wave 90 sections.

## Calls
- [T0] lock_fill_after 0.08 s, lock_fill_every 0.1 s (spec numbers; other cue numbers unchanged from w89-feedback).
- [T1] *One listener class answers `fill_event`; the kind-to-cue table is a tuning export, not code.*
- [T1] *lock_fill gates on seconds into the fill (charge / rate at the target count), not charge.*
- [T1] *lock_fill silent at full (lock_ready takes over); a resumed fill with kept charge is audible at once.*
- [T1] *half_baked then confirm both play for a half-baked commit; fizzled alone for a fizzle.*
- [T1] *Reticle layer: the existing `top` node, no new node; everything it draws (above the odds brackets, picks) stays above those.*
- [T2][taste] Reticle over HP bars too: bars sit above the tile, so the diamond rarely touches them; nothing to avoid.

## Mutation spot-checks (each failed, reverted)
- lock_fill gate ignoring the target count (`rate(..., 1)`): "the same charge with three targets" fails.
- Reticles drawn on the overlay itself (`_draw_reticles(self)` in `_draw`): "the reticle is drawn on top" fails.

## Measure
Suite: 16132 checks, 1 failed (1582 tests) at start (the failure is `skills_test.test_wiring`: `skill.py check` lint "brood gist is weak", present before this work). Final: 16158 checks, 0 failed (1586 tests) (the skills_test lint failure did not recur).
UI-CHECK (`states=turn`, wide/portrait/four_three): before and after 1 error (portrait `window`: the OS gave 1170x2104, not at size), 35 warnings, findings identical (36 lines both). The first "before" on the unmodified base could not reach `turn` (the known flake); re-run on the change, same as after.
Shots (`S/shot_w90-cast-cues/compare.png`: filling before/after, locked before/after at 4x crop; full `after.png`): before the diamond is half hidden by the Icor sprite; after it draws over the sprite in the stat colour, HP bar and the HUD panels unaffected.

## Undone
- Real sounds (placeholders); volumes unchanged from w89-feedback (not tuned by ear: headless).
- Settings' Relaxed lock_speed untouched.
