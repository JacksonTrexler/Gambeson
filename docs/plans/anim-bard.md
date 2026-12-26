# anim-bard: folk style `bard`

Branch `anim-bard` off origin/anim-specialist. Overlay `Assets/rigs/folk.d/60-bard.json` only; no edits to folk.json, siblings' overlays or art.

## Hard facts
- Style id `bard`, title "bard" (the user's word, no ??), `like: specialist_general`, `amp: 1.0`, `roles: [bard]`.
- Stand = specialist_general's stand copied (a style needs its own `stand`; same numbers, so inherited anims land unscaled). Own poise REST under every frame of own anims: chest open (lean -1), strum hand low at the hip, blade arm cocked up and clear (`over`, `back: []`).
- Own anims: idle (sway on a beat: knees dip on frames 3 and 7, lean +-3, head tilts, strum hand ticks; k0 is a tall frame for LEGS_SHORT), walk (jaunty: parent's cycle with stride x1.15, strum hand swinging, blade arm bobbing, lean bounce), ready (showman's stance on the toes, hand out palm-up, blade raised, bounce), cast (conductor's sweep: breath, wind back, both arms up, down-beat lunge, hold; stages lift..settle as 50-magic's), triumph (flourish, hand across the belly, deep held bow, rise, arms wide ta-da).
- Signature: `strum` ("strum ??", loop: near hand strums at the hip, blade arm up as the fretting hand, toe tap, nod), `rallying_song` ("rallying song ??": breath, blade arm up, call on tiptoe, pumps, beckon), `dance_step` ("dance step ??", loop: hop-step, knee up, arms alternate).
- Figure `q-bard-ai` (messy face, curly auburn hair, blue sleeves (shirt sky), crimson/gilt tabard, slate trousers, brown tall boots, gloves, belt, dagger). All textures existing.
- Frames authored in python (scratchpad gen.py), then each frame nudged (lean, blade arm, near arm) by a fitter until no ISLAND/JOINT_GAP/OVERFLOW/HOLE/SPECK on 5 bodies for both q-bard and a-wanderer (sword).

## Calls
- [T1] Parent's stand kept; personality in REST (docs/plans/anim-specialist.md). amp 1.0 so inherited anims equal specialist_general's.
- [T2][taste] Dagger kept (light blade): held up and clear as the "fretting" hand; no instrument art. Strum is the near arm's forearm ticking at the hip.
- [T2][taste] Figure head: purple-hair, brown-hair, messy-hair, smooth, green-hair put 20-850 SPECK/HOLE on the sheet or hid the eyes (brown-face + blond curls); messy face + gen curly auburn hair is clean (27 errors, all inherited, = specialist figure k).
- [T2][taste] Hurt and the rest inherited; cast replaces the specialist's cast for this style only.
- [T1] `folk_qa_baseline.json` rewritten (`folk_qa.py baseline`): only new entries for the new style and figure; will conflict with siblings (regenerate).
- [T0] Names invented carry ?? on the shown title only: strum ??, rallying song ??, dance step ??.

## Done
- folk_qa: own animations 0 errors on all 5 bodies (q-bard and a-wanderer) bar LEGS_SHORT idle k0 on medium (steady has the same). q-bard figure medium: 27 errors, all inherited (staff_*/invoke_* HOLE, charged OFF_RAMP, flourish GLEAM_OFF) = specialist k figure's 27. a-wanderer all bodies: bard 239, specialist_general 248, steady 344. `check --gate` 0 new after `baseline`; `--godot` 0 RUNTIME_DIFF; folk.py/uv.py/rig.py check 0 errors.
- Sheets (5 bodies x own anims, 3x) and GIFs (strum, rallying_song, cast, dance_step) in `S/classes/bard/`; looked at every row. Fixed: hair/face choice (see calls); ready bounce drifted a foot on stout/large (bounce lean 4): bounce now repeats poised arms and moves only head; dance first half hid the face behind the raised near hand and looked turned away: arms re-posed; deep bow lean 26 -> 21; idle k0 knees bent (LEGS_SHORT): rotated loop to start tall; rallying_song 'call' head -1 gave an EYES_DOUBLE px: head 0; fitter widened to a-wanderer after JOINT_GAP on its torso.
