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
