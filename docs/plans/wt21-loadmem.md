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
