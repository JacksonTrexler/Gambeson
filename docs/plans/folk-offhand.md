# folk-offhand: an off-hand prop slot on the folk rig

## Hard requirements / facts
- Review S/review5: bash, brace, guard (shield), study (tome), weigh (coin pouch) don't read without a prop.
- Rig: `ar` (weapon arm) is far, in `back`; `al` near (folk.json `_arms`). Weapon classes pick their hand (bow: l).
- Both runtimes identical pixels (`folk_qa.py check --godot` 0 RUNTIME_DIFF). Don't edit `Assets/rigs/folk.d/60-*.json`.
- weapons.json already has classes `shield`, `tome` (hand l, rest nne); parts.py `new offhand` stubs on the weapon canvas (24x24, grip 12,12).

## Design
- Figure spec `"offhand": "Assets/parts/offhand/<name>-nne-ai.png"`; rig `anchored.offhand` (anchor: the hand the weapon doesn't hold, l without a weapon).
- Sidecar: `class` (rest), optional `grip` [x,y] (default weapons.json grip), optional `turns: "forearm"` + `arm_rest` (forearm angle the drawing is as drawn at; grip steps = rnd((forearm - arm_rest)/22.5)); else it never turns.
- Layer: its arm in the frame's `back` -> drawn under the body (with an under weapon); else over the body and head after shading, before an `over` weapon, and the over-weapon's hand re-draw skips that hand.
- Materials: own owner id 105 `offhand` (tags from its sidecar, figure key `offhand`).

## Calls

## Done

## Next
