# Worldforge

Worldforge makes ground: a kind of tile, and the set pieces that lay it. Open it from the Crucible's Worldforge tile. It has three tabs; **LB** and **RB** (or **Ctrl+Tab**) switch between them. The scenario tab is the arena builder (see Builders). Every edit goes into one history: **Ctrl+Z** and **Ctrl+Y** (the pad: Select with LB or RB) step through it, and the History card rewinds to any event.

## Tile
- **Start from** any tile there is, or blank. The form is the tile's own fields, grouped as in its script: what it costs to enter, its tags, its effects, its trap and its layer.
- **Look** is the tile's 32x32 art. **Pen**, **Fill**, **Line** and **Pick** work as in the icon editor; **B**, **G**, **L** and **I** are their keys. A stroke is one event, "Pixel".
- The preview is a 3x3 swatch with the tile among a neighbour (**Beside** picks which) and beside itself, so an edge that doesn't join shows.
- **Try it** lays a small patch of it in an arena and plays there.

## Set piece
- **Start from** any set piece, or blank. A set piece is what a tag lays: a small place painted from tiles, put down some number of times, and ground scattered over part of it.
- **Called by** are the tags that ask for it, and **Count** is how many copies, least and most. A tag no rule reads lays nothing.
- **Ground** is the palette: the game's tiles and yours, and the first square clears. **Size** is the tiles across and down.
- Paint with the mouse (press and drag), or move the cursor with the arrow keys or the d-pad and press **Enter** or **A**. A stroke is one event titled by the piece, with the ground and the size: "Temple": "Stone", "Large".
- **Scatter** sows a second ground over a share of the piece's tiles. The preview shows the piece as it lays, over grass.
- **Try it** lays it in an arena and plays there.

## Saving
- **Save** keeps a draft. **Add to game** writes the game's own files in a run from the source (a tile as `Terrain/<id>.tres` and `Tiles/<id>.png`, a piece as `SetPieces/<id>.tres`), and in a released game publishes to your user folder (`content/terrain`, `content/setpieces`), where the arena setup lists a piece's tags.
- A mark on a field and a count on the buttons name what is stopping it; Add to game and Try it wait.
- A name you type is yours, with no ?? after it.
