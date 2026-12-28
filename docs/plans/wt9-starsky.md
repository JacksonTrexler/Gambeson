# wt9-starsky: a subtle starry sky for the void tiles

Branch `wt9-starsky` off 213cceaa.

## Hard requirements and facts (dense, first)

- The user, 2026-12-27: "have mac session use tileforge to create new assets for star world: subtle starry sky background for void tiles".
- Parts, not hand-edited ids: `Util/tile.py part` / `art`; TileCompose.gd and tileforge.py at 0 px parity (`tile_qa --godot`, `tilecompose_test.test_parity_with_tileforge` draws every shipped frame).
- tile_qa before: 0 errors, CONTRAST 104 warnings, baseline `{}`. SIGIL grounds include astral_void.
- Facts found: the old void drew `starmotes` (a 9 px white plus, density 2): too loud, and shaped like the heal sigil's plus. `decals()` kept every mark 3 px off the tile edge (a grid of empty bands for 1 px stars). Glow frames animate as TileSet frames (`GroundLayer._slot`, fps `ground_glow_fps`, GPU, no `_process`); `glow` kind washes the whole tile so it can't be a twinkle. `full_at` cached a still look once per frame (3 extra grass images in a void/grass cell once the cell animates).

## Calls

- [T1] Void look = `Nebula ??` (ground, scale 4, 3 octaves, ramp `void.haze`: 4 tones 6-8 luma apart, so the drift is faint) + `Dim stars ??` (pin, `star.faint`, density 9) + `Star pins ??` (pin, `star.cool`, density 4, alpha 0.7) + `Glints ??` (a diagonal cross, `star.warm`, density 1, twinkle 1). Three sizes (1 px dim, 1 px lit, 5 px glint), three tones (violet, blue-white, soft warm). void_sky: same parts, ground ramp `void.skyhaze`. void_pit untouched (its look is the plain void part; no stars on a pit).
- [T1] New generators `pin` (1 px) and `glint` (a diagonal cross, never a plus: the heal sigil keeps its shape). A decal shape reaching under 2 px scatters to within `1 + reach x size` px of the tile edge; wider shapes keep the old 3 px margin and flip shift (shipped pixels unchanged: tileforge parity holds).
- [T1] New `TilePart.twinkle` (int, not Skill.gd): the first n marks of a decal animate over `pulse_frames` at `fps` (tone -1, 0, +1, 0, each mark at its own hash phase). `TilePart.animated()`, `TileCompose.frames()`, `tileforge.look_frames()` (also used by tile_qa) and GroundLayer's fps pick read it. Reuses the liquid `fps` and glow `pulse_frames` fields; no new frame counter.
- [T0] Twinkle: 4 frames at 1.5 fps (2.7 s loop), 0.5 glints a tile on average. Cost: TileSet animation (GPU); compose x4 on void cells only, and `full_at` now folds a still look's frames onto frame 0 so the grass half of a void edge cell composes once.
- [T2][taste] Ramps `star.faint`, `star.cool`, `star.warm`, `void.haze`, `void.skyhaze`; part names carry ` ??` on their shown names. Starmotes stays for the star platforms (startile, stardust).
- [T1] known_tags refreshed (`glint`, `pin` words from the generator comment).

## Done

- Parts, ramps, generators, twinkle, void and sky arts; crops and GIF in `scratchpad/starsky9/` (`before_*`, `after_*`, `after_twinkle.gif`; `crop.py` renders either tree).
- `tilecompose_test.test_twinkle_loops_a_few_marks_and_still_looks_stay_still`. Mutation: twinkle tone forced 0 fails it and the parity test (80 px).

## Undone

- Not instanced in `Scenes/astral_nexus.tscn` (crops compose startile/stardust/starpane patches over the void through tileforge); Godot parity covers the same pixels.

## Final checks

- After merging origin/main (4eaa1782): suite 19045 checks, 1 failed: `dress_test.test_flooded_load_budget` (78-82 ms vs 75; the machine's load average was 6+ from other sessions; origin/main in a clean worktree fails it the same, 80.8 ms, and passed it in my first full run, so not this branch). tile_qa --gate 0 new, --godot 0 px, tile/skill/mechanic check ok.
