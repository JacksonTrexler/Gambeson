# w66-sprite-rules: the user's 12-16 sprite rules, built into the pipeline

Card: S/briefs/w66-sprite-rules.md. Spec: docs/sprite-components.md sections 2, 10, 11. All steps done.

## Calls (for the host to turn into questions)
1. **Soft-shoulder rule, measured how:** the shoulder line is the silhouette's top edge column by column, **neck columns skipped** (a UV base's top row when narrower than the next; else the middle 4 of a torso part's top row); a run of equal height across the skipped neck counts as one. Fails at `run * weight >= 4`. Reason: a 4 px neck on a 6 px torso makes any per-side count <= 3 (never fails), and counting the neck makes every torso fail. The user's own sprites measure median 3, max 7 (WanderingDuelist 4, OlentArcher 4 but Olent is formal): the rule is a little stricter than their drawing.
2. **Shoulder redraw:** each walk frame's first arm row became torso-only (`.....tttttt.....`), so the arms start 1 row lower: a 2-step slope (torso top, then arm top) at each end. Arms read 1 px shorter at the top. Lanky re-derived. The rest block (texture layout) is unchanged, so every outfit still covers.
3. **Tags table** `Assets/parts/sprite_tags.json`: `formal` (rules soft_shoulders 0, symmetry 0), `messy` (`*` 1.5), `monster` (default `eyes: monster`), `olent` (title "Olent", parents formal + monster). Weight = product over the tag closure (own key, else `*`, else 1). `symmetry` has no rule yet; the key only weights the metrics' `eye_gap`. Astera not created (F279). Names are the user's words: no `??`.
4. **Monster eyes** `Assets/uv/eyes/eyes-monster-ai.png`: per eye a near-white `#fff7c2` top over a yellow `#f2cf2e` bottom, no pupil; also the eye ramp `monster` in ramps.json. An explicit figure `eyes` wins over the tag default.
5. **Look precedence:** caller's `look` (`compose(fig, look)`) > figure `look` (string or per-frame list) > base frame `look`. Head, eyes, hair and helmet move; the neck doesn't.
6. **Dye maths:** the picked colour is the base; V clamped to [.18, .93]; tones at V -.14, -.07, 0, +.07 (steps .07, span .21); hue leans 8 deg (deep) and 4 deg (shadow) toward 240, light 4 deg toward 60; saturation kept. Python mirrors `colorsys` step for step in GDScript (64-bit, from 8-bit channels) so both round alike. A 3-tone material maps onto it by the existing spread (deep, base, light). A ramp name `#rrggbb` anywhere (figure spec, `PartData.ramp`, `recolor.ramp_of`) is a dye.
7. **Flip:** Unit sprites never flipped before. Now `Unit.facing`'s setter sets `sprite.flip_h = facing.x < 0` (straight up or down keeps the side). The whole composed texture mirrors (body, weapon, handedness), so nothing is drawn twice. Art is assumed drawn facing right (the spec's main hand is `_r`). It doesn't mirror: the banner (a child of the sprite, a UI mark), the glow and the persona stand-in label. Not screen-captured; asserted in `facing_test.test_moves`.
8. **Metrics heuristics** (`Util/sprite_metrics.py` docstring): figure if 14 px tall or more, else a head. Neck: the narrowest core row in the top 45%. Crotch: rows from the feet up with 2 or more runs in the hip span. Arms: pixels more than 1 px outside the mid-torso core, the longer side. A name containing "olent" gets the olent tag. Rough spots: hats (mage-green head_h 3), robes (no legs), held weapons count as arm. Score = weighted mean of |x - median| / half-range.
9. **Scoring parts:** arm and leg parts are under 14 px, so they score against the *head* distribution, on colours, tone_step and lone only. That's biased; it's a report, never a failure.

## As built
- `Util/parts.py`: `sprite_tags`, `rule_weight`, `tag_default`, `shoulder_run`, `check_shoulders`; check_part checks torso shoulders and unknown tags; `cmd_check` prints the top 8 style scores.
- `Util/uv.py`: shoulder rule per base frame, tag checks, `LOOK` and `look_at`, `compose(fig, look)`, tag-default eyes, dye ramps allowed, `render()` lifted out of `sheet`, new `refs` command.
- `Util/recolor.py`: `dye_ramp`, `ramp_of("#hex")`, `--dye material=#hex` on `sprite` and `part`.
- `addons/paperdoll`: `PartOps.dye_ramp` (with colorsys clones), `PartData.ramp("#hex")`, `PartData.tag_closure` and `tag_default`, `UvFigure.LOOK`, `look()`, `look_at()`, `compose(fig, look_to)`, `strip(fig, look_to)`.
- `Scripts/Unit.gd`: `_flip()`.
- Assets: `sprite_tags.json`, the eye ramp `monster`, `eyes-monster-ai`, figures `h1-look` (per-frame ne, s, w, nw), `h2-olent` (inherited monster eyes) and `h3-dye`; walk bases re-baked.
- Sheets: `docs/sprite-ref/uv-walk.png` plus GIFs (refreshed), `dye.png` (6 cloth dyes plus an all-blue tint), `tilt.png`, `monster-eyes.png`.
- `docs/plans/sprite-metrics.md` (56 references: 38 figures, 18 heads; olent medians).
- Worst scores: duelist torso 0.90 (tone_step), duelist arms 0.47 (colours), lanky duelist figure 0.40 (families); journeyer figures sit at 0.21 to 0.30.

## Tests
- `uv_walk_test.test_godot_matches_python`: the 3 new figure specs cover look, tag eyes and dye pixel-equal.
- `uv_walk_test.test_tags_pick_rules` (new): a plain flat-shoulder torso fails; an olent one passes.
- `recolor_test.test_dye_keeps_tone_steps` (new).
- `facing_test.test_moves`: 3 flip checks added.

## Mutation checks
All four were caught, then reverted:
- UvFigure LOOK ne set to (1,0): h1 differs by 54 px.
- DYE_STEP set to .12: 7 fails.
- olent's parents without formal: the tag test fails.
- flip_h forced false: 2 fails.

## Final
Suite: 15399 checks, 0 failed (1414 tests), before the facing checks were added; the facing test passes on its own. parts, uv, sprite_metrics and skill checks all pass; the launch log is clean (only the known "resources still in use").
