# Worldforge

Worldforge makes ground: a kind of tile, the set pieces that lay it, and whole maps. Open it from the Crucible's Worldforge tile (**./gscenario** opens it on the Map tab). It has three tabs; **LB** and **RB** (or **Ctrl+Tab**) switch between them. Every edit goes into one history: **Ctrl+Z** and **Ctrl+Y** (the pad: Select with LB or RB) step through it, and the History card rewinds to any event.

## Tile
- **Start from** any tile there is, or blank. The form is the tile's own fields, grouped as in its script: what it costs to enter, its tags, its effects, its trap and its layer.
- **Words** takes a tile said in plain words: "green wet glowy" tints the ground green, makes it wet (with a sheen) and makes it glow. A colour word picks a ramp (green, brown, grey, blue, teal...) or is any colour name or #rrggbb (purple, dark_slate_gray: the ground is dyed that colour), a describing word stands for a few changes (glowy, rocky, mossy, rough, sticky...), and a tag, a part or an effect works by its own name. A word it doesn't know is refused, with the nearest words it does know.
- **Parts** builds the look from parts: **Ground** (Loam, Turf, Flagstone), **Colour**, **Parts** drawn over it (Pebbles, Tufts, Sheen, Ripple), **Glow** 0 to 3 (a glowing tile is also light), **Edge** (how it meets lower ground) and **Tags**. **On step** and **On turn end** pick an effect put on whoever steps on it or ends a turn on it.
- Each part has a **card** (a thumbnail of the ground with just that part on it; x takes it away, the ground is swapped by the Ground chips). Colour chips show their tones. A glow's level is its own part.
- Part kinds: a **decal** scatters small marks (Pebbles, River Stones); a **prop** is one object a tile (Lily Pads); a **drawn** part is strokes along a path (Foam). Marks and sprites take the part's colours by their light and dark.
- A mark's sliders sit under its card: **Density** (0 is one; n is up to n), **Scale** 1 to 3, **Offset** x and y, **Shift** (tones up or down, ground too) and **Alpha** (how much of the ground shows through). Each is `part <part> <setting> <value>` in Words, one event: `part foam alpha 70`.
- Each chip, the name and the Words box make one event each, so undo takes back one change at a time, whichever way it was made.
- **Look** is the tile's 32x32 art. **Pen**, **Fill**, **Line** and **Pick** work as in the icon editor; **B**, **G**, **L** and **I** are their keys. A stroke is one event, "Pixel".
- **Draws** (when the tile has a drawn part) aims the canvas at that part's pixels instead of the look: the palette is its ramp's tones, a stroke says `px <part> <tone> x,y x,y` (`px <part> clear` wipes it), one undo step.
- The preview is a 3x3 swatch with the tile among a neighbour (**Beside** picks which) and beside itself, so an edge that doesn't join shows. Below it, drawn as a battle draws them: a 6x6 **field** of the tile (a corner of the neighbour at two ends), an **island** of it in the neighbour and the neighbour in it, and the tile at 1x with a unit-sized figure on it, to see if a unit reads there.
- **Start from** also lists a few named recipes (words to say): picking one says its words, so the recipe is the tile's history, undone a word at a time.
- **Try it** lays a small patch of it in an arena and plays there.

## Set piece
- **Start from** any set piece, or blank. A set piece is what a tag lays: a small place painted from tiles, put down some number of times, and ground scattered over part of it.
- **Called by** are the tags that ask for it, and **Count** is how many copies, least and most. A tag no rule reads lays nothing.
- **Ground** is the palette: the game's tiles and yours, and the first square clears. **Size** is the tiles across and down.
- The painter draws the ground as a battle does: tiles blend into each other through their edges (stone melts into grass, water laps its bank), with a faint grid to edit by. It updates as you drag.
- Tools: **Ground** lays the tile picked; **Stamp** lays another set piece (a piece of pieces) where you click. Shapes: **Brush**, **Line**, **Rect** and **Outline** (a Rect's border only; press at one end, release at the other), **Fill** (the patch of the same ground under the cursor), and a brush of **1** to **5** tiles wide (the border's thickness on an Outline). The tiles a stroke will lay show as a ghost until it is released; nothing is changed before.
- Paint with the mouse (press and drag), or move the cursor with the arrow keys or the d-pad and press **Enter** or **A**. A stroke is one event titled by the piece, with the ground and the size: "Temple": "Stone", "Large" (a shape adds its word: "Line", "Rect", "Outline", "Brush 2").
- **Words** takes the same strokes in words: `paint stone 0,0-4,0`, `rect stone 0,1 4,3`, `rect stone 0,1 4,3 outline brush 2`, `stamp shrine 3,3`, `size 6 4`, `tags shrine` (`god piece words` lists them). A word it doesn't know is refused, with the nearest it does.
- **Scatter** sows a second ground over a share of the piece's tiles. The preview shows the piece as it lays, over grass.
- **Try it** lays it in an arena and plays there.

## Map
- **Start from** any arena, or blank. **Map** is its size, seed and flood level (water fills every tile lower than the level); **Sides** are who fights; **Pieces** are the tags whose set pieces get laid.
- **Paint** puts your own ground over what the seed makes. Pick a tool, then paint the map with the mouse (press and drag), or move the cursor with the arrow keys or the d-pad and press **Enter** or **A**. **Fill** gives every tile the brush.
- **Ground** lays a tile from the palette; the first square clears. **Height** lays a height (0 up); **x** gives the tile back to the seed's own hills. **Anchor** drags the side picked (1, 2 ...) to where it stands (press, drag, release; a ghost marks the spot); **Ring** sends every side back to its place round the middle. **Stamp** lays a set piece (its ground and heights) where you click.
- **Brush**, **Line**, **Rect**, **Outline** and **Fill** shape a Ground or Height stroke, and **1** to **5** is the brush's width. A stroke shows as a ghost over the ground until it is released, then is one event: one undo takes it back.
- The painter is the map's ground as a battle draws it (tiles blended through their edges, a faint grid to edit by). Heights show as a soft wash (darker is lower), water as blue, each side's anchor as a square in its colour, and on the Height tool the painted heights as digits. Painted heights are exact: they ignore the dry ground a side usually stands on, and the flood runs over them.
- A stroke is one event titled by the map, with the brush: "Moat": "Stone". An anchor is "Anchor": a faction. Pieces your tags call for still lay over painted ground.
- **Words** takes the same in words: `paint stone 3,4-8,4`, `line stone 2,10 9,14 brush 2`, `rect stone 1,1 6,4 outline`, `paint stone 10,10 brush 5`, `height 3 14,10 brush 4`, `stamp shrine 10,2`, `anchor nemes 20,6`, `size 40 30` (`god map words` lists them). `god build map --recipe docs/recipes/map-example.json` replays a saved list of such lines (a recipe's `say`); one refused line adds nothing.
- A side whose start stands in water gets a warning mark on **Sides** (side in water): a painted height below the flood puts it there, and the map still plays.
- **Try it** plays the map. **Save** keeps it as your own arena in `content/arenas` (the Arena screen and the Catalogue list it; arenas an older version saved in `arenas` still show); **Add to game** writes `Arenas/<id>.tres` in a run from the source.

## Words from the command line
- `god tile Bog green wet glowy --on-turn-end poison` makes the same tile the Tile tab makes from the same picks, with the same recipe: one event per word. Poison is found by what it does, so it is Venom.
- `--on-step` puts an effect on whoever steps on it; `--agent` marks it AI-made (?? after its name); `--to <folder>` writes there instead of the game's folders.
- `god tile words` lists the verbs (name, ground, part, tint, glow, edge, over, cost, exit, tag, on_step, on_turn_end, while_on, save); `god tile words tint` lists what one may say.
- `god build tile --say "tint #5a8a3a" --say "part pebbles"` says verb lines one at a time. `python3 Util/tile.py new bog --words "green wet glowy"` goes the same way.
- A refused word prints as `word: bad_word (nearest words)`, and nothing is added. Start from a tile made this way opens its recipe, so undo walks its words back.

## Sharing
- **Share** (the top bar) holds **Export** and **Import...**. Export writes what the tab is making, with everything it needs of yours (your tiles, the set pieces its tags call, effects), as one `.gworld` file in your user folder's `bundles` (the status line says where). Import... reads a `.gworld` and adds its tiles, pieces and maps to your own. The same file imported again replaces its earlier copy; a different one with a taken name gets a number after it.
- An import is checked before anything is written: a file with scripts, odd paths or too much in it is refused, with the reason. Only your own content travels; the game's own is named, not copied.
- `god bundle export <kind> <id>` and `god bundle import <file>` do the same from the command line. Add `--folder` to export a `.gworld.d` folder instead (a `manifest.json`, one `.tres` per piece, pictures as PNGs: readable and diffable); `import` takes either form and gives the same content.

## Saving
- **Save** keeps a draft. **Add to game** writes the game's own files in a run from the source (a tile as `Terrain/<id>.tres` and `Tiles/<id>.png`, a piece as `SetPieces/<id>.tres`, a map as `Arenas/<id>.tres`), and in a released game publishes to your user folder (`content/terrain`, `content/setpieces`), where the arena setup lists a piece's tags.
- A mark on a field and a count on the buttons name what is stopping it; Add to game and Try it wait.
- A name you type is yours, with no ?? after it.
