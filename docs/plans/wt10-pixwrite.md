# wt10-pixwrite (queue wt-pixels-write, ?953)
Goal: write a drawn part's `pixels` through the verb layer, from a typed line and from the Tile tab's canvas.
## Facts
- Renderers read `pixels` already (TileCompose.canvas = tileforge.py canvas, alpha>=128, tone = luma*N/256); TilePart.token() hashes it.
- A tile's parts live in its `art` (TileLook); a part edit writes `art`+`look`+`tags` (TileOps._art), so a part's pixels save with the tile (no part file).
- ForgeLog.same(Image) was always false (no script props) and encode(Image) lost data: both fixed (px key).
## Built
- Verb `px <part> <tone|clear> [x,y ...]` (TileOps, each=true: a stroke = one event/undo step/recipe line). Tone 0..ramp-1 of the first slot's ramp, stored as the grey whose luma reads back as it. `px <p> clear` wipes (an all-clear canvas is null: back to no canvas). Adds the part if absent.
- Tile tab: Look card gets a `Draws` chip row (Look | each drawn part) only when the tile has a drawn part. In part mode the canvas shows the part in ramp tones, palette = clear + ramp; a stroke is diffed and said as a `px` line through say_verb (builder history holds it; the canvas's own history is a throwaway).
- Help line in docs/help/worldforge.md.
## Calls
- [T1] Separate verb `px` (not `part <p> px`): `part` has fixed 3 args and not `each`; strokes need many cells and one recipe line each.
- [T1] Tone words 0..N-1 not grey values (the ramp is the part's; same words as strokes' tones).
- [T2][taste] Chip row labelled "Draws", no new shown names invented (part names are existing).
- [T1] Part mode shows the raw canvas in tones, ignoring offset/shift/alpha (those are sliders).
- [T1] Image JSON key `px` in ForgeLog.encode/decode.
## Tests / checks
- Tests/tileops_test.gd: `test_px_writes_a_drawn_parts_canvas_and_the_canvas_strokes_say_the_same_line` (verb -> pixels -> composed; undo; recipe replay; refusals; UI stroke = typed line). Mutations: grey=0 fails the tone readback; palette index off by one fails the stroke line.
- Util/ui_check.gd: state `worldforge_pixels` (Draws chips + canvas on foam). 0 errors, 0 warnings at wide; portrait "OS gave 1170x2104" is the known window error, same as `worldforge`.
- Full suite: 1 failed = dress_test flooded_load_budget timing flake under load (sibling wt10-loadcal); passes alone.
