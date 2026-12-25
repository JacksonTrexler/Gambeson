# folk-qa-2: the four codes the first gate missed, a regression gate, a runtime path

Branch `folk-qa-2` from `origin/folk-review-fixes`. The user, 2026-12-25: "have delegates double check work to catch breaks and artifacting, breaking these into tagged components for reactive visual sprites is going to be difficult". Reads `docs/plans/folk-qa.md` first.

## Hard requirements and facts
- Reviewer findings still uncaught after folk-qa: #2 legs short, #5/#11 front arm lost on a same-colour torso or hidden, #17 sword-arm layer pop in walk k7/k0 (`S/folk-review/report.md`).
- Refs (56, `sprite_metrics.refs()`) stay 56/56; a code with no labels on a ref (arm ownership, layers) is not applied to refs.
- The gate must pass `folk_qa.py selftest` with every new code proven by a mutation.
- Pre-existing: 20 `folk` test parity failures (stale strips vs Python); not this branch's.

## Calls
- [T1] LEGS_SHORT = crotch-to-floor rows (new `leg_rows` in `sprite_metrics.measure`, same crotch landmark as leg_l/leg_r) over height, weapon left out, on idle k0 of each case; knob LEGS_FRAC_MIN .21 = the refs' lower quartile (median .24, Journeyer .25). Leg px not used: refs' leg px range 2-71 (landmark noise), the row share is stable. Robes (skirt) and "no crotch found" are skipped. Refs get REF_LEGS_FRAC_MIN .14 (their own floor).
- [T2][taste] LEGS_SHORT is an error (reviewer: rule YES, a proportion the user stated); ARM_MERGED, ARM_LOST, LAYER_POP are warnings (heuristics on ownership).
- [T1] ARM_MERGED = forearm+hand letters' outline (4-neighbour cells outside the arm) where >= 40% (and >= 5 cells) is torso within 30 (max RGB channel) of the arm pixel. An arm hanging beside the torso touches it for 15-25%: calibrated so the medium guard frames the reviewer named (k1-5) trip and idle does not.
- [T1] ARM_LOST = forearm+hand visible px <= 35% of that arm's most over all the case's frames, when the most is >= 8 px (reviewer #11: slam 1, small guard/triumph).
- [T1] LAYER_POP = an arm's front/back (pose `back`) run shorter than 3 frames in a loop (runs wrap the seam; non-loops judge interior runs only). "Without the pose asking" read as: a 1-2 frame excursion is not a swing, whatever the frame data says.
- [T1] `--gate`: `Assets/rigs/folk_qa_baseline.json` (19 KB, 36 figures): findings counted per figure (spec/style/body); errors per animation (`CODE@anim`), warnings per figure (`CODE`). Fails when a count is above the baseline's (new figure = all new); warnings gated only with `--strict`. Default set only (`--gate --full` refused); `--only` works. `folk_qa.py baseline` rewrites. Mutation: neck tuck 4 -> 1 in folk.json: 413 new errors.
