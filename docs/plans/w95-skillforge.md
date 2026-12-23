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
`Scenes/Forges/skillforge.tscn` (ForgeShell: Skill, Status, Icon), `Scripts/Builders/SkillCompose.gd` (new), `EffectBuilder.gd` (new), `SkillBuilder.gd`, `Catalogue.gd`, `ForgeShell.gd`, `Form.gd` (`atom`, `mark_for`), `Builder.gd` (`can_add`, `icon_owner`), `Scripts/Forges/Crucible.gd` (Skillforge row only: scene, kinds), `Scripts/Forge/ContentCheck.gd` (`check_icons` player path), `gskill`, `docs/help/skillforge.md` + `index.md` line, `Util/ui_check.gd` (states `skillforge`, `skillforge_status`, `skillforge_icon`), `Assets/content/known_tags.json` (regenerated), `Tests/skillforge_test.gd` (5 tests, 46 checks), `Tests/forge_shell_test.gd` (1 line), `Tests/forge_kit_test.gd` (1 line).

## Calls
- [T1] The atoms are one new file, `SkillCompose` (a VBox at the top of the Skill form), not SkillBuilder code: damage chips = `Glossary.kind == damage`, intensity chips = the 7 `Difficulty.MAGNITUDE` words, Pattern block per behaviour that has a `pattern` export (kind chips, the Pattern's own form, a live `PatternView` at the builder's rank), behaviour hook chips, an Icon button. A pick edits the skill and records one event titled by its atom through `Form.atom()` (title, values in words); the generic form below is untouched, so every other field stays reachable.
- [T1] Event titles: "Damage type" (path tags), "Intensity" (tiers), "Pattern" and "Behaviour" (behaviours), "Status" (effects). One title per path (ForgeLog's rule); the recipe keeps the last event per path, so it replays true (test).
- [T1] Intensity sets the rank I tier's dice from a word (`SkillCompose.DICE`: faint 1d4, mild 1d6, moderate 1d10, strong 2d6, intense 2d8, severe 2d12, overwhelming 4d12; skill.py INTENSITY's low..extreme, rungs between), clears flat power, keeps `intensity` unset (SkillTerms derives the same word; test: every word reads back), so the price is live and honest. `Skill.intensity` is set only when the skill already names one.
- [T1] A blank skill is priced by the cost calculator (`costs = "even"`, ap 0) so the hand price (ap, cost) can be an expanded option; the `costs` profile field is the open price control (Terms card opens by default), the live price line is `Pricing.ap/energy` at the rank previewed.
- [T1] Expanded = ap, cost, scaling, no_density, ai. Keyed compares against the skill it was copied from (`_origin`), not blank: a copy of Strike (hand-priced) is not Keyed for the 3 AP it came with, it is once the price moves. (Was: every shipped hand-priced skill copied Keyed.) A resumed draft forgets its origin (blank is then the base).
- [T1] Add to game = a run from the source writes res:// (as before, tests never call it); a game publishes to `user://content/<kind>/` (R9), through `SkillBuilder.publish()` / `EffectBuilder.publish()` after ContentCheck's bad count is 0. `Builder.can_add()` (default `source_run`) shows the button; Skill and Status say yes. `others()` of the skill builder leaves out its own file, so a second publish of the same name is not "name taken".
- [T1] The Status tab is `EffectBuilder` (kind `effect`): the stat is a searchable Picker over the enum (`Form.atom` "Stat"), preview = `Effect.describe` at a rank, "Put on skill" copies the status into the Skill tab's skill (a copy), Try it = a one-skill unit putting it on foes. A published player status is in `Catalogue.of(&"Effect")`, so the skill's effects list picks it by file (test). Name rules: no name, name taken (a shipped Effects file; a copy of one may keep its name).
- [T1] `ForgeShell.pages` is `Array[Control]`: the Icon tab is an `IconBuilder` (a Control, not a Builder: w94-pixel), made with `embedded = true`, opened on `current.icon_owner()` (`{kind, id, tags, mark}`; id is `user:<id>` unless `IconBuilder.source`). While a tool tab is up the shared top bar, Undo, Redo, Try it and the status line hide (Back stays); B on a tool tab goes back (`back()`: to the field it was jumped from, else the hub). A builder names its tab with a `TAB_NAME` const (Status).
- [T1] Catalogue: `KINDS` (class -> content kind: Skill, Effect, Item, Terrain, ArenaSetup, Cue) reads `Content.all()`, so the player's files list beside the game's (read through `Content.load_path`, scanned); `DIRS` keeps only classes Content has no kind for. Skill still adds the builders' drafts folder. `Pattern` joins `INLINE` (a behaviour's pattern can be made in its form). A behaviour entry's tags are its hooks (`Behaviour.hooks_of`), so the Picker finds behaviours by the moment they play in; the chips on the Skill tab show only the hooks in `ContentCheck.DOES`.
- [T1] `ContentCheck.check_icons` looked for a player's icon beside its file (`user://content/skills/x.png`) while Content and the Icon tab keep it at `icons/skills/x.png`: the "no icon" warn never cleared. Fixed to `Content.icon_path(kind, id, true)` (a warn, w94-validators' file; no sibling edits it).
- [T1] `./gskill` runs `gun --scene res://Scenes/Forges/skillforge.tscn`: `Util/god` / `god.ps1` untouched (the other forge cards edit the same case line). `Util/god build skill` still opens the standalone skill builder (tests and the ui check use it).
- [T1] Crucible row: scene -> skillforge.tscn, `kinds = ["skill", "effect"]` (status drafts show under Recent; resuming opens the forge, the Status tab resumes its own autosave).
- [T2][taste] Chip labels are the tag words as they are (no `??`: tags are shipped words); pattern kind chips keep `Pattern.KINDS` labels ("Burst ??"). Behaviour area starters are the scripts that export `pattern`, found by reading each script's properties once (`SkillCompose.areas()`).
- [T2][taste] Tab named "Status" for the status builder (the user's word in the plan table); its class is `EffectBuilder` as the card says.
- [T0] `KIND_DEFAULTS` (a cone starts 60 degrees wide, a chain 2 hops), `ICON_PX` 24.
- Existing tests that encode a rule changed: `forge_shell_test` (Crucible opens `skillforge.tscn`), `forge_kit_test` (rewind 0 is the priced blank: ap 0, costs "even").

## As built
- `SkillCompose`: `toggle_damage`, `damage_tags`, `set_intensity`, `intensity`, `price`, `patterned`, `areas` (static), `set_pattern_kind`, `add_behaviour`, `open_behaviours`, `blocks` (beh, view, chips), `refresh`.
- `Form.atom(prop, title, values)`, `Form.mark_for(prop)`; `Builder.can_add()`, `Builder.icon_owner()`; `SkillBuilder.compose`, `publish`, `take_effect`, `holding`, `arena_for`; `EffectBuilder.set_stat`, `open_stats`, `put_on_skill`, `publish`.

## Mutation spot-checks (each failed the named test, reverted)
strong's dice 2d6 -> 1d6 (intensity words, composed skill); `Form.atom` not recording (titles, replay); Catalogue.paths res only (catalogue, composed skill); shell top bar stays on the Icon tab (icon tab test); Keyed measured against blank (expanded options).

## Shots (`.ui-check/before`, `.ui-check/after` in the worktree; local)
Before (skill_builder + icon_builder, 8 sizes): `UI-CHECK 2 errors, 190 warnings, 8 notes in 16 captures -> .ui-check/before/report.md`.
After (skillforge, skillforge_status, skillforge_icon, 8 sizes): `UI-CHECK 3 errors, 575 warnings, 8 notes in 24 captures -> .ui-check/after/report.md`.
Errors: the OS gives 1170x2104 at portrait (one a state, as every builder). Warnings are tap-small / text-small, the builders' classes (buttons 20 pt tall at landscape): the chips add ~40 buttons a screen, so counts rise with them; the Tabs strip is 25 pt (w94-kit-shell's). Left: the same class as the form's own rows. Looked at wide and portrait of the three states: tabs over a bar, chips dense and coloured, price under the intensity, the pattern grid at the rank, no sentences in the new cards (the NOTE is the skill detail's own prose, as before).
