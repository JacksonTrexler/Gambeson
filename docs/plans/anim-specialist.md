# anim-specialist: folk style `specialist_general`

Branch `anim-specialist` off origin/folk-stable-4. Overlay `Assets/rigs/folk.d/60-specialist_general.json` only; no edits to folk.json, siblings' overlays or art.

## Hard facts
- Style id `specialist_general`, title "specialist general" (the user's words, no ??), `like: nimble`, `amp: 0.6`, `roles: [rogue, ranger, bard, jester]` (Roles/*.tres ids that are skill classes).
- Stand = nimble's stand (inherited anims keep their arm/leg offsets); the style's own poise (`REST`: low knees, dagger up and close, free hand near the belt, `over: true`) is laid under every frame of its own animations.
- Own animations: idle (watchful scan), walk (quiet, small stride, weapon arm held in), ready (low alert crouch, both hands forward), hurt (flinch, skid, back into a crouch), triumph (blade flip and catch, salute), attack (quick slash), thrust (hip-tight jab); signature: `survey` ("survey ??": rise on toes, check behind, spot, point with the blade), `tinker` ("tinker ??": hunched over the hands, fiddling, a glance up, loops), `spring_crouch` ("spring crouch ??": coil, tremble, spring, land).
- Figure `k-specialist-general-ai` (green-cap head, vneck, trousers, tall boots, leather gloves, baldric, belt, dagger). All textures existing.
- Weapon sets: bow (left hand, only `attack` is the set's own) and dagger/standard (right hand) both checked on all 5 bodies. `over: true` keeps a bow held in the near hand visible in front of the torso (behind it, it vanished on half the idle frames).
- Generator and fitter live in the session scratchpad (gen_sg.py, fit.py), not the repo: frames were authored in python, then each frame was nudged (lean, sword arm, near arm, x) until it had no ISLAND/JOINT_GAP/OVERFLOW/HOLE/SPECK on any of the 5 bodies, with the dagger and with the bow, in its real animation slot. Inherited anims (cast, slam, flourish...) that broke were written out as explicit frames the same way.

## Calls
- [T1] `like: nimble` over steady: nimble's stand is the nearest (light, forward-weighted); amp 0.6 (nimble is 1.25 over steady, so the inherited anims land at 0.75 x steady: economical). Higher amps (0.7-1.0) added ISLAND/JOINT_GAP in guard/cast/slam/run.
- [T1] Stand kept nimble's, personality in REST: with my own stand the inherited anims' arms shifted by 14/40 degrees and 150 errors appeared (ISLAND in staff_* casts).
- [T2][taste] Free hand hangs at rest in idle k0 (LEGS_SHORT on small passes only with the arm down), lifts to the belt through the loop.
- [T2][taste] Survey points with the blade arm (the near arm cannot reach out in front of this 3/4 body: hand-to-brow hid behind the head).
- [T2][taste] Preview figure hair: spiky and straight hair put 90 SPECK / eyes under a fringe on the sheet; green-cap is clean.
- [T1] `folk_qa_baseline.json` rewritten (`folk_qa.py baseline`): only new entries for the new style and figure; merging with siblings needs it regenerated.
- [T0] Names invented carry ?? on the shown title only: survey ??, tinker ??, spring crouch ??.

## Done
- folk_qa (k figure x 5 bodies, steady vs mine): errors 190 vs 137 (dagger), 192 vs 145 (bow); a-wanderer all bodies: steady 344, nimble 275, mine 248. `check --gate` 0 new after `baseline`; `--godot` 0 RUNTIME_DIFF; folk.py/uv.py/rig.py check 0 errors.
- Sheets (5 bodies x all anims, 4x; bow and dagger) and GIFs in `S/classes/specialist_general/`; looked at every row; fixed: attack/thrust arms detaching on large/stout (fitter), hurt jolt hair speck, survey wide eyes off ramp, idle head jerk >1 px, bow hidden behind torso (`over`), hair covering eyes on the figure.
- Tests: starting 17936 checks, final 17943 checks, 0 failed (1777 tests). No test added (data only).
- Known left: inherited walk_out/run_out/dodge SPECK (hair jostle, steady has the same), flourish GLEAM_OFF (same as steady).
