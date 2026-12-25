# w93-kit-edit: the forge kit's editing core (2026-12-23)

Card `w93-kit-edit` of `docs/plans/forges.md` (3 kit table: undo, keys, drafts rows; 3.1 ForgeLog). Branch `w93-kit-edit`.

## Requirements and facts (dense)
- R20 every edit is an event; R21 title short, natural, unique; R22 title + values; R23 the log is the History (no second undo stack); R24 titles from labels/atoms, recipe = last per title; R25 replay from blank, rewind = cursor. All in `ForgeLog`.
- R14-R17 kit bar: undo/redo, keyboard + pad, drafts never lost, Try it in one press. R16 pad: `Keys.gd` has pad equivalents. R18 no instruction text (tooltips are only key names). R13 one kit, no per-forge code.
- R28 gid lives in metadata: `ForgeLog.ref()/resolve()` and `Drafts.key_of()` are the two one-line seams for `Content.gid()` (path / file id now).
- Form edits: `Form.note(prop)` diffs the property against its copy (`_seen`) and records; a nested Form leaves history to the top form; `only`/`skip` forms still snapshot every exported prop.
- Godot facts: `Dictionary.duplicate_deep()` copies Resource KEYS (a Reserve key stops being the Reserve): `ForgeLog.copy()` is hand-written. A PackedScene cannot be saved as `.tres` (autosave of a unit is `.tscn`). JSON turns every number to float: whole floats are `{f}`. `Keys` is taken by `InputScheme.Keys`: class is `ForgeKeys` (file Keys.gd).
- Tests redirect `Drafts.root` per process (`Tests/run.gd`) and `_wipe()` clears it each test.

## As built
- `Scripts/Builders/ForgeLog.gd`: event `{t,v,p,b,a,at}`; cursor; `record` (merge within `ForgeTuning.merge_ms`, drag back to start = no event, tail dropped); `undo/redo/rewind`; `replay(blank)`; `recipe()` (from last whole-object event, last event per path, first-touched order) and `recipe_text(kind)`; `to_text/from_text` (full log JSON); statics `copy deep same state set_state shown encode decode`.
- `Form.gd`: `log`, `snapshot/note/note_all/title_for/open_headings/cards`; option `title` (Callable(prop,value) -> atom title, for Soulforge's "Curly Hair").
- `Drafts.gd`: `save` (temp + rename, `.tres`, `.tscn` for a unit; log beside it), `load_item/load_log` (cache ignored), `retire` (.prev), `write_sidecars` (`<id>.recipe.json` beside the saved file; whole log in `<root>/logs/<id>.json`), `migrate_old` (copy `user://builders` once).
- `Keys.gd` (`ForgeKeys`): table of actions, `register()` fills the InputMap, `action_of(event)`.
- `Builder.gd`: `history`, `flush()` (Try it, Back, tree exit, close), `_resume()`, `undo/redo/rewind/new_item`, History card (filterable list; a row rewinds), Undo/Redo buttons, `step_section`, `keeps_drafts()` / `resume_item()` virtuals, `rebuilt(log)`. `Builder.kept` removed (L12). `adopt()` uses `ForgeLog.deep`.
- `ForgeTuning` + `Tuning/forge.tres`: `autosave_delay` 0.5, `merge_ms` 900, `shown_max` 4, `shown_len` 24.
- Small edits outside my files (no sibling owns them): `UnitBuilder._exit_tree` (kept gone), `UiBuilder.keeps_drafts() = false`, `Tests/run.gd` (Drafts.root + wipe).

## Calls
- [T1] Title = the row's label, one per path (`Form.title_for`); the atom title ("Curly Hair") is the `title` option a builder passes; a path whose atom changes takes the new title, the recipe keeps the last event per path (title-only compaction replays wrong when one path has two titles).
- [T1] Start from is one whole-object event (path ""), undoable; the recipe starts from the last one. A resumed draft with no readable log begins from a "Start from: Draft" event.
- [T1] Name edits are diffed from the form snapshot (`note_all`), not a separate path: whichever field a builder keeps the name in (name, nick).
- [T1] Recipe file is `<id>.recipe.json` (not `<id>.tres.recipe.json`) so file lists keyed on `.tres` ignore it; written beside Save and Add to game.
- [T1] Saved drafts stay in `<kind>s` folders (`user://forge/drafts/skills`), not `<kind>`: the builders' own paths; `Catalogue.DRAFTS` moved, old drafts copied once.
- [T1] Autosave is not used by the UI builder (it edits live game settings).
- [T2][taste] "Search" opens Start from's list until w94-kit-shell gives lists a Picker. Pad: RT = next section, LT = prev (matches LB/RB), Select+Start = New.
- [T2][taste] New keeps the old work as `<kind>.prev` (one level) instead of asking.
- [T2][taste] Undo/Redo are bottom-bar buttons (touch has no Ctrl); History is a closed card under the preview.
- [T0] Knobs in `ForgeTuning`.
- Known: Select+LB/RB share buttons with `ui_tab_prev/next`; when w94-kit-shell adds a tab bar UiFeel hears the shoulder first, so it must skip a press with Select held. `Tests/builders_test.gd` Ctrl+S now leaves `shortcut_probe.recipe.json` (kit-pick owns that file).
- Fixed on the way: `Builder.adopt` copied Reserve keys of `ap_with` (Start from Hex had a key that was not Mana).

## Mutation spot-checks (each fails the named test, reverted)
undo writes `a`; replay drops the last event; title clash check off; `play()` without `flush()`; autosave never due; drag-back event kept.

## Shots
`.ui-check` runs at `S/shot_w93e/before` and `after` (skill, unit, scenario builders, 8 sizes): before `3 errors, 397 warnings, 8 notes`, after `3 errors, 424 warnings, 8 notes`; the 3 errors are the OS giving 1170x2104 at portrait (same before); the 27 added warnings are tap-small/text-small hits of the Undo, Redo and History controls, same classes as the existing bar. Looked at wide and portrait: Undo/Redo greyed beside Back, History closed under the preview.

## Done / next
Done: all of the card except the gid switch. Next: when w93-content lands, merge origin/main, make `ForgeLog.ref/resolve` and `Drafts.key_of` read `Content.gid()`.
