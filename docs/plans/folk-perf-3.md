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

## As built

## Next / undone
