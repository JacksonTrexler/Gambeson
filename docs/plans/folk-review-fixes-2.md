# folk-review-fixes-2: our three review branches carried onto bioforge-2 a0df67e5 (the Folk component system)

## Facts
- Base a0df67e5 (bioforge-2 tip, +103k lines since 6f5e786a). Merged in order: origin/folk-review-fixes, origin/folk-qa-2, origin/folk-swing-idiom.
- Conflicts: uv_folk.gd frame() (theirs: robe skirt_len/skirt_w/skirt_tex keys; ours: skinned() cache): kept both, skinned() over the new pose. Strips/figure PNGs (Assets/uv/folk/*, 38 files): took ours, then `folk.py bake` + `folk.py compose figures/*.json`.
- No fix dropped: none of ours was redone on the new tip; none of the code it fixed is gone.
- Bug from folk-qa-2 found: `Assets/rigs/folk_qa_baseline.json` sat in the rigs folder, so `rig.py`/`uv.py check` read it as a rig (KeyError 'texture') and UvRig lists it. Moved to `Util/folk_qa_baseline.json`.
- uv.py check: a0df67e5 13 errors (stale strips) -> merged 0.
- Perf probe (S/ff-probe/perf.gd, 20 dolls): live_texture 57.8 -> 4.4 ms, held pose 60.3 -> 4.2 ms, wet 2988 -> 1448 ms. New tip: wound (cold) ~1.43 s on both (was ~200 ms at 6f5e786a): the component system made a doll's compose ~7x dearer; the skin() cache doesn't touch it.

## Calls
- [T1] folk_qa checks what the game shows: `render()` arms the animations (`armed()`, a port of UvFolk.armed: FolkCompose.tweaked + weapon-set arms). folk.compose (bake) stays unarmed; changing it is the Duet's (handoff weapon-set port).
- [T1] A cast's energy is recorded (wrap of folk_compose.energy): stamp pixels (element tones) are fx (labels "fx", float free if on empty ground); lit pixels join fr.fx (OFF_RAMP skip) and leave COLOURS; ARM_LOST and head_offset count what the stamp covers. COLOURS also skips other "fx" (drip) pixels now.
- [T1] Remaining new-anim findings (ARM_LOST in coalesce, staff CLIP/BELOW_GROUND, raise ISLAND/JOINT_GAP on large/stout) read as art, not heuristic.

## QA counts (folk_qa check, default set)
- old (origin/folk-qa-2): 1226 errors, 2298 warnings.
- new tip raw: 10898 / 7876 (OFF_RAMP 7124, COLOURS 1486, SPECK 1579 almost all on the 26 new cast animations).
- after the tool fixes: 2164 / 5481. Old animations alone are close to old (EYES_DOUBLE 194 -> 9, BLACK 405 -> 154: face pieces fixed them).
- --godot: RUNTIME_DIFF 1389 -> 480: casts on heavy/nimble styles (invoke_blast/raise/coalesce, 8 figures) differ Python vs Godot even armed: a real drift for the Duet.
- baseline rewritten; `check --gate` exits 0.

## Done / next
- see report; full suite and sheet review below.
