# w95-skillforge: Skillforge v1 (forges.md 6 Skillforge row, 1, 2.1, 7)

Branch `w95-skillforge`. Starting suite (79a3ea82): 16477 checks, 0 failed (1648 tests).

## Requirements and facts (dense)
- R4 Skillforge = skill editor + icon editor. R11/R12 composable atomic configurable parts (damage type, targeting pattern, size/intensity); power players make custom skills. R15 fun and easy.
- R13 a ForgeShell scene, tabs Skill / Status / Icon; Try it the one primary action. R18/R19 no instruction text, marks + counts.
- R20-R25 every pick is a ForgeLog event titled by its atom name; recipe replays to the same skill.
- R27/R28/R36 expanded props (hand price ap/cost, knobs scaling/no_density, ai) behind `Expanded.open`, Keyed on a save off its default.
- R68 `Catalogue.DIRS` read from `Content` (one source); R9 in-game Add to game publishes to `user://content/<kind>/`, a source run writes res://.
- R69 a Crucible row lists id, scene; every forge scene sets `back_scene` to the hub (`crucible_test`). This card edits only Skillforge's row.
- R64 no PR 8 files. Siblings own: worldforge/soulforge/keys files (see brief); `Util/god` not touched (siblings add their own cases): `gskill` runs `gun --scene`.
- Facts: IconBuilder is a `Control`, not a `Builder` (w94-pixel); `ForgeShell.pages` was `Array[Builder]`. A skill has no `icon` export (an icon is a path by id). `Pattern` was not in `Catalogue.INLINE`, so no behaviour's pattern could be made in a form.
- Facts: a blank skill is now priced ("even"), ap 0, so the hand price can be an expanded option; `Pricing.ap/energy(s, rank)` are the live price.

## Files
(filled as built)

## Calls
(filled as built)
