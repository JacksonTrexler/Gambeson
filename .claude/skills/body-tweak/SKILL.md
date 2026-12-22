---
name: body-tweak
description: Turn a plain-words correction of Gambeson unit sprite proportions, anchors or animation details ("neutral waist is too wide", "femme upper legs a pixel shorter", "more arm swing in the walk") into body parameter edits - Util/body.py words to find the parameter, body.py set on the right layer (a body type, a presentation or other sprite tag, or one figure), then the before/after sheet and parts.py check. Use whenever someone says a body, presentation or figure looks off in size, shape, placement or motion.
---

# Body tweak

The contract is `docs/sprite-components.md` section 12. Every sprite dimension, anchor offset and animation detail is a named parameter in `Assets/parts/body_params.json`. A figure's parameters compose in layers on the medium base:
1. its **body type** (`bodies.json` `bodies.<body>.params`: small, medium, lanky, stout, large);
2. its **sprite tags** and their parents (`sprite_tags.json` `tags.<tag>.params`). Presentation is a tag: `masculine`, `neutral`, `femme`;
3. its **own override** (a figure spec's `params`, or a `UvDoll`'s `params`).

Deltas and vecs add up across the layers. A choice or a limit takes the last layer's word. You read the sentence; the code only gives you the vocabulary (`Assets/parts/body_words.json`) and a deterministic `set`.

## Steps
1. **Find the layer.** "neutral …", "femme …" or "masculine …" is that tag. "Stout …", "lanky …" and the other body types are that body. A named figure ("the journeyer") is its spec under `Assets/uv/figures/`. "Everyone" or "all bodies" is the medium layer (`medium`). If the sentence names none, ask, or pick the narrowest layer that covers what was shown.
2. **Find the parameters.** Run `python3 Util/body.py words <region word>`, for example `words waist`.
   - The words map regions and synonyms to parameters per axis: w (width), h (length), y (up or down), x (in or out), amount, choice, limit.
   - `python3 Util/body.py words` with no word also lists the direction words: "too wide" is w -1, "shorter" is h -1, "drop" is y +1, "more" is amount +1.
3. **See where it stands.** Run `python3 Util/body.py show <body> --presentation <p>` to get the composed values and which layer set each one.
4. **Save a before.** Run `python3 Util/body.py sheet`, then copy `docs/sprite-ref/bodies-params.png` to your scratchpad as the before.
5. **Edit.** Run `python3 Util/body.py set <layer> <param> <step>`, with one step per px the sentence asks for (1 px when it gives no number).
   - A vec takes `dx,dy`: the x axis is dx, the y axis is dy.
   - A limit or a choice takes its new value as JSON.
   - For a pair (arms → `arm_upper_h` + `arm_lower_h`), change the part the sentence names. "Arms" alone means the lower one first.
6. **Re-derive and look.**
   - Run `python3 Util/body.py sheet`, and compare the after sheet with the before sheet. Show both, or the GIF `docs/sprite-ref/bodies-params/walk-all-4x-ai.gif`.
   - Refresh any figure strip the change touched: `python3 Util/uv.py compose Assets/uv/figures/<f>.json` (`uv.py check` names the stale ones).
   - Refresh a derived base: `python3 Util/uv.py derive Assets/uv/walk-medium-ai.png --body lanky`.
7. **Check.**
   - Run `python3 Util/parts.py check`, `python3 Util/uv.py check` and `python3 Util/body.py check`.
   - Limits report as "param X = value, limit Y". A shoulder or height error after a tweak means the tweak crossed a limit: soften the tweak, or say which limit to move.
8. **Record the call.** Add a line to your plan or the todo docs: the sentence, the layer, the `set` lines, and the before and after sheets.

## Worked examples
- **"neutral waist is too wide"**
  - Layer: tag `neutral`. `words waist` gives `w: waist_w`, and "too wide" is w -1.
  - Run `python3 Util/body.py set neutral waist_w -1`.
  - Then run the sheet: the neutral row's belt is 1 px narrower on every body.
- **"femme upper legs a pixel shorter"**
  - Layer: tag `femme`. `words "upper leg"` gives `h: leg_upper_h`, and "shorter" is h -1 (one pixel).
  - Run `python3 Util/body.py set femme leg_upper_h -1`.
  - The figure gets 1 px shorter, so check that `limit.figure_h` still holds (`uv.py check`).
- **"drop the journeyer arm at the shoulder 1 px"**
  - Layer: the figure `Assets/uv/figures/a-journeyer-ai.json`. `words "arm connection"` gives `y: shoulder_drop`, and "drop" is y +1.
  - Run `python3 Util/body.py set Assets/uv/figures/a-journeyer-ai.json shoulder_drop 1`.
  - Then refresh its strip: `python3 Util/uv.py compose Assets/uv/figures/a-journeyer-ai.json`.
  - If the user meant every neutral or femme figure (their 2026-12-16 note), it belongs on those tags. They carry `shoulder_drop 1` and `shoulder_slope 1` already.

## Notes
- A retouched base (`"retouched": true` in its sidecar) is kept as it is. Derivation never overwrites it.
- A new parameter goes in `body_params.json`, with a word in `body_words.json` (`body.py check` fails an orphan) and its rule in both `Util/uv.py derive_frame` and `UvFigure.derive_frame`. `Tests/uv_walk_test.gd` holds the two pixel-equal through the figures in `Assets/uv/figures/`.
- An animation detail is named `<animation>.<detail>`: `walk.arm_turn`, `walk.stride`, `idle.bob`, `twitchy.amp`, `grip.<animation>`.
