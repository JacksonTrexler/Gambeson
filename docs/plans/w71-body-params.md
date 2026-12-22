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

## Parameter table (Assets/parts/body_params.json; layers: bodies.json, sprite_tags.json; blank = not set)
| param | region | kind | base | small | medium | lanky | stout | large | masculine | heavy | neutral | femme |
|---|---|---|---|---|---|---|---|---|---|---|---|---|
| head | head | choice | "std" | small |  |  |  |  |  |  |  |  |
| neck_h | head | delta | 0 |  |  |  |  |  |  |  |  |  |
| shoulder_w | shoulders | delta | 0 |  |  |  |  |  |  |  |  |  |
| shoulder_drop | shoulders | delta | 0 |  |  |  |  |  |  |  | 1 | 1 |
| shoulder_slope | shoulders | delta | 0 |  |  |  |  |  |  |  | 1 | 1 |
| chest_w | chest | delta | 0 | -2 |  | -1 | 3 | 5 |  |  |  |  |
| chest_h | chest | delta | 0 | -4 |  | 2 | -1 | 3 |  |  |  |  |
| waist_w | waist | delta | 0 | -2 |  | -1 | 3 | 5 |  |  |  |  |
| hips_w | hips | delta | 0 | -2 |  | -1 | 3 | 5 |  |  |  |  |
| arm_upper_h | arms | delta | 0 |  |  |  |  |  |  |  |  |  |
| arm_lower_h | arms | delta | 0 | 2 |  | 1 |  |  |  |  |  |  |
| leg_upper_h | legs | delta | 0 | -2 |  | 2 | -2 | 3 |  |  |  |  |
| leg_lower_h | legs | delta | 0 |  |  |  |  |  |  |  |  |  |
| limb_w | limbs | delta | 0 |  |  |  | 1 | 1 |  |  |  |  |
| feet_w | feet | delta | 0 |  |  |  |  |  |  |  |  |  |
| anchor.neck | anchors | vec | [0, 0] |  |  |  |  |  |  |  |  |  |
| anchor.hand_l | anchors | vec | [0, 0] |  |  |  |  |  |  |  |  |  |
| anchor.hand_r | anchors | vec | [0, 0] |  |  |  |  |  |  |  |  |  |
| anchor.foot_l | anchors | vec | [0, 0] |  |  |  |  |  |  |  |  |  |
| anchor.foot_r | anchors | vec | [0, 0] |  |  |  |  |  |  |  |  |  |
| anchor.shoulder_l | anchors | vec | [0, 0] |  |  |  |  |  |  |  |  |  |
| anchor.shoulder_r | anchors | vec | [0, 0] |  |  |  |  |  |  |  |  |  |
| anchor.hip_l | anchors | vec | [0, 0] |  |  |  |  |  |  |  |  |  |
| anchor.hip_r | anchors | vec | [0, 0] |  |  |  |  |  |  |  |  |  |
| walk.arm_turn | animation | delta | 0 |  |  |  |  |  |  |  |  |  |
| walk.stride | animation | delta | 0 |  |  |  |  |  |  |  |  |  |
| stand.arm_turn | animation | delta | 0 |  |  |  |  |  |  |  |  |  |
| stand.stride | animation | delta | 0 |  |  |  |  |  |  |  |  |  |
| idle.bob | animation | delta | 0 |  |  |  |  |  |  |  |  |  |
| twitchy.amp | animation | delta | 0 |  |  |  |  |  |  |  |  |  |
| grip.* | animation | delta | 0 |  |  |  |  |  |  |  |  |  |
| limit.shoulder_flat_cap | limits | limit | null |  |  |  |  |  | 4 | 4 |  |  |
| limit.shoulder_flat_warn | limits | limit | 4 |  |  |  |  |  |  |  |  |  |
| limit.eye_gap | limits | limit | 3 |  |  |  |  |  |  |  |  |  |
| limit.figure_h | limits | limit | [22, 26] | [14, 18] |  | [25, 29] | [19, 23] | [26, 32] |  |  |  |  |

## As built
- **Data:** `Assets/parts/body_params.json` (registry: 36 params incl. family `grip.*`, `rest_hands`/`rest_feet` for the swing sign);
  bodies.json `delta` -> `params` (old deltas translated, see Calls); sprite_tags.json `params` on masculine/heavy (cap 4), new tags
  `neutral`, `femme` (`shoulder_drop 1`, `shoulder_slope 1`: the user's 12-16 note); `Assets/parts/body_words.json` (vocabulary).
- **Python:** `Util/body.py` (compose, layers, delta projection, relevant, set, show, words, sheet, check). `Util/uv.py derive_frame`
  rewritten on parameters (part from texel via the base sidecar's new `rest` rows; bake writes them); `derived(base, body, tags, override)`;
  `compose(fig)` derives from the spec's `body`, `tags`, `params`; `check_height` (limit.figure_h per figure spec and per 32 px body).
  `parts.py`: `body_delta()` (projection) replaces every `delta` read; `check_shoulders` reads `limit.shoulder_flat_cap` / `_warn`
  (+ a sidecar `params` override) and reports "shoulder flat run = N px, limit.X = Y"; head check adds `limit.eye_gap`; `rig` keeps params/tags.
- **Godot:** `addons/paperdoll/body_params.gd` (`BodyParams.compose/delta/relevant`, cached; `PartData.reload` clears it);
  `PartData.delta` -> projection; `UvFigure.derived(base, body, tags, override)` cached by base + the parameters it reads;
  `UvFigure.derive_frame` = the Python port (pixel-equal); `UvDoll.params` (per-unit override over the spec's), signature includes it;
  `UvDoll.tuned()` applies `grip.<anim>`, `idle.bob`, `twitchy.amp` to sub-frames.
- **Art/refs:** walk-lanky-ai rederived (chest_w -1, arm_lower_h 1 now apply); f1/f2 strips refreshed; figures i1 (stout masculine),
  i2 (lanky neutral), i3 (femme + an override exercising every derive op) with strips; `docs/sprite-ref/bodies-params.png`
  (small/medium/lanky/stout x untagged/masculine/neutral/femme: walk 3 frames + stand, 1x and 4x), `docs/sprite-ref/bodies-params/`
  walk GIFs per row and `walk-all(-4x)-ai.gif` (all 16 walking together).
- **Skill:** `.claude/skills/body-tweak/SKILL.md` (steps + the card's 3 worked examples). The card asked for it in `.claude/`, which
  the common brief otherwise reserves: the card wins.

## Calls
- Untagged = the drawn base (no presentation deltas). masculine adds only the cap; neutral and femme get the same first pass
  (drop 1, slope 1): "relax the angle" read as `shoulder_slope` (torso top row's ends cut), "drop the arm connection" as `shoulder_drop`.
  No other femme/neutral shape deltas invented (waist, hips) - left for the user's words through body-tweak.
- Old deltas -> params: torso_w -> chest_w = waist_w = hips_w (the prefab torso repeated columns over all rows); leg_h -> leg_upper_h
  (the old thigh seam); arm_h kept for prefabs as projection arm_h = chest_h + arm_upper_h + arm_lower_h (UV arms grow with the chest
  rows), so small gets arm_lower_h 2, lanky 1. Prefab projection unchanged for every body.
- UV derive now applies negative widths, limb_w and arm lengths (it ignored them): lanky is 1 px narrower with 1 px longer forearms;
  small narrower; stout's legs spread with its hips (legs follow hips_w), limbs 1 px thicker.
- Arm lengths are row seams on the arm's own pixels (top+1 upper, top+4 elbow), y-based: an arm held out horizontally gets thicker, not
  longer. Shin seam = leg seam + 2.
- `<anim>.arm_turn` / `<anim>.stride` = shear, sign from the frame's hand/foot x vs the rest pose (body_params rest_hands/rest_feet);
  frames at rest don't move. Per-base (walk, stand), not per animation; grip, bob and twitch are per animation (UvDoll).
- Shoulder and hip anchors (prefab rig) are registered and vocabulary-reachable but only UV anchors (neck, hands, feet) are applied;
  prefab rig offsets are not wired (PrefabDoll unchanged).
- `head` choice is data only on the UV path (a figure's head part is its spec's file); the height check reads it (std 8, small 6).
- Figure-height bands are my guesses around the measured heights (medium 25: [22, 26]; lanky 29: [25, 29]; stout 22: [19, 23];
  small 17: [14, 18]; large [26, 32] unchecked: 48 px cell). i3 overrides its band to [22, 28] (its tuned neck/shins make it 27).
- Large is not on the sheet/GIF: its 48 px cell doesn't fit the 32 px UV bases.
- `docs/sprite-components.md` section 12 is referenced from code but not written (the brief keeps builders out of docs/ but their plan):
  draft = the Design and As built sections above.

## Tests (mutation-checked)
- New `uv_walk_test.test_params_compose_in_order`: body + tags + override order and limits; Python body.compose == Godot (via a JSON
  args file: OS.execute strips quotes); a derived base's neck anchor rides its seams and offset, feet stay, pixels follow.
  Mutations: override applied before tags -> 1 fails; anchors not moved at a seam -> 1 fails here + 2 pixel-equal fail.
- Updated `uv_walk_test.test_tags_pick_rules` (the checker reads limits from params): femme warns (limit.shoulder_flat_warn),
  masculine fails (limit.shoulder_flat_cap = 4), Olent heavy passes, a sidecar override cap 9 passes.
  Mutation (cap hard-coded 4 by tag): 2 fail.
- Pixel-equal: figures i1-i3 join `test_godot_matches_python` (every figure spec).
- `tooling_test.test_checks` runs `body.py check`. Mutation (word "bob" removed): orphan idle.bob error.
