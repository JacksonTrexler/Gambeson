# Sprite design language (F241, the user, 2026-12-12)

Goal, the user's words: "clean, shaded (but not overshaded) 32 - 16 bit composable and animatable trpg map sprites, so new units and custom designs can be created on the fly by players / procedurally as needed." Read off the better existing sprites (Units/ Recruit, Journeyer, Cleric, Red Mage, Olent Mage, Mountaineer, Wandering Duelist; the arrivals Clay Rogue, Wander Light Ranger, Wander Soul) and written so a rule can draw them: `Util/paperdoll.py` shades by the rules below.

## What the good ones share

| | Units/ best | arrivals (32x32) | the rule |
|---|---|---|---|
| canvas | 20x25 to 24x28 | 32x32, figure 19x24 | cell **24x32**, figure about 12-14 wide, 26-28 tall, feet on row 30 (a row of air above and below) |
| head | 7-8 px wide, 3.5 heads tall | 6-8 px | head **8x8** (small folk 6x6); eyes mid-face |
| eyes | Recruit, Journeyer, Mountaineer: 1 px wide, **2 px tall**, two px between; Olent Mage: glowing yellow, 2 tall | 2x2 or one big white | humans: 1x2 each, 2 px apart; small folk (halflings, small units): **1x1**; colour may glow in shadow (the Demonologist's are ember orange) |
| colours | 26 to 56 on a figure (Recruit 48, Cleric 56) | 9 to 12 | one **ramp of four** per material (outline, shadow, base, light), 2 or 3 materials a figure: 8 to 24 colours |
| outline | none on the soft ones (tone against tone), black on the arrivals | black | **selective outline**: the ramp's deep tone, never pure black, on the lower and right edge; only the shadow tone on the lit upper and left edge, so the figure reads without a hard ring |
| shading | 3 tones, light from upper left | 2 to 3 tones | **three tones and an outline**; light upper left; a highlight is 1 px along the lit edge, a shadow 1 px along the far edge; no dithering, no gradients, no single-pixel noise ("shaded, not overshaded") |
| pose | upright, arms at sides or a held tool | same | neutral stands with arms down; a held thing (staff, spear) is a separate layer in front |

Hue shifts: shadows lean cool (toward blue-violet) and a touch darker, lights lean warm (toward yellow) and softer, so a ramp is never a plain black-to-white scale (`paperdoll.ramp()`).

## Proportions (the 24x32 cell, origin top left)

```
rows  3-4   hair / hood crown       x 7-16   (helmet 10 wide, hair 8)
rows  5-12  head, 8x8               x 8-15   eyes on rows 8-9 at x 10 and 13
rows 12-21  body armor + sleeves    x 6-17   (12 wide: arms hang at x 6-7 and 16-17)
rows 20-23  hands                   x 6-7, 16-17
rows 21-27  legs                    x 7-16   (two 4-wide legs, a 2 px gap)
rows 27-30  boots                   x 6-17
```
A staff stands at x 18 beside the right hand; a cape sits behind at x 5-18. Small folk: face 6x6 at (9,7) with 1 px eyes, the body unchanged for now (a small body is a later set).

## Composition: slots and z-order

Bottom to top: `behind` accessory (cape), **legs** (leg armor), **boots**, **armor** (torso and sleeves), **gloves**, **head** (the face), **helmet** (or hair, or hood), **accessory** (staff, scarf). So a robe covers boot tops, gloves lie over sleeves, a hood frames the face, a staff is held in front.

An **armor set** has defaults for armor, leg armor, boots and gloves, and a helmet only where it has one ("most armor sets have defaults for armor, leg armor, boots, gloves, optional / as needed helmet", the user). A figure names a part of its own for any slot and that beats the set's; `bare` empties a slot.

## Frames and poses

Parts are drawn once, in the neutral pose. The rig moves slots a pixel or two per pose; a part may carry a hand-drawn frame for any pose instead.

| pose | file (Util/anim.py) | rig |
|---|---|---|
| neutral | `<Name>.png` | none |
| left | `<Name>-left.png` | upper body (armor, gloves, head, helmet, accessory) 1 px left, a cape 2 |
| right | `<Name>-right.png` | the same to the right |
| idle 1, 2 | `<Name>-1.png`, `-2.png` | none; the upper body 1 px down (a breath) |

States (`Unit.ANIMS`): default = neutral, waiting = idle 1, 2 at 4 fps looping, attacking = left, right at 6 fps once, hit = left once, investigating = right once. `Paperdoll.frames()` makes these as a SpriteFrames at run time; `Util/paperdoll.py bake` writes the PNGs and `Util/anim.py setup` the `.tres`, so a baked figure is an ordinary unit sprite.

## AI-made art

An AI's sprites carry " ??" at the end of the shown name until a person reviews them (CLAUDE.md, F241). A file name can't hold "?" (Windows export), so the file carries `-ai` (`Parts/helmet/hood_scholar-ai.png`, `Units/Demonologist-ai.png`) and the part's `.tres` has `ai = true`; `SpritePart.shown()` and `ArmorSet.shown()` add " ??". Rename the files and clear `ai` when a person signs off.

Placeholders are not the language either (the user, 2026-12-14: "much of the simplistic / periodic table looking / pawn art was ai placeholders not intended to be part of gambeson's design language"): the lettered pawns (`Util/icon.py unit`), the flat lettered tiles and the letter-mark skill icons stand in for a file until art replaces it. Never copy their look into new art; reach for a cut sprite in `Assets/sorted/` first. The `-auto` names are a good guide but not exact: some bramble, vine and other tile or effect art was filed under `weapon-`, so judge by the picture, not the prefix.

## Adding a part

Draw ASCII in `Util/paperdoll.py` (`PARTS`): `#` main ramp, `+` trim ramp, `e` eye, `.` clear, `odml` and `ODML` set a tone by hand; give it a slot, an anchor on the cell, and colours. `python3 Util/paperdoll.py parts` writes the PNG and `.tres`. A hand-drawn PNG works as well: a `SpritePart` `.tres` with a texture and an anchor is all a part is.
