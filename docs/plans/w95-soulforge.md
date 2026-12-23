# w95-soulforge: Soulforge v1, the Unit, Persona and Look tabs (forges.md 6, 6.1, 7)

## Requirements and facts (dense; R ids from forges-requirements.md)
- R6 Soulforge edits units, persona, bio and appearance; the old unit creator (UnitBuilder) is rolled into it. R9 in-game saves to `user://content/units`, editor to `res://Scenes`.
- R20-R25 every pick is an event titled by its atom ("Class": "Fighter"); a recipe replays on a blank to the same unit; rewind = cursor. R23 one history (ForgeLog), no second stack.
- R26-R28 hidden gid + Keyed in node metadata (`metadata/gid`, `metadata/keyed`); R27/R36 expanded props (free stats and level, any body for a species) open in a debug build or with the Soulkey, a save with one off its start is Keyed.
- R31 output passes `ContentCheck.problems("unit", scene, path)`; R18/R19 marks and counts, no instruction sentences; R14-R16 one kit, pad friendly.
- R62-R66 PR 8 (`modular-units`) is not on main: no second appearance editor; Look = a thin tab over an interface (`LookSeam`); never PR 8's files (`addons/paperdoll/uv_*.gd`, `Util/uv.py`, `rig.py`, `figure.py`, `Assets/uv/`, `Scripts/Tavern.gd`); no `prefab_doll.gd` edit.
- R68 a unit scene is written as an `instance=` of unit.tscn: `UnitBuilder._fresh()` instances `blank_unit.tscn` as an editor would, so `pack()` keeps it an instance (test checks).
- R69 Crucible row = id, name, scene, tint, kinds; every forge scene's `back_scene` is the hub (crucible_test checks each row).
- R70/R71 ForgeLog/Form.note titles, `Form` options; `ContentCheck.DOES`. Facts: a Unit node exports `bio` and `doll` as shared sub-resources (a scene's bio is shared by every instance): `adopt()` deep-copies both or an edit changes every other unit made from that scene. A unit's `look` must be a file that exists in `Units/` (Wolf.png does not; Bellows.png does). `Catalogue.units()` labels are `capitalize()`d file names ("Prefab Duelist").
- Starting suite: 16477 checks, 0 failed (1648 tests), origin/main 79a3ea82.
- Siblings, not mine: w95-skillforge (SkillBuilder, EffectBuilder, skillforge.tscn, Catalogue.gd, gskill), w95-worldforge-tiles (SetPieces, TerrainBuilder, SetPieceBuilder, worldforge.tscn), w96-keys (Item, Items, Properties, Expanded.gd), w98-entry-soulforge (Entry.gd, the Starter tab).

## Files
New: `Scripts/Builders/PersonaBuilder.gd`, `LookBuilder.gd`, `LookSeam.gd`, `Scenes/Forges/soulforge.tscn`, `docs/help/soulforge.md` (+ `index.md` one line), `Tests/soulforge_test.gd`.
Grown: `Scripts/Builders/UnitBuilder.gd`; `gunit`; `Scripts/Forges/Crucible.gd` (the Soulforge row's scene only); `Util/ui_check.gd` (state `soulforge`).
Kit seams (small, generic, listed so merges can see them): `Builder.form_target()`, `Form` options `at` / `enums` / `shown` (+ a nested form with a log snapshots), `ForgeLog._write` nested paths ("bio/behaviour"), `Fields.Options` shows "None" for an empty word.

## Calls
- [T1] **Three tabs, one unit, one history.** Persona and Look extend UnitBuilder; `lead()` (the shell's first page) holds the unit, the autosave, the base state and the actions (Save, Add, Try it, Start from, New are forwarded to it); the others borrow its `item` and `history` (`_use`). So the Unit's recipe holds every pick across tabs and Undo from any tab undoes the same history. `_resync()` re-snapshots the other tabs' forms after an edit so none records it twice.
- [T1] **Nested event paths.** A form on a sub-resource records under a prefix ("bio/behaviour", "doll/body"); `ForgeLog._write` follows `a/b` into the held resource. A unit with no bio gets one by an explicit event ("Persona": "Added", path `bio`), so undo removes it; ContentCheck only judges a bio a unit has.
- [T1] **Persona line as a foe reads it** = `Bio.line(unit, Read)` for a Read that makes the unit out plainly (name, temper, properties); a second line (fooled foe) shows only when its Persona fields fool (`shows_adjectives`, `alias_noun`). "As it is" = `Bio.line(unit)`.
- [T1] **Titles by atom.** Row labels are the titles ("Class", "HP", "Skills", "Temper"); a StringName value is shown as words ("Brave", "Power Hungry"); skill lists are shown by skill name and rank. Event: "Temper": "Brave".
- [T1] **Look interface = `LookSeam`**: `bodies()` (bodies.json), `body_of(unit)` (its own doll's `body`, else the species' default), `default_body(race)` (Race `body` when w97 adds it, else by `size`: small/medium/large), `beard(unit)` (free: `beard` tag or Race `beards == "free"`; open: the Soulkey; else locked), `mounts` (Callables `(box, unit, builder)` that add a panel to the Look body: the Tavern dresser is one `LookSeam.mounts.append(...)`). Body is editable only on a doll the unit owns (a Start from copy); a shared doll file or no doll shows the name only.
- [T1] **Expanded props**: `level`, `max_hp`, `max_energy`, the six abilities, `movement`, `reach`, and the doll's `body`; `UnitBuilder._keyed()` compares them with the state the unit started from (`_base`, set on Start from and on a resumed draft), not with blank, so a copy of a shipped unit is not Keyed until a lock opens and a number moves. Greyed + lock via the kit's Form seam.
- [T1] **Add to game** publishes to `Content.user_dir(&"unit")` when not a source run (`to_project` false: tests), `Scenes/` when it is; Name taken against both; the gid is kept only when it overwrites the file it was opened from, a copy takes a new one; sidecar recipe from the kit's `_add`. The button shows in every run (units publish in-game).
- [T1] **Moved fields.** `bio` left the Unit tab (Persona owns it); `look`, `vibe`, `aura` left Who for Look; `doll` joins Look. The unit's own "What it shows" (stance, shows_*) stays on the Unit tab.
- [T1] `gunit` runs `gun run --scene res://Scenes/Forges/soulforge.tscn`; `Util/god` is unedited (a sibling edits its `build` line for gskill). `Scenes/Builders/unit_builder.tscn` stays (the standalone builder; builders_test uses it).
- [T2][taste] Tab bar title is "Soulforge"; "Persona" is the button that gives a unit a bio (a verb on its own, no sentence).
- [T0] none new.

## Not done / follow-ups
- `also`/`prefers`/`favours` are tag lists (a typed word, ContentCheck marks unknown tempers); a picker over `Bio.BEHAVIOURS` and the gods is a Fields change.
- The Starter tab (w98), the species/beard data (w97), the dresser mount (the PR 8 card), key ownership (w96), the unit card in the preview (w98-unitcard).

## As built
- `UnitBuilder` (Unit tab; standalone `unit_builder.tscn` still works): `lead()`, `_others()`, `_resync()`, `check()` (ContentCheck "unit" on the packed scene + name taken), `write_scene(dir)`, `publish_path()`, `to_project`, `_keyed()` against `_base`, `EXPANDED`, `LABELS`, `_shown`. `PersonaBuilder` (`form_target()` = the bio, `_give()`, `foe_read()`). `LookBuilder` + `LookSeam` (`bodies body_of default_body settable beard beard_allowed mounts race_of`). `soulforge.tscn` = ForgeShell, forge `soulforge`, tabs Unit, Persona, Look.
- `Tests/soulforge_test.gd`: 4 tests, 33 checks (publish+ContentCheck+pool+instance=; events titled by atom + recipe/whole-log replay + undo/rewind across tabs; expanded locked/open + Keyed; Look seam: body, beard, mounts, shared doll untouched). back_scene: `crucible_test` already checks every FORGES scene; one check here ties the row to the scene.

## Mutation spot-checks (each failed the named test, reverted)
nested path ignored (replay x2, body undo); adopt shares bio and doll (doll copy, body form); never Keyed (Keyed); pool not refreshed (Army.scenes); persona given with no event (event titles, replay, rewind).

## Shots
`S/shot_w95sf/before` (the old unit_builder state at 8 sizes, base 79a3ea82): `1 errors, 150 warnings`. `after` (unit_builder, forge_shell, soulforge, soulforge_persona, soulforge_look, crucible): `6 errors, 607 warnings, 24 notes`; the errors are the OS giving 1170x2104 at portrait, one per state (the same one the before had). Warnings are the builders' known classes (tap-small, text-small on the bars and tab strip). Looked at wide, four_three and portrait of persona, wide of unit, look and unit_builder: tabs over one set of bars, locks beside stats and level, the red `!` on a cleared appearance, `Timid` and `Predatory Everyman` as the foe reads it, the Look sprite and body card.

## Suite
Start 16477 checks, 0 failed (1648 tests). End 16513 checks, 0 failed (1652 tests). `unit.py check` ok (also with `metadata/gid` and `metadata/keyed` on a Scenes unit), `skill.py check` ok after `skill.py known-tags` (new `&"word"`s: beard, body, ...), `help.py check` ok, launch log only "11 resources still in use".
