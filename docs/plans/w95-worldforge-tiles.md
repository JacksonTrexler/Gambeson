# w95-worldforge-tiles: Worldforge's Tile and Set piece tabs, and lift L5 (2026-12-23)

Card `w95-worldforge-tiles` of `docs/plans/forges.md` (6 Worldforge row; 1 Tile/terrain and Set piece rows; 2 L5; 7). Branch `w95-worldforge-tiles`.

## Requirements and facts (dense)
- R5 Worldforge holds map, set piece and tile editors (User: "worldforge (map editor, setpiece editor, tile editor)"). This card: Tile and Set piece. The Map tab is w96-worldforge-maps'.
- R22 an event is a title plus values (User: "\"Temple\": \"Stone\", \"Large\""): a paint stroke is titled by the piece, valued by the ground and the size word.
- R9/R29 in-game publish to `user://content/<kind>/` (terrain, setpiece), editor/source run writes `res://`. R26-R28 gid in metadata, kept on republish; renamed = new gid. R13 tabs on `ForgeShell`; R16 pad (RowsView d-pad + A, palette buttons); R18 no instruction text (how-to in `docs/help/worldforge.md`); R19 marks via `check()`; R23 one history (a tile's strokes are events of the builder's own log); R30 a typed name has no ` ??` (adopting strips it); R31 `ContentCheck` for terrain.
- L5 acceptance: arena digest unchanged. Fact: `Arena.plan()` never reads SetPieces; the order of `SetPieces.make()` matters for rng use, so the order is held and checked.
- Godot facts: packed arrays are passed by reference (a `PackedStringArray` "copy" shared its rows: `ForgeLog.copy` now duplicates it); an inline `ImageTexture` in a `.tres` is a self-contained sub-resource (Content.safe passes it; a player file can't name a PNG, "not a text resource"); `Object.set("pixels", s)` on a script property with a setter is how ForgeLog writes an undo.
- A player tile's art lives in the file; `Content.icon_path(&"terrain", id, true)` also gets a PNG (for icon readers).
- Start: 16477 checks, 0 failed (1648 tests), at 79a3ea82.

## Built
- L5: `SetPieces.all()` = inline `pieces`, then `SetPieces/*.tres` by file name, then `user://content/setpieces` by file name (cached on `Content.stamp`). `make()` and `known_tags()` iterate it. The Librarium's two atriums (`Pillared Hall ??`, `Stacks ??`) moved to `SetPieces/pillared.tres`, `stacked.tres` (they were last in the list and sort pillared < stacked, so the order is unchanged). `SetPieces.trying` (static): a piece a forge is trying out, laid once by the next `make()` whatever its tags, then null.
- `ForgeShell.tab_name` reads a script's `TAB` const ("Tile", "Set piece").
- `Scenes/Forges/worldforge.tscn`: `ForgeShell` forge `worldforge`, tabs TerrainBuilder (Tile), SetPieceBuilder (Set piece), ScenarioBuilder (Scenario: today's arena builder, still `./gscenario`; w96 turns it into the Map tab). Crucible row: scene -> the new one, `kinds` + terrain, setpiece.
- Tile (`TerrainBuilder`, `TileDraft`, `TileSwatch`): the Terrain form (look and name skipped), a Look card (a `PixelCanvas` whose log is the builder's: `history_keys` off, strokes are events `pixels`; `TileDraft.pixels` writes the texture so undo works), preview = 3x3 swatch among a neighbour (picker "Beside") and a 3x3 of itself. Check: ContentCheck terrain + no name / bad id / name taken / no look. Save = draft (`terrains`); Add to game = source run: `Tiles/<id>.png` + `Terrain/<id>.tres` naming it (as tile.py writes it); else `publish()` to the player's folder with the look inline. Try it: a 3x3 patch in a small arena through `SetPieces.trying`.
- Set piece (`SetPieceBuilder`, `RowsView`): Ground card = palette (clear + every terrain, shipped and player), Size spinners, a painter; form = tags, count, scatter ground and share. A stroke is one event on path `locale`, title = the piece's name, values = [ground, size word]. Check: no name, name taken, no tags, bad tag id, bad count, ground without share (warn: never sown), lays nothing, unkeyed tile. Preview = the piece over grass with its scatter sown (seed 3). Add to game = `SetPieces/<id>.tres` in a source run, else publish. Try it lays the piece alone in a trial arena.
- `ForgeLog`: `same` compares an ImageTexture by pixels; `encode/decode` carry an ImageTexture (`{img,w,h}`) and a PackedStringArray; `copy` duplicates a PackedStringArray.
- `PixelCanvas.history_keys` (default true).
- `docs/help/worldforge.md` + index row; `docs/help/crucible.md` line 6 corrected. `Util/ui_check.gd` states `worldforge` (Tile tab, two strokes, a name) and `worldforge_piece` (Temple painted).
- `Assets/content/known_tags.json` regenerated (+8 words from my StringName literals).

## Calls
- [T1] Moved the two last inline pieces to files instead of leaving the folder empty or inventing a piece: sorted after the inline ones, so the draw order, and with it every arena's rng use, is unchanged. The other ten stay inline (moving them by file name would reorder them).
- [T1] The folder is read per `Content.stamp`, not per call (`make()` runs once per arena, `known_tags()` per setup screen; Content.all() lists fresh): a publish calls `Content.refresh()`.
- [T1] Try it uses a static `SetPieces.trying` consumed by the next `make()`: ArenaSetup (w96's file) carries no ground yet, and a published draft would pollute the player's folder. The trial arena has no modifiers, so only the tried piece is laid.
- [T1] A tile's strokes are events of the builder's log, through a `TileDraft` (Terrain subclass with a `pixels` string field) and a canvas whose `history` is the builder's, rather than the canvas's own log (the Icon tab's way): Ctrl+Z and the Undo button then step form edits and strokes in one order (R23). Saved files are plain Terrain (`made()`).
- [T1] Player tiles keep their look inline in the .tres: Content's scan refuses a PNG ext_resource. Add to game (source run) writes the PNG + a Terrain naming it by editing the saved text (ResourceSaver can't name a not-yet-imported PNG): needs `godot --import` before the editor sees the art (as w94-pixel noted).
- [T1] Both builders show Add to game in a built game (`present()` sets it visible): the button is publish there. Builder.gd's own `project_button.visible = source_run` is left (not mine); other tabs reset it when they come up.
- [T1] `_came_from` is the id of the thing started from or published: it may keep that id (an edit of it), a new id is "name taken" if a file has it, and renaming drops the gid.
- [T1] A scatter-only shipped piece (rough, bramble, reeds, traps) isn't offered in Start from (no place to paint); a bare-area piece (poi, danger) starts with blank rows of its area's size (spaces leave the ground as it is: laid the same).
- [T1] A set piece's check lives in SetPieceBuilder (ContentCheck has no "setpiece" kind and isn't mine).
- [T1] The Scenario tab is the scenario builder as it is (no `TAB` const: its file is w96's), so `Crucible` loses its direct scenario tile but `./gscenario` and the tab keep it reachable.
- [T2][taste] Size words: Small up to 5, Medium up to 9, Large above (`SetPieceBuilder.SIZES`); key characters `#~,sS&%@+*=o^` in order.
- [T2][taste] Names: tabs "Tile" and "Set piece" are the user's words; no content names invented, nothing needs ` ??`.
- [T0] Knobs are consts: SetPieceBuilder MIN 2x2, MAX 24x24, START 7x7, SWATCH 22, LAID_SEED 3, trial arena 32x24 to 48x36; RowsView CELL_MIN 10, CELL_MAX 24; TerrainBuilder ZOOM 4, PATCH 3; TileSwatch MIN 72.
- Suite lines with the old rule: none changed.

## Tests
`Tests/worldforge_test.gd`, 3 tests, 34 checks: files in a fixed order (+ player file joins, goes); a painted piece (event `"Temple": ["Stone","Large"]`, clear brush, undo/redo, log replay, publish, laid by its tag and only its tag, the try-out laid once); a tile (stroke and form edit one history, name edit notes no look, rewind, replay from the saved text, publish, ContentCheck, icon + gid, name taken, the source-run pair in a scratch folder, battle paint). Suite 16477 -> 16514 checks, 1648 -> 1651 tests, 0 failed.
Mutations (each failed the test, reverted): files before inline (2 checks); title not the piece's (1); `pixels` setter no-op (4); look not written to the file (2); `trying` never consumed (1); packed rows aliasing in `ForgeLog.copy` (1); looks compared by identity in `ForgeLog.same` (11).

## Acceptance
- Arena digest (`S/w95wf-digest.gd`: `Arena.plan()` ground md5 per `Arenas/` preset, the piece table order, known tags), before and after identical: duel 3ffc8250..., flooded_ruins 70d0e6db..., three_way b6cf8a60..., uv_legion f356c217..., pieces ab179435... (12), known tags the same list.
- `soak combat_test` digest before and after: `30 battles: Lancin 24, Nemes 6 | turns 13-26 | digest 1155142943` both.
- `tile.py check` ok, `skill.py check` ok, `help.py check` ok, `sfx.py check` ok; launch log only "11 resources still in use at exit".

## Shots
Before (old Worldforge tile = the scenario builder), `S/wt-w95wf-base/.ui-check/before`, 8 sizes: `UI-CHECK 1 errors, 124 warnings, 0 notes in 8 captures`. After, `.ui-check/after3` (here), states worldforge and worldforge_piece, 8 sizes: `UI-CHECK 2 errors, 216 warnings, 0 notes in 16 captures`. The errors are the OS giving 1170x2104 at portrait (one a state, as before). First capture had 16 offscreen errors (the Tile tab 528 px wide at a 480 design width: canvas at zoom 6, swatches 96): fixed with zoom 4, swatches 72 in a flow. Warnings are the shell's tap-small tab strip and the builders' small text (same classes as the other forges). Looked at wide and portrait of both states: look card with canvas, palette and tools; swatch pair and Beside picker; ground palette, painter and laid preview; the form below at portrait.

## Undone / next
- Add to game in a built game is untested against the real player folder beyond the test (publish).
- Player tiles are not on the terrain `Start from` list of the Set piece picker's `terrain` field (Catalogue.DIRS is w95-skillforge's), but they are in the palette.
- The Map tab (w96-worldforge-maps) replaces the Scenario tab.
- ScenarioBuilder's Add to game visibility in a built game is Builder.gd's rule.
