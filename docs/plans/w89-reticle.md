# w89-reticle: the targeting reticle and lock fill indicator (card 3 of `cast-fill-feedback.md`)

Goal: draw the reticle (diamond states, stat colours, burst and cancel) in Overlay; no fill system here (w89-cast-fill assigns `Overlay.reticles` and calls the two functions).

## Files
- `Scripts/Reticle.gd` (new): pure geometry. `parts(r, age, high, reduce, t)` -> lines `{a, b, color, width}` around the origin; `burst_parts(r, kind, age, high, reduce, t)`; `tint(cols, u)`; `life_of(kind)`. Constants HOVER FILLING HELD LOCKED INVALID COMMIT CANCEL.
- `Scripts/ReticleTuning.gd` + `Tuning/reticle.tres`: every size, alpha and time.
- `Scripts/Overlay.gd`: `var reticles: Array` (setter redraws), `reticle_burst(cell, colors: Array[Color])`, `reticle_cancel(cell)`, `_draw_reticles()` after `_draw_picks()` (above the odds brackets and targeting), `reduce_motion`, `_tick_reticles()` in `_process`. The interface names and signatures are exactly the shared interface.
- `Tests/reticle_test.gd` (6 tests, 31 checks; `ui` segment).

## Calls
- [T0] Numbers (all in `Tuning/reticle.tres`): diamond 22 px, line 1 / 2 high contrast, hover alpha 0.6, base outline 0.3 (held 0.55), inner lines white 0.55 until full, held lighten 0.45, flash 0.2 s lighten 0.8, pulse 1.2 Hz dimming 0.25 and swelling 4% (none with Reduce motion), commit 0.15 s to 125%, cancel 0.1 s to 70%, dashes 3 px / 2 px gap, shadow line alpha 0.35, tick 0.15 to 0.35 of the half-diagonal.
- [T1] Two stats colour the diamond as a left-to-right gradient (first stat left), the way a skill summary's `{g:}` lerps along its word (Glossary), rather than a hard split: continuous at the top corner, and one rule for one or several colours (`Reticle.tint`).
- [T1] A dark 1 px-wider line under the outline (`shadow`) so the white diamond reads on pale ground; the stat colour on its own stat-coloured ground (green on grass) still reads only through it. Set `shadow` to 0 to drop it.
- [T1] Lock time (flash, pulse) is tracked in Overlay by cell (`_locked_at`, set when a cell's state first becomes locked in a new list, cleared when it leaves or drops back), so the interface carries no timestamps.
- [T1] A cancel shrinks the cell's reticle as it last was: `reticle_cancel` reads `reticles` or, if the pointer already left the list, the one just dropped (`_gone`); with neither, a hover diamond. Progress is kept elsewhere (cast-fill).
- [T1] Reduce motion (`Prefs` `reduce_motion`, default false, read every second since it is a file read; the sibling adds the setting): no scale on commit or cancel, no pulse; they still fade and a cancel still turns grey; the lock's one flash stays (a colour change). *Read the spec's "colour changes only" as allowing alpha fades.*
- [T1] High contrast read from `hud.high_contrast` (the Overlay already reads it for suspicious marks).
- [T1] Inner lines stay white at 0.55 until fill reaches 1, then take the stat colour (the spec's "at full"), not a gradual blend.
- [T1] An invalid reticle cancelled draws as a hover diamond.
- [T2][taste] Drawn after `_draw_picks()` so it sits over the targeting wash, not only over the odds brackets.

## Mutation spot-checks
- Trace uses `fill * 2.0` instead of `* 4.0`: `fill 0.5 traces half the outline` and the two-colour test fail.
- Burst scales under Reduce motion: `Reduce motion: neither moves` fails.

## Seen (ui-check driver, `S/shot_w89-reticle/`, 1920x1080 = 4x the 480x270 space)
All states, High contrast, a commit mid-swell and cancels mid-shrink read as the spec; the gradient shows red to blue. Locked in green on grass is the weakest read (the shadow line helps). Not done: nothing wires it to input (w89-cast-fill); the Reduce motion setting itself (w89-feedback).
