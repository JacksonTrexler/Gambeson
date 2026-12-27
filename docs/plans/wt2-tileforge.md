# wt2-tileforge: part cards, ramp chips, field/island/1x views, Start from a recipe, three CLI follow-ups (card in docs/plans/tileparts.md 4, wave 2; 2.6)

## Hard requirements and facts (first, one line each)
- The user, 2026-12-27 (verbatim): "components for tile parts to create new tiles in-game" and "agents should be able to use similarly to humans: use hooks that both ui editor humans and agents can call similarly under same though process".
- Every new control calls a TileOps verb (`say_verb`), never a field: a card's x is `unpart`, a chip is `tint`/`part`/`glow`, Start from a recipe says the recipe's lines. Meets R10, R11, R16 (chips are Buttons), R18 (no instruction text; how-to in help), R20-R25.
- Parity: TileCompose == Util/tileforge.py 0 px; the glow change is in both; shipped looks have no glow, so their refs are unchanged (`tileforge render` rewrote only the new `ref/glow.png`).
- Fact: TileCompose.full cached by TileLook.key(); an inline `glow` copy at level 2 shared the id, so it drew as level 1 (found by the parity test). A level != 1 is now its own part id (`glow2`, `glow3`).
- Baseline: 18669 checks, 0 failed (1833 tests).

## Files
new Scripts/Builders/TileField.gd (+uid), Assets/tiles/ref/glow.png; grown Scripts/Builders/TerrainBuilder.gd (cards, ramp swatches, views, recipe starts), Scripts/Builders/ForgeLog.gd (recipe_text), Scripts/Tiles/{TileWords,TileOps}.gd, Scripts/Tiles/TileCompose.gd, Util/tileforge.py, Assets/tiles/tiles.d/10-words.json (recipes), Util/ui_check.gd (worldforge state says words), docs/help/worldforge.md, Tests/{tileops,tilecompose}_test.gd.

## Calls
- [T1] TileCompose lines touched: `glow()` (body of the speck loop: the tile-wide `wash` loop added before it, the 4-neighbour blend replaced by `glow_halo(...)`) and a new function `glow_halo()` right after it. Nothing else.
- [T1] Glow reads at 1x: tile-wide wash toward the glow colour (24 x level /256, plus a sixth of the pulse step) and a diamond halo four px out per speck (4/5 down to 1/5 of the weight), the speck brightest. Level 1 on loam: +12 light on average, 200+ px a visible step. Integer maths only; mirrored in tileforge.py `glow` / `glow_halo`.
- [T1] Colour names: `TileWords.ramp` = the table's words (`table_ramp`, unchanged, wins), then Godot's `Color.from_string(name, sentinel)` -> `#rrggbb` (the dye path), recorded `tint <name>`. A bare hex-shaped word ("dad", "bad") is not a name; in `line()` the Godot fallback is last, so a word the game means (a tag, adjective, part, effect) never becomes a colour.
- [T1] Recipe size: `ForgeLog.recipe_text` keeps a drawn image (a tile's icon, `look`) once per path, in the last event that wrote it; earlier events' are dropped (replay by `say` regenerates; the last carries the final). Old recipes (an icon on every verb) replay unchanged. 6 lines: ~30 KB -> ~12 KB (the rest is each event's art, parts by ref).
- [T1] Part cards: a PanelContainer per part in the look (thumbnail = ground with just that part, TileField.thumb), name, x (`unpart`; not on the ground). Ramp chips: the Colour chips get a swatch icon (TileField.swatch).
- [T1] Views are a new Control `TileField` (not TileSwatch grown): field (6x6 display tiles, neighbour cells at 3 corners), island (5x5 blob in the neighbour), inlet (the neighbour in the tile, by priority), one (tile at 1x x3, a 12x25 silhouette on the middle). Composed by TileCompose.compose (the battle's dual-grid masks); a tile with no art (hand drawn) repeats its look, no blend. They sit under the old swatches (kept: they show hand strokes).
- [T1] Start from a recipe: `recipes` table in 10-words.json (4 AI-made ones, names `??`), listed "<name> (recipe)" after the tiles; picking one opens `{kind, say: [lines]}` through Builder.open_recipe (so the tile's history is verbs).
- [T1] `part glow` = `glow 1` (one glow per look); `unpart glow` removes any level; the Parts/Glow chips read any glow level as on.
- [T2][taste] Recipe names: Glowing Bog ??, Salt Flat ??, Slate Floor ??, Deep Pool ??. Silhouette colour near black.
- [T0] FIELD cells 7x7, island 7x7 (5x5 blob), thumbs 36 px, swatch 14x10.

## As built
- CLI (to S/tilecli2): `god tile Mire purple wet --agent` -> added Terrain/mire.tres + Tiles/mire.png; art loam+sheen, ramps ground `#a020f0`, tags [wet]. `god tile Bog green wet glowy --on-turn-end poison --agent` -> added bog.tres, bog.png (viewed 8x: pale specks with a four-px halo, the tile lighter than unglowing); recipe lines: name Bog, tint green, tag wet, part sheen, glow 1, on_turn_end venom.
- Tests: tilecompose_test +1 (glow vs ref/glow.png levels 1-3, frames, a transition: 0 px; reads at 1x), tileops_test +4 (colour names, recipe keeps icon once and old replays, a tile of parts alone publishes/replays/Try-its + cards/chips/views, Start from a recipe).
- Mutation spot-checks (failed, reverted): Godot-name fallback off -> colour test 3 fails; icon filter off -> recipe test 2 fails (23386 bytes, 3 looks); wash 24 -> 0 in both languages -> "reads at 1x" fails (3 lighter, 78 px); wash 0 in Godot only -> parity fails.
- Suite: start 18669 checks, 0 failed (1833 tests); final 18702 checks, 0 failed (1838 tests). Launch log: only resources-in-use at exit.
- UI worldforge, 8 sizes: before 2 errors/208 warnings, after 2 errors/227 (same kinds: window = the capture at ultrawide/portrait; tap-small 65 -> 70 and text-small 78 -> 87 at landscape/portrait: the cards and swatches, known 2x portrait F292). The after state says "green wet glowy pebbly" first so the cards show. Shots S/uic-wt2-tf/{before,after}/; wide and portrait looked at: cards, swatched chips, views stacked in the preview column (it scrolls), nothing cut.

## Undone / next
- Per-part sliders (glow level, density): the Glow chips stand in; `drawn` strokes are not in the field/island views (they draw `art`).
- Island/inlet read grass-on-green weakly when the tile is green; the neighbour picker (Beside) changes them.
- `glow` pulse frames are not animated in the views (frame 0).
