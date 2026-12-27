# wt6-tilehelp

Goal: (1) robust load budgets, (2) tile powers + sigil legend in generated Help, (3) powered-tile tooltip shows its effect once.

## Calls
- [T0] Card 1: reuse `Test.load_factor()` (exists: best-of-5 calibration loop, >=1) instead of a new helper; dress budget = 75 ms x load_factor, measured best of 3 cold-atlas composes. groundlayer_test.test_load_budget scaled the same way (same pattern, same 75 ms).
- Other wall-clock tests (autoend, pace, sight, stats, builders) already scale by load_factor; combat/ideas use work not clock.

## Done
- Card 1: Tests/dress_test.gd, Tests/groundlayer_test.gd. Mutation (compose twice in GroundLayer.over): dress 137.8 ms and groundlayer 77.1 ms both FAIL; reverted. Idle: 71.8 ms / 40.5 ms.

## Card 2: tile powers in Help
- No tile had a Help entry (Glossary has no per-tile terms), so the Ground page (generated) gets extras after its terms: `Scripts/Tiles/TileHelp.gd` (`entries()`: legend per side, then one line per terrain with effects/afflicts/at_end), `Guide.extras(id)` (page marked `<!-- tiles -->` in docs/help/ground.md), used by Guide.text (in game) and Util/help.gd (generated md).
- Legend generated from tiles.d/25-sigils.json: `sigil_helpful/harmful`, `dress` (word -> part: side from the part's offset.x, ramp slot from slots.prop), new `sigil_shape` (word -> shape name: plus, shield, bolt, chevron, X, Z, down arrow) and `sigil_tint` (ramp -> cream/red).
- Line = the tile pane's effect wording (Effect.conditions + summarize) joined by "; ", timing in parens via the on_enter/turn_end terms, then "mark: <shape>". Quiet tiles (Foliage, Reeds, Tall grass, Weeds: concealment only) list effect, no mark.
- [T1] Entry kind label "tile". [T2][taste] "mark:" wording; no instruction sentences.
- Test: tilecompose_test.test_help_lists_sigils_and_powered_tiles (mutation: shape table heal plus -> cross fails it). `help.py check`, tile/skill/mechanic check ok.
- UI: Help window shows the same paragraph list; ui_check state `help` opens the index page, so no layout change to compare.

## Card 3: the tooltip
- The tile pane (HUD._show_pane / _tile_effects, hover or focus) is the only tile hover/inspect: no tooltip_text on tiles. Driver S/driver-wt6.gd painted shrine, stew, brainfog, generator, focused each, dumped %TileLines and screenshot (S/shot_wt6/tile_*.png): each effect group once (Shrine: "Beneficial", "Heal: 10% each turn"; Stew: Heal, Poison, Sleep, Haste each once with turns and "at turn end"; Brainfog, Generator likewise). No duplicate box: no code change.
