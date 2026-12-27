# wt2b-art: art for every terrain, a smooth fog edge (tileparts wave 2b)

## Hard requirements and facts (first, one line each)
- The user, 2026-12-27 (verbatim): "components for tile parts to create new tiles in-game / visual tiling logic"; standing: "look good / not stiff"; delegates "double check work to catch breaks and artifacting".
- Meets R10 (tile.py part/art + tileforge are the dev path), R11 (every new number a knob or part setting).
- 26 terrains lacked `art`; each drew its old square TileSet tile (glyphs "Re") beside the blended ground.
- Rules must not move: a part's tags merge into its terrain's (tile.py art), so a part may only imply tags its terrain already has (turf: grass, flagstone: stone, sheen: wet, ripple: water+wet, glow: light -> light zones). New parts carry no tags unless every user has them.
- Traps/illusions: trap composes as its looks_like (Grass) already (GroundLayer.look_of); with art it must equal Grass's look (tile_qa TRAP).
- Layers with art draw on GroundLayer's Over (dual grid); Overlay._stack skips their fill. Illusions were left off Over (and so drew nothing once given art).
- fog_explored is 0: the fog image only darkens never-seen ground (0.75); memory (desaturated) shows explored-out-of-sight ground through _memory_clip.
- Digest guard: soak combat + cast_plan; w96 Arena.plan. Load budget 40x30 <= 75 ms M3.

## Files
(filled as built)

## Calls
(filled as built)

## As built

## Undone / next
