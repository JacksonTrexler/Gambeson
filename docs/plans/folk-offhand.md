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
- [T1] Slot hand: the hand the weapon's class doesn't use (l, the near `al`, for blades/staves/none; r for a bow), so one slot serves every class.
- [T1] Layer: behind with its arm in `back` (drawn after an under weapon); in front it goes over body and head after shading (a raised shield hides the face), under an `over` weapon; the over weapon's hand re-draw skips the prop hand so the fist stays behind the shield.
- [T1] Turning: generic sidecar `turns: "forearm"` + `arm_rest`; turns are the weapon flips (nearest reachable orientation). None of the three placeholders turn: a mirrored or transposed book read worse than a level one, a pouch hangs, a shield faces out. [T2][taste]
- [T0] Grips: shield [12,11] (centre a row under the fist, keeps the small body's face clear), tome [12,10] (book under the fist, below the chin when reading), pouch the canvas grip (hangs from the fist).
- [T2][taste] Ramps: shield in armor/armor2 (dyes with the figure's kit); tome trim:crimson + cloth:bone, pouch cloth:sand + leather:strap + armor3:gilt glint (undyed: in the figure's dyed leather they vanished on a brown tabard/blue robe).
- [T1] Classes: shield -> `shield`, tome and coin pouch -> `tome` (parts.py new needs a weapons.json class; the class gives rest, hand and length band). Their ramp warnings (step/span) are the folk ramps' own.
- [T1] Materials: own owner id 105 `offhand` so material tags on a prop are its own (key `offhand`); Bioforge's material key list offers it.
- [T1] Tavern: UvCatalog lists Assets/parts/offhand/ for folk (an Offhand slot button appears from rig anchored); humanoid rig unchanged (no offhand anchor).
- folk_qa: palette() doesn't read the offhand's sidecar, so tome/pouch colours show as OFF_RAMP (731) and a shield over the neck as HEAD_OFF (49); baseline regenerated over them. One-word fix (add "offhand" to palette()'s key tuple, Util/folk_qa.py ~210) left to the folk_qa owner (fix-martial-line) per brief.

## Done
- Rig anchored.offhand; folk.py prop_pixels/offhand_of + frame; uv_folk.gd same; UvDoll.takes, UvCatalog, Bioforge keys.
- Props: Assets/parts/offhand/{round_shield,tome,coin_pouch}-nne-ai (parts.py new, drawn).
- Figures n-fighter, i-martial (shield), j-caster (tome), m-merchant (pouch); recomposed.
- Test folk_test.test_offhand_at_its_hand (sword -> l, bow -> r; front/behind). Mutations: behind forced false -> covered 0 FAIL; hand forced l -> bow case FAIL.
- Sheets S/classes/offhand/*.png (4 figures x 5 bodies, signature + idle/walk): props sit at the fist on every body; shield reads in bash/guard/brace, tome under the chin in study, pouch at the belly in weigh and swinging at the hip in walk.
- figure.py check KeyError 'slot' on gen-hat-robe-*-skirt sidecars: pre-existing, not touched.

## Next
- folk_qa palette() offhand (above). Poses: the overlays could bring the near hand forward in brace/weigh now a prop is there (siblings' files).
