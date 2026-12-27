# review-10: review-9 + main onto PR 19 (folk-demo: combat motion, faces/injuries, lighting, dark demo); stability, perf, look

Branch `review-10` off origin/folk-demo @ f88c0c63 (PR 19, on PR 18 and PR 17). Merged origin/review-9 then origin/main.

## Facts
- Regenerate (S/review10/regen.sh): folk_tome build (+cleric), folk_items build, folk.py bake, compose every `figures/*.json`,
  folk_grip build, folk_demo art + build (new in PR 19).
- review-9 merge: only the 5 cleric strips conflicted (binary); regenerated, neither side's bytes (both changes in). main merge: clean.
- Live-tree caches after PR 19: `_inbs` (review-9) is keyed by the two key sub-frames + step and solved from `_key_pose(sub)` before any
  overlay; PR 19's figure `pose_keys`, `held` and `injury` are merged in `pose()` after it, so the in-between cache is neither bypassed
  nor stale. `_cuts` keys include the merged keys: every injury level / emote step is a new cut (cold), shared by the look.
- Battles don't turn the live tree on (`Unit.live_folk` false, `gambeson/folk/live_tree` unset): combos/flourishes there play baked.
- `Util/folk_*_samples.py` and `folk_demo_capture.gd` default to /mnt/project-files (the Duet's box); outputs not committed.

- Background shell jobs on this Mac run on efficiency cores: a 25 s perf run took 4-5 min when the harness backgrounded it. Perf numbers
  below are from foreground runs only.

## Calls
- [T1] SoulOps hold x PR 18: a part's `.tres` path (UvDoll.part_path) stands for its `.png` in the folk catalogue (FolkItems._rel), and
  UvFigure.part returns a loaded SpritePart as itself. The test's "greatsword" was never an item word (the claymore is the two-handed
  sword; the branch never ran on main, where FolkItems is absent): changed to "claymore".
- [T1] Bloody nose/mouth only ever rise until healed (the doc's "kept, only ever more"): maxi with what's showing.
- [T0] Light rings: ceil(x - 1e-4) in both shader and CPU so a pixel exactly on a ring's edge can't flip on float error; no pixel changes
  at the demo's integer/half-integer light positions.
- [T2][taste] Light pools tinting the grass green (PR note): left. The light only multiplies the ground, so a warm light on green grass
  reads green and a purple (arcane) light barely shows on grass; main's tiles (grass, foliage, leaves) do the same (S/review10/tint-ground.png).
  Suggestion for the Duet: add a small share of the light's own colour (additive, e.g. 15-25% of k) so the pool carries the light's hue.

## Findings
| # | sev | what | where | status |
|---|---|---|---|---|
| F1 | high | main x PR 18: every SoulOps `hold` crashed (UvFigure.part assigned a part's .tres as a texture; FolkItems.entry -> FolkGrip.side); suite killed at soulops_test | uv_figure.gd, folk_items.gd | fixed (b6137af3) |
| F2 | med | a lighter blunt blow after a heavy one lowered a bloody nose/mouth already showing | FolkFaces.blow_injury | fixed (a6e71c8e), test (mutation: 1 fail) |
| F3 | med (perf) | each new cut read the eye set's texture back for its height (a GPU read-back in game); on long busy runs the renderer handed back null: a script error per cut | folk_face.gd eyes, sprite_part.gd | fixed (5c647719) |
| F4 | low | folk_demo art re-encoded 6 unchanged PNGs every run | Util/folk_demo.py | fixed (folk.save_png) |
| F5 | low | light ring edge pixel could differ CPU vs GPU (ceil on an exact band edge) | folk_lit.gdshader, FolkLight._k | fixed (a6e71c8e) |
| F6 | low | known_tags.json stale after the merge; Tests/folk_demo_test.gd.uid uncommitted | | fixed |
| F7 | high (perf) | live tree, 20 units fighting with emotes and injuries: 19-21 ms/frame on M3 sustained (~80 ms target, ~12 fps): every emote step x injury level x frame is a new cut (8.4k cuts in 20 s; the per-look cache clears at 4096) | FolkTree.pose / _cuts | note (Perf) |
| F8 | med (perf) | baked units with winces/emotes: 5.7 ms/frame warm at 20 units (23 ms target) | FolkFx on baked frames | note |
| F9 | low (perf) | demo scene CPU 6.1 ms/frame warm for 12 trees (trees 2.35, lights 0.13, the rest emote fx re-posing) | FolkDemoDark | note |
| F10 | taste | light pools green (multiply only), purple light invisible on grass; same on main's tiles | folk_lit | note (T2 above) |
| F11 | low | paladin (alert) idle: the held-up holy symbol peeks 1-2 px from behind the head: reads as floating yellow specks (gone without the off hand) | u-paladin-ai, alert + held_up | note (S/review10/crop-k2.png) |
| F12 | taste | blood 1 is a bright 2 px red mark on the brow; on the red-haired barbarian blood merges with hair/beard. Nose/mouth read fine, not uncanny | faces | note (crop-injury.png) |
| F13 | low | combo window uses real time (Time.get_ticks_msec), not battle time: fast-forwarded battles combo more | Unit.animate | note |
| F14 | low | Util/folk_*_samples.py and folk_demo_capture.gd default to /mnt/project-files; capture needs ffmpeg (absent here) | Util | note |
| F15 | taste | death knight idle holds the greatsword level across its face; the glint/flourish smear shows as a flat grey slab in a frame | u-death-knight-ai | note (crop-dk.png) |

## Checks and tests
- Merges: review-9 survived (smite tweaks, save_png, smear snap, wet-boots test, in-between cache all present; cleric strips regenerated).
- Stability: full regenerate twice -> clean; FOLK_JITTER=+-1e-12 -> clean. New trig in faces (circlet) goes through UvFolk.rnd(cosq/sinq);
  combat/light have no trig feeding pixel rounding (light rings now margin-ceiled, F5).
- uv, rig, folk, parts, folk_grip, folk_tables, folk_cleric, folk_tome checks 0 errors; tile.py ok; skill.py ok (after F6);
  folk_qa gate 0 new (3025 errors baseline); --godot 0 RUNTIME_DIFF; selftest 34/34.
- Tests: full 19325 checks, 0 failed (1902 tests) (first run killed at soulops: F1); targeted `folk runtime bioforge tavern unit anim
  combat faces demo soul` 2439 checks, 0 failed (205 tests); `reverse folk` 1905 checks, 0 failed (145 tests); faces 71/71, soulops 57/57.

## Perf (M3, headless, foreground; S/review10/perf_driver.gd: N bellows units, distinct folk looks, Unit.animate cycling attack (crits,
## combos)/wait/hit/investigate; busy = a wince/emote every 2.5 s and a blunt blow every 4 s rising through blood/nose/mouth/dirt)
| case | first 3 s avg / p95 | last 4 s avg / p95 | x4 last |
|---|---|---|---|
| 20 live, not busy | 16.1 / 26.2 | 0.96 / 1.35 | 3.8 |
| 20 live, busy (after F3) | 18.7 / 30.5 | 21.2 / 43.8 | 85 |
| 20 live, busy, 4 looks | 12.5 / 24.0 | 9.2 / 17.1 | 37 |
| 20 baked, busy | 9.4 / 29.8 | 5.7 / 10.6 | 23 |
- Cut cost (FolkTreePose.cut): wanderer 1.4 ms, paladin 3.7 ms (its light tags +0.8, off hand +1.2); injuries don't add cost, only new keys.
- Demo scene: shader GPU 0.28 ms/frame lit vs 0.20 unlit (+0.08 ms, M3); demo CPU 11.5 ms/frame first loop, 6.1 warm.
- Ideas for the Duet (F7): draw injuries (dirt, blood) as an overlay layer keyed apart from the pose so a wound doesn't re-cut every
  pose; quantize emote steps to the frames they change; a per-frame cut budget with the last cut shown meanwhile; an LRU instead of
  clearing at 4096; FolkLight.specs per figure (0.14 ms recomputed every cut).

## Look (S/review10/)
- demo.gif (960x540, 24 fps, 8 s loop, the user's GIF), demo-still.png, crops crop-demo-*.png, crop-dk.png.
- sheet-combat.png (combos, crits for sword/dagger/greataxe/cast, float, knee 3 posture 3, energetic idle), sheet-faces.png (doze, sleep,
  sleep_back, intimidate, squint, exhausted, hit reels, injuries, tiara turns), sheet-knee.png, tint-ground.png.
- Combos read as a distinct follow-up; crit inserts read (dagger spin smear, sword point, axe held high, wizard raise with flash). Float:
  hover and hanging legs read at 4x. Knee 3 posture 3: bent and squat, no breaks. Tiara band follows turn. Sleep/doze: head drops, lids
  closed under the hair.
