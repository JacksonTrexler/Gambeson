# wt18-uicheck
Goal: (1) w-skillforge-icon-state (?971): skillforge states reach the screen. (2) wt-prewarm-frame (?947): find the 25 ms prewarm frame.

## Task 1 as built
Cause: the `skillforge*` branch of `_enter` (Util/ui_check.gd) had no `await _frames; return true` at the end, so it returned null -> "couldn't reach this screen" for all three skillforge states (not only icon; `jump` itself worked). Added `await _frames(6); return true` (as allforge).
Result (8 sizes, `skillforge_icon`): 0 layout errors (no offscreen/spill/cut/overlap). Only the portrait OS-size window error (env) and landscape/portrait tap-small, portrait text-small (chrome at 7-8 design px, global to every forge, same as Skillforge tab).
## Calls
- [T1] Portrait small-tap/small-text on the Icon tab left: 7 px buttons are the shared builder chrome (every forge tab shows them), a per-tab fix would not be clean.
