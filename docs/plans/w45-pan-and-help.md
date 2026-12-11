# w45-pan-and-help (card A)
Baseline: 14626 checks (1313 tests) with my change; one existing test loosened (see Tests).

## Readings
- The user (12-10d): "sliders for pan sensitivity (current sens is absolute lowest, if lower than that)". Host's reading: they felt w36's default (slider 75 = x8), so x8 is the floor, not x1.
- F247: Help pages need `docs/help/*` in an export include filter. F249: generated pages must be readable Markdown.

## Calls (guesses, for the questions list)
1. Pan floor x8: `pan_at_min` 8, `CameraTuning.PAN_FLOOR` 8 (clamp, never lower), `pan_at_max` 64, default slider 50 (x22.6). Curve slider 0/25/50/75/100 = x8 / 13.5 / 22.6 / 38.1 / 64. Together with F246 (real trackpad feel, still unverified on hardware).
2. Migration: Prefs `pan_curve` (2). A `pan_sens` saved under the old curve (x1..x24) becomes the slider giving the same speed now, clamped at x8 (slider 0): old 75 (x10.8) -> 14, old 100 -> 100*ln(3)/ln(8) = 53. A player who never touched the slider (no pref) gets the new default 50. `CameraTuning.migrate_pan`, run once in `HUD` settings setup.
3. Export: no preset existed; created a minimal `export_presets.cfg` ("Desktop", Windows Desktop, include filter `docs/help/*`). Platform is a placeholder guess; the user adds real presets in the editor.
4. Generated pages: `Util/help.gd` (headless Godot) + `Util/help.py gen|check` write `docs/help/generated/{checks,conditions,ground,terms}.md` (name in bold, kind, definition via `Glossary.plain`). `check` regenerates to a temp dir and diffs. The in-game pages are unchanged (still generated live).

## Tests
- `pan_zoom_test.test_feel`, `test_pan_floor` updated to x8 floor / x22.6 default, plus old-slider migration rows.
- `meadows_test.test_camera`: middle-drag position compared with `is_equal_approx` (exact float equality failed at the new multiplier).
- Mutation: `PAN_FLOOR` and `pan_at_min` back to 1 -> test_pan_floor fails 6 checks (reverted).
- No test for the generator: `help.py check` is the guard (run with the tool checks).
