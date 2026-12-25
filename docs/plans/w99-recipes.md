# w99-recipes: content from recipes for agents, two forge gaps closed

## Requirements and facts
- R20-R25 events are title + values, replay from blank; R68 a unit scene is an `instance=` of unit.tscn; R80 `god build <kind> --recipe`; R30 an AI's name keeps ` ??`; R31 output passes the tool checks.
- Start: main 16865 checks, 1692 tests (3ffaa911).
- `OS.has_feature("editor")` is true headless, so `IconBuilder.source` is true in a test: a publish test sets it false or writes `res://Icons/`.
- A Unit has no `ai`; its shown name is `nick` (the node's name can't carry ??). `ForgeEditor.credit` wrote `name` for it: fixed (Unit branch).
- Effect and Item `add_to_project` ignored `ForgeEditor.root` (`--to`): they wrote `res://` straight. Fixed with Unit, Journey; Terrain and SetPiece got `res_root` set by recipe.gd.

## Calls
- [T1] `god build` adds `unit`, `setpiece`, `journey` (recipe.gd's table); no new code path: the builder's own `add_now`. Unit writes `<root>Scenes/<id>.tscn`, an instance of unit.tscn, gid and sidecar recipe, `--agent` marks the nick ` ??`.
- [T1] Icon publish lifted to `IconBuilder.publish_for(shell, kind, id, mark)` (Icon tab's art when the shell holds it on this thing, else the mark placeholder); Skill and Item both call it. Item.publish used to write no icon in a game; the source path wrote only a placeholder.
- [T1] forge_editor_test Try-it: the order dependence was `Arena.chosen` (static) left set by an earlier test (`forge` subset ran Play.go tests first); the test clears it. Failed alone only as `t.sh ... forge`.
- [T1] Examples: `docs/recipes/<kind>-example.json` for skill, effect, item, terrain, unit, setpiece, journey, saved from real forge builds (driver builds each in its forge, `history.recipe_text`). One table test replays all.
- [T2][taste] Help "Recipes" section in builders.md with four title lines, one `god build` line.
- [T0] none.

## As built
Util/recipe.gd, Util/god, god.ps1, Scripts/Builders/{IconBuilder,ItemBuilder,SkillBuilder,UnitBuilder,EffectBuilder,JourneyBuilder}.gd, Scripts/Forge/ForgeEditor.gd (credit), Tests/{forge_editor,allforge}_test.gd, Tests/slow.txt (+2), docs/recipes/*, docs/help/builders.md.
Tests: forge_editor `a_recipe_rebuilds_the_unit_headless` (equal to original, instance=, ContentCheck, --agent nick), `every_example_recipe_adds_its_thing` (7 kinds); allforge publish adds 2 checks (icon written, Icon tab art goes out).
Real run: `god build unit --recipe docs/recipes/unit-example.json --agent` wrote Scenes/hob_warden_example.tscn (removed after), `unit.py check` ok.
Mutations (reverted): `p.save()` in publish_for removed -> allforge fails; credit's Unit branch off -> unit test fails; Arena.chosen reset removed -> `forge` subset failed (before the fix).

## Undone
- unit.py's check is run by hand on a real build (a test can't write Scenes/); the test uses ContentCheck.
- Scenario/map/icon kinds have no recipe build.
