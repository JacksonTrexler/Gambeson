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

## Tests
- targeted `folk rig bioforge unit tavern`: a0df67e5 1064 checks, 22 failed (stale strips: 13 skin + 9 dressed `*_matches_python`); merged 1093 checks, 0 failed (after rebake). (A first merged run beside the a0df run showed 2 forge_editor failures: both runs shared user://; alone 40/0.)
- full suite: merged 17908 checks, 0 failed (1775 tests); a0df67e5 17876 checks, 23 failed (22 stale strips + tooling_test.test_checks = uv.py check on them).

## Top visible problems on the new components (S/folk-qa-sheet-2.png; clean renders S/qa2/{gw1,hw1,ds,er}.png)
1. staff_attack_charged k2-9 (every figure; e-robe, d-species, orc-brute): the energy trail is drawn as white/lavender streaks across the robe and legs, reading as scratches.
2. g-wizard-gray hurt k0-1: head, beard and hat jump ~3 px left off the torso (the near sleeve goes with them).
3. g-wizard-gray defeated k3-7: the hat stays full height on a sitting body, and the beard covers the face (the eyes are gone).
4. h-wizard-fire: every cast is arcane purple; the figure has no `element`, so a fire wizard casts violet.
5. invoke_coalesce k4-5 (h-wizard-fire, a-wanderer): the orb is drawn over the hat brim and face, and the hand is hidden in the hat.
6. staff_imbue_self_charged k9-11: the ground ring is drawn below the feet row (cut off and BELOW_GROUND); staff shafts are 2 px below the ground in idle too.
7. staff_raise/attack_charged k8-10: the orb or sparkle floats 1-2 px above the staff tip and clips the cell top (CLIP).
8. staff_raise/attack_charged on large and stout (orc-brute, a-wanderer+orc, d-species): the raised arm and staff come off the shoulder (ISLAND plus JOINT_GAP t-U 1 px).
9. d-species beard face (dwarf-beard-face/hair): it reads as a pale skull mask; in hurt k0-1 the beard/hair layer slides off the face.
10. invoke_raise_held (sword or axe users): the orb sits at hip height while the weapon stays raised in the other hand; the near forearm is hidden (ARM_LOST).
11. Also: h-wizard-fire's red hat, robe and beard merge (the face is a dark smudge); the wizard's staff floats beside the open hand in idle.
