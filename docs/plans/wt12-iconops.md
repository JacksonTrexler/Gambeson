# wt12-iconops (?959 wt-icon-ops)
Goal: icon editor on the shared Ops verb layer; humans (strokes) and agents (`god build icon --say/--recipe`) say the same lines.
## As built
- `Scripts/Forge/IconOps.gd` (extends Ops, target = PixelCanvas): `pen|line|fill [mirror] <colour> <x,y>...`, each = one "Pixel" event (each=true, title as given).
- `PixelCanvas`: strokes collect visited cells; `_commit` takes the live paint back and runs the verb (so UI stroke == typed line, same event/undo); static `stroke_on/dot_on/flood_on` shared by live paint and verb.
- `IconBuilder.open(..., fresh)` skips the draft; `ops()`.
- `Util/recipe.gd` kind `icon` (`--for kind:id` or recipe "for", `--say`, `--recipe`, `--to`, `--words`); `Util/god icon words`; `docs/recipes/icon-example.json`; Help line in builders.md.
- Tests: pixel_test.test_a_stroke_is_its_typed_line; forge_editor_test icon row (replay == typed, bad word refused, CLI refuses whole, saves nothing) + example recipe row.
## Calls
- [T1] Colour, tool, eyedrop, zoom, Mirror toggle are canvas state, not verbs: a stroke's line carries colour and `mirror` (no no-op events, replay is self-contained). No `pick`/`mirror` verbs, no clear/wipe verb (no such control; `pen clear` is the eraser).
- [T1] Owner (Pick) is the builder's/CLI's `--for kind:id`, not a verb (not canvas history). Save = IconBuilder.save (what publish_for calls), done by the CLI after the lines.
- [T1] Free hex colours accepted, not only palette swatches (eyedrop can hold any).
- [T0] No doc class (ScenarioOps has none). No visible control changed: ui_check not needed.
## Mutation spot-check
IconOps ignoring `mirrored` -> pixel_test mirror check fails (and the typed-line row); reverted.
