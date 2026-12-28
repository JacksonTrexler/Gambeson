# Tile QA: the artifact gate (`Util/tile_qa.py`)

Folk QA's sibling for ground (`docs/sprite-qa.md`; spec `docs/plans/tileparts.md` 2.8). The user, 2026-12-25: "have delegates double check work to catch breaks and artifacting". It renders through `Util/tileforge.py` (never a copy), over every terrain with `art`. Every threshold is a named knob at the top of the file; change one only with a reason logged in your plan.

## Run it

- `python3 Util/tile_qa.py check [--only <terrain> ...]` (~3 s): exit 1 on errors; warnings print.
- `check --gate`: fails only on errors above `Util/tile_qa_baseline.json` (counts per terrain, or `a+b` pair, per code); `--strict` gates warnings too. `python3 Util/tile_qa.py baseline` rewrites it (counts only go down; never raise one to pass). `python3 Util/tile.py check` runs the gate whenever any terrain has `art`.
- `check --godot` (~3 s, needs `godot` on PATH, `godot --headless --path . --import` first): `Util/tile_qa_dump.gd` writes each look as `TileCompose` draws it, in `ref_sheet`'s layout; **PARITY** is any differing pixel.
- `sheet <out.png> [--only t ...]`: 4x contact sheet per terrain: its 16 transitions over its base (grass; water for grass), its 6x6 field (seed 0), its 1x tile, and three of it at true 1x. Flagged cells are boxed red with codes; the terrain's row is labelled with its codes.
- `selftest`: each check fires on a mutated tile and stays quiet on the clean one, PARITY on one pixel, and the gate's cases (18). Run it after editing the tool.

## Checks

| code | sev | fires when | knob |
|---|---|---|---|
| SEAM | error | the edge part's 16 masks differ on a shared edge (any px), or two macro windows step at their edge by more than the knob and more than a ratio of the step inside the tile (the wrap too) | `SEAM_MASK_PX`, `SEAM_MACRO_ABS`, `SEAM_MACRO_RATIO` |
| SPECK | error | in a 6x6 field of the terrain over its base (6 seeds), read from the edge masks themselves (so seams count), a 4-connected patch under `SPECK_MIN` px (1-3) that doesn't touch the field's border | `SPECK_MIN`, `FIELD`, `FIELD_SEEDS`, `FIELD_DENSITY` |
| OFFRAMP | error | a colour of the look's full tiles (16 windows, 4 variants, every frame) that is in no ramp its parts name (a glow's blends over them are allowed). Cliff rim/shadow aren't drawn by the check | none |
| TAGS | error | a part (or its edge) implies a tag the terrain lacks, or a dresser tag (`tiles.json` merged `dresser`/`dress`, `tag -> part id(s)`) names no part file | none |
| PARITY | error | `--godot`: `TileCompose` differs from the reference by any px | none |
| TRAP | error | a concealed terrain (`looks_like` + concealment) names no terrain, or has art that isn't its `looks_like` terrain's (look key, priority, pixels); a trap with no art is drawn as its `looks_like` by `GroundLayer`, so passes | none |
| CONTRAST | warn | two terrains' mean luma (16 windows) differ by under `CONTRAST_MIN` | `CONTRAST_MIN` |
| BUSY | warn | a 1x tile's luma std or mean neighbour step is over the knob | `BUSY_STD`, `BUSY_GRAD` |
| REPEAT | warn | an 8x8 field correlates over `REPEAT_MAX` with itself at any lag of half-tile steps up to under one macro period (a whole macro period repeats by design: the macro texture is periodic) | `REPEAT_MAX`, `REPEAT_FIELD`, `REPEAT_STEP` |

## Calibration (2026-12-27, shipped looks)

- Errors 0 and PARITY 0 px on grass, rough, shallows, stone, water, wet_rock. SPECK: no patch under 6 px in 40 seeds x 6 looks (the despeckle holds in fields).
- Busy: std 1-15, step 0.1-3.9 (the knobs sit at 38 and 22: a noisy tile would be 3x). Repeat worst 0.16-0.41 (knob .80; `variation 1` gives 1.0).
- CONTRAST warns on 104 pairs (was 131 with 4 baselined; ?952 gave rough `ground.dust`, stone `stone.light` and wet rock `stone.soaked` ramps, so the four baselined pairs clear and the baseline is `{}`): luma only, so hue-separated borders still read on the sheet. Mean luma now grass 92.2, rough 123.7, stone 148.7, wet rock 73.4. A see-through mark (alpha < 1) may show its ramp blended over the look's colours, up to 3 deep (OFFRAMP).
