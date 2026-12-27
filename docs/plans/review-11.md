# review-11: review-10 + main onto PR 19 (folk-demo); the dark demo lighter, animation jitter found and fixed

Branch `review-11` off origin/folk-demo @ 4b67fcdc (PR 19 with the Duet's f093489b). Merged origin/review-10 (0f73c8ff), then origin/main
(already in).

## Facts
- The user, 2026-12-27, on the dark demo (`Scenes/folk_demo_dark.tscn`, `Scripts/FolkDemoDark.gd`; the brief named FolkTreeDemo.gd, the
  light grid, not the dark one): "the still frames look pretty good"; "tone down darkness in demoscene slightly, unlit units should still
  be fairly visible, as if at night."; "animations are somewhat jittery / moving briefly in directions they probably aren't meant to?"
- Regenerate: S/review10/regen.sh (tome+cleric, items, bake, compose figures, grip build, demo art+build). A grips rule change takes two
  runs (compose runs before folk_grip build rewrites 60-weapons.json); the third is clean.
- The demo plays every unit through `FolkTree.play` (`FolkTreePose.table_timeline`); battle units through `follow` (keys exact, in-betweens
  at inbetween_fps from the sprite's frame progress). Both use `FolkTreePose.inbetween`.
- Most table animations run at ~16-24 key fps, so at 24 fps a frame is barely more than a key: 8 keys played as 9 frames.
- There is no CPU-vs-GPU light test in the tree; FolkLight.shade (CPU) mirrors the shader by hand and the tests use it.
- No battle fast-forward exists (no Engine.time_scale / speed setting): the combo window's real time (F13 of review-10) only matters to
  headless sims calling animate back to back; not a cause of the demo's jitter (it plays attack.combo by name). Left.

## Merge
- review-10 x folk-demo: conflicts folk_items.gd `_rel` and uv_figure.gd `part` (both sides fixed SoulOps hold): kept the Duet's. Five
  cleric strips (binary) regenerated. Kept from review-10: injury maxi, light-ring ceil, eye rows once, SpritePart.image fallback,
  folk_demo save_png (all merged clean). main: already contained.
- Suite after merge (separate worktree at a159aafa): 19325 checks, 1 failed: dress_test flooded load budget 75.2 ms vs 75 (a perf budget
  flake under two concurrent Godot runs; passes alone).

## Task A: darkness (knobs in Util/folk_demo.py LIGHT -> 78-demo.json `light`)
- `ambient` #303452 -> #383d5e (the map, slightly lighter); new `unit_ambient` #7a84b0 (units' lit parts outside every light: moonlit
  blue; FolkLight.unit_ambient(), the rig sets it on unit materials); new `tint` 10 (percent of each light's own colour added over the map
  it lights) and `unit_tint` 0 (on units: their own colours carry a light's hue already; at 22 they washed out).
- Shader `folk_lit`: uniform `tint`; `hue += colour * k * tint` for each positive light (k after rim/back/self share, as L); COLOR =
  c * clamp(L) + min(hue, most) * a. FolkLight.shade: the same, `tint` param (default light.unit_tint).
- Tests (folk_demo_test lighting): an unlit unit keeps >= 40 % of its colours' luminance (was 25 %); a violet pool on grey shifts blue over
  green with tint. Mutation: old ambient + tint 0 -> both fail.
- Stills: S/review11/dark-before.png, dark-after.png, crops dark-cmp-west.png (rogue, barbarian), dark-cmp-star.png.

## Task B: jitter (S/review11/jit.gd per animation, blip.gd in the scene)
Probe: 8 demo figures x 13 animations at 24 fps, joints from the cut per frame; flags a joint axis that isn't monotone between two keys.
2689 flags before (2159 reversals) -> 559 (11 reversals; the rest >2 px moves between keys the keys make). Scene probe (one 8 s loop, 12
units, a joint leaving and coming straight back within 1-2 frames): 1515 blips -> 408 (most left: the energetic idle's beats, the float's
bob and sway: keys).

Causes and fixes (folk_tree_pose.gd unless named):
1. Frames spread evenly in key time (table_timeline/timeline): an 8-key attack as 9 frames drew 7 in-betweens at odd t and only the first
   and last keys; the keys ("the still frames look pretty good") never showed. Fix: `slots(N, n, loop)`: key k on frame round(k n / span),
   frames between step evenly; n unchanged (timing kept); multiples of the key count unchanged.
2. In-between joints aimed at a pixel's middle fell short of it (bone length fixed) and landed a pixel back; with two identical keys every
   in-between sat 1 px off both (the death knight's idle rose 1 px between keys). Fix: keep the eased angle when it lands on the wanted
   pixel; else `_aim` searches whole degrees from the eased one for an angle that does; else the nearest miss, never past either key's
   pixel when it can help it.
3. Joint targets were relative to the joint above, each rounded: an early step of the elbow plus the hand's own put the hand a pixel past
   both keys. Fix: targets are absolute (rounded lerp of the joint's pixel in each key) minus the joint above.
4. The body's height came from the ground under the in-between's legs (their float reach): a fraction off either key, so its floor rose
   a pixel and fell back (pelvis/torso/head). Fix: `_settle` pins the body between the keys' heights (`body_y` while solving, kept as an
   offset `body_dy` from the ground after, so an emote's air or knee bend over the in-between still moves it: the first cut flickered the
   dozing villager a pixel a frame). `x` lerped to the sub-pixel (rounded first, the hips stepped back for a frame with the lean). uv_folk
   `bones` reads `body_y`/`body_dy` (only in-betweens set them; keys and the Python reference never do).
5. A key only b has (turn, tilt, the hair's bounce) was taken from b at once: the head turned and tilted for one in-between, then went
   back. Fix: held keys wait for b, as the rest of a's held keys do; `hunch` lerps.
6. Limbs lerped the long way round (168 to -68 degrees swept 236 through the other side). Fix: `_near` (shortest arc), and the solver's
   clamp uses it.
7. The head rode a's look/tilt offset on a body halfway to b: a pixel past both. Fix: the head's pixel lerps between the keys' (`_head_px`),
   by the `head` offset.
8. A far joint (ankle, hand) its target can't reach from where the middle joint sits: the foot lifted a pixel. Fix: the upper bone tries the
   nearest degrees that keep the middle joint on its pixel until the far one lands.
9. Two-handed keys: FolkGrip.solve's elbow "the lower way, back when as low (0.5 px)": a hand held close below the shoulder (the death
   knight's walk) flipped the elbow front/back key to key as the walk bobbed (keys too, not only in-betweens). Fix: grips.elbow_tie knob
   1.5 px (Util/folk_grip.py GRIPS and folk_grip.gd alike); 7 two-handed figures' strips regenerated (the claymore, bastard, halberd,
   maul, symbol, caster-halberd, cleric-bastard).
- Not causes: easing overshoot (lerps only); per-frame rounding hysteresis (fixed by the monotone targets); the in-between cache (keyed
  by both sub-frames and step; held/injury/fx merge after it: still right); combo window (see Facts).
- Left (8 spans the test allows, listed when it fails): arms the solver can't put on the wanted pixel within its +-25 degrees (lunge_step,
  invoke_raise elbows, rising_cut), and limbs whose keys turn them 90+ degrees (two-handed swings over the head: an arc turns back).

Test: folk_tree_test `test_inbetweens_never_turn_back`: 3 styles x 6 demo figures x every animation at 24 fps, chain joints and the
head per frame, each axis monotone key to key (skip a limb whose keys turn it 90+ degrees); 1215 spans, at most 8 turn back. Mutations:
_settle off -> 101 fail; (before all fixes: 180 of 1215 with only the slots fix).

## Calls
- [T1] The brief's FolkTreeDemo.gd is the light 6x2 grid; the user's words are about the dark demo (FolkDemoDark): changed that.
- [T0] ambient #383d5e, unit_ambient #7a84b0, tint 10, unit_tint 0, elbow_tie 1.5 px, solver search +-20 degrees, upper retry +-12.
- [T2][taste] Units lifted more than the map: "unlit units should still be fairly visible" while pools keep their contrast; the ground
  only a touch lighter ("slightly").
- [T2][taste] Tint on the map only: on units it washed the starmen and villager out; pools now read warm-yellow and the wizard's violet
  shows as a pale violet ring.
- [T1] Keys only b has wait for b (the doc's "held keys keep a's drawing until b"); `hunch` treated as a number.
- [T1] elbow_tie changes 7 composed figures' pixels: their elbows were flipping key to key (the brief: pixels unchanged where nothing was
  wrong).

- Cost: the solver searches (whole degrees, a bone reckoned as root + direction x length, the rig checking the pick once); an in-between
  that draws as key a returns a. Cold in-between 0.91 -> 1.56 ms (S/review11/bench.gd, 2974 in-betweens); cached per look (_inbs).

## Checks
- Tool checks: uv, rig, folk, parts, folk_grip, folk_tables, folk_cleric, folk_tome 0 errors; tile ok; skill ok.
- folk_qa: gate 0 new (3025 errors baseline); --godot 0 RUNTIME_DIFF; selftest 34/34.
- Regenerate twice: clean; FOLK_JITTER=+-1e-12 bake+compose: clean.
- Targeted `folk runtime combat faces demo tavern bioforge soul anim unit`: 2442 checks, 0 failed (206 tests).
- Full suite: 19328 checks, 0 failed (1903 tests); `reverse folk` 0 failed; launch log: no errors past the known resources line.
- Perf (S/review10/perf_driver.gd 20 1 20 20 0; this Mac loaded by Steam and Spotlight, so base run beside it): last 4 s 6.90 ms
  (base 6.91), p95 8.93 (8.78); first 3 s 19.5 (base 14.2: more in-between work cold, 1382 cuts vs 1242). review-10's 0.96 not
  reproducible under this load.

## Look (S/review11/)
- dark-before.png / dark-after.png (frame 62, 3x), dark-cmp.png, dark-cmp-west.png (rogue, barbarian lifted), dark-cmp-star.png.
- jitter-before.gif / jitter-after.gif (death knight walk+attack, barbarian walk+attack, rogue attack+combo, paladin walk+cast; 6x).
  Strips strip-dk-4x.png (the death knight's greatsword flipped front/back in the walk; steady after), strip-attack-3x.png (the axe's
  overhead key now drawn).
- demo.gif (960x540, 24 fps, 8 s loop).

## For the Duet
- docs/folk/demo.md "The shading" wants the new knobs (unit_ambient, tint, unit_tint) and the hue term; docs/folk/tree.md the in-between
  rules (slots, absolute targets, body pin as body_dy, b-only keys wait, shortest arc, head path); weapons.md grips.elbow_tie.
- The 8 spans the test allows (arms the solver can't reach within +-25 degrees: lunge_step, invoke_raise elbows, rising_cut, nimble
  defeated's foot): keys or a wider clamp.
- The energetic idle and the float still blip by their keys (fighter 137, starmen bob): by design or smoother keys.
- Battle units' lit materials (demo only) and the combo window's real time (no fast-forward exists yet) unchanged.
