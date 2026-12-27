# Gambeson unit sprites: components (the contract)

The user, 2026-12-13 (`docs/agents/answers-2026-12-13.md`): legally distinct Fire Emblem Awakening/Fates map sprites, built from separate heads, helmets or hair, armor bodies, arms and legs, with weapons and armor synced to the animation, and "full design cohesion with existing assets". This file replaces the proportions and shading in `docs/sprite-design.md` (w49): those were AI-drawn and lacked cohesion. Its plumbing (`addons/paperdoll`, `-ai` names) stays.

Every number here was measured with PIL from the user's own pixels, not by eye. Review sheets: `docs/sprite-ref/references.png` (the references) and `docs/sprite-ref/sample-review.png` (the sample). `Util/parts_sample.py` makes both.

## 1. The references

| the user's example | file taken | why |
|---|---|---|
| Wizard | `Assets/sorted/sheet-base-sprites-void-shades-monsters-auto/unit-wizard-red.png` | the red wizard on the user's base sheet; `Units/RedMage.png` has the same pixels (only the PNG encoding differs) |
| journeyer (no weapon) | `Units/Journeyer.png` | named; empty-handed; the cleanest full figure, so it **defines the medium rig** |
| golem (monster) | `.../monster-golem-white.png` | the base-sheet golem: humanoid, yellow 1x2 eyes like the Olent units. `Units/GolemClay.png` is a winged imp, and `monster-golem-gray` is an 8-colour stub |
| duelist | `.../unit-duelist-sword.png` | from the same base sheet and scale as the wizard and archer. `Units/WanderingDuelist.png` (32x32, 28 px figure, flat 18 colours) is drawn at another scale |
| void archer | `Units/OlentArcher.png` | byte-identical to `.../unit-olent-archer.png`; void (Olent) faction, bow |

Body-type references: small is `unit-halfling-leather-suave`, stout is `unit-body-dwarf-bearded`, lanky is the wizard, and large is `monster-golem-white` (wide) up to `sheet-astral-auto/monster-ice-golem` (tall).

### Measured

| | canvas | figure h | eye row (above feet) | eyes | colours: raw, merged (±14) | mean V |
|---|---|---|---|---|---|---|
| wizard | 23x31 | 31 (hat 7) | -23 | 1x2 black, 2 px apart | 54, 9 | .28 |
| journeyer | 17x24 | 24 | -19 | 1x2 dark red `#421212` | 32, 8 | .42 |
| duelist | 19x20 | 20 | -17 | 1x2 black, in a visor | 22, 10 | .25 |
| void archer | 12x22 | 22 | -17 | 1x2 glowing yellow `#c7c000` | 22, 8 | .31 |
| golem | 20x20 | 20 | -18 | 1x2 yellow `#c7c000` | 17, 7 | .59 |
| halfling | 12x17 | 17 | -13 | **1x1**, 2 px apart | 21, 7 | .45 |
| dwarf | 23x20 | 20 | -16 | 1x2 | 25, 11 | .44 |

- **Eyes are the one constant.** Every figure has two eyes, 2 px apart: at columns cx-2 and cx+1, where the centre line falls between cx-1 and cx. Humans' eyes are 1x2; small folk's are 1x1. The eyes are the darkest pixel on a face, or a glow colour on void and construct units.
- **Head:** 7 rows by 7 to 9 px (Journeyer: hair 4 rows over a 3-row face, the face 6 wide). Head to figure is about 1:3.4.
- **Torso:** 9 or 10 rows, from the neck row to the hip row, 7 to 9 px wide. The belt is 1 or 2 rows.
- **Legs:** 6 to 8 rows, each leg 3 px wide (4 at the foot), with 1 to 4 px between them (an A stance). There are no separate boots: the bottom 1 or 2 rows go a tone darker (`O` on the duelist).
- **Arms:** 7 rows, 2 or 3 px thick. They hang slightly outward and end at the hip. The hand is a 2x2 to 3x2 lump in skin or glove tone.
- **Palette:** 7 to 11 effective colours per figure. The near-duplicates (`#976f6f` and `#987272`) are brush noise and merge on cut. Each material has 1 to 4 tones (Journeyer's cloth 1 or 2, wizard red 3, golem 4). Adjacent tones step about **ΔV .05 to .08**, and one material spans at most **.25 V** (wizard red .23 to .38, golem .61 to .82, Journeyer's skin .36 to .59).
- **Hue:** a ramp is nearly one hue. The archer's shadows lean +15° violet and grow more saturated; the Journeyer's trousers shift 30° to 34°. None goes to grey or black.
- **No outline.** The silhouette is the material's own darker tone against the ground. Black appears only in eyes and visor slits (4 px on the duelist).
- **Light:** front and top, shaded by form, not from one side. Lighter pixels sit on top surfaces (the golem's shoulders, the hood crown, the wizard's hat brim). One tone darker are both sides of a limb (the archer's legs), the inner legs, under the belt, the far arm and the feet. There is no dithering and no anti-aliasing.
- **Weapon in hand:** the duelist holds the sword low in his screen-right hand (the hand at y -10). The blade points up and out, about 17° off vertical, with the pommel 1 px below the fist. The guard is a dark pixel each side, and the fist (glove tone) covers the grip. The wizard's staff stands upright beside the body at x +9, gripped mid-height, and rises above the head. The archer's bow is an upright arc in the screen-left hand.
- **Tiles** (`Tiles/placeholder.png`): 32x32 with a flat fill, a 1 px darker border and 2 or 3 colours. Ground V is .45 to .66 (grass `#5a8f3c` .56, dirt .54). Figures sit **darker** than the ground (mean V .25 to .45), so they read as silhouettes with little inner contrast. That is the "don't overshade" bar.

## 2. Global rules

- **Cell:** 32x32 per frame, the tile size. Large bodies use 48x48. The **origin O** is at cell (w/2, h-2): the ground point under the centre line, so the feet's bottom row is y 0 (row 30 of 32). Coordinates are relative to O, with x to the right and up as negative y.
- **Sides** are named as on screen: `_l` is screen left, `_r` screen right. The main hand is `_r` and the off hand `_l`, as all the references hold them. A weapon class can swap them.
- **Pixels:** alpha is 0 or 255; no anti-aliasing, no dithering. At most 2 lone pixels per part, and only on purpose (a stud, a gem).
- **Colours:** every pixel is a tone of one declared **material ramp** (section 4). A part uses at most 4 materials and 12 colours; a composed figure at most 24 (the references hold 7 to 11).
- **Tones:** at most 4 per ramp: `deep, shadow, base, light`. Base covers at least half of a material's pixels and light at most a quarter. Adjacent tones step ΔV .04 to .10, and a whole ramp spans at most .25 V. `deep` is for creases, belts, eyes and slits only, at most 8% of a part.
- **Shading:** light falls on top surfaces and the middle of limbs. Shadow falls on both outer edges of a limb, the lower edges, under hems and belts, on inner legs and on the far limb. Light doesn't come from one side, so a part mirrors cleanly.
- **No outline.** Pure black `#000000` is used only in eyes and slits. A light material (the golem, ice) takes its shadow tone on the lower and outer edges, so it still separates from the ground.
- **Detail:** straps, belts, hems and trim are 1 px lines. A part has at most 3 features. Faces have no mouths or noses; the user's have none.

## 3. Components

All coordinates are for the medium body; the other bodies move them by the deltas in section 5. *TL* is the canvas's top-left corner relative to O.

| slot | canvas | TL | points (relative to O) | is |
|---|---|---|---|---|
| `head` | 8x8 | neck + (-4,-8) = (-4,-24) | neck (0,-16) at the canvas's bottom centre; eyes at canvas (2,5) and (5,5), 2 tall (small: 1 tall at (2,4) and (5,4)) | the face and skull only, in skin and eye ramps: no hair, no hat. Rows 1 to 7 are used and row 0 is spare |
| `hair` | 12x12 | head TL + (-2,-2) = (-6,-26) | the same neck | hair, hood or cap over the head; fringe pixels may cross the face (the Journeyer's) |
| `helmet` | 12x12 | as hair | the same neck; `covers`: `none` / `hair` / `full` | `none`: a circlet, drawn over the hair. `hair`: the hair is not drawn. `full`: neither head nor hair is drawn, and the helmet draws its own eye slits at the eye pixels (the duelist's) |
| `back` | 16x16 | (-8,-20) | the neck | a cape, quiver, wings or long hair: drawn first |
| `torso` (armor body) | 12x10 | neck + (-6,0) = (-6,-16) | neck (0,-16) at canvas (6,0); shoulder_l (-5,-15) and shoulder_r (4,-15); waist (0,-7) at the bottom row | neck row, chest, belt and hip row; it covers the legs' top row |
| `arm_l`, `arm_r` | 5x8 per pose | shoulder_l + (-4,0) / shoulder_r | shoulder at canvas (4,0) for `_l` and (0,0) for `_r`; **hand** per pose, stored with the arm (down: `_r` (2,5) holding, (3,6) open) | sleeve and hand in one; the hand is the 2x2 lump at the end |
| `gloves` | 3x3 per hand | centred on the hand point | the hand | over the hand; it hides the weapon's grip |
| `leg_l`, `leg_r` | 6x8 per pose | (-7,-7) / (-1,-7) | hip_l (-4,-6) and hip_r (1,-6); foot at the bottom row (y 0) | thigh to foot; the top row hides under the torso, so a stride shows no gap |
| `boots` | 6x3 per leg | the leg canvas's rows 5 to 7 | the foot | the boot over the foot; without boots, the bare leg's own darker foot rows show |
| `weapon` | 24x24 per orientation | grip - (12,12) | **grip at canvas (12,12)**, on the hand point | drawn at rest (sword `nne`), plus any orientation its class draws (blade: the 45° `ne`); every other orientation is a flip or transpose of one of those about the grip (section 6) |
| `offhand` | 24x24 | as weapon, on hand_l | grip | a shield, bow (bow classes) or tome |
| `fx` | 32x32 | the cell | O | a slash arc, spark or cast glow, per frame |

**Layer order, bottom to top:** back, weapon (when the frame says `under`), arm_l (when `behind`), leg_l, leg_r, boots, torso, head, hair, helmet, arm_l, gloves_l, offhand, weapon (`over`, the default), arm_r, gloves_r, fx.
- The torso covers the legs' tops and a robe covers boot tops.
- The hair covers the forehead.
- A `hair` or `full` helmet removes the layers it covers instead of painting over them. Without that, a hair pixel can peek out past a hat.
- The hand (arm, then glove) covers the weapon's grip, as on the duelist.
- A frame may set `z` on an arm or the weapon (a wind-up behind the head).

**Hierarchy:** O, then the hips (from the body type), then the legs. The torso sits on the waist. The head, hair and helmet ride on the neck, and the arms on the shoulders. The weapon rides on its arm's hand point, and gloves on the hand. A frame's offset for a parent moves all its children.

## 4. Recolor: indexed material ramps (the user's "2 armor components")

**Chosen: an indexed ramp.** Each pixel is (material, tone): the shade is the tone index and the colour is the material's ramp. Parts stay ordinary, readable PNGs in their default colours. A sidecar names each part's materials, and `Assets/parts/ramps.json` holds the ramps by name: `skin: pale, tan, umber, ash, void`, then `cloth`, `leather`, `metal`, `hair`, `trim`, `eye`, each 1 to 4 tones, dark to light. Recoloring maps tone i of the part's ramp to tone i of the chosen ramp. At compose time it is an `Image` pass in `Paperdoll.compose`, with no shader, cached per figure. Tones that coincide across materials stay apart because the sidecar names the material by region (a mask of the part's pixels), not by colour alone.

**Why not a value layer times a colour layer:**
- Multiplying flattens the references' hue-shifted shadows (the archer's violet shift) and their near-blacks, and it makes off-palette in-between colours.
- It doubles the files per part.
- It can't be checked pixel by pixel.

The indexed ramp keeps the same two components (shading, colour) in one file plus a table, stays exact, and lets a script check it. The sample recolors the Journeyer's skin and cloth (umber with wine, pale with slate) and the duelist's armor (row 4 and row 1 of the review). Merged at ±5, the measured ramps are: Journeyer skin 4 tones (`#5d5041 #7e7268 #877768 #96846f`), cloth 2, hair 1; duelist metal 3, tunic 1 (`Assets/parts-sample/rig-ai.json`).

**Tool (w63):** `Util/recolor.py` (skill `recolor`) does it three ways. `sprite` recolors any whole PNG, the user's hand-made ones included: tones group by role and hue (`parts.guess_material`, then a 35 degree hue gap), each family sorts by lightness and takes the style's ramp for its role, tone i of n to the same place of an m-tone ramp, and the result is `<name>-<style>-ai.png`, never over the source. `part` does the same with a sidecar's declared materials, and `doll` renders a prefab figure per style (`ramp_<material>`). A style is a row of `Assets/parts/styles.json` (material -> ramp): `steel bronze void forest bone crimson`. The try-outs are in `docs/sprite-ref/recolor-styles.png`.

To make a new ramp (`retint` in `Util/parts_sample.py`): keep each tone's V and the steps between them, set the hue and saturation, and lean shadows up to 8° cool and lights warm. Skin ramps keep saturation at or below .35, like the references.

## 5. Body types: seams, never scaling

A body type is a set of **seam deltas** from medium. The parts change by repeating or removing whole pixel rows and columns at their **declared seams**, which are plain lines in the part's sidecar. Nothing is scaled, so nothing smears.
- The torso has a height seam at y -12 and width seams at x -3 (the left half moves out) and x 2 (the right half moves out).
- The legs have a height seam at the knee (y -4) and a width seam at their middle column.
- The arms have a height seam at y -12 and a width seam at their middle column.

**At compose time (w63):** a prefab figure of any body (`PrefabDoll.body`: small, stout, medium, lanky, large) refits its torso, arms and legs from their medium drawings by these seams in `PartOps.fit`: `Assets/parts/bodies.json` `seams` (canvas rows and columns of the medium part: torso `h 4, wl 3, wr 8`, legs `h 3` (the sidecar's knee), arms `h 3, w 2/1`). Nothing is scaled and no variant file is needed; heads, hair, helmets, weapons, boots and gloves ride the rig's points (a small body wears the standard head until a small head part exists). The feet stay on row 30 (46 on the 48 cell) for every body: `docs/sprite-ref/bodies.png`. A body's own drawing is still allowed: `python3 Util/parts.py derive <medium part> --body stout` writes the derivation as a starting point, and `parts.py check` fails a variant that differs from it unless its sidecar says `"retouched": true`.

The anchor table follows from the same deltas (`rig()` in the script). The generated variant is then a starting point: a person or a builder retouches it and saves it as that body's own file. A seam may not cross a diagonal feature, such as the duelist's strap (the checker flags a seam line whose colour runs shift between neighbours).

| body | cell | torso w, h | leg h | arm h | limb w | head | neck | eyes | reference (measured eyes) |
|---|---|---|---|---|---|---|---|---|---|
| small | 32 | -2, -4 | -2 | -2 | 0 | small: 7x6, 1x1 eyes | -10 | -13 | halfling (-13) |
| medium | 32 | 0, 0 | 0 (7 rows) | 0 (7) | 0 (3 px) | 8x8 | -16 | -19 | Journeyer (-19) |
| stout | 32 | +3, -1 | -2 | -1 | +1 | 8x8 | -13 | -16 | dwarf (-16) |
| lanky | 32 | -1, +2 | +2 | +3 | 0 | 8x8 | -20 | -23 | wizard (-23) |
| large | 48 | +5, +3 | +3 | +3 | +1 | 8x8 | -22 | -25 | golem-white (wide), ice golem (tall) |

Points per body: hip_l is (-4 - wl, -6 - leg delta) and hip_r is (1 + wr, the same y). wl is half the torso-width delta, rounded down, and wr is the rest. The shoulders are (-5 - wl) and (4 + wr), on the row under the neck; the waist is (0, -7 - leg delta). In the Fire Emblem way, heads keep their size on every body but the small one. Monsters that aren't humanoid keep their own `slots` and `rig` (the existing `Paperdoll.slots` and quadruped support).

The sample (review row 5) shows the duelist's own torso, arms, legs and sword on small, medium and large. The small body wears the user's halfling head and hat, since a small head is its own part.

## 6. Animation: frame tables

A **frame table** is data, the same for every body type:

```json
{"walk": [{"torso": [0, 0], "leg_l": {"lift": 0}, "leg_r": {"lift": 0}, "arm_l": {"pose": "down", "d": [0, 0]}, "arm_r": {"pose": "down", "d": [0, 0]}, "weapon": {"orient": "nne", "z": "over"}}, ...]}
```

- **Offsets** (`d`, `torso`, `head`) are whole pixels, applied to a part and its children.
- **Head poses**, the way arm poses work: `head: {pose: "back"|"down", face: "mouth_open", d}` (or a bare `[dx, dy]`). A head, hair or helmet draws a pose as its own PNG (`<part>-back-ai.png`, `<part>-mouth_open-ai.png`, both together `<part>-back-mouth_open-ai.png`), listed in its `.tres` `poses`. It picks pose-face, then pose, then face, then its rest drawing; a part that doesn't draw the pose is moved by the pose's offset instead (`anims.json` `head_poses`: back -1 y, down +1 y), so any head plays every table. The face is pixels, never text: the duelist's helm opens a 2x2 black mouth under the visor and drops its jaw a row (the eye material, as slits are).
- **`lift` n** removes n rows at the leg's knee seam, so the foot rises and the hip stays put. The seam that reshapes a body also walks it.
- **Arm `pose`** is `down` (as drawn), `up`, `out` or `fwd`. `up` and `out` are derived losslessly: `up` flips the arm about the shoulder row and `out` transposes it about the shoulder. `fwd` (foreshortened toward the viewer) is hand-drawn. Each pose carries its own hand point.
- **Weapon `orient`** names where the tip points, 16 compass names. The rest drawing gives 8 by flips and a transpose about the grip (`nne nnw ene ese sse ssw wnw wsw`). A class may ask every weapon of it to draw more (`weapons.json` `drawn`): blade and dagger draw `ne`, the 45° slash (the derived `ene` read as a thrust, Q6), and its flips give `nw se sw`. A weapon that lacks a drawn orientation swings at the nearest one it can make (`PartOps.orient_source`); the checker fails it. The grip lands on the frame's hand point, and the hand draws over it.
- **The cell holds the whole figure.** No frame draws past its 32 px cell (the tile and the texture), swing included: the frames are tuned to fit, and there is no overhang margin (w63; a margin would mean larger textures and an offset on every unit sprite). `prefab_test` and `parts.py anims` fail a frame that spills.

**Weapon classes** fix the hand, the rest orientation and the per-frame orientations: `blade`, `heavy` (axe, hammer), `polearm`, `bow`, `staff`, `dagger`, `unarmed`, `tome`, `shield`. A new weapon is drawn at rest on the 24x24 canvas with its grip at (12,12) (room for a 12 px reach in any orientation), the same place as every weapon of its class. It then uses the class's tables unchanged: "create and rig a bow like a sword" is one drawing plus `class: bow`. The checker holds each weapon within its class's length band:

| class | length (px) |
|---|---|
| blade | 9 to 14 |
| dagger | 5 to 8 |
| bow | 12 to 16 tall |
| staff | 18 to 26 |
| polearm | 20 to 30 |

| animation | frames now (later) | content |
|---|---|---|
| idle | 2 (4) | breath: torso and children +1 y on frame 2 |
| walk | 4 (6 to 8) | contact, leg_l lift 2 with torso -1 y and the arms counter-swing ±1 y, contact, leg_r lift 2. Later, half-lifts (lift 1) fill in to make 6 to 8 frames |
| attack.blade | 4 | an overhead chop: wind-up (crouch, torso -1,+1, arm up, `nw` under, behind the head), over (arm up, `ne`), chop (arm down, `se`, torso +1,+1, leg_l lift 1), recover (rest) |
| attack.heavy | 4 | wind-up over the head (arm up, `nnw`), drop (`ese`), impact (`sse`, torso +1 y, fx), recover |
| attack.polearm | 4 | draw back (torso -1 x), thrust (arm out, `ene`, torso +2 x), hold, recover |
| attack.bow | 4 | raise (off hand out, bow `n` rest), draw (main hand back, -2 x), loose (fx arrow), recover |
| attack.staff / tome | 4 | as cast, with the staff `nne` raised |
| attack.unarmed | 4 | guard (arms fwd), punch (arm_r out), follow, recover |
| hurt | 2 | recoil: torso -1,+1, head `back` -1 x, arms up 1, the blade knocked to `nnw`; then head `down` |
| cast | 4 | gather (crouch, arms up 1), raise (both arms up, weapon `ne`), release (off arm out), recover |
| celebrate | 4 | sword arm up at `ne`; a hop with both arms up (all parts -1 y); hold; settle |
| debuffed | 2, looping | slump: head `down`, torso +1, bent knees (lift 1, d +1, so the feet stay down), arms hang, blade drooping `se`. The state shows visually, never as words (the user) |

**Actions and emotes** (w63; the user, 12-14: "a berserker buffing should drop their arms, kick their head back and scream"). They read with no words, and any figure plays them:

| animation | frames | content |
|---|---|---|
| roar | 4 | inhale (crouch, head `down`); kick back (torso rises 1, head `back` + `mouth_open`, arms drop, blade hangs `sse`); hold (head 1 higher); shake (torso +1 x) |
| alert | 4, fast | startle (crouch, mouth open, arms up 1); hop (all -2 y, head back, off arm up, sword arm out); land; on guard (sword arm out) |
| defeated | 4, held | buckle (bent knees, head down, blade `se`); kneel (legs lift 3 with d +3, torso +3, blade lying `wsw`); slump (torso +4, head lower); head hangs |
| taunt | 4, looping | chin up (`back`), sword resting across the shoulders (arm up, `wnw` under), the off hand beckons (out, up) |
| laugh | 4, looping | head back, mouth opening and closing, shoulders bob ±1, off hand at the belly |

**Which action a skill plays** is data (`anims.json` `actions`), read by one lookup (`DollLook.action`, called where Battle already played `attacking`): the first rule whose words all hold, else `fallback` (`cast`). A word is a tag, kind or posture the skill fits (`Skill.fits`: `offensive`, `supportive`...), `role:<class id>`, or `!word`. The rules now: `rage` → roar; `role:berserker` and `!offensive` → roar; `jump` → alert; `gossip` → laugh; `unease` → taunt; `offensive` → attacking. New content joins by its tags. A figure without the action's frames (the cut `Units/*.tres` sheets) plays `attacking`, as every skill did before; a dressed figure carries every animation by its own name.

**No facings, ever** (the user, 12-14). Every figure faces front; the effort goes into more actions and emotes instead.

Godot side (the next card, not built here): `Paperdoll` takes the frame tables, points and ramps in place of `RIG`. A prefab unit exports body, head, hair, helmet, skin ramp, armor set and weapon (its class picks the animation set), so encounters can be dressed in the editor as the user asked.

## 7. Files and names

```
Assets/parts/<slot>/<name>-<body>[-<pose>][-ai].png   one canvas; no <pose> for the rest pose; weapons: <name>[-<orient>][-ai].png
Assets/parts/<slot>/<name>[-ai].json                  sidecar: title, ai, materials (+ region masks), seams, hand points per pose, covers, class
Assets/parts/ramps.json                               material -> named ramps
Assets/parts/rig/<body>.json                          points (generated from the deltas; checked)
Assets/parts/anims.json                               frame tables per animation and weapon class
```

- Names are lowercase with hyphens and contain no `?`, so they are safe on Windows.
- AI-made or AI-cut art carries `-ai` in the file name, `ai: true` in its sidecar and " ??" after its shown name until a person reviews it. Removing `-ai` is the sign-off.
- Derived variants (other bodies, orientations) keep `-ai` until reviewed, even when cut from the user's pixels.
- The w49 `Parts/` set is retired once the new set lands (question 4).
- The sample lives in `Assets/parts-sample/` (22 PNGs plus `rig-ai.json`), named `<unit>-<slot>-medium-ai.png` and `duelist-sword-<orient>-ai.png`.

## 8. What a checker verifies (`Util/parts.py check`, to build)

1. The canvas size matches the slot, body and pose, and no pixel falls outside it.
2. Alpha is only 0 or 255.
3. Every colour is a tone of a sidecar material. The colour caps hold: 4 materials and 12 colours per part, 24 per figure.
4. Tone steps are ΔV .04 to .10, and each ramp spans at most .25. `deep` covers at most 8%; pure black appears only on eye or slit pixels.
5. The head has its eyes exactly at the eye pixels (1x2, or 1x1 for small) and no other pixel that dark.
6. The weapon's grip pixel (12,12) is opaque. Its length is within its class's band.
7. The seams don't cross diagonal runs. Each body variant equals its seam derivation, or is marked `retouched`.
8. Every animation table names only poses, orientations, head poses and faces that exist. A weapon draws every orientation its class lists in `drawn`, and every pose a `.tres` lists has its PNG.
9. A file name has `-ai` if and only if the sidecar has `ai`, and no file name contains `?`.
10. Folk figures pass the artifact gate: `python3 Util/folk_qa.py check` (breaks, specks, holes, off-ramp colours, jitter, drift, clipping, limb parity, fused legs, one-sided light); codes, thresholds and fixes in `docs/sprite-qa.md`.

## 9. Open questions for the user

1. **Medium height.** Medium is the Journeyer: eyes at -19 and a 24 px figure. The duelist and archer measure 20 to 22 px, so the sample adds a skirt row and a thigh row to the duelist (two seam rows). Is 24 right, or 22?
2. **Recolor.** Is the indexed ramp right, compared with literal two layers? And which named skin ramps do you want? (The sample makes umber and pale from the Journeyer's.)
3. **Facings.** Answered (12-14): no facings, ever; more animations instead.
4. **Old art.** Should the AI-drawn w49 parts (`Parts/`, the `-ai` Demonologist, Garbulon Priest and Wolf sheets) be discarded once this set has parts for them?
5. **Your references.** Are the duelist (`unit-duelist-sword`, not `WanderingDuelist`) and the golem (`monster-golem-white`) the units you meant?
6. **Weapon orientations.** Host default (12-14): hand-drawn diagonals for blade slashes, built as the class's `drawn` orientations (section 6).

## 10. UV-mapped animation (w65; the method: `docs/plans/animation-direction.md`)

The body moves by hand-drawn frames whose pixels are **texture coordinates**, not colours; small flat textures dress them. Proof: the Journeyer walk, `docs/sprite-ref/uv-walk.png` and a GIF per figure (1x and 4x) in `docs/sprite-ref/uv-walk/`.

- **Base:** `Assets/uv/<anim>-<body>-ai.png`, one 32x32 cell per frame (origin O as in section 2). Each opaque pixel is (R = u, G = v, B = region): skin 1, cloth 2, leather 3, boots 4, gloves 5. Its sidecar holds per-frame anchors relative to O: `neck`, `hand_l` and `hand_r` (`[x, y, grip]`: the hand's outer top pixel, and a grip turn in 22.5 degree steps from the weapon class's rest), `foot_l`, `foot_r`, and the `seams` rows (leg, torso) a body type is derived at.
- **Drawing it:** `Assets/uv/walk-medium-ai.txt` is the drawing, one letter per body part per pixel (n t b s, L R h H, l r k K f F). `python3 Util/uv.py bake` gives each pixel the texel of the same part in the `rest` block, row for row and pixel for pixel in order, so a foreshortened arm or a bent leg reads its own sleeve and knee; the anchors come from the letters. Edit the drawing, not the PNG.
- **Texture:** `Assets/uv/outfit/<name>-ai.png`, 16x24, laid out as the rest figure from neck to feet (u = x + 8, v = y + 16; row 17 holds the bent knees). It's drawn in ramp tones, with a sidecar naming the materials like a part's, so `recolor.py part` and every style apply. An outfit covers every texel its bases use. An overlay (`"regions": ["boots"]`, such as `boots-tall-ai`) covers only its own, and figures stack textures bottom to top: the topmost opaque texel wins.
- **Skin is a ramp:** bare skin is drawn in the tan tones and takes the figure's `skin` ramp, as do the head, the hair's fringe and the eyelids.
- **Layers on anchors:** the head (8x8) at neck + (-4,-8); the eyes (`Assets/uv/eyes/eyes-{open,half,closed}-ai.png`, 4x2) on the head's eye pixel; hair or helmet (12x12) at neck + (-6,-10) (`covers` as in section 3); a weapon's grip on its class's hand. The weapon draws **under** the body by default, so the arm and fist cover the blade's root and grip; a frame with `"weapon": "over"` draws it on top and re-closes the gloves region over it.
- **Body types:** `python3 Util/uv.py derive <base> --body lanky` repeats rows at each frame's seams with `parts.seam_px` (the seam tool of section 5); the anchors above a seam rise with it. The texels are reused, so every outfit fits every derived body. A derived base must equal its derivation unless its sidecar says `"retouched": true`.
- **One composer, two runtimes:** `Util/uv.py compose` (reference) and `UvFigure.compose` in Godot (`PartOps.uv_lookup` plus `PartOps.recolor`, an Image pass cached by the caller, no shader). `Tests/uv_walk_test.gd` holds every figure spec in `Assets/uv/figures/` pixel-equal to its Python strip.
- **Checked** (`parts.py check` runs `uv.check`): u and v on the texture, known regions, one region per texel, every outfit covering the base's texels, the hands' anchors on hand pixels, derived bases current, figure specs resolving, and the reference strips fresh.

## 11. The user's rules of 2026-12-16 (verbatim in `docs/agents/answers-2026-12-16.md`)

- **Scale:** 24 px figures in 32 px cells (F276).
- **Shoulders are soft:** "straight lines look unnatural for most units". The shoulder line steps down at least one pixel within 2 px of each end, so no shoulder top runs flat across the torso's full width. The torso's top corners are open (transparent) or `shadow`. Only `formal` sprites are exempt. The checker should flag a straight shoulder row of 4 px or more on a non-`formal` torso or UV base.
- **Sprite tags** (composable and inherited, like Gambeson's skill tags: a sprite's tags plus its parents' tags pick which rules apply and at what weight):
  - `formal`: an exception sprite. The rules here hold loosely (straight lines and symmetry are allowed).
  - `messy`: the rules apply more strictly and more actively (the checker weights them up).
  - `monster`: unnatural, almost glowing yellow eyes. The eye ramp is bright yellow, its `light` tone near white, with no `deep` pupil.
  - `Olent` = `formal` + `monster`.
  - `Astera`: named by the user, not yet defined (a question in follow-up.md).
- **Head tilt:** a head looks 1 px in any of 8 directions (n, ne, e, se, s, sw, w, nw) to follow movement, jumps, other animation and the targeting cursor. It's an offset of the head layer (and its hair, helmet and eyes) on the neck anchor, with no new art. `back` and `down` stay drawn poses for the bigger tilts.
- **Flip, don't draw twice:** a sprite is drawn facing one side and mirrored when it moves past the neutral x. Handedness swaps with the flip ("handedness be damned").
- **Dye anything, live:** every part, outfit and effect must recolor in Godot at runtime to *any* colour, not only to the named styles. A dye is a ramp built from one picked colour, keeping the tone steps of section 2, so the shading survives. Skills and items can recolor their effects the same way (e.g. the user's Ring of Blue Blazes turns fire effects blue).
- **Generation weights:** the user wants rules measured to the pixel ("how long are arms for normal units? how busy is the palette? total pixel number of left leg in high rated leg sprites?"). Measured statistics from the user's own sprites, per tag, become the weights an algorithmic generator and the checker score against. See `docs/plans/sprite-metrics.md`, to build.

## 12. Body parameters (w71; the user, 2026-12-17: "parametize different aspects of sprite dimensions / modifiers for types sizes etc")

Every proportion, anchor offset, animation detail and checker limit is a **named parameter**. Nothing is a constant in code.
- **Registry:** `Assets/parts/body_params.json`. Each parameter has a region, a kind (delta, vec, choice, limit), a base and a doc line. There are 36, including a `grip.*` family.
  - **Shape:** head, neck_h, shoulder_w, shoulder_drop, shoulder_slope, chest_w and chest_h, waist_w, hips_w, arm_upper_h, arm_lower_h, leg_upper_h, leg_lower_h, limb_w, feet_w.
  - **Anchors:** `anchor.*` offsets.
  - **Animation:** `walk.arm_turn`, `walk.stride`, `idle.bob`, `twitchy.amp`, `grip.<anim>`.
  - **Limits:** `limit.shoulder_flat_cap`, `limit.shoulder_flat_warn`, `limit.eye_gap`, `limit.figure_h`.
- **Layers, in order:**
  1. the body type (`bodies.json` `bodies.<b>.params`);
  2. sprite tags, inherited (`sprite_tags.json` `params`: `masculine` and `heavy` carry the 4 px flat-shoulder cap; `neutral` and `femme` carry shoulder_drop 1 and shoulder_slope 1);
  3. a per-figure or `UvDoll.params` override.
  Deltas add up; for a choice or a limit, the last layer wins. The flat-shoulder cap is an upper limit, never a requirement (the user, 12-17).
- **Derive** (`Util/uv.py`, Godot `BodyParams` and `UvFigure.derive_frame`, pixel-equal):
  - Each pixel's part comes from its texel.
  - Row seams set lengths (neck, chest, upper and lower legs, upper and lower arms); column seams set widths (chest, waist, hips; shoulders move the arms).
  - Shears give arm swing and stride. Anchors ride their seams, and anchor offsets apply last.
  - Retouched bases are left as drawn. The cache key is the parameters a base reads.
  - Arms lengthen by vertical seams, so an arm held out sideways gets thicker, not longer.
- **The prefab path** keeps its five-key delta as a projection of the parameters (`body.delta()` / `BodyParams.delta()`).
- **Checker:** limits are read from the parameters, and a failure names them, e.g. "shoulder flat run = 4 px, limit.shoulder_flat_cap = 4".
- **Corrections in plain words:**
  - `Util/body.py` (`show`, `set`, `words`, `sheet`, `check`) and the vocabulary `Assets/parts/body_words.json` map region words and direction words to parameters.
  - The `body-tweak` skill turns a sentence ("neutral waist is too wide") into `body.py set` calls, then redraws `docs/sprite-ref/bodies-params.png` and runs the checks.
- **The table of values per layer** is in `docs/plans/w71-body-params.md`.

## 13. Rigs, pieces and the Tavern (w72; the user, 2026-12-23: "a player/human friendly system for custom units / more modular armor system", monster heads "swappable ... modular for variants", and the Tavern)

- **A rig is a body plan in data:** `Assets/rigs/<rig>.json` (`python3 Util/rig.py show <rig>`).
  - It names the drawing letters (each a body part and a region), the texture layout (`rest`), anchors and seams (rules on the letters, found per frame at bake), the body parameters, the derive ops that apply them at seams, body types, piece slots and their stacking order (`layers`, `slots`), the parts that ride its anchors (`anchored`, with `under` and `on`), the poses those parts take, its bases and, for non-humanoids, its animations and `plays` (attacking, heavy, agile: a beast's bite, pounce, claw).
  - `humanoid.json` describes the UV humanoid; its bake, anchors and derivation stay the hand-written ones (`derive: "humanoid"`), so no humanoid pixel changed.
  - `canine.json` is the first other rig: wolves, dogs, foxes. A new body plan (feline, ungulate) is a new file and drawings, not new code.
  - A drawing for a rig starts with `rig <name>`; `frame <name> head=<pose> tail=<pose>` sets the riding parts' poses. `Util/uv.py bake` hands it to `Util/rig.py`.
  - Godot: `addons/paperdoll/uv_rig.gd` (UvRig); UvFigure hands any non-humanoid figure to it. `Tests/uv_walk_test.gd` holds every figure spec pixel-equal to `Util/rig.py`/`Util/uv.py`.
- **Pieces** are texture layers for one slot: `Assets/uv/pieces/<rig>/<name>-ai.png`, the rig's texture size, painting only the texels of the slot's letters (`uv.py check` fails a stray texel), with a sidecar (`kind: piece`, `rig`, `slot`, `materials`) and a SpritePart `.tres`.
  - Humanoid slots, bottom to top: outfit, legs, torso, boots, gloves, over. Canine: coat, barding, collar. The older outfits are pieces in the outfit slot.
  - Parts that ride anchors: on the humanoid the prefab head, hair, helmet and weapon parts; on a rig its own (`Assets/uv/parts/<rig>/`), each with a `joint` and `points` (a head's `crown` carries horns), a pose a sibling PNG `<stem>-<pose>-ai.png`.
  - Monster heads swap: a head is a part on the neck anchor, so a pup head, a wolf head or a horned one goes on the same body (`Dolls/uv_wolf_pup.tres`).
- **UvDoll dresses without touching the spec:** `pieces` (its own, set in the Inspector or the Tavern), `colors` (any colour per material, a dye), `dye` (ramp names), `bare` (anchored slots left empty), `body`, `params`.
  - What a unit equips comes over that: an item's `parts` may hold pieces and parts beside its w49 parts (`python3 Util/figure.py wear <item> <pieces>`); `Paperdoll.takes` lets each kind of doll take only its own.
  - The Inspector previews a UvDoll as it does a PrefabDoll.
  - A roster member's look is kept as `figure` in its `Unit.to_dict` and put back by `Unit.from_dict`.
- **Tools for people:** `Util/figure.py` (`pieces`, `new`, `new-piece`, `template`, `wear`, `tres`, `check`); `docs/guides/custom-units.md` walks through a new unit, a new piece and a new monster variant.
- **The Tavern** (`Scenes/tavern.tscn`, `Scripts/Tavern.gd`), through a door in Home, dresses a roster member: slot list, a grid of what fits each slot shown on the figure, colours as ramp swatches plus a colour wheel with hex. In the editor it also builds figures on other rigs and saves a doll file.

## 14. Folk figures: posed, styled, flinching (w72-folk; the user, 2026-12-23: "not liking how stiff these are, especially arms and torso", "component based animation system with blend of applied effects and bespoke animations")

- **A skeleton, not drawings.** `Assets/rigs/folk.json` (derive `pose`) lays out a 16x24 texture with an upper arm (u U), forearm (a A), hand (h H), thigh (i I), shin (k K) and foot (f F) on each side beside the torso (t), belt (b), hips (s) and neck (n). A frame is a pose: `al`/`ar` [upper arm, forearm] and `ll`/`lr` [thigh, shin] in degrees from straight down (positive toward screen right; a third and fourth number shorten a half, as a knee raised toward the viewer), `lean`, `turn`, `x`, `air`, `head`, `look`, `eyes`, `w` (the weapon's angle), `over`, `back` (arms behind the torso, a step darker), `gleam`. The lowest foot stands on the ground, so a stride bobs by itself.
- **Skinning.** `Util/folk.py skin` lays each bone's texels along it: a steep bone keeps whole rows (each row its width, shifted), a flat one whole columns, so a lean is a shear and texels never rotate into mush. The blue channel carries the region plus flags (16 upper body, 32 shaded, 64 torso). `addons/paperdoll/uv_folk.gd` does the same in 64-bit floats, pixel for pixel (`Tests/folk_test.gd` compares all 15 baked strips and the figures in `Assets/uv/folk/figures/`).
- **Bodies.** small (halfling), stout (dwarf), medium, tall (elf), large (orc): bone lengths and widths. The same pose plays on every body.
- **Styles.** steady (a soldier), nimble (a skirmisher: springy, wider swings), heavy (a brute: planted, swaying). Each is idle, walk, walk_in, walk_out, run, run_in, run_out, attack, thrust, slam, cast, flourish, dodge, hurt, ready, ready_in, ready_out, guard, triumph, debuffed, defeated, 4 frames each (leads 1 or 2). A style may be `like` another with `amp` scaling the motion, and draw its own walk. `UvFolk.tables` maps them onto the unit states, the weapon's attacks and the flourished `!` names; `Unit.animate` plays a lead (`UvFolk.lead`) before a walk, run or ready and after one.
- **Live effects.** `effects` in the rig file (spike, hit_left, hit_right, flinch) are steps of pose changes laid over whatever frame is playing (`UvFolk.pose_plus`: numbers add, look and eyes replace). `UvDoll.live_texture(anim, frame, fx)` skins one on the spot (cached); `FolkFx` shows it over the sprite while the animation goes on underneath; `Unit.wince(kind)` starts one, and a unit winces from every blow it takes (`taking_hit`): a trap's (tag `trap`) is a spike, a unit's a wince away from its side of the screen.
- **Colour slots.** The rig's `colors`: eyes, skin, armour primary (`armor`), secondary (`armor2`), tertiary (`armor3`), boots, pants, shirt, hair, accessories. Folk pieces paint in those materials (`Assets/parts/ramps.json`), so each recolours on its own and the Tavern shows all ten rows.
- **Pieces and heads.** `Assets/uv/pieces/folk/`: a bare body, shirts, pants, boots, gloves and gauntlets, accessories, body armour, arm armour (pauldrons, vambraces, full plate) and leg armour (cuisses, greaves, tassets, full plate) cover some or all of each limb; robe and tabard go over. Folk wear the humanoid's heads, hair, helmets and weapons, and heads taken from the unit art (`Assets/uv/parts/folk/`).
- **Harvesting the unit art.** `python3 Util/folk.py harvest-torso <unit png> --id <id> --box x,y,w,h --materials armor,armor2 [--sleeves]` samples a torso into the layout and splits its colours into those materials by brightness; `harvest-head <png> --id <id> [--box]` keeps a head's hair and face, finds its eyes, paints them over and records `joint`, `eye_at` and `eye_gap` so the eye layer sits on them.
- **Presets.** `Assets/uv/folk/presets/*.json`: whole looks after the unit art (dwarf warrior, halfling rogue, elf archer, orc brute, knight, sellsword, hedge mage, ranger). The Tavern lists them first; one replaces what was picked.
- **Tools.** `python3 Util/folk.py bake` (after editing poses), `compose`, `sheet` (`docs/sprite-ref/folk.png`), `check` (run by `Util/uv.py check`).

## 15. Folk at run time: posed live, 8 stages, hair, weapons, modifiers, Bioforge (w72-runtime; the user, 2026-12-23: "animations are now **runtime transforms on sprites**", "go all in on godot animation", "upgrade to 8 frames, again each representative of state of motion", "for hair 4 directions with two degrees of jostle")

- **FolkBody** (`addons/paperdoll/folk_body.gd`, a `Node2D`): every joint is an exported property (lean, turn, shift_x, air, each arm's upper and fore angle and whether it is behind, each leg's thigh and shin, tilt, gaze, eyes, head offset, hair_dir, hair_degree, weapon angle, weapon over). An `AnimationPlayer` keys them, the Inspector edits them, and the body is skinned and dressed when one changes (a frame is kept per pose). `FolkBody.to_animation(fig, name)` turns a style's animation into a Godot `Animation` (a discrete track per joint); `from_animation` reads one back as folk poses. Its `wind` and `modifiers` lay over whatever the joints say, and `fx` takes a live effect.
- **8 stages.** Every main animation is 8 frames, each a stage of the motion (`stage`), saying where the weight is (`weight`: l, r, both, none) and the body's high or low moment (`gravity`). Walks: contact, down (the stance knee bends: the low point), passing, up (the back toe pushes off: the high point), then the other foot. Runs: contact, down, passing, flight (both feet off the ground). Attacks: anticipation, wind-up, swing, strike, impact, follow-through, recoil, recover; the others have their own (folk.json `_stages`). Frame rates doubled, so a cycle takes as long as before.
- **Hair jostle.** A frame's `hair: [up, down, left or right, 1 or 2]`. Hair that hangs past the eyes swings from the eye row, the lower the more; hair that stops above them moves at its top (a tuft bouncing). 1 moves the ends a pixel; 2 the ends two and the middle one. A gap left inside is closed with the hair beside it. A harvested head's hair is its hair tones that also colour its top two rows (its jaw's outline and a collar stay). A foot touching down jostles the hair up; a run trails it behind. A unit's wind (`UvDoll.wind`, `FolkBody.wind`) blows it its way, 2 then 0 frame by frame (rustling); a modifier adds to it, scales it (stealthy and dazed halve it) or sets it. `Util/folk.py jostle` is the reference.
- **Head tilt and gaze.** `tilt` 0 to 15 (22.5 degrees each, counterclockwise from screen right): the head nudges a pixel and its layers squash toward the turn; all 16 draw apart. `gaze` 0 to 15 moves the eyes alone (between two compass points the eyes split, a glance); `gaze_add [dx, dy]` nudges them (an untrained fighter's eyes drop a pixel).
- **Weapon arm sets** (folk.json `weapon_sets`, `weapons`): a weapon's class picks how the arms carry it. Greatsword: rests on the shoulder walking, held straight up and close running. Heavy (two-handed axe or hammer): across the body, swung overhead. Staff: a walking stick on the walk, both hands on the run. Bow: raise, raised, draw, drawing, apex, initial release, full release, return. Standard (sword, one-handed axe or hammer): the style's own arms.
- **Modifiers** (folk.json `modifiers`, `UvDoll.modifiers`): rules by who the unit is, each naming animations and frames, then add, scale and set. dazed (weapon as low as it goes), untrained (off balance: the back leg lifts and the eyes drop on the strike), trained, expert (no balance lost), stealthy (hangs low), attentive (stands tall).
- **Bioforge** (`Scenes/bioforge.tscn`): pick a style, weapon set and animation; step its 8 frames (each shows its stage, weight and high or low point); drag the elbow, wrist, knee or ankle to turn the bone above it, or type angles; set the frame's hair jostle; try a wind, modifiers and live effects; Save frame writes folk.json (then `python3 Util/folk.py bake`), Export animation writes `res://Animations/folk/<style>_<anim>.tres`, Copy pose gives frame JSON for an agent. Its Paint tab paints armour texels on the folk layout, slot by slot, in the ten colour materials, live on the body, and saves a piece (PNG, sidecar, SpritePart).
- **Held poses on units** (`Unit.hold_pose(change)`, `Unit.look_toward(point, turn_head)`, `Unit.release_pose()`): any pose keys kept on a unit at run time over whatever it plays (a gaze at a target, a tilted head, a wind); winces play over it (`FolkFx.hold`).
- **Heads 1 to 1** (the user: "unit heads should be 1 to 1 with originals when you add head, hair, hat/helm"): `python3 Util/folk.py split-head <id>` splits a harvested head into `<id>-face` (the scalp under the hair in the skin's tone) and `<id>-hair`, both by the head's joint; together they are the head, pixel for pixel (tested for every harvested head). A hair or helmet with a `joint` sits by it, so another unit's hair goes on as the original sat. The presets wear the split pair.
- **Hips** cover the thighs' tops: each body's hem is a pixel longer and as wide as the legs.
- Tests: `Tests/bioforge_test.gd`; the Python reference and Godot still agree pixel for pixel (`Tests/folk_test.gd`).

## 16. Folk round 2: builds, species, idioms, faces, emotes, materials (w72-round2; the user, 2026-12-24: "can I adjust thickness of limbs?", "differentiate between animation style and species / body type transforms", "create composable animation idioms for common movements ... as tags", "units should have *subtle* facial details", "material tags may change movement behavior and appearance at runtime", "on a hit, unit flashes red with deepness depending on severity")

- **Builds, species, idioms, weight response:** `docs/folk/body.md`. A figure's `build` overrides limb and torso widths and lengths; `species` (human, dwarf, elf, halfling, orc) sets the body type apart from the movement style; folk.json `idioms` are 18 tagged building blocks with motion data, and `routines` are animations built from them; parts respond to a frame's motion by their weight.
- **Faces, eyes, emotes, reactions:** `docs/folk/face.md`. Subtle nose and mouth shading (pose keys `mouth`, `nose`, `hat`), eye variants wide, squint and droopy, folk.json `emotes` (spooked, sleepy, relief, cheer, headache, fear, reeling, gratitude, scorch) with a strength, and `Scripts/FolkReact.gd` scaling the red hit flash and every reaction to the impact against the unit's health or stat.
- **Material tags:** `docs/folk/materials.md`. fabric, metallic, dirty, clean, drained, soaked, damp, dripping, bleeding, rigid, bouncy, flowing on a part, slot or colour material; `Unit.wound(part)` and `Unit.wet(slot)`.
- Python and Godot still draw every figure pixel for pixel; new figures `d-species` and `d-materials` cover builds, species, the weight response and every material tag.
- **Feet, robes, knees, sampler** (the user, 2026-12-24: "no flat feet", "long robes cover most of feet, short robes hang over knees, both have fabric", armour "always cover knees"): a body's `foot` is [length, height, instep], two rows over the heel and instep and one at the toe. A piece whose sidecar says `"skirt": "long"` or `"short"` hangs a skirt from the hips over the legs (`SKIRT` flag, dressed only by that piece): long to the feet, short a row past the knees; `robe-long` and `robe-short` carry `fabric`. Cuisses and greaves overlap at the knee. `Scenes/folk_sampler.tscn` (FolkSampler) builds a seeded grid of random heads and torsos (robe, plate, chain, gambeson) with the composed system and plays them as the game does.
- **Firm heads, shading, head turns** (the user, 2026-12-24: "beards are too bouncy", "torsos need more shading", "make sure heads dont disintegrate during movement", "slight shadow shading to components right underneath", head tilt and turns "as part of movement"): hair with the face under it in its column holds still as the rest jostles (`held_still`, a beard, hair over the scalp); a tuft never drops over the eyes; a split head draws its eyes over its hair. After dressing, the torso's edge columns go a tone down and each part casts a faint line (a quarter darker) onto the part beneath (`shaded`: far arm, legs, trunk and skirt, near arm, head). Python now draws `tilt` and `gaze` too, and 82 frames turn the head or eyes (folk.json `_head_turns`).
- **Polish 2** (the user, 2026-12-24: "torsos lack detail", "hair is separate component ... can cover face partially while moving", head swivel "one pixel at a time", "heads are a little blocky", the sword arm "behind", the other "in front"): the sword arm (ar) is the far arm in every pose (`_arms`); hair draws over the eyes again (strands may cross the face; tufts still stay off the eyes); calm animations move the head a pixel at a time (an idle glance turns slightly, then fully); each harvested head's outer corner pixels are trimmed (head, face and hair alike, still 1 to 1); the generated cuirass (ridge, gorget trim, riveted fauld), gambeson (quilting), robes and tunic (neckline, folds) have painted detail.
- **Neck and calmer attacks** (the user, 2026-12-24: "a skin color highly shaded neck ... that rests under head", "neck could sit between" the torso's back and front, "head movement too extreme for some attack animations"): each body's `neck` is [length 2, width, tuck 1]; the neck is drawn a tone darker after the torso but under the torso's top texel row (its collar), and the head rests a row down over it, so it barely shows; the layer shadow under the head darkens it further. Attack, thrust and slam tilt the head a step or two at most.

- Polish 3: split hair draws in three layers (a firm core under the eyes, loose strands behind the body and in front of the eyes), harvested heads get a rounder crown, the head no longer sinks over the neck (about 1 px shows), large bodies round their shoulders (body `shoulder_round`, build `broad` -1..2, a Bioforge control), builds take `hand` and `foot` sizes, every lead-in and lead-out from idle is 2 frames, and a `radiating` material tag glows (default #fff3a0) and lights the parts beside it from its side (materials `radiate`: self, near).
- Heads seated: the head sits neck length + 1 rows down, so its cheeks rest 1 px over the torso and the neck shows only in big moves. A tilt no longer squashes the head (that folded rows together and broke heads apart); it nudges the whole head 1 px. Eyes stay on their face when the gaze moves them. The elf head is mirrored to face the right way.
- Whole heads and seated helmets: each harvested face has its scalp filled under the hair (a slightly smaller dome, skin tones only), so a head with no hair is still whole; face+hair still rebuild the head 1:1. A helmet not split from the head is seated on it (its widest, lowest row 1 above the eyes, centred), and the head, hair and eyes stop at its brim. Pose `turn` (-2..2) turns the head 1 px; at 2 the far eye is out of sight (nimble's glance), and an eye that would leave the face stays put.
- Head fixes 5: heads sit 1 row lower (tuck = neck length + 2), lean 1 px back in the run, a gap under the chin beside the body takes the chin's shadow (the head sits on the torso), the green-hair head is mirrored to face right, and the messy and spiky heads' hair moved out of their faces (scalps filled under it).
- Rig overlays: Assets/rigs/<rig>.d/*.json are merged over the rig by name order (Util/rig.py merge, UvRig.merge), so each topic keeps its data in its own file.
- Component system round (Dec 25): five parts merged with their renderer hooks: the live part tree (FolkTree, docs/folk/tree.md; it draws the head from UvFolk.head_stack, shared with frame()), procedural layered hair and beards (FolkHair, docs/folk/hair.md), configurable wizard hats and robes with patterns and hoods (FolkGarb, docs/folk/garb.md; figures g-wizard-gray, h-wizard-fire), face pieces, eyes kept on the face and soft eye emotes (folk_face, docs/folk/face.md), and composed magic casts with charged variants and an energy overlay (FolkCompose, docs/folk/magic.md).
- Round 6: magic effect tags (sparking, embers, lightning, frost, radiant, shadow, arcane, venom; docs/folk/materials.md) mapped to each element's casts, a pulsing dark orb with void casts, cleric and warlock garb (mitre, cap, coif and cowl hoods, circlets, stoles, cord belts, tattered hems, drapes; holy and eldritch patterns) with four figures (j-cleric-*, k-warlock-*), cloth shading on robes, and the pelvis and skirt edges shaded a tone down like the torso.
- Round 7: refinement (ragged hems without holes, hand-drawn hat tips, calmer fire robe, casts only for casters: non-casters' strips 148 frames), the live tree in battle behind `gambeson/folk/live_tree`, Tavern beard/hair/hat/robe choices, two save bugs fixed, two-handed sets (claymore, halberd, maul, bastard sword one or two hands; docs/folk/weapons.md) with off-hand trinkets that a two-handed grip excludes, and lower armour on skirt cloths (fauld, tassets, mail and quilted skirts, war-belt, tabard tail, sword frog; docs/folk/armor.md).
- Review-7 follow-up: posture leans the trunk alone (pose "hunch": torso, neck, head and arms tilt from the belt; hips and legs keep the frame's lean), so posture away from 1 no longer opens joint gaps in the limbs; the short robe's skirt cloth lightened to match its top.
