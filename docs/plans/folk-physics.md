# folk-physics: loose parts answering motion

The user, verbatim: "tonight: refinement and physics tweaks on component responses to physics / motion as needed".
*Reading (host): refine how hair, curls, cloth/hem, held items respond to the unit's motion so it reads weighty and natural at pixel
scale: follow-through after stops, jumps, flips, rolls, guard impacts, hurt; no jitter, popping, clipping or detached pixels.*

Branch `folk-physics` off `origin/folk-guardhit`.

## Audit (step 1)

Samples: `Util/folk_jump_capture.gd` (live tree, every drawing) with
`seq=walk,walk_out,run,run_out,jump,backflip,pirouette,duck_roll,twirl,guard_hit@3/3/stand,guard_hit@2/1/move/4,hurt,attacking,idle`
on `u-fighter-curly-ai` (long curly hair, shield), `u-firewizard-wide-long-ai` (robe, wizard hat, staff with a flame core),
`u-barbarian-greataxe-ai` (two-hander), `u-halfling-staff-ai` (staff). Drawing numbers below are per animation, as the capture plays them.

How motion reaches the loose parts: every response is per key, no state between drawings. Hair = pose `hair` [dir, degree] (UvFolk.jostle),
curls = FolkHair.sway_curls from lean / a strong sideways hair / pose `sway`, robe hem = pose `hem` (FolkTreePose._hemmed), a garb hat's
tip = `vel`. Idiom motion (`folk.json idioms`: stop, recoil, land ...) only reached the hair of figures with a species or weight
(FolkBuild.responded); the authored figures got nothing from it.

Defects found:
- D1 run, every style using steady's run (fighter, halfling): hair `up 2, up 1, left 1, left 2` per stride, so the long strand streams
  back on passing/flight (2, 3, 6, 7) and drops straight down on contact/down (0, 1, 4, 5): flaps 2 degrees every 0.06 s.
- D2 run_out / walk_out on a body with no species or weight (the older figures: a-wanderer, b-wince, c-dwarf, d-materials, m-merchant, t0-tavern; every runtime unit has a species, which already trails by inertia, right 2 on both keys): hair none on both keys, so the trailing strand (run 7: left 2) snaps straight to hanging on the stop (run_out 0);
  no forward follow-through. Robe hem never moves on a stop.
- D3 jump, backflip (all figures): land `down 2` (10, 11), recover none (12, 13: the hair goes slack), then the settle re-throws it
  `down 2` (14) and `up 1` with curls -1 (15-18): the hair drops, then is thrown again after the body has stopped. Same in the attack
  (fighter attacking 12, 13: the braid flicked out ~7 px three keys after the strike, then snapped back at 14).
- D4 hurt keys without authored hair (stagger, catch ... and styles with none: fighter, martial, berserker): nothing for an unweighted body, and recoil inertia -1 trails a weighted one backward (left)
  for weighted figures while authored hurts throw it forward (right 2): inconsistent physics.
- D5 robe hem: answers only keys that name `hem` (the jump attack, the impact settle); a run, a hit, a whirl, a stop leave the robe rigid
  while the hair swings.
- D6 (left) wizard guard_hit@3/3/stand 5, 6: 1 px speck by the hat brim (x 17-18, y 25-26). Crescent-staff flame core 2 px apart from the
  crescent in many drawings: by design (a floating core), not a defect.
- No orb drift, plate separation or sub-pixel shimmer found in these builds (a connected-component scan for 1-3 px islands, same 15 specks before and after).


## Fixes (step 2), smallest first, live tree only

Constraint found: the baked frames (UvFolk.frame / compose) must match Util/folk.py pixel for pixel and the committed figure strips
(Tests/folk_test, folk_body_test "existing figures unchanged", folk_qa look gate). A first cut that changed the run table and
FolkBuild.posed redrew 27 figure strips and tripped the look gate, so every response below is on the live tree only (as the hair sway,
curls and hem already were); folk.json frame tables, FolkBuild and Util/folk_body.py are untouched.

- One shared pass, `FolkHair.follow(poses, subs, loop)`, beside each `FolkDepth.settle` call (the along-the-keys hook: FolkTreePose.keys,
  FolkTreePose.table_keys, FolkTree._key_pose). In order:
  - D2/D4 trail: a key that leaves the hair still takes its idioms' `trail` (new field in `folk.json idioms` motion, read only here;
    times the idiom's strength, 0..2): `stop` right 1 (run_out 1.5x: right 2, then 1), `start_walk` left 1, `recoil` right 2, `stagger`
    right 1. Reaches bodies without a species/weight (FolkBuild.responded answers the others by inertia).
  - D1 run: a key moving `TRAIL_V` (1.0: mid_run) or faster that throws the hair up or down keeps it trailing behind, `TRAIL_DEG` 1
    (steady's run now left 1, 1, 1, 2 per stride instead of up 2, up 1, left 1, left 2).
  - D3 follow-through: a key still right after a throw of `FOLLOW_FROM` (2) keeps it `FOLLOW_FADE` (1) weaker (jump/backflip: land 2, 2
    -> recover 1, 1 instead of slack; walk passing up 1 between up 2 and down 1).
- D5 `FolkTreePose._hemmed`: a pose without its own `hem` takes it from the hair's sideways throw (`hem_of`: `HEM_TRAIL` 1 px at a throw
  of `HEM_TRAIL_AT` 2+), as the curls already do (sway_amount). The robe trails 1 px in the run's flight, swings forward on the stop, the
  hit and the guard impact, and flips with the twirl's whirls. folk_tree_test parity compares with hem 0 (a pose's hem is live-only).
- Not changed: the settle's re-throw after a still recover (jump 14: down 2, then up 1) is the attacks' tested settle bounce
  (folk_attack_phase_test.test_settle_bounce_then_still); a fade by still keys killed the attacks' settle, so it was put back.

## Round 2 (review)

- R1 smooth hair (orc cleric, rogue symbol-wand): a throw tore a 2 px tuft off the head (also the base's dash above the orc's head in the
  walk/run: same cause). `FolkHair.held_together(px, j, throw, anchor)`: the throw's degree, then less, until the thrown hair with its
  core has no more 8-connected pieces than the still hair; wraps the three live hair throws in FolkFacing.build (the face jostle, the
  loose layers' dangle anchored on the core, the plain hair jostle). Orc cleric: 82 drawings with a 1-4 px island before, 0 after; the
  fighter's curls lose a few loose tips (jump 24: a curl that hung off by itself). A first try (dropping <= 3 px hair islands in
  _lone_hair) also ate the curly fighter's designed curl tips in the idle, so it was dropped.
- R2 backflip: no hem from the hair while the drawing is turned a quarter (pose spin), as turned() re-seats it (robe 43-45, hooded
  rogue 45-47 now match the base).
- R3 plate skirt: `FolkGarb.STIFF_TAGS` ["metallic", "rigid"]: a skirt piece with a material so tagged (component_tags) sets
  ctx skirt_stiff, and dressed_pose gives its pose hem 0 (an authored hem still swings it). Great-helm knight: identical to the base.
- R4 halfling hurt: trail only fills bodies with no species/weight (a weighted body already answers inertia in FolkBuild.responded),
  so its hurt is the base's again (left 2, right 1, left 1, then still).
- Not done: D6 brim speck (a helm layer, not hair); the species bodies' stop -> idle seam.
- Samples: r2-orc-hair-run-guard, r2-knight-plates-hurt, r2-backflip-robe, r2-halfling-hurt (`... r2`).

## Calls

- [T1] *Follow-through = one shared key pass plus idiom motion data, not per-move keys: the moves' key poses are Bioforge recipes
  (50-bioforge.json is written by replay), so editing their hair would fork the recipes.*
- [T1] *Live tree only: the baked frames stay Util/folk.py's pixel for pixel; a runtime-only `trail` field rather than idiom `hair`
  (which FolkBuild.responded and the Python reference read).*
- [T1] *Hair "right" for a right-facing unit = forward; recoil/stagger throw it forward (the body shoved back, the hair left behind), as
  the authored hurts already did.*
- [T2][taste] The hem follows the hair at 2 degrees only (1 px): a robe never moves more than the hair throws it.
- [T2][taste] Kept the attack/move settle bounce as designed, though after a landing it re-throws the hair (D3 residue).
- [T1] *A tuft is held on by clamping the throw (less swing), not by dropping pixels: the curly hair's designed loose tips stay.*
- [T0] STIFF_TAGS metallic, rigid. TRAIL_V 1.0, TRAIL_DEG 1, FOLLOW_FROM 2, FOLLOW_FADE 1, HEM_TRAIL 1, HEM_TRAIL_AT 2; trail: stop right 1, start_walk left 1,
  recoil right 2, stagger right 1.

## Samples (step 3)

`docs/folk/samples/physics/` (`Util/folk_physics_samples.py <before capture> <after capture> <out>`): each `<name>.png` the picked
drawings, untouched branch above, this branch below; `<name>.gif` both playing at their lengths of time, before left, after right:
run-stop-fighter, run-stop-robe, jump-land-fighter, guard-hit-walk-robe, hurt-robe, twirl-robe, walk-fighter. Barbarian (two-hander,
stiff hair): no change. Detached-pixel scan: 15 specks before and after (the crescent staff's flame core and D6).

## Tests

- Tests/folk_hair_test.gd test_follow_through_along_keys (new rule; a-wanderer, no species): run_out thrown forward then less, the run trailing on every key, a
  still key after a 2-throw keeping 1, hem_of. Mutations: FOLLOW_FADE 0, TRAIL_V 2.0, HEM_TRAIL_AT 3 each fail it (checked).
- Full suite (round 2): 20853 checks, 0 failed (2076 tests). held_together mutation (never clamp) fails the new check.

## Next

- A species body's stop (inertia: right 2, right 2) still snaps to the idle's hair at the animation seam; follow runs within one
  animation's keys.
- D6 brim speck in the guard impact; the curly hair's back strand hides behind the body on a forward throw (run_out), so a stop reads
  mostly by the robe and curls; an over-the-shoulder throw would need a front layer for the long strand.
- D3 residue: the settle re-throws hair after a still recover; a fade that spares the attacks' bounce is a candidate.
- In-betweens hold the earlier key's hair (FolkTreePose.inbetween): a degree stepped down mid-way would soften long holds further.

## Files

addons/paperdoll/folk_hair.gd (follow, held_together, pieces), folk_facing.gd (three held_together wraps), folk_garb.gd (STIFF_TAGS, skirt_stiff), folk_tree_pose.gd (hem_of, _hemmed, two follow calls), folk_tree.gd (one follow call),
Assets/rigs/folk.json (4 idiom `trail`s), Tests/folk_hair_test.gd, Tests/folk_tree_test.gd (parity hem 0), Util/folk_physics_samples.py,
docs/folk/samples/physics/*, this plan.
