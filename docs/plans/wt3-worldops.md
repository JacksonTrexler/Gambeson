# wt3-worldops: WorldOps verbs, `god map` / `god piece`, Set piece and Map tabs as a skin (card in docs/plans/tileparts.md 4, wave 3; 2.2, 2.7)

## Hard requirements and facts (first, one line each)
- The user, 2026-12-27 (verbatim): "players can use tiles to create their own setpieces, maps, scenarios, campaigns"; "agents should be able to use similarly to humans: use hooks that both ui editor humans and agents can call similarly under same though process".
- Meets R20-R25 (each verb one titled event, one undo step, one recipe line; replay from blank), R80 (`god build map|piece --say`, `god map`, `god piece`, `--agent`), R18/R19 (refusals = why + nearest words), R10 (one tool/process: tabs and CLI say the same lines).
- Old titles kept: a set piece stroke "Temple": ["Stone", "Large"] (path `locale`), a map stroke "Moat": ["Stone"] (path `ground`), "Anchor": ["Nemes"] (path `sides`); old recipes (plain events) replay by path, untouched.
- Base: `Ops` instance (`WorldOps.new(setpiece_or_arena, log)`), `expand` hook, `ForgeLog.group`, recipe keyed by `k`.
- Fact: recipe compaction keeps the last event per slot; strokes are cumulative (and a resize crops), so a stroke's every saying must stay a recipe line.
- Fact: two verb slots wanting one title get "Anchor 2" from `ForgeLog._title`; the tabs' titles are shared (every stroke "Moat", both sides' "Anchor").
- Fact: no shipped "temple" set piece; shipped: Pond, Ruin, Shrine, Islet, Point of Interest, Danger Zone, Pillared Hall ??, Stacks ??.
- Hands off: GroundLayer, TileCompose, Battle, Overlay, ScenarioTab, Scenario, RowsView drawing.

## Files
new Scripts/Tiles/WorldOps.gd, Scripts/Builders/WorldStroke.gd, Tests/worldops_test.gd (+uids); grown Scripts/Forge/Ops.gd (spec `each`/`shared`
passed to group), Scripts/Builders/ForgeLog.gd (group `each`/`shared`, recipe keeps every `each` event, flags carried through recipe/log files),
SetPieceBuilder.gd (tools Ground/Stamp, shape+brush chips, name/tags/size/strokes/stamp say verbs; key_for/tidy/size_word delegate to WorldOps;
static `chip`), ScenarioBuilder.gd (Stamp tool, shape+brush chips, strokes/Fill/anchor/Ring/name/size say verbs; `res_root`), Scripts/Forge/ForgeEditor.gd
(`--agent` credits a set piece's place name), Util/recipe.gd (kinds `scenario`, aliases `map`/`piece`, `-- map <name> <verbs...>`), Util/god + god.ps1
(`god map`, `god piece`, `... words [verb]`), Util/ui_check.gd (map state stamps a shrine). RowsView.gd untouched (its signals already only report;
drawing left for wt3-painter-preview). Locale.gd untouched (Locale.put/DIGITS suffice).

## Calls
- [T1] *WorldOps is an instance over a SetPiece (`locale`) or an ArenaSetup (`ground`, made on first paint, null when empty, area = map size), as TileOps/SoulOps.*
  Verbs: name, size, tags (piece), paint, line, rect, fill, height (map), stamp, anchor (map). `brush N` is a word after the cells (1-3), not a verb:
  "size" is the resize verb and a brush isn't a change on its own.
- [T1] Cells: `x,y`, `x,y-x2,y2` (filled rectangle), `all`. `paint` canonicalises to row runs ("3,4-6,4 7,4 8,4" -> "3,4-8,4"), grounds to file ids
  (player tiles `user:<id>`, R26), pieces to ids, sides to numbers ("nemes" -> 2): a drag and the same cells typed record one line.
- [T1] Shared base change (generic, opt-in): an Ops verb spec may say `each` (every saying is its own recipe line: strokes add up, a resize crops, so
  "last per slot" would drop strokes) and `shared` (title used as given, not made unique: every stroke is titled by the map, both sides' anchors
  "Anchor"). ForgeLog.group takes both; recipe() keys an `each` event by its index; the flags ride in recipe_text, to_text, from_recipe, from_text.
  TileOps/SoulOps unchanged (they set neither).
- [T1] Titles kept from w95/w96: a stroke = the thing's name (or "Map"/"Piece"), value ground name (+ the piece's size word), then a shape word only when
  not a plain brush ("Line", "Rect", "Fill", "Brush 2"); height "Height 3"/"Noise"; "Stamp": [piece, "x,y"]; "Anchor": [faction] / ["Ring"]; size:
  piece title its name valued by the size word, map "Size". Name "Name", tags "Tags". The Fill button says `paint <g> all` (value ["Stone"], as before);
  the Fill shape says `fill <g> <cell>` (the patch of the same ground round the cell).
- [T1] A tab gesture is shown live through the same verb with no log (WorldStroke), then the ground is put back and the verb said once into the history:
  one event per gesture. Line/Rect: press = one end, release cell = the other. Map height takes Brush/Line/Rect too (as cell words).
- [T1] Size crops and pads: a piece's rows are cut/padded to the footprint (as before); a map's rows and heights are cut, a side anchored off the new map
  goes back to the ring (one event: size + ground + sides). Map size range 8-96 [T0], piece 2-24 (unchanged).
- [T1] Stamp lays the piece's keyed characters (its grounds join the target's key) and, on a map, its heights; cut to the edges; a key out of characters
  refuses `no_room`. Stamping into a set piece works too (a piece of pieces).
- [T1] `god map <name> <verbs...>`: the name is the words before the first verb; a line of several verbs is split at verb words (WorldOps.expand), except
  a `name` line (a name may hold any word). The spec's `god map Moat paint stone 3,4-8,4 stamp temple 10,2`: no shipped "temple", so examples use shrine.
- [T1] `--agent` on a piece marks its place's name ` ??` (ForgeEditor.credit had no branch for SetPiece: the name lives on its Locale).
- [T1] Map tab's Form `size` row is routed through the `size` verb (Form `ops`/`via`), the piece's `tags` row through `tags`: one event either way.
- [T2][taste] Tab layout: Set piece Ground/Stamp tool row above the palette, shape + brush chips under it; Map gains a Stamp tool (piece name chips) and
  the shape row under the palettes (Ground/Height only). Chip words Brush, Line, Rect, Fill, 1 2 3.
- [T0] BRUSH_MAX 3, MAP_MIN 8x8, MAP_MAX 96x96.

## As built
- `god map` (run here, `--to S/mapcli`):
  - `Util/god map Moat paint stone 3,4-8,4 stamp shrine 10,2 anchor 2 20,6 --agent --to ../mapcli` -> `added ../mapcli/Arenas/moat.tres` (+ moat.recipe.json).
    moat.tres: name "Moat ??", rows ["", "", "           ###", "          #   #", "   ###### # ~ #", "          #   #", "           ###"], side 2 anchor (20, 6).
    Recipe: ("Name", ["Moat"], "name Moat"), ("Moat", ["Stone"], "paint stone 3,4-8,4"), ("Stamp", ["Shrine", "10,2"], "stamp shrine 10,2"), ("Anchor", ["Nemes"], "anchor 2 20,6").
  - `Util/god map Moat paint ston 3,4 stamp templ 10,2` -> `paint ston 3,4: bad_word (stone, stardust)` / `stamp templ 10,2: bad_word (pond, ruin, shrine, islet)`; nothing added.
  - `Util/god map words` lists the 10 verbs; `god map words stamp` -> `piece: pond ruin shrine islet point_of_interest danger_zone pillared stacked`.
  - `Util/god piece Hut tags shrine paint stone 0,0-4,0 rect stone 0,1 1,3 --agent --to ../mapcli` -> added SetPieces/hut.tres, name "Hut ??", tags [shrine].
- Tests/worldops_test.gd (3): god map's lines == the same clicks on the Map tab (drag, line, 2-brush height, stamp, both anchors): same state, same
  recipe text, the tab's titles, shape words, a refusal with nearest, undo; old recipes ("Temple": ["Stone","Large"], "Moat": ["Stone"]) replay as
  written; a resize crops (side back to the ring) and its recipe replays cropped; a piece pads to its size word. Existing worldforge_test (old titles,
  Fill ["Stone"], Anchor ["Nemes"]) passes unchanged through the verbs.
- Mutation spot-checks (each failed, reverted): `each` off -> crop replay fails; `shared` off -> titles "Anchor 2"; paint canon off -> recipe text differs;
  WorldStroke.finish not restoring the preview -> no events (4 fails).
- Targeted `worldforge map piece setpiece recipe ops`: 320 checks, 0 failed (32 tests). `soak combat cast_plan builders arena`: 428 checks, 0 failed (soak).
- Checks: tile.py ok; skill.py ok (lint notes known_tags.json stale: not touched here). Launch log: only "11 resources still in use at exit".
- UI (ui_check worldforge_piece, worldforge_map, 8 sizes): before 2 errors / 333 warnings, after 2 errors / 387 (same kinds: `window` at portrait is the
  capture; tap-small 129 -> 147 and text-small 75 -> 93 at landscape/portrait = the new chips, known 2x portrait F292). Looked at wide: piece tab tool
  row, palette, shape+brush row, size, painter; map tab Stamp tool, shape row under the palette, the stamped shrine in the preview. Found the piece's
  size spins stale after a resize said elsewhere (pre-existing, before shot shows 7 by 7 on a 12x9 piece): fixed, spins follow verb_done.
  Shots: S/uic-wt3w/{before,after}/.
- Suite: start 18798 checks, 1 failed (1843 tests) (skills_test lint "brood gist is weak": pre-existing, not mine); final 18818 checks, 0 failed (1846 tests).

## Undone / next
- No Words box on the Set piece / Map tabs (the CLI and recipes say words; the tabs' controls say verbs). A box like the Tile tab's is a small add.
- Help (docs/help/worldforge.md) not updated: brief limits docs/ writes to this plan. Lines to add: Stamp tool, shapes, brush 1-3, `god map`/`god piece`.
- Scenario/journey verbs (objective, step) are wt3-scenario's/wave 4's. Dual-grid painter preview: wt3-painter-preview (RowsView drawing).
- A side-in-water warning (2.7) not built.
