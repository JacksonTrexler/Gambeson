# w104-pattern-lift: ?875 leftovers, ?888 tonic, ?884 DOES hooks

## Hard requirements and facts
- R73 (forges-requirements): the Tonic is a between-battle item; `Battle._act_use_item` refuses it.
- Footprints and previews of the shipped area skills unchanged: `Tests/pattern_fixture.json` (7 area skills + starpanel, startile, generator now), ranks I-V, two aims; the star rows were dumped from the OLD star_place before the lift.
- `Battle.zone_levels` was the darkstone/zone disc; the fixture's darkstone rows (dumped before w93) are its proof. `Battle.in_cone` unused since w93.
- Base for the baseline: w93-pattern recorded 16262 checks, 0 failed (before w94-w96 landed); starting count of this branch is in "Done".

## Calls
- [T1] Overlay `_levels`: behaviours' `levels()` (zone, layer), plus level 1 on any other footprint tile (fireball, flamewall, star_place). Skills with a tile target and no footprint (jump, scout, theseus, channel, guard, rift, summon_per_rank) used to draw a rank-radius disc via zone_levels; they now draw nothing (the disc was never theirs).
- [T1] `Pattern` kind `line` steps one tile along the longer axis (was Euclidean unit steps, `round(dir * i)`): star_place's line did that, and no shipped skill used Pattern line. Horizontal/vertical lines are unchanged; `size` counts those steps. describe: "{r} tiles long".
- [T1] star_place: `@export var pattern: Pattern` for point (default burst size 0) and line (default line, size -1) shapes; size -1 reaches the cell (the longer axis to it). bridge, pair, nest are not patterns (stay in `_plan`). `_line()` removed.
- [T1] One shared predicate `Item.between_battles()` (instils != null): Battle._act_use_item refuses on it; CharacterSheet's Use button (the HUD's item menu) leaves it out. The AI never uses consumables (books only), so no AI change.
- [T0] DOES gains `cast_at` and `unchanneled` (channel.gd, rift.gd have only those among hooks).

## Done
- Starting suite (origin/main b6daf11b): 16925 checks, 0 failed (1697 tests). Final: 16931, 0 failed (1697 tests). verify.sh: every check ok, launch clean.
- Tests changed: `pattern_test.test_footprints` (+ starpanel, startile, generator in the fixture; fixture re-dumped from the OLD star_place, the other 7 skills' rows identical); `keys_test.test_tonic` (+1 check: refused in battle); `content_check_test.test_behaviour_rules` (+2: only cast_at / only unchanneled does something).
- Mutations (each failed, reverted): Pattern line back to Euclidean steps -> fixture (starpanel); drop `between_battles()` in `_act_use_item` -> keys_test; drop cast_at/unchanneled from DOES -> content_check_test.
- Removed: `Battle.zone_levels`, `Battle.in_cone`, `StarPlace._line`.
- ui_check ran: its 2 errors are the Mac window not reaching portrait size (1170x2104 vs 2532), not this change; it does not capture the targeting overlay or the sheet's tonic row, so those two are untested visually.
- Undone: docs/queue.md and todo cards not ticked (docs are the host's).
