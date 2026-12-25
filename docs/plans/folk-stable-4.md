# folk-stable-4: a machine-independent folk bake

Branch `folk-stable-4` off origin/bioforge-2 @ 2a2eb575; goes to the Duet (not main).

## Hard facts
- F1 The bake differed per machine: 2a2eb575 (Linux rebake) vs this Mac: `folk.py check` 13 errors, local bake changed 20 files, `folk_test.test_skin_matches_python` failed on heavy-* / nimble-*.
- F2 Python and Godot agree with each other on one machine; the only libm calls on the pose/skin path are sin, cos (Python `folk.py` d/bones/tilt_offset/hand offset, `folk_materials.py` tilt; GDScript `uv_folk.gd` dv/bones/_tilt_offset/weapon off, `folk_materials.gd` tilt) and atan2 (`folk_tree_pose.gd` in-betweens, Godot only). sqrt, +, -, *, / are correctly rounded IEEE 754: identical on every machine.
- F3 Float->int / compare sites on the skin path (Util/folk.py bones+skin; uv_folk.gd and folk_tree_pose.gd skin_bone mirror them): hand anchor floor; bone box floor/ceil x and y; texel floor u/v (y axis), k and v (foot axis), skirt floor; centre-line floor; foot keep ceil; rnd (floor(x+0.5)) on foot/neck anchors, grip turn, tilt offset; compares `abs(off) <= lim`, `abs(off) <= w/2`, `tt < -cap or tt > 1 + cap`.
- F4 Instrumented bake (all 15 strips, before the fix), inputs within 1e-6 of an integer but not on it ("near") per site: bone box y ceil 2815, y floor 1875; centre line floor 15398; steep cap compare 63; flat width compare 114; flat cap compare 1; texel u/v floor 1; others 0 (hand floor, x box, foot k/v, steep width compare, foot keep). Exact hits are common too (texel floor 85101, centre line 55439, width compare 28302).
- F5 Perturbation before the fix: every trig result +1e-12 changed all 15 strips; -1e-12 changed all 15 too (bug reproduced: any last-bit libm difference can move pixels).
- F6 After the fix: +1e-12 and -1e-12 give byte-identical strips and anchors (sha over all 15 strips equal). Trig values on the path sit at least 2.6e-4 grid units (2.6e-10) from a snap boundary: far above ulp noise (1e-16) and the 1e-12 jitter.

## Calls
- [T1] Snap at the libm source, not at each floor site: `snap(x) = floor((x + JITTER) * 1e6 + 0.5) / 1e6` on every sin/cos (and atan2 in the tree pose) result, one helper per runtime (`folk.snap/sin/cos`, `UvFolk.snap/sinq/cosq`). Since everything after trig is IEEE-exact (F2), snapped trig makes every downstream floor, ceil, rnd and compare identical on every machine, with 6 call sites instead of ~20 floors plus the compares (which the brief's float->int list would have missed). Each site's own rounding rule is untouched (all floor / floor(x+0.5); no Python round() on this path).
- [T1] sqrt is not jittered or snapped: correctly rounded by IEEE 754, so it cannot differ by machine.
- [T2][taste] The snapped bake differs from this Mac's old bake: 13232 pixels over 5700 frames (~2.3 per frame) and 1581 frames' anchors. Values that are mathematically on a pixel edge (sin 30 = 0.5) now land on it exactly instead of an ulp either side, so matching the Mac's old side isn't free. Accepted; folk_qa gate judges the result.

## As built
(below)
