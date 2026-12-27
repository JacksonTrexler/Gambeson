# anim-merchant: the folk `merchant` animation style (2026-12-25)

Card: `folk-class-brief.md` (merchant). Branch `anim-merchant` off `origin/folk-stable-4`.

## Hard facts
- Overlay `Assets/rigs/folk.d/60-merchant.json` adds `styles.merchant` only; folk.json and other overlays untouched. `like: steady`, `amp: 1.1`, `roles: []`.
- Preview figure `Assets/uv/folk/figures/m-merchant-ai.json` (unarmed; tunic, tabard as apron, belt, brown-hair bearded head, bulbous nose, wide mouth). Strips `Assets/uv/folk/merchant-<body>-ai.*` x5.
- No Role yet. Who could use it: `Scenes/villager.tscn`, the Tavern builder's base unit (`Scripts/Tavern.gd`), and the Drone's future Merchant tree (follow-up.md ?119, queue.md L230). Nothing in Scenes/Units/Roles names a merchant/trader/vendor today.
- Stand: arms low with hands forward over the belly (`al [-8,26]`, `ar [12,50]`), lean 2 (paunch carried forward), `back ["ar"]` (house rule: far arm behind).

## Animations (own, 8 frames unless noted)
- idle (loop, 6 fps): hands talking, mouth open/smile/grin, a glance aside; feet fixed.
- walk (loop, 16 fps): steady's legs, lean 3-4, hands swinging in front of the apron, a hum (mouth open) and smile.
- ready (loop): hands up palms out, leaning away, flinching and gulping. Plus 2-frame walk_in/out, ready_in/out to match.
- hurt: arms flung, hands up over the face, a peek, a pat of the chest. attack: untrained haymaker, eyes shut, spun off balance. defeated: arms flung, hands to head, kneel, slump (untrained reading is baked into the poses; `modifiers.untrained` is not needed on top).
- triumph: arms thrown wide, a hop, then a pleased hand rub.
- Signature (titles ` ??`): `haggle` "haggling wave" (offer hand low, other hand waves the price away, head shakes), `weigh` "weighing coins" (loop: two palms as scales, eyes on them), `beckon` "come-here beckon" (curling hand), `bow` "grateful bow" (hand to chest, trailing arm, deep bow).
- Everything else (run, thrust, slam, cast, flourish, dodge, guard, debuffed, hand-drawn cuts, composed magic) comes from steady through `like`, scaled 1.1 from the merchant stand.

## Calls
- [T1] Class title "merchant" is the user's word: no `??`. Signature titles carry `??`; keys do not.
- [T0] `amp` 1.1 (expressive hands); stand lean 2.
- [T1] No weapon on the preview: a merchant is non-combatant; `w` values are written anyway so a small dagger still sits sensibly.
- [T2][taste] Eyes `wide` not used: its pale corners are off the skin ramp (OFF_RAMP error); alarm is carried by mouth (gasp/grimace) and arms.
- [T2][taste] Mouth states carry the chatter (open/smile/grin) since the face is the cheapest expressive layer.
- [T1] Rig limit found: on stout and large bodies the far arm (`ar`) detaches from the torso (JOINT_GAP/ISLAND, 1 px) for upper-arm angles roughly 50-135 deg, and the near arm (`al`) for negative angles when the torso leans back (lean <= -1). Steady hits the same in triumph on large. Merchant frames avoid those bands (triumph keeps lean 0, `ar` upper >= 140, `al` upper -100; hurt cower uses `ar [30,150]`). A body-parameter fix (`shoulder_*` in folk.json) would free these; left to the rig owner.
- [T2] `Util/folk_qa_baseline.json` regenerated (new figures: +12 lines). Sibling branches will conflict there: regenerate with `folk_qa.py baseline` after merging.

## Double-check
- folk_qa (a-wanderer x 5 bodies, sword armed, steady vs merchant): errors 344 vs 339, warnings 633 vs 721 (more ARM_LOST: both hands gesture in front). Unarmed `m-merchant` medium: 19 errors (all inherited: debuffed DRIFT, cast/flourish GLEAM_OFF without weapon, magic HOLE/OFF_RAMP, medium LEGS_SHORT), steady unarmed medium 39. Errors in merchant's own animations: none beyond steady's same-body ones (diff tool compared per body/anim/code).
- `check --gate` 0 new; `--godot` 0 RUNTIME_DIFF; folk/uv/rig check 0 errors.
- Sheets (scratch, not committed): `classes/merchant/g_*.png` 5 bodies at 3x, zoom strips at 5-8x. Fixed on the sheet: haggle wave hidden behind the head (moved to chest height, head shakes), weigh too subtle (amplitude x1.6), wide-eye OFF_RAMP, walk k3/k7 floating (air 0), idle head jerk (dropped `look e`), shoulder gaps above, walk small HOLE (lean 4 -> 3).
- Tests: full suite 17944 checks, 0 failed (1777 tests); targeted `folk rig bioforge unit tavern` 1132 checks, 0 failed. No test added (data only).
