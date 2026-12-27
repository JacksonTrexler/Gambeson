# wt1-parts: tile parts and the composer, at parity (card in docs/plans/tileparts.md 4, wave 1)

## Hard requirements and facts (first, one line each)
- The user, 2026-12-27 (verbatim): "have mac session similarly expand and implement tileforge/worldforge to similar extent / components for tile parts to create new tiles in-game / visual tiling logic / players can use tiles to create their own setpieces, maps, scenarios, campaigns".
- Meets R11 (composable atomic configurable parts: TilePart kinds, every setting a knob), R10 (Util/tile.py part/art + tileforge.py are the dev tools), R5/R9 groundwork (parts are Resources a forge tab can edit in game; player parts inline), R68/R78 untouched (no player PNG: a player look is parts, drawn at run time).
- Seed commit bcad06e9: TilePart.gd, TileLook.gd, TileCompose.gd signatures, Terrain.art. Signatures stay stable (wt1-dualgrid, wt1-verbs build on them).
- Parity: TileCompose (GDScript) == Util/tileforge.py 0 px for every shipped look: refs `Assets/tiles/ref/<terrain>.png` (.gdignore'd) + icons `Tiles/<id>.png`.
- Platform stability: only + - * / on doubles and 32-bit integer hashes; no trig, no libm, no Python random; noise feeding a threshold goes through snap() (1e-6 grid, 1e-9 toward zero, folk.snap's rule); TILE_JITTER env nudges first.
- Visual variation from h32 hashes, never Battle.rng.
- Masks: 16 per edge part, sampled at x/(T-1) so a mask's edge column equals its neighbour's: 0 step px across all compatible pairs; despeckle never flips a patch touching the border.
- Baseline suite (seed commit): 18613 checks, 0 failed (1820 tests).

## Files
- Scripts/Tiles/{TilePart,TileLook,TileCompose}.gd, Scripts/Terrain.gd (+art)
- Assets/tiles/tiles.json (knobs; tiles.d/*.json merge by name order), Assets/tiles/ramps.json, Assets/tiles/parts/*.tres (10), Assets/tiles/ref/*.png
- Util/tileforge.py (reference), Util/tile.py (part, art, check validates art)
- Terrain/{grass,stone,water,shallows,wet_rock,rough}.tres (+art, look = Tiles/<id>.png), Tiles/<id>.png
- Tests/tilecompose_test.gd

## Calls
- [T1] Ramps in `Assets/tiles/ramps.json` (same shape as parts/ramps.json, which still resolves as a fallback: `metal.steel`), not added to folk's file: Soulforge siblings are editing near it now; the spec's named fallback.
- [T1] Parts are `.tres` (form-editable, the card's `parts/*.tres`); tiles.json holds knobs only; `tiles.d/` stays for words/dresser (wt1-verbs, wt2-dress); the loader merges it already.
- [T1] "dirt-like ground" = Rough (tags rough, stone; no dirt terrain ships): Loam + Pebbles. Pond / flowing water left without art (not listed).
- [T1] Water and shallows reuse Loam as their ground with a `ground` ramp override (liquid.deep / liquid.shallow) plus Ripple: the "tint is one entry" path, no extra ground part. Decals draw from their own first slot, so a look's `ground` tint leaves pebbles grey.
- [T1] `look` set to the generated icon on the six terrains: battles drawing them from `look` (not from a scene tile set) now show the procedural tile instead of the tinted placeholder (visual only).
- [T1] Part tags merge into terrain tags at `tile.py art`; none added on the six (each already carried them: grass, stone, water, wet). `tile.py check` flags a missing implied tag.
- [T1] Equal-priority looks order by (priority, key) so a transition is decided the same in every cell.
- [T1] Liquid frames: Ripple's streaks move period/frames px a frame (7 frames, the ocean.gif count); glow pulses by halo weight.
- [T1] Reference draws ground, edge, decal (dot/tuft/crack generators), sheen, liquid, glow, and the cliff rim/shadow from a height mask; prop, drawn and decal `sprites` are schema only (Tileforge, wave 2); tileforge check refuses them in a shipped look.
- [T2][taste] Ramps (AI-made, craggy bend / ocean colours): plant.turf/moss, ground.loam/sand, stone.grey/wet, liquid.deep/shallow. Grass tuned calm (base tone dominant) so units read on it.
- [T2][taste] Part names as the spec: Turf ??, Loam ??, Flagstone ??, Ripple ??, Pebbles ??, Tufts ??, Sheen ??, Glow ??, Soft edge ??, Hard edge ??.
- [T0] priorities water 0, shallows 1, rough 2, grass 3, wet_rock 4, stone 5; edge_soft rough 0.22 lumps 4; edge_hard rough 0.1 lumps 4; min_island 3; macro 4; turf cuts .27/.66/.8.

- [T1] TileCompose caches full tiles per (look key, window, variant, frame) and blits masks with Image.blit_rect_mask (same pixels; 500 composes 470 -> 27 ms on M3). Cached Images are read-only (icon() duplicates).
- [T1] TileLook gained `edge_part()` (edge or edge_soft) and `key()` sorts slots as Strings; seed signatures unchanged.

## As built
- Seed bcad06e9; reference b7cb9136; runtime + test acb97e17; speed 550b9a57.
- Tests/tilecompose_test.gd: masks seam (0 step px, both edges, 0 empty / 15 full); parity (icon + 16 windows + 16 transitions + 16 height masks + frames per look: 0 px); no-art terrains load no art and paint with no source of their own.
- Mutation spot-checks: mask sampling (x+0.5)/T -> seam fails (6/8 px) and parity fails; decal offset 3->4 -> parity fails (1916 px); art default TileLook.new() -> no-art fails.
- Platform: TILE_JITTER=+-1e-12 tileforge check ok (0 px changed).
- Sheet S/shot_wt1-parts/sheet.png (x4) and field/field1x looked at: no seams, no specks, no visible repeat; grass calmed so figures read; ripple streaks a little regular.
- Suite: start 18613 checks, 0 failed (1820 tests); final 18619 checks, 0 failed (1823 tests). soak combat + cast_plan 0 failed. tile.py, tileforge, skill.py checks ok (known_tags staleness pre-existing, folk names).

## Undone / next
- First use builds macros + masks in ~200 ms on M3 (~800 ms target): the spec's user://cache/tiles by look hash is wt1-dualgrid's (or a follow-up).
- prop, drawn and decal `sprites` are schema only (refused in shipped looks by tileforge check); tile_qa (wt2) checks beyond seams/parity.
- Pond, flowing water and the other terrains keep their old art.
