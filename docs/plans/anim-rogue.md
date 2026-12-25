# anim-rogue: folk style `rogue`

Branch `anim-rogue` off origin/anim-specialist. Overlay `Assets/rigs/folk.d/60-rogue.json` only; no edits to folk.json, siblings' overlays or art. Reads Roles/rogue.tres (Blade: backstab, jam, chaser, sally; Shadow: hide, meander, clever disguise; Traps: snare; Trickster trees; sting/venomous sting) and `docs/plans/anim-specialist.md`.

## Hard facts
- Style id `rogue`, title "rogue" (the user's word, no ??), `like: specialist_general`, `amp: 1.0`, `stand` = the parent's stand copied exactly (inherited anims come out identical to the parent's, so its fitted explicit frames carry over), `roles: [rogue]` (specialist_general also lists rogue: the wiring branch picks the more specific).
- Own poise `REST` laid under every frame of own animations: low, weight forward (lean 8), knees bent (ll -20/-26, lr 22/-6), blade low behind the hip, free hand loose, head down a pixel, `over: true` (near-hand weapon visible).
- Own animations: idle (sly sway, glance over the shoulder, blade tipped in the hand, smirk), walk (sneak: nimble's legs at 0.8 stride, knees 12-14 deeper, arms in), ready (deep crouch, blade low and out, free hand beckons), hurt (rolls with the blow, hop back, lands low scowling), triumph (dagger toss and twirl, caught behind the back, low bow), attack (rising cut from the crouch, step through, slip back), thrust (low hip stab, a hold), dodge (slip back, duck, tuck-hop, land low).
- Signature: `backstab` ("backstab lunge ??": creep, gather, rear up, pounce, plunge down, twist, pull, slink), `shadow_duck` ("shadow duck ??": the hide skill: drop, curl, hold still, peek, rise), `twirl_taunt` ("twirl taunt ??": flick, toss, spin x2, catch, beckon x3).
- Figure `p-rogue-ai` (hood up over a knee-length short-sleeved garb robe, moss shirt, slate trousers, black low boots, leather gloves, belt, dagger-nne); existing textures only, `garb.robe` hood up so the hood covers hair (fewer SPECK/HOLE than the green-cap figure).

## Calls
- [T1] Parent stand kept, own poise in REST (anim-specialist's finding: a new stand shifts inherited arms).
- [T1] `amp: 1.0`: inherited anims equal the parent's frames exactly (nothing re-fitted; its amp 0.6 already limits large/stout).
- [T2][taste] Hooded garb figure rather than the green-cap: reads as a cloaked sneak; the robe hem hides leg detail in walk (a trade for the silhouette).
- [T2][taste] Triumph twirl uses `w` past 360 (500+) for a full spin; the weapon angle wraps.
- [T1] `modifiers.stealthy` (hangs low: adds ll/lr/lean) not used by the style: it is a runtime modifier for hidden units and would stack on an already low poise.
- [T0] Names invented carry ?? on the shown title only: backstab lunge ??, shadow duck ??, twirl taunt ??. Anim keys `backstab` (also the skill id), `shadow_duck`, `twirl_taunt`.
- [T2][taste] Idle glance cascades over 3 frames (look w, then tilt, then back) like the parent: one-frame -3 px head swings gave 10 JERK_HEAD. Ready's free hand held at chest height: raised higher it covered the face.
- [T1] Thrust strike/impact/hold: lean 6, x -2, ar upper 74: any more reach detached the large body's arm (ISLAND) or overflowed with the wanderer's sword. Hair jostles removed from thrust impact/hold (HOLE on the wanderer's head).

## Done
- Generator and fitter in the session scratchpad (gen_rogue.py, fit_rogue.py), not the repo: frames authored in python, each nudged (lean, arm, x) until no ISLAND/JOINT_GAP/OVERFLOW/HOLE/SPECK on 5 bodies for BOTH the p figure (dagger, hood) and a-wanderer (sword). My own 11 animations: 0 errors on both (one LEGS_SHORT idle k0 medium on the wanderer, same as steady).
- folk_qa errors (5 bodies, steady / specialist_general / rogue): p-rogue figure 131 / 110 / 110; a-wanderer 292 / 248 / 182. All the rogue's remainder is inherited from the parent (casts, flourish, run, slam, guard). `check --gate` 0 new after `baseline`; `--godot` 0 RUNTIME_DIFF; folk.py / rig.py / uv.py check 0 errors.
- Warnings on own anims (p figure): ARM_LOST ready/shadow_duck (arm behind the torso, as the parent's ready), HEAD_SLIDE in the crouch anims (idle k0 is itself a crouch, the head sits lower in action frames), FUSED idle (the garb robe hem hides the leg gap), NO_CROSS walk (the robe hides the shins; the parent has the same), LAYER_POP hurt (same as parent), 1 STIFF on ready tall.
- Sheets: `S/classes/rogue/sheet.png` (11 anims x 5 bodies, 3x) and per body `sheet-<body>.png`; GIFs `backstab.gif`, `twirl_taunt.gif` (+ strips) at 4x. Looked at every body. Fixed: ready hand over the face, backstab dagger hidden behind the head on the pounce (raised the angle), shadow_duck eyes "wide" OFF_RAMP, thrust overflow/island on large, idle head jerk.
