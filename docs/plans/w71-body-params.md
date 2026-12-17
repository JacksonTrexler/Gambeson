# w71-body-params: parametrized bodies and animation details, tweakable in plain words

Card: S/briefs/w71-body-params.md (the user's 21:47 words, docs/agents/answers-2026-12-17.md). Base: c6c15412.

## Design (decided before code)
- Registry `Assets/parts/body_params.json`: every parameter (region, kind delta|vec|choice|limit, base, doc) + limits.
- Layers: bodies.json `bodies.<b>.params` (replaces `delta`), sprite_tags.json `tags.<t>.params` (presentation: masculine,
  neutral, femme; inherited via parents), figure spec / UvDoll `params` override. Deltas add; choice and limit: last layer wins.
- Prefab path keeps its 5-key delta as a projection (`body.delta()` / `BodyParams.delta()`): torso_w=chest_w, torso_h=chest_h,
  leg_h=leg_upper_h+leg_lower_h, arm_h=chest_h+arm_upper_h+arm_lower_h, limb_w.
- UV derive: each pixel's part from its texel (u, v) -> the drawing's `rest` letter (rebaked into the base sidecar as `rest`).
  Row seams (global): leg_lower_h (shin = leg+2), leg_upper_h (leg seam), chest_h (torso seam), neck_h (top neck row).
  Arm-only row seams: arm_upper_h (arm top+1), arm_lower_h (arm top+4). Columns per part at its own middle: chest_w (t),
  waist_w (b), hips_w (s; legs follow), shoulder_w + chest_w move arms out; shoulder_drop moves arms down; shoulder_slope
  cuts the torso top row's ends; limb_w/feet_w repeat a row's outer pixel. Shears: `<anim>.arm_turn`, `<anim>.stride`
  (sign = hand/foot x vs the rest pose's). Anchor offsets last. Merge order legs, body, arms.
