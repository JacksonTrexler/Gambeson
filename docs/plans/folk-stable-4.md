# folk-stable-4: a machine-independent folk bake

Branch `folk-stable-4` off origin/bioforge-2 @ 2a2eb575; goes to the Duet (not main).

## Hard facts
- F1 The bake differed per machine: 2a2eb575 (Linux rebake) vs this Mac: `folk.py check` 13 errors, local bake changed 20 files, `folk_test.test_skin_matches_python` failed on heavy-* / nimble-*.
- F2 Python and Godot agree with each other on one machine; the only libm calls on the pose/skin path are sin, cos (Python `folk.py` d/bones/tilt_offset/hand offset, `folk_materials.py` tilt; GDScript `uv_folk.gd` dv/bones/_tilt_offset/weapon off, `folk_materials.gd` tilt) and atan2 (`folk_tree_pose.gd` in-betweens, Godot only). sqrt, +, -, *, / are correctly rounded IEEE 754: identical on every machine.
- F3 Float->int / compare sites on the skin path (Util/folk.py bones+skin; uv_folk.gd and folk_tree_pose.gd skin_bone mirror them): hand anchor floor; bone box floor/ceil x and y; texel floor u/v (y axis), k and v (foot axis), skirt floor; centre-line floor; foot keep ceil; rnd (floor(x+0.5)) on foot/neck anchors, grip turn, tilt offset; compares `abs(off) <= lim`, `abs(off) <= w/2`, `tt < -cap or tt > 1 + cap`.
- F4 Instrumented bake (all 15 strips, before the fix), inputs within 1e-6 of an integer but not on it ("near") per site: bone box y ceil 2815, y floor 1875; centre line floor 15398; steep cap compare 63; flat width compare 114; flat cap compare 1; texel u/v floor 1; others 0 (hand floor, x box, foot k/v, steep width compare, foot keep). Exact hits are common too (texel floor 85101, centre line 55439, width compare 28302).
- F5 Perturbation before the fix: every trig result +1e-12 changed all 15 strips; -1e-12 changed all 15 too (bug reproduced: any last-bit libm difference can move pixels).
- F6 After the fix (final, toward-zero snap): full `FOLK_JITTER=+-1e-12 folk.py bake` + `compose` of every figure leaves git clean; +1e-12 and -1e-12 give byte-identical strips and anchors (sha over all 15 strips equal). Trig values on the path sit at least 2.6e-4 grid units (2.6e-10) from a snap boundary: far above ulp noise (1e-16) and the 1e-12 jitter.

## Calls
- [T1] Snap at the libm source, not at each floor site: `snap(x) = floor((x + JITTER) * 1e6 + 0.5) / 1e6` on every sin/cos (and atan2 in the tree pose) result, one helper per runtime (`folk.snap/sin/cos`, `UvFolk.snap/sinq/cosq`). Since everything after trig is IEEE-exact (F2), snapped trig makes every downstream floor, ceil, rnd and compare identical on every machine, with 6 call sites instead of ~20 floors plus the compares (which the brief's float->int list would have missed). Each site's own rounding rule is untouched (all floor / floor(x+0.5); no Python round() on this path).
- [T1] sqrt is not jittered or snapped: correctly rounded by IEEE 754, so it cannot differ by machine.
- [T2][taste] Which side of an edge: a plain snap (exact 0.5 lands on the edge) differed from this Mac's old bake by 13232 px / 1581 anchor frames and broke 9 a-wanderer nimble stout staff_imbue frames (t-u JOINT_GAP + ISLAND; folk_qa 2175 errors vs 2161 unsnapped). Tried biases: +1e-9 flat 2163, -1e-9 flat 2182, 1e-9 away from zero 2164, **1e-9 toward zero 2127** (5 new 1-px HOLEs, 39 old errors gone). Took toward zero (`INSIDE`): zero stays zero; an exact 0.5 or 1 lands just inside. Matching the Mac bit for bit isn't free (its ulp noise has no consistent side).
- [T1] folk_qa baseline rewritten (`folk_qa.py baseline`, 2127 errors / 5558 warnings): only rounding moved (no rig numbers, art or rules touched).
- [T1] folk_magic_test PY digests updated from `folk_compose.py sig` (Godot's numbers equal Python's).
- [T1] `folk.py check` warnings 25 -> 33 (body touches the cell edge, heavy-large etc.): warnings, rounding only.

## As built
- `Util/folk.py`: SNAP, INSIDE, JITTER (env FOLK_JITTER), snap/sin/cos; d, bones up/rt, tilt_offset, hand offset use them; `check` bakes heavy+nimble medium at +-1e-12 and errors if anything moves. `Util/folk_materials.py` tilt cos -> folk.cos.
- `addons/paperdoll/uv_folk.gd`: SNAP, INSIDE, static var jitter (env FOLK_JITTER), snap/sinq/cosq at dv, bones, _tilt_offset, weapon off. `folk_materials.gd` tilt -> UvFolk.cosq. `folk_tree_pose.gd` atan2 -> UvFolk.snap.
- Tests: `folk_test.test_skin_ignores_trig_noise` (heavy+nimble medium every frame, +-1e-12; mutation: snap -> x + jitter gives 1343 moved). Python check mutation: 4 jitter errors. folk_magic_test digests.
- Rebaked 15 strips, 10 figures, docs/sprite-ref/folk.png; folk_qa baseline.
- Suite start: 17935 checks, 20 failed (19 folk parity from the Linux strips + tooling_test parts.py warn, gone after a fresh import). End: 17936 checks, 0 failed (1777 tests).
