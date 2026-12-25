# fix-skill-line (caster_general, specialist_general, merchant; review5 fixes)

## Facts
- REST_W = 67.5: weapon step = round((w-67.5)/22.5); boundaries at 56.25 + 22.5k. Step 0 = nne, -3 = horizontal, -5 = 45 deg down.
- folk_qa OVERFLOW = weapon past the 8-px runtime pad; the a-wanderer sword (long) is the worst case; k-specialist dagger never overflowed.
- Raised-arm JOINT_GAP on large: ar upper 140 detaches from the shoulder; 155+ (al -155) attaches on every body.
- Off-hand prop sibling (folk-offhand): near hand = al (front; stand back lists ar). Study/weigh pose al in front, visible, `back:[]` for weigh.

## Done
- caster: cast f2-5 back:["ar"] (staff stays visible), f4 ar [50,110], f5 [36,60], f6 [28,30]; walk f0/f7 back:["ar"], f3/f7 air 0 (hem float); channel lean -1 -> -4, al upper 28 -> 40, ar fore 32 -> 44, head [0,-1] at peak; study al [22,100..106], page flick f4 al [24,122], tilt 10-11 (near hand at chest, visible, for the book).
- specialist: attack/thrust/cast/slam/survey reach shortened (arm bent, x 0, lean down, weapon cutting/stabbing down-forward) so no weapon px pass the pad on any body; attack f3-6 steps -5 (a downward cut, no f5 flick); survey no air (rise via head [0,-1]), f3 tilt 10 gaze 7; walk_out w 70 ar [20,50]; spring_crouch f5 w 60 (flick); large attack f5 and stout slam f4 shoulder gaps fixed.
- merchant: triumph ar [155,x] al [-155,x] (large arms attached); haggle al beats [78,134]/[78,100] no turn flips, ar at belly; weigh back:[] (both hands front); beckon al [14,52] (off-hand tucked, differs from idle/haggle); attack f2/f6 reach and w shortened (large overflow).

## Results
- folk_qa own-anim errors before -> after: caster 1 -> 1 (inherited LEGS_SHORT), specialist 103 -> 75 (OVERFLOW 29 -> 0, cap-hair specks unchanged: figure file), merchant 52 -> 32 (triumph ISLAND/JOINT_GAP 20 -> 0). Gate 0 new; godot 0 RUNTIME_DIFF; folk rig bioforge unit tavern 1177 checks 0 failed.

## Calls
- [T1] Specialist cap-hair specks: halfling-face + halfling-hair on k-specialist-general-ai gives 0 SPECK (green-cap 11) and no new HOLE (47 vs 46), ISLAND 7 vs 8. Not applied (offhand sibling owns figure files); pair to use if wanted.
- [T2][taste] thrust reads as a low downward stab (w -40..-45) rather than horizontal: keeps the long a-wanderer sword inside the pad; dagger figure reads fine.
- [T2][taste] haggle: wave is al forearm at chest in front, not a high wave (high hand hides behind head/beard at 4x).
- Figure preview strips (compose) not regenerated: figure files belong to folk-offhand.
- Not touched: HOLE-in-head and hair SPECK on a-wanderer (steady has the same), hurt weapon step flick (specialist), merchant attack w wind-up flick (deliberate wild swing), caster ready/specialist ready/merchant beckon pixel-jump pre-existing.
