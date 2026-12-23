# w89-feedback: the component-based feedback system (card 1 of `docs/plans/cast-fill-feedback.md`)

## Goal
Sound and clock feedback that later sound work and the cast cards plug into: `Feedback` (fire a cue by name, set a param), cues made of parts, pooled players on buses, music layers on tension, placeholder WAVs, the turn clock's cues and panel tint, the Settings for all of it.

## As built
- `Scripts/Feedback.gd` (class_name `Feedback`; autoload `FeedbackHub`): `Feedback.fire(&"cue", ctx)`, `Feedback.set_param(&"name", v)`, `param()`, `flag()` (a Prefs toggle, cached), `pref_changed()` (SettingsPanel._put calls it for every change), `volume_db()` / `set_volume()` / `apply_volumes()`, a pool of `voices` players (`play_sound()`: a free one, else past a sound's voice limit its own, else the oldest). `Feedback.fired` keeps the last 32 cues for tests. With no node (headless tests) a cue still decides (cooldown, pick) but plays nothing.
- `Cue` (`Cues/<name>.tres`) holds `CueComponent`s: `CueSound` (streams; pick by a ctx key or random no-repeat; bus; volume; pitch from a ctx number or a key list over by_from..by_to -> pitch_from..pitch_to; cooldown; voices), `CueHaptic` (ms, behind `haptics`). Every part has a generic gate: a ctx value range and a Prefs toggle (`pref`). A visual part is one more subclass with `play()`.
- `MusicLayers`: an `AudioStreamSynchronized` of `FeedbackTuning.layers` on the Music bus; each layer's gain follows `tension` (`gain()`), crossfaded; plays while the `battle` param is on.
- `ClockFeedback` (HUD `clock_fx`, called from `_tick_clock()` only): `due()` (ticks at 7, 3, 2, 1 s; heartbeats at 3, 2, 1; out_of_time at 0), `level()` / `tint()` / `pulse()` (the shared Panel stylebox's border and the clock label; restyled only when the look changes), `tension()`; `reset()` at turn end, `stop()` on HUD exit.
- `Tuning/feedback.tres` (`FeedbackTuning`): every number (volumes, curve, voices, jitter, thresholds, colours, pulse, grow, contrast px, music layers, tension span).
- `default_bus_layout.tres`: Master -> UI, SFX, Music.
- `Util/sfx.py`: `build` (recipes -> placeholder WAVs under `Assets/Audio/` and missing cues; never `Assets/Sounds/`), `list`, `check` (streams exist and imported; every `Feedback.fire(&"x")` in Scripts/Behaviours has a cue; music layers exist). In `tooling_test.test_checks`.
- Cues: lock_fill, lock_ready (+haptic), confirm (stat-pitched), held, cancel, invalid, turn_start (ally/foe), tick (+haptic last 3 s), heartbeat, out_of_time, turn_end, half_baked, fizzled. Wired now: turn_start (HUD listens to `Battle.turn_changed`), turn_end (`HUD.end_turn()` with time left), tick / heartbeat / out_of_time and tension (`_tick_clock()`). The rest wait for w90-cast-cues.
- Settings: Audio tab (Master volume, Interface, Effects, Music; Timer ticks; Haptics), Reduce motion (Display, pref `reduce_motion`, in `HUD.SETTING_DEFAULTS`), Target lock speed (Gameplay, pref `lock_speed` 1.0 Normal / 2.0 Relaxed). Each in Reset.
- Help: one sentence in `docs/help/play.md` on the clock's warning.

## Tests (`Tests/feedback_test.gd`, 10 tests, one a rule)
pick, cooldown, pitch, gate, tick schedule, tint, clock wiring (HUD: tick + amber panel, plain while Settings open, plain and turn_end at the end, plain after the HUD goes), volume (dB curve, bus layout, a change reaches the bus), layers, settings. `sfx` added to `tooling_test.test_checks`.
Mutation spot-checks: heartbeat at every mark (`m <= amber_at`) fails `test_tick_schedule`; volume without the curve fails `test_volume`. Both reverted.

## Calls
- [T1] *`Feedback` is a class_name with a static API; the node is the autoload `FeedbackHub` (a class_name can't share its autoload's name). Headless tests have no autoload, so a cue still decides and records in `Feedback.fired`, playing nothing.*
- [T1] *turn_start is one cue whose two stingers are picked by `ctx.side` (ally, foe; ally = `Faction.friends` with the player's), not two cues: one fire site, each path replaceable.*
- [T1] *confirm is one sound pitched by the skill's stat (six pitches in stat order, 0.8 to 1.4), not six files; a CueSound with six streams and `pick_by = stat` is the other reading, a data change.*
- [T1] *Buses: the interface's cues (lock, confirm, clock, turn) on UI; cast outcomes (half_baked, fizzled) on SFX; music on Music.*
- [T1] *turn_end plays when the player ends the turn with time left (End turn, auto-end); running out plays out_of_time instead, not both.*
- [T1] *The heartbeat sounds at the last three ticks' marks, under them; no tick at 6 to 4 s (the spec's "at 7 s, then each second from 3").*
- [T1] *The clock label's 1 px grow rides the pulse's first half; under Reduce motion it stays grown while warned (steady, no pulse).*
- [T1] *Music plays from the first player turn's clock to the HUD leaving; tension = 1 - left / 15 s on the player's turn, 0 otherwise and while Settings or Help pauses the clock.*
- [T1] *Toggles a cue part obeys are one generic field (`CueComponent.pref`), and SettingsPanel tells Feedback of every change through one call in `_put`: no per-setting plumbing.*
- [T1] *The clock's numbers live in a new `FeedbackTuning`, not `HudTuning` (w89-reticle edits HudTuning this wave).*
- [T1] *Lock speed is a picker on Gameplay (R9: Normal 1.0, Relaxed 2.0); Reduce motion a toggle on Display; Audio a tab between Display and Stats.*
- [T2][taste] Slider names Master volume, Interface, Effects, Music; toggles Timer ticks, Haptics (tooltip "On a phone"); placeholder tones as sketched in `Util/sfx.py` CUES; three drone layers.
- [T2][taste] Tint at rest 55% opacity, 100% at a pulse's height: "subtle", per the user's words.
- [T0] amber_at 7, red_at 3, amber #f0a830, red #e8305a (spec); tint_rest 0.55, tint_peak 1.0, pulse_secs 0.35, pulse_steps 6, label_grow 1, contrast_border 1.
- [T0] Volumes 80 / 80 / 80 / 50 (Music lower: placeholder drones), volume_curve 2.0 (50% = -12 dB), voices 12, jitter 0.02.
- [T0] Music: layer_in 0 / 0.35 / 0.7, layer_ramp 0.25, music_fade 1.5 a second, tension_span 15 s.
- [T0] Cues: lock_fill pitch 0.9 to 1.3 by progress, cooldown 0.1, 1 voice; tick pitch 0.9 to 1.3 from 7 to 1 s; haptics 20 ms (lock_ready, ticks at 3 s or less); turn_start cooldown 0.3; per-cue volume_db -10 to 0.

## Notes
- Perf: restyling the shared stylebox costs nothing measurable headless (frames 6.9 to 8.1 ms restyled vs 5.1 to 7.3 ms plain on the M3); restyles are capped at pulse_steps a second anyway.
- ui-check: before, `turn` couldn't be reached (flaky); after, all three states reached, no new ERROR (the portrait `window` error is the OS); the new warnings are the known portrait text-small / tap-small on the turn screen (F292), now reached. Shots: Audio and Display tabs, the clock at 6 s (amber) and 3 s (red).

## Undone
- The cast cues' wiring (w90-cast-cues); visual cue parts; real sounds and music (placeholders at fixed paths).
