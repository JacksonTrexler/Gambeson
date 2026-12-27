# wt4-scale: Meadows chunks and first-ever compose on the Ground layer; busy-fight timing (card in docs/plans/tileparts.md 4, wave 4)

## Hard requirements and facts (first, one line each)
- tileparts 3 budgets at x4 (target = M3 x 4): 40x30 load under 300 ms; paint() under 2 ms; per frame 0; atlas under 8 MB; Meadows chunk under 30 ms, sliced if over.
- Digests untouched: soak combat + cast_plan and the w96 Arena.plan presets (nothing here reads Battle.rng or a rule).
- Hands off: folk, Soulforge, RowsView/painter drawing, Words boxes, WorldOps, Bundle. GroundLayer edits are in my own functions (queue, _process, flush(budget), prewarm).
- Headless runs draw no Ground layer (GroundLayer.wanted()); timings need a window: `godot --path . -s Tests/sims/busy_fight.gd -- 20 n=1 rounds=3 ground`.

## Files
- Scripts/Tiles/GroundLayer.gd (+queue, _process, flush(budget), prewarm, warm flags), Scripts/Tiles/TileCompose.gd (macro_tones split: macro_key, macro_rows, put_macro; same result)
- Scripts/LookTuning.gd (+ground_slice_ms 3), Scripts/Meadows.gd (_generate queues its chunk's cells), Scripts/Entry.gd (starts the prewarm)
- Tests/groundlayer_test.gd (+test_chunks_stream_seamless), Tests/sims/busy_fight.gd (+`ground`: 40x30 painted field, load and prewarm timing lines)

## Calls
- [T1] Meadows: `_generate` lays the cells as before, then `battle.ground.queue(cells)`; the layer marks each cell's 4 display cells pending (older chunks' border cells recompose when the next chunk lays, so no seam) and a Drain child (a node with `_process`, alive only while the queue is) drains them ground_slice_ms (3) a frame, at least one cell. `repaint()`/`paint()` stay deferred whole flushes. The map's own tile shows under a cell until it is drawn (as for a no-art cell), so a slow frame shows plain ground, never a hole.
- [T1] Dungeon scenes (Astral Nexus, Incursion, Librarium, Bedlam, WalkHall) lay their ground in their own _ready, which runs before Battle._ready makes the Ground layer, so they were on it already (wt2b frames); nothing to change. Looked at again below.
- [T1] First-ever compose: prewarm the composer at idle, not a shipped atlas. A shipped atlas.bin is keyed by GroundLayer/TileCompose/ramps md5, so every edit to a ramp or the composer retires it, and it is several MB of binary in git; the idle prewarm is code that cannot go stale. What costs a first battle is each look's macro noise (up to 50 ms a look), its whole-tile image per macro window x variant x frame, and each edge's masks (not the signatures, which are native blits): prewarm computes those for every shipped terrain with art (grass first), the noise in bands of 16 rows, ground_slice_ms a frame, started by Entry's _ready one frame in. Once the atlas is on disk (second run on) a load is a read, 23 ms.
- [T1] Not warmed: the atlas slots themselves (which signatures a map needs is its own) and the GPU's first page upload; the rest of a first-ever load is composing the map's ~570 signatures (about 50 ms) plus one-time setup.
- [T0] ground_slice_ms 3.0 (LookTuning, Ground group).
- [T2][taste] No names made up (no ?? needed).

## As built
- Commits 3c7916f8 (queue, prewarm, sim, test), then the Drain fix (dress_test asserts the layer has no `_process`: the queue drains through a child Node that exists only while something is queued), then this plan.
- Perf (M3 here | x4 target), `busy_fight.gd -- 20 n=1 rounds=3 ground` windowed, 40x30 painted (22 blobs of pond/reeds/weeds/rough/stone/shallows/foliage), 568 signatures:
  - first-ever load, no disk atlas, composer cold: 660-690 ms | 2640-2760 ms (OVER 300). Idle prewarm first (2.8 s of work in ~320 frames of 3 ms, worst frame 44 ms | 175): first-ever load 120 ms | 480 (over by 180 ms, only for a player who starts a battle before the prewarm ends and has no atlas yet).
  - composing, composer warm: 48 | 190 (within 300). From the disk atlas (every run after the first): 22 | 89 (within).
  - Meadows chunk (12x12 + border, 169 display cells): queued, drawn 3 ms a frame (about 5 ms of work a chunk here, 20 x4): 4 chunks streaming = frames of 8-12 ms (vsync-bound, 120 Hz) here, none held; budget 30 ms a chunk met by slicing.
  - Idle frame with the layer shown vs hidden: 8.29 vs 8.33 ms (nothing per frame; net win stands: Overlay's heights loop is off by default).
  - Fight frame (AI turn + draw), 20v20: mean 57 (ground field) | 45.7 (32x26 museum field, which also draws Ground) here; the unit turn is 39 ms either way (p95 102 here, 408 on target: over the 200 ms turn budget in the headless run on base too; not this card's).
  - Dungeons: librarium 49x34 54 ms (composing), astral_nexus 33x21 27 ms, each in the Ground layer, BARE {} (no art-less ground); frames looked at, no squares.
- Frames S/shot_wt4-scale/: walk0-3 (Meadows streamed across chunk borders, 4 steps, UI hidden), walk-wide (3x2 chunks of ponds, reeds, shallows, brush), librarium-fit, astral_nexus-fit. Looked at: no seams at chunk borders (older chunk's border cells recomposed), no squares; the grey block bottom-left of walk-wide is the plane's edge (ungenerated).
- Digests: soak combat + cast_plan 371 checks 0 failed; w96 Arena.plan 4 presets identical to wt2b's.
- Tests: groundlayer_test.test_chunks_stream_seamless (Meadows chunks streamed 1 cell a slice equal one whole compose; mutation: queue() marking only the cell and not its 4 display cells -> 73 of 3757 cells differ, fails; reverted). No existing test changed.
- Suite: start 18810+ (wt2b final 18811 checks, 0 failed); final 18897 checks, 0 failed (1857 tests); first run 18897, 1 failed (dress_test no-_process rule, fixed by the Drain child); soak 371 checks, 0 failed. tile.py, skill.py checks ok (known_tags stale, pre-existing).

- Review fix (host): prewarm no longer hitches. Before: worst frame 44 ms | 175 (one edge's 16 masks, 42 ms; a macro noise band, 6 ms; a stale start time). Now: noise in 4-row bands, masks one at a time (`TileCompose.mask_one`, `put_masks`; `masks_v` is 16 of them, same pixels), terrains loaded a file a step, a step 3.7 ms at most; most work in one frame 6.3 ms here | 25 on target (was 44 | 175); the prewarm waits while the current scene is not ready or is under 30 frames old (a scene change or battle load). Total prewarm 4.3 s of work over ~510 frames (was 2.8 s); first-ever load after it 123 ms | 493 (cold numbers above unchanged: 664 | 2658, composing 47 | 186, disk 23 | 90).
- Merged origin/main (wt3-painter-preview 12696ff9) cleanly; its GroundLayer helpers kept.

## Undone / next
- First-ever load is still ~490 ms on the target until the prewarm ends (or the first battle writes the atlas); a shipped atlas rejected (see Calls).
- The prewarm does not draw the GPU's first page upload (about 70 ms of the remaining 120).
- A cell the party can see while still queued shows the map's plain tile for a frame or two.
