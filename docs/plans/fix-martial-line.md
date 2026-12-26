# fix-martial-line: review5 fixes for martial_general, fighter, berserker (2026-12-25)

## Facts
- Files: `Assets/rigs/folk.d/60-{martial_general,fighter,berserker}.json`, baked strips `Assets/uv/folk/{style}-*-ai.*`, recomposed figure strips `Assets/uv/folk/figures/{i-martial,n-fighter,o-berserker}-ai.png` (png only, specs untouched; folk_test.test_dressed_matches_python needs them), `Util/folk_qa.py`, `docs/sprite-qa.md`, `Util/folk_qa_baseline.json`.
- New check `W_FLICKER` (warn): 3 consecutive frames (loop wraps the seam) draw the weapon at 22.5-degree step A,B,A where B's `w` is within `W_FLICKER_DEG` (6) past A's step edge. Selftest mutation added (34 of 34).
- `palette()` takes the figure's `offhand` piece too (for the `folk-offhand` branch; harmless here).
- Hits on the default set before fixes: martial_general ready k3; berserker idle k5, ready k2/5, attack k5, flurry k7, roar k4-6. None in other styles (steady, nimble, heavy, caster, specialist, merchant). After fixes: 0 everywhere. My own new frames flagged it twice (fighter attack) and were fixed.

## Calls
- [T1] martial brace: near arm `al` held at the chest (upper 26-32, fore 112-122: shield position), blade arm `ar` forward-low [40,84] w 40-46 over:true, never w 200. Shove f6 al [96,112].
- [T1] martial attack = a downward cut: f1 overhead w 124, strike w -36..-40 (not -45/-60/-70: those put 4 blade px under the ground on small; 2 single px remain on small k3-4). Thrust stays level.
- [T1] fighter attack rebuilt: two short jabs out from behind the shield and back (blade low, w 0..18, lean 4/12 alternating, shield arm steady). Lean 12 x -3 needed on large (far arm detaches otherwise, as challenge beckon).
- [T1] fighter bash: blade arm counter-moves (cock up w 46, drive back-low) instead of frozen; kept `back:[ar]` so the blade stays behind the shield arm. Near arm kept as is (hand at chest/shoulder: the shield sits there).
- [T1] fighter walk_in/walk_out: legs ease to idle's stance (they narrowed then widened) and shield arm stays at idle's al.
- [T1] berserker ready: ar upper -36 -> about -10, over:true, w 114-121 (no horn behind the head; blade held in front). idle: w 40-52, lean 10 (hunched), head [0,0] (the reviewer's head [1,1] sank the head 3 rows on stout: HEAD_SLIDE). Transitions (ready_in/out, walk_in/out, hurt/attack/roar/flurry/slam/leap recoveries) lead to idle's lean 10 / w 44. roar shake now alternates w 66/86 (a whole step each way, not a boundary flick).
- [T0] martial ready: forearm/shoulder motion widened so STIFF does not fire after w 58 -> 54.
- [T2] Review item "fighter hurt" not asked; al nudged to cut its own errors 3 -> 2.
- Not done: no shield drawn (folk-offhand adds the prop); berserker HEAD_SLIDE warnings rose a little (idle's reference moved with lean 10).

## folk_qa own-animation errors (before -> after) and inherited
martial_general 2 -> 2 (LEGS_SHORT idle, body); fighter 5 -> 4 (LEGS_SHORT idle x2, HOLE hurt x2 tall k0-1; the large hurt ISLAND/JOINT_GAP gone); berserker 4 -> 4 (LEGS_SHORT, HOLE slam). Inherited unchanged 199 / 199 / 186. Warnings: martial ARM_LOST@brace 28 -> 2, W_FLICKER 6 -> 0.
