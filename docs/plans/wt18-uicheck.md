# wt18-uicheck
Goal: (1) w-skillforge-icon-state (?971): skillforge states reach the screen. (2) wt-prewarm-frame (?947): find the 25 ms prewarm frame.

## Task 1 as built
Cause: the `skillforge*` branch of `_enter` (Util/ui_check.gd) had no `await _frames; return true` at the end, so it returned null -> "couldn't reach this screen" for all three skillforge states (not only icon; `jump` itself worked). Added `await _frames(6); return true` (as allforge).
Result (8 sizes, `skillforge_icon`): 0 layout errors (no offscreen/spill/cut/overlap). Only the portrait OS-size window error (env) and landscape/portrait tap-small, portrait text-small (chrome at 7-8 design px, global to every forge, same as Skillforge tab).
## Calls
- [T1] Portrait small-tap/small-text on the Icon tab left: 7 px buttons are the shared builder chrome (every forge tab shows them), a per-tab fix would not be clean.

## Task 2: wt-prewarm-frame (?947), as found (no code change)
Driver: `godot --path . -s Tests/sims/busy_fight.gd -- 10 ground n=1 rounds=1` (windowed, M3, 120 Hz: an idle frame is 8.33 ms). Temporary instrumentation (per-step timing, per-frame wall + draw, a baseline with no prewarm), reverted.
- Prewarm work a frame: <= 5.6 ms here (3.2 ms typical, slice 3); every step <= 2.8 ms (mask_one 2.6; `full` 0.4); per-terrain step building <= 0.7 ms (one 4 ms `Energizing shrine` first-time dress); file loads in the slice. So the CPU the prewarm spends in a frame is the 6.3 ms already known; no one step or whole-map `get_used_cells` loop is behind a long frame (the prewarm walks none: it reads Terrain files and composer caches only).
- Wall frames: baseline no prewarm, 4000 frames: median 8.86 (loop overhead), max 10.8. With prewarm: a typical top frame 10-12 ms at terrain starts (work 3 + the frame's ~5 ms draw, over the 8.33 slot), plus 0-3 rare 15-20 ms frames a run (the "25 ms" on the target is this). Those outliers: not at any step (a frame whose step took < 3 ms is 20 ms), not reduced by a smaller slice (slice 0.01 = one step a frame: still 15-20 ms), not when the step bodies are skipped (max 11.5 over 5700 frames). So they need the composer's real work but are not its CPU time; they are in the engine/OS part of the frame.
- Remaining suspect (not proven): memory. The caches hold 2592 whole-tile images + 96 mask images + 7 macros = 241 MB static (peak 336 MB) after the prewarm; page faults / OS memory pressure on the allocation path show up outside the step timing. No contained fix at slice or defer level: the cost is not in work that can be sliced finer or moved.
- Follow-up candidates (not done): cap the warmed `_full` windows (only the macro windows x variants a map uses, 2592 images is most of the 241 MB); measure RSS vs outliers with a leaner prewarm (e.g. only grass + terrains a scenario names).
## Calls
- [T1] No change to GroundLayer: nothing contained to slice or defer was found; recording the breakdown is the card's stated alternative.
- [T1] Outlier rate (0-3 a 4000-frame run) is a 1 in 1500 frame event on this M3 at 120 Hz; on a 60 Hz target a frame is 16.7 and the 3 ms slice fits easily, the rare long frame is not ours to slice.
