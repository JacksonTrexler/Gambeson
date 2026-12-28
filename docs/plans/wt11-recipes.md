# wt11-recipes (w99-recipe-kinds ?899)
Goal: `god build <kind> --recipe` for scenario, map, icon.
## Found
- Util/recipe.gd already builds `scenario` (ScenarioTab) and `map` (ScenarioBuilder) from `--recipe`/`--say`; verified by CLI. Only examples, a test and Help were missing. No shared helper needed (one path in recipe.gd).
- icon: IconBuilder is a Control (PixelCanvas strokes), no Builder/Ops layer.
## Calls
- [T1] icon skipped: no Ops verb layer; a minimal IconOps means designing pixel verbs (new design, not small). Recorded here; no recipe row.
- [T0] examples are `say`-form (`{kind, say:[...]}`), shorter than event dumps.
## Done
- docs/recipes/scenario-example.json, map-example.json; Help lines (builders, journeyforge, worldforge).
- Tests/forge_editor_test.gd: example test gains scenario+map; new test_words_recipes_replay_as_typed_and_refuse_whole (a row a kind: replay == typed, same recipe text; bad line refused, CLI exit 1, nothing added).
- Mutation: a valid line as "bad" fails the refusal rows (2 fails); reverted.
- CLI out: S/out-recipes/<kind>.
