# help-today: Help pages for the 2026-12-23 systems

Goal: player-facing Help (`docs/help/`) for the cast fill and half-baked casts, the reticle, the Audio settings and clock warnings, and Adjust UI. Not the forge pages.

## As built
- `docs/help/casting.md` (Cast time): the two inputs (select auto-aims; click a target or press the skill again), held clicks, right-click lets go, charge kept for the turn, fill speed (0.45 s x 0.85^m, 0.12 to 0.8 s, skill's own stat, extra targets), Target lock speed, half-baked impact table, fizzle costs nothing, Slapdash ??, the AI casts whole. From `Scripts/CastFill.gd`, `CastFillTuning.gd`, HUD "Cast time" section, `docs/plans/w89-cast-fill.md`.
- `docs/help/reticle.md` (The reticle): stat colours, the seven states, the forecast's one wait, the halo on any ground, High contrast and Reduce motion. From `docs/plans/w89-reticle.md`, `w90-cast-cues.md`, `w91-reticle-contrast.md`, `Scripts/Tags.gd`.
- `docs/help/clock.md` (The clock and sound): turn length (`HUD.turn_seconds()`), pauses, the warnings (`ClockFeedback.due()`, tint, pulse, label grow), stingers, music tension, the Audio tab (volumes, Timer ticks, Haptics, Reset). From `Scripts/ClockFeedback.gd`, `Cues/tick.tres`, `SettingsPanel._audio_tab()`.
- `docs/help/adjust.md` (Adjust UI): turning it on, the three sections, snap, places kept, the grip, panel becomes a window, UI opacity, Section spacing, Reset. From `Scripts/HudLayout.gd`, `SettingsPanel.gd`, `HudTuning.gd`.
- `docs/help/index.md`: the four pages, Cast time and The reticle after The Skills bar, The clock and sound and Adjust UI after Terms (settings-like pages before the builders).
- `docs/help/play.md`: three links in (the fill in "Hover to plan", the clock page after the clock sentence, Adjust UI after the turn order).

## Calls
- [T1] *Four pages, not one per system: the Audio settings and the clock warnings share a page because the tab's toggles are about the clock.*
- [T1] *The half-baked table gives 99%, 90%, 75% and under 50% (computed from the tuning defaults: 78, 57, 28, 0), so the curve reads without the formula.*
- [T1] *Numbers in the pages are the tuning defaults today; a tuning change wants the page touched (no generation for these).*
- [T2][taste] Page titles "Cast time", "The reticle", "The clock and sound", "Adjust UI" (the user's own words where there were any).
- No new game names; Slapdash ?? keeps its marks.

## Checks
- `python3 Util/help.py gen`: not run (no Godot in this cloud workspace). No Glossary change, so `docs/help/generated/` should come out unchanged; the Mac session can confirm with `python3 Util/help.py check`.
- `glossary_test` rules checked by hand with a script: every page in `docs/help` is in the index and every link lands; every `{action}` names an input action.
- Suite and `Util/ui_check.sh` (the Help window with the new pages): not run, no Godot here.
