# w97-editor: the forges in the Godot editor (forges.md 4.2, 3.1 Agents, 7 Wave 5)

Branch `w97-editor`. Starting suite (d05c2fb6): 16770 checks, 0 failed (1676 tests).

## Requirements and facts (dense)
- R9/R10 the forges work in the editor as well as in-game; they double as dev tools. R30 a person's name as typed, an AI's gets ` ??`. R21-R24 an agent works from event titles (recipes). R31 forge output passes the Util tool checks. R64 no PR 8 files.
- Fact: no autoloads exist (Ui, Feedback, Game... are class_name statics); forge scripts are not `@tool`, nor are the resource classes they call (Skill.gd, Effect...). A non-`@tool` script instanced in the editor is a placeholder: nothing runs.
- Fact: `Engine.has_singleton("EditorInterface")` is true in any editor-build process; `get_singleton` errors outside the editor itself, so the seam gates on `Engine.is_editor_hint()` (a game played from the editor, a headless `-s` run: false).
- Fact: a word written `&"word"` in a script is a "known tag" to `skill.py known-tags`; author/meta/class words are plain strings so `known_tags.json` is unchanged.
- Fact: `Builder.write` saves through ResourceSaver; `skill.py new` already had `put_on_tree` / `put_in_options` (text-anchored); `wire` reuses them.

## Files
`addons/forges/{plugin.cfg,plugin.gd,screen.gd}`, `project.godot` (enable line), `Scripts/Forge/ForgeEditor.gd` (new seam), `Scripts/Builders/Builder.gd` (`author`, `add_now`, `rebuild`, scan in `write`, editor `play`, `_tool_bad` badge), `SkillBuilder.gd` (Learned by, icon, ai kept), `Catalogue.gd` (`SkillRoot` -> Trees), `ForgeLog.gd` (`from_recipe`), `Arena.gd` + `Play.gd` (try.tres, 2 lines each), `Util/skill.py` (`wire`), `Util/recipe.gd` + `Util/god` + `god.ps1` (`build <kind> --recipe`), `Tests/forge_editor_test.gd`.

## Calls
- [T1] The Crucible main screen does not host `crucible.tscn` in place: that needs `@tool` on every forge script and on Skill/Effect/Tier/Behaviour... (sibling-owned `Skill.gd`), plus the autoload-less statics working in the editor. It is a screen of buttons (the hub, then each `Crucible.FORGES` row whose scene exists, read from the script's constant map) that plays the scene with `play_custom_scene`: there `OS.has_feature("editor")` is true, so the forge is the source run it already supports (Add to game writes res://, Learned by wires, tools check). The editor scans when the played scene stops (`screen.watch`, 0.5 s timer). `Engine.is_editor_hint()` scene changes -> hosted tabs: not built (dead code until the scripts are `@tool`); the seam is `ForgeEditor.editor()`.
- [T1] When a builder does run in the editor's own process (`ForgeEditor.editor()` non-null: a future `@tool` host, or a test's stand-in), Add to game's `Builder.write` scans the file system for a res:// write, and Try it (`Builder.play`) calls `ForgeEditor.play_try`: setup to `user://forge/try.tres` (`metadata/play_scene` = the map), `play_custom_scene(Play.SCENE)`. `Play._init` takes the map from the file; `Arena._ready` reads it when `chosen` is null (`has_try`: editor feature + file) and uses it up (`take_try`), so a later arena is its own.
- [T1] `author`: a String on Builder ("person" default, `ForgeEditor.AGENT` = "agent"); `ForgeEditor.credit` runs in `add_now`: `ai = true` where the thing has it (a Skill shows ?? from it), else ` ??` appended once to the name (items).
- [T1] AI-made copy: `SkillBuilder.adopt` keeps `ai` (the name loses a literal ` ??`); `set_item_name` clears `ai` when the name changes (editing the name is the review; the form records it as an event). The other builders' adopt (Item, SetPiece, Terrain: literal ` ??` in the name, stripped on adopt) are not changed: files outside this card, no test asks; listed as undone.
- [T1] `Builder.add_now()` is Add to game without a screen (credit, Keyed, `add_to_project`, sidecars, tool check); `_add` wraps it. The tool check (`ForgeEditor.TOOLS`: skill, effect->mechanic, item, terrain->tile, unit) runs after a write under `ForgeEditor.root`, its problem count (`_tool_bad`) joins the Add to game badge and status until the next edit (it never disables the button).
- [T1] `ForgeEditor.root` ("res://") is where Add to game writes; tests and `--to` point it elsewhere. `ForgeEditor.runner` replaces running a tool (tests).
- [T1] Skill Add to game: writes `Skills/<id>.tres`, a placeholder icon (its mark, so `skill.py check` passes), then `ForgeEditor.wire` for "Its class can learn it" (`--role`) and the tree + "after" picks (`--tree T --after S`). No ResourceSaver on Roles/Trees. Learned by is in the Try-it-with card for source runs; `Catalogue` offers `SkillRoot` = `Trees/*.tres` (SkillRoot and SkillTab files alike, so `tree` is a Resource).
- [T1] `skill.py wire <id> [--role R,..] [--tree T (--after S | --root N) --prereq --needs --branch-tier] [--dry-run]`: reuses `put_on_tree`/`put_in_options`; a skill already there is skipped with a line (exit 0). Real diff for `--role`: +1 ext_resource line, options line extended.
- [T1] `Util/recipe.gd`: `god build <kind> --recipe <file> [--agent] [--to dir/] [--role R] [--tree T --after S]` for skill, effect, item, terrain: a Builder with no screen, `rebuild(text)` (blank(), `ForgeLog.from_recipe`, replay), `add_now()`; exit 0 added, 1 not added (its bad problems printed), 2 usage. Unit not offered (its blank is a scene; add when a card asks).
- [T2][taste] The plugin screen is plain buttons (no `??` names: the forges' own names).
- [T0] Watch timer 0.5 s.
- Existing tests that encode a rule changed: none.

## Mutation spot-checks
Each failed `forge_editor_test` (reverted): `credit` not setting `ai` (agent mark); `set_item_name` not clearing `ai` (name edit is the review); `take_try` not removing the file (used up); `screen.watch` scanning while playing (scan once on stop); `_wire` not called (class learns it). Real runs: `god build skill --recipe r.json --agent --role fighter` wrote a skill with `ai = true`, a placeholder icon, `skill.py check` ok after, and `git diff Roles` = +1 ext_resource line, options line extended; `godot --editor --headless --quit-after 300` loads the plugin with no script error.

## As built
Suite 16798 checks, 0 failed (1683 tests; start 16770 / 1676). Two spawning tests (recipe rebuild, editor smoke) are in `Tests/slow.txt`. Util checks ok (skill, item, tile, unit, role, mechanic); launch log only "11 resources still in use".
Undone: hosting forge scenes in place in the editor (needs `@tool` scripts, see Calls); Item/SetPiece/Terrain adopt still strip a literal ` ??`; unit kind for `god build --recipe`; `wire` for loot (`item.py --loot`) is item.py's own.
