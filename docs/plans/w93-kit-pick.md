# w93-kit-pick (2026-12-23): the forge kit's Picker

Goal: search and filter in every list of the forge kit (forges.md section 3, "Search / filter in every list").
No `forges-requirements.md` exists yet (R ids: none to name); the user's bars (forges-context) are the requirements.

## Hard requirements
- Popup with a filter box: type to filter; matches name, id and tags; every typed word must match; '/' or Ctrl+F (Cmd+F) focuses the box.
- Row = icon + name + colour chip(s) (`Tags.color()`); recent picks first.
- Keys and pad: arrows/D-pad move, Enter/A picks, Esc/B closes (focus returns to the trigger), focus visible (theme focus style on the row Button).
- Fast at hundreds of rows (375 skills + behaviours = 482 rows measured).
- Replaces the OptionButton in `Fields.Pick`, the `Fields.List` add, tag lists (`TagList`), and a `Map`'s object-key add. Builder's Start from stays (w94-kit-shell).
- No instruction sentences; the box's placeholder is "search". No sound code: rows are Buttons (UiFeel hooks them).
- Owns Fields.gd, Catalogue.gd, Picker.gd, Tests/builders_test.gd, ui_check.gd's picker state.

## Calls
- [T1] Rows are Buttons in a ScrollContainer (not Tree/ItemList): UiFeel's hover/focus/press cues and the theme's focus style come free, focus nav is Godot's own; cost is ~500 nodes, dressed lazily (below).
- [T1] The popup is a `CanvasLayer` (layer 90) on the root with a dim backdrop, not a `Window`: stretch/theme/focus match every screen, a click outside closes, focus nav is isolated from the screen underneath.
- [T1] Rows open bare (name only); icon, chips and tip are added within a 4 ms-a-frame budget from the top down. Tags load lazily (`Entry.tags()` loads the resource once) and only when a filter needs them, so an unfiltered open never loads 375 skills. Cold first open+filter of 482 rows: ~190 ms on an M3 before this, ~50 ms to open after.
- [T2][taste] Enter in the box takes the top row; a typed word nothing matches (`new` opt, tag lists) is a last row "+ word", so autocompleting a prefix beats adding a lookalike. Tag ids are normalised (lower, underscores) by `TagList.put`.
- [T2][taste] Order: with an empty box, pinned rows (None, New X), then recent picks (<= 8 a scope, a rule under them), then the list; with a word, best score first (exact name/id, prefix, word, substring, id, tag, part of a tag), recent as the tiebreak.
- [T2][taste] Recents persist in `user://forge_recent.json` (`Picker.recent_path`; a test points it elsewhere via `Picker.reset(path)`).
- [T2] Enums (`Fields.Options`) stay OptionButtons: short fixed lists, not catalogue lists. Revisit if one grows.
- [T1] No `Form.gd` change was needed.
- [T2] Tag tooltip "Known tags: ..." (a sentence-ish dump) is gone with the LineEdit.

## As built
- `Scripts/Builders/Picker.gd`: `Picker.open(anchor, entries, on_pick, {scope, new, skip, current})`; `Picker.score()` is the matching rule; `recent()/remember()/reset()`.
- `Catalogue.Entry` gains `id`, `pin`, `tags()`, `set_tags()`, `picture()`, `key()`; `Catalogue.label_of()`, `word_entry()`, `ICON_DIRS`.
- `Fields.Pick` is a trigger Button (text = what it holds) with `choices()`/`open_picker()`; `List`, `TagList`, `Map` likewise.
- `Util/ui_check.gd`: states `picker` (skill builder, effects list open) and `picker_tags` (tag list, "ph" typed); `_leave` closes the Picker (group `picker`).
- Card is the theme's opaque Panel (Card variation bled the form through); chips are vertical segments in a 3 px column so names align.

## Tests
- `Tests/builders_test.gd`: +2 tests, +15 checks: `test_picker_filters_by_name_id_and_tag` (name, id, tag, word order, every-word rule; 482 real rows open+filter under a load-scaled budget), `test_picker_pick_writes_the_field` (List pick through Form, recent first, Pick/None, tag typed word). No existing test changed.
- Mutation spot-checks (each failed the named test, reverted): tags ignored in `score` (tag + every-word checks), id match removed (name-before-id check), List `_add` not writing (Enter-takes-top-row check), `remember` removed (crash on `recent()[0]`).

## Shots (UI-CHECK, sizes=all)
- `.../scratchpad/uishot_after` (picker, picker_tags, skill_builder): 2 errors, both `window` (portrait: this Mac's screen gave 1170x2104 not 1170x2532, capture not at size), warnings are tap-small and text-small at landscape/portrait (known: 480x270 design at 2x; the existing builder shows the same), none overlap/offscreen from the Picker. Looked at wide, four_three, portrait of both states: opaque card, focused box ringed, rows aligned, chips coloured.
- UI picker at portrait, picker: row text 7 design px is 4.7 pt, taps 11 pt high. Same theme sizes as the rest of the builder. Left: known (F292).

## Undone
- Builder's Start from (w94-kit-shell). Enum `Options` stays an OptionButton. Keyboard flow (Down from box, Up from first row, '/', Ctrl+F) is code-only, not unit-tested; checked by reading, not by a test.
