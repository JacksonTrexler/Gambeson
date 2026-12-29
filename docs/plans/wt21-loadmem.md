# wt21-loadmem
Goal: (1) wt-prewarm-memory (?972): test the memory suspect behind the prewarm's rare 15-20 ms wall frames. (2) wt-first-load (?947): first-ever battle load with no disk atlas under 300 ms at x4.
Driver (not in repo): `S/driver-loadmem.gd`, windowed `godot --path . -s <it> -- [delay=N] [idle=N]`: N idle frames, then GroundLayer.prewarm with per-frame wall, OS static memory and the composer caches' sizes, then idle frames. M3, 120 Hz (8.33 ms a frame).

## Task 1 as found: memory refuted (no code change)
- Static memory: 193 MB before the prewarm, 208 after (+15 MB: 2592 whole-tile images are 32x32 RGBA = 4 KB each, 10.6 MB; masks and macros the rest). The "241 MB static, peak 336" of wt18 is the whole process; the peak (341) is reached at startup (loads/imports) before the prewarm starts, not by it.
- Spike frames: +0.0 to +0.1 MB static over the frame; at whole-tile (`full`) steps, but always about frame 330 of a prewarm started 30 frames in (5 runs: 0-2 spikes, 13.8-20.5 ms).
- Decider: prewarm delayed to 600 frames in. The spike then comes at idle frame ~362 with no prewarm work at all (2 of 3 runs, 17.9 / 19.7 ms), and the prewarm itself has 0 frames > 14 ms (3 runs, max 11.0-12.1). So the outlier is a one-off ~3 s after launch (engine/OS settling), not the composer's work or memory; it coincided with the prewarm only because the prewarm runs at that time.
- Nothing to cap: halving the warmed set would save ~5 MB of 208 and cannot move a spike that comes with no prewarm.
## Calls
- [T1] No cap/LRU on `_full`: memory is refuted as the cause (above); 15 MB is small against the process, and a cap would make a first battle compose more.
- [T1] No change to when the prewarm starts (e.g. after the 3 s settle): its start overlapping the launch spike costs nothing extra (the spike happens either way), and starting later delays the warm state.

## Task 2: wt-first-load (?947)
Driver (not in repo): `S/driver-firstload.gd`, windowed: a fresh process, the 40x30 painted field of busy_fight (no Ground layer at open, no disk atlas), the prewarm for `frames=N` (or to the end), then one `GroundLayer.over` timed (`first`: warm_first(the field's terrains) before the prewarm). busy_fight's "first-ever compose then" ran after its own cold compose, so the page and GPU setup were already done there; this driver has nothing before it.
### As found
- After the full prewarm the first-ever load was already under budget: 60-72 ms here, 241-289 target (busy_fight 56 | 222-229); a warm reload is 53-56. The "~480" / "70 ms GPU upload" of wt4 is gone: `_upload` is 1-1.7 ms, the next frame 15-18 ms vs 10-13 after a warm reload (~5 ms | 20 of first texture and layer setup). No prewarm of it: not worth a dummy page (load_cache adds pages by saved source id).
- In the load: 568 signatures, compose 34-40 ms, of it prop_marks cold 10.8, the marks loop 3, the frames' blits 20 (native, no cache misses: 0 `_full`, mask or macro misses after a full prewarm).
- The real gap is a battle started before the prewarm ends (~440 frames here, about 1760 frames, ~29 s at 60 Hz on the target): the terrains went in file order, grass first, so a map's ground was warm only near the end. Load at prewarm frame 50 / 100 / 150 / 200 / 300: 469 / 341 / 339 / 338 / 165 ms here (1875 / 1363 / 1358 / 1353 / 659 target); cold 638 | 2553.
### As built
- `GroundLayer.warm_first(paths)`: the prewarm takes the named terrains next (after Grass, every map's base), then the rest in file order (`_next_warm`). `Scenario.terrains_in(scene)`: the res://Terrain/*.tres a scene's file names, read as text (no load). Entry calls it for the picked scenario at _ready and on every pick change.
- Prewarm also warms each look's prop marks at every window x variant (4 corners a step).
- `TileCompose` halo and prop marks are flat PackedInt32Array (MARK = 5 ints: byte index, r, g, b, weight), the marks loop inlines `_blend` (same integer math). Atlas pages after a load: 9 page md5s identical before and after.
- After: with the field's terrains named, load at prewarm frame 50 / 100 / 150 / 200 / 300: 473 / 321 / 137 / 54 / 67 ms here (1890 / 1285 / 549 / 217 / 270 target): under budget from about frame 200 (45% of the prewarm; ~13 s on the target, was ~29 s). Full prewarm: 54-56 | 216-224 (was 58-72 | 231-289; noisy, load average 3-4 from other sessions).
- Static memory unchanged in kind (prop marks: 172 entries, 1704 marks).
### Calls
- [T1] The card's 480 ms is stale (measured after a cold compose had already set up pages); the honest remaining risk is a battle before the prewarm ends, so the fix is ordering, not slicing the load or a background atlas write.
- [T1] "Likely" terrains = the Terrain files the picked scenario's scene names (text scan): cheap, no load, a generated arena or a binary export scene names none and keeps file order. Not the ground a map's tile set or layers add at run time.
- [T2][taste] Grass stays first even when not named: every map's base, and the halo/prop warm pairs every look against it.
- [T1] No dummy GPU page in the prewarm: ~5 ms here, and pre-made pages clash with load_cache's saved source ids.
- [T0] No new knob: the order has no number; ground_slice_ms unchanged.
### Tests
- `groundlayer_test.test_warm_first` (new): a scene's terrains read from its file; Grass first, a named terrain next, else file order. Mutation: `_next_warm` ignoring `_first` -> fails (0 0 0).
- Suite: start 19330 checks, 0 failed (1894 tests); final 19332 checks, 0 failed (1895 tests). skill.py check ok; launch log only the known 'resources still in use'.
