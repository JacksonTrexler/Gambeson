# review-9: review-8 onto PR 17 (folk-tome) + PR 18 (folk-runtime); stability, perf of the live tree, look

Branch `review-9` off origin/folk-runtime @ 998d351a (PR 18, contains PR 17). origin/main already an ancestor (merge: up to date).

## Facts
- Regenerate: `folk_tome.py build` (also folk_cleric build), `folk_items.py build`, `folk.py bake`, `folk.py compose` every `figures/*.json`, `folk_grip.py build`. `Assets/uv/folk/runtime/*.json` are live-tree-only looks (Tavern.RUNTIME): no strip committed; composing them writes untracked PNGs, so they're not composed.
- A composed cast takes a tweak if it lists the tweak or one the tweak is "for": plant/half are "for" onehand, so review-8's `"tweaks": T2` on smite pulled two-handers into plant (planted, the light on the ground); the tome tweak isn't, so a tome reader played the bare-fist frames (mace hidden behind the head, light on the face).
- An animation's `tweak_keys.<t>` overrides the tweak's swap/set/ops for it (folk_compose.tweaked).

## Calls
- [T1] Smite is a weapon swing: two-handers (plant, half) swing it with the onehand tweak's keys (read from 50-magic.json, not copied); a tome reader keeps the tome at the chest (tome set) and takes the weapon frames (tw.tome = SMITE_TW). A bare-handed tome reader would raise its hand behind the head (the review-8 F3 look) — no such figure exists (s-tome-caster is caster_general, no smite).
- [T1] C(): a frame's tw.tome never writes al (the tome tweak holds the near hand).
- [T1] Baseline rewritten for cleric figure keys only (j-cleric-*, r-cleric-field, s-cleric-bastard, s-tome-cleric): the new findings are 1 px fx SPECKs of the smite light, the class the mace smite already has.
- [T2] Field cleric attack `swing` at tall/large: the mace head leaves the cell top (pre-existing on main). Tried ar [110..120] w 45..50: tall fixed but stout then gets a JOINT_GAP + weapon ISLAND; left as is (note).

## Findings
| # | sev | what | where | status |
|---|---|---|---|---|
| F1 | high | review-8 x PR 17: smite with a two-hander (battle hammer, bastard sword) plays planted, its light on the ground row | 65-cleric-casts smite tweaks | fixed (b82893f5) |
| F2 | high | review-8 x PR 17: smite with mace + tome: bare-fist frames, the mace hidden behind the head, flash over the face | same | fixed (b82893f5), test `folk_tome_test.test_smite_swings_the_weapon` (mutation: plant keys off -> 2 fail) |
| F3 | med | folk_grip/folk_items/folk_tome `art` re-encoded 16 unchanged PNGs every run (git churn) | Util | fixed (7c501c80): folk.save_png |
| F4 | low | fast_motion smear rounded raw trig (floor(v+0.5)) | folk_runtime.smear | fixed (7c501c80): UvFolk.snap first |
| F5 | med | field cleric attack swing: mace head off the cell top at tall/large (pre-existing) | 60-cleric attack swing | note (T2 above) |
| F6 | low | battle hammer attack (heavy set's own) head cut at the cell bottom at strike, large/tall (pre-existing) | weapon set anim | note |
| F7 | low | charged smite: the grown orb grazes the face (all weapons; review-8 F4) | smite charged | note |
| F8 | low | bastard smite release: the light at the sword tip touches the cell's right edge (inside the 8 px pad in game) | smite release | note |
| F9 | med | folk_materials_test.test_unit_wounds_and_wet_boots read the sprite's frames (a blank timing track on the live tree): failed alone and in `reverse folk`, passed forward only on state an earlier test left (PR 18) | Tests | fixed (test reads the tree's render) |
| F10 | high (perf) | live tree re-solved every in-between of every unit each time: 4 ms/frame at 20 units warm on M3 (16 ms target) | folk_tree.sync_host | fixed (f20fb325), see Perf |
| F11 | med (perf) | live tree cold cost: ~2.3 ms per new cut; first seconds of a fight of distinct looks ~20 ms/frame on M3 | FolkTreePose.cut | note for the Duet (Perf) |
| F12 | low | live in-betweens: smite peak->release passes the weapon upright with its flash at the cell top; field attack raise->swing in-between puts the mace head off the cell top at medium; smite ease in-between shows the burst at the horizontal tip | in-betweens of style tables | note |
| F13 | taste | acceptance orc attack: the sword reads mostly as smear and ghosts behind its big hair; invoke_raise flash over the tiara (stock raise, as every caster) | u-orc-tiara-ai | note |
| F14 | low | skill.py check: known_tags.json stale (pre-existing, review-8 F10) | | not this PR |

## Checks and tests
- start (998d351a, PRs' report): full 1 failed (ideas_test timing, fixed on main and already in the base).
- final: targeted `folk rig bioforge unit tavern cleric tome runtime wire` 1992 checks, 0 failed (174 tests); full 18742 checks, 0 failed
  (1837 tests); `reverse folk` 1615 checks, 1 failed before F9, 0 failed after; gate 0 new (3070 errors); --godot 0 RUNTIME_DIFF;
  selftest 34/34; uv, rig, folk, parts, folk_grip, folk_cleric, folk_tome checks 0 errors; skill.py 1 known (F14).
- Stability: second full regenerate clean; FOLK_JITTER=+-1e-12 bake+compose clean; art writers clean (16 churned before).
- Live tree toggles in tests (folk_test, folk_wire_test) restore the setting with null (no early returns): no leak there.

## Perf (live tree vs baked)
Driver: S/review9/perf_driver.gd (copy into Tests/, `godot --headless --path . --fixed-fps 60 -s Tests/_perf_driver.gd -- N live secs [looks]`):
N bellows units, folk figures (distinct looks unless `looks`), cycling walk/attack/idle/cast/hurt every 0.75 s staggered; whole-frame
CPU ms (headless, so no GPU). "warm" = last 4 s of 30 s; "cold" = first 3 s.

| case | cold avg / p95 | warm avg / p95 | x4 warm (target) |
|---|---|---|---|
| 20 baked | 5.5 / 22 | 0.01 / 0.05 | 0.04 |
| 20 live, before | 20 / 32 | 3.98 / 6.25 | 15.9 |
| 20 live, after | 20 / 34 | 1.02 / 1.54 | 4.1 |
| 40 baked | 8.7 / 22 | 0.03 / 0.06 | 0.1 |
| 40 live, before | 36 / 52 | 8.00 / 11.0 | 32 |
| 40 live, after | 34 / 51 | 2.30 / 3.12 | 9.2 |
| 20 live, 4 looks (after) | 7.7 / 16 | 1.05 / 1.50 | 4.2 |
| 20 baked, 4 looks | 1.4 / 17 | 0.02 / 0.05 | 0.08 |

- Hot spot (warm): `FolkTreePose.inbetween` re-solved every in-between of every unit (0.56 ms each: ~10 `UvFolk.bones` calls) -> cached per look
  (`FolkTree._inbs`, shared like `_cuts`, keyed by the two key sub-frames + step); a drawing already on show isn't laid out again
  (`_show` skipped when the cut is the same object). Pixels unchanged (wire/runtime parity tests pass).
- Left (cold, for the Duet): each new pose cut costs ~2.3 ms on M3 (~9 ms target): materials 0.66 (FolkTreePose._materials composites the
  whole cell and runs FolkMaterials.apply per cut), skin 0.5, shading 0.44, head 0.21, bones/hair/weapon 0.19, offhand 0.16, textures 0.1.
  A fight of 20 distinct looks warms ~1500 cuts over its first ~10 s: 20 ms/frame on M3 (80 ms target, ~12 fps) for the first seconds;
  every look change (a wound, a soaking, new gear) is a new look with a cold cache. Ideas: prewarm a look's idle/walk cuts off-frame
  (a budget of N cuts per frame, falling back to the baked frame meanwhile), skip `_materials` when no material tag changes a pixel of
  the pose's owners, reuse a cut for a pose that differs only in keys the cut ignores.

Crops: S/review9/ (a-* after, b-* base 998d351a, r8-* review-8).
