# w61-sprite-spec

Goal: composable unit-sprite spec from the user's hand-made art + a small sample (answers-2026-12-13).

Files: docs/sprite-components.md (spec), Util/parts_sample.py (cut, rig, recolor, seams, review sheets), Assets/parts-sample/*-ai.png + rig-ai.json, docs/sprite-ref/{references,sample-review,sample-parts}.png.

Calls (each -> a question in the spec, section 9):
- refs: wizard = unit-wizard-red (= Units/RedMage pixels); duelist = unit-duelist-sword (not WanderingDuelist, other scale); golem = monster-golem-white (GolemClay is an imp); void archer = Units/OlentArcher.
- medium rig = Journeyer (eyes -19, 24 px); duelist gets 1 torso + 1 leg seam row to fit.
- recolor = indexed material ramps (tone index + named ramp), not value x colour layers.
- body types = seam deltas (repeat/remove rows/cols at declared seams), anchor points derived from the same deltas; large = 48 cell.
- weapons: grip at (8,8) on 16x16, 8 orientations by flip/transpose; class tables drive frames.
- walk leg lift = remove knee-seam rows (same seam as body types).
- front-facing only for v1.

Done: measured refs, spec, sample (walk 4, sword attack 4, 2 recolors + armor recolor, small/medium/large), import.
Next (not this card): Util/parts.py check; Paperdoll frame tables + ramps; prefab exports; retire Parts/.
