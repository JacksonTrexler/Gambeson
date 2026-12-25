# folk-perf-3: cold folk compose back under budget

Branch folk-perf-3 off folk-review-fixes-2 @ 827e8e4c; goes to the Duet session (not main).

## Hard requirements / facts
- Target: cold `Unit.wound()` <= 250 ms on the M3 (was ~1.43 s after a0df67e5, ~200 ms before).
- Not one output pixel changes: parity tests (`folk rig bioforge unit tavern`) 0 failed; frame hashes before/after equal (S/perf3/dump.gd).
- Don't edit Assets/rigs/folk.json or art PNGs; don't touch `armed()`/cast pose logic (sibling folk-parity-3); uv_folk.gd edits stay caching/compose plumbing.
- Timing scripts live in S/perf3/ (not the repo).
- wound() = `_tag_for` -> `_dress` -> `DollLook.frames` -> `UvDoll.frames()` -> `UvFolk.frames()`: a new look (bleeding tag) composes every unique sub-frame (428 for the wanderer, 94 animation names).

## Measured (before), M3 headless, S/perf3/perf.gd
- wound (cold) 1458 ms; one doll frames() cold (dwarf, crimson) 2360 ms; 20 dolls frames() 35316 ms.
- By stage, one doll (428 frames): pose_of 1930 ms (4.5 ms a call: rebuilds the style's armed + composed + routine tables per sub-frame), frame() 447 ms (~1.05 ms a frame).
- frame() inside (wanderer, 2 looks, 856 frames): body loop 228, shaded 215, head_stack 130, materials 99, skinned 97 (cold first look), gleam+energy 66, head put 33 ms.

## Calls
- [T1] The 7x was mostly pose_of(): it rebuilt the style's armed + composed (magic casts) + routine tables once a sub-frame (4.5 ms a call x 428). The component commit also took a look from ~180 to 428 unique sub-frames (composed casts), so even a fast frame() x 428 stays ~300 ms: lazy compose is the lever for wound().
- [T1] `played(style, wset)` cache keyed on the rig dictionary's identity (is_same): every rig edit goes through Bioforge.forget_rig (drops the dict), no code edits R() in place (grepped). Read only, like _routines.
- [T1] shaded(): its two sort_custom passes were order-free (each pixel's shade reads only `cur`, the frame as dressed; the chin pass writes pixels no other pass writes): dropped, pixels equal.
- [T1] Texel lookup `ctx["_lut"]` (texel -> top piece, colour, letter) per look; rebuilt if the stack grows; Bioforge's live paint erases it (it repaints a piece in place). Skirt texels keep the old path.
- [T2] Lazy compose only on the Unit path (Unit._show_look, _dress -> DollLook.frames(u, [animation])); `UvDoll.frames()` and every other caller still get every frame composed (a cached partial set is finished on a frames() hit), so tools, tests, Tavern, builders see no change. Left-for-later frames point at one blank texture; DollLook.watch (sprite animation_changed + sprite_frames_changed) composes an animation's frames before it shows. "default" always composed (portraits read it from the sprite). No background filler: an animation's first play costs ~5-15 ms.
- [T1] Lazily composed frames are swapped in by SpriteFrames.set_frame with a new ImageTexture, not ImageTexture.update: the headless dummy renderer drops update()/set_image() (get_image stays blank), which would hide the frames from tests.
- [T0] No timing guard test (machine-dependent); one seam test instead: folk_test.test_wound_composes_as_it_plays. Mutation: DollLook._shown not ensuring -> its parity check fails.

## As built
- uv_folk.gd: `played()` (+ `_played`, `_played_rig`); pose_of, tables use it (folk_tree_pose.keys too). frame(): `_lut(ctx)` lookup. shaded(): no sorts. frames(fig, held, pad, first=[]) + `ensure(f, anim)` + `finish(f)`; meta `folk_later` {fig, ctx, pad, later, keys_of}.
- uv_doll.gd: `showing(first)`; frames() = showing([]).
- DollLook.gd: frames(u, showing=[]), watch(sprite), _shown. Unit.gd: _show_look and _dress watch the sprite and pass the playing animation.
- Bioforge.gd: _preview_paint erases ctx `_lut`.

## Measured (after), same script
- step 1 (played + lut + shaded): wound 397-422 ms, one doll frames() 387-393 ms (frame() 0.73 ms, pose_of 0.13 ms a call).
- step 2 (lazy on the Unit path): wound 15 ms; a later animation's first play ~11 ms (8-16 frames).
- Pixel parity: S/perf3/dump.gd, 67 looks (10 figures plain and bled+soaked+crimson; wanderer, gray wizard, short robe x 3 styles x 5 bodies; species/build/wind/modifiers), 58549 frame hashes incl. live_texture and images_of: before == after, eager and lazy (lazy ensured in reverse order).

- Final: wound 15 ms; 20 dolls first frame on the Unit path (showing idle) 350 ms (was 35.3 s eager); eager frames() 381 ms a doll, 20 dolls 9.4 s.
- Tests: `folk rig bioforge unit tavern` 1098 checks, 0 failed; full suite 17910 checks, 0 failed (1776 tests; start 17908). uv.py, rig.py check 0 errors; folk_qa --gate 0 new; skill.py check ok (known_tags.json stale lint, pre-existing). Launch log: only "resources still in use".

## Next / undone
- Eager compose (tools, Tavern, frames()) is still ~0.73 ms a frame x 428: head_stack (jostle's sort_custom; memo per hair jostle), FolkMaterials.apply (~0.24 ms a frame on a tagged look: tags_of key formatting per pixel), shaded's get_pixelv pass. Instrumentation patch: S/perf3/instrument.patch.
- No background filler: an animation's first play composes its frames then (~1 ms a frame).
