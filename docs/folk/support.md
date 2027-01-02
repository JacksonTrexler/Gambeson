# Ground items, support, polearms, the chant, witches and reactive trim ??

Round 24 (Jackson, 2027-01-02): "staffs still look like they're glued to a unit's hand instead of the unit being able to support weight
on them ... parameters for how reliant a unit is on them". Tests: Tests/folk_r24_test.gd. Samples: screenshots/tavern/r24-*.

## Ground items

An item tagged `ground` (Assets/rigs/folk.d/72-items.json, from Util/folk_items.py's CATALOGUE) touches the ground and can bear weight:
staffs, the cane, the broomstick, and the polearms (spear, trident, pitchfork). FolkHold.staff_hand accepts `ground` as well as `staff`.

New weapons (Util/folk_polearms.py draws them on the 24x24 nne canvas, grip at 12,12; art in Assets/parts/weapon/*-nne-ai.*):

| Item | Tags |
| --- | --- |
| spear | hand_half, reach, point, ground, spear, throwable |
| trident | hand_half, reach, point, ground, spear |
| pitchfork | hand_half, reach, point, ground, spear, farm |
| cane | one_hand, ground, cane, support, blunt |
| javelin | one_hand, light, point, throwable, reach |
| broomstick | one_hand, reach, staff, focus, ground, broom |

A two-handed ground item at rest (idle and the other `sentry` animations) is stood upright in the near hand like a sentry's spear, the
far arm hanging. Attacks (stab, pole_swing) level it again.

## Support (how much a unit leans on it)

`FolkHold.support_of(fig)` gives 0 to 3, the first of:

1. `params.support` (the Tavern's "Leans on it" picker, a per-unit override),
2. the figure's own `support` key,
3. its tags (82-holds.json `holds.staff.support.tags`: frail 3, infirm 3, hunched 3, elder 2, old 2, limping 2, weary 1),
4. its item (`support.items`: a cane leans 1 by itself).

Each level (tables in `holds.staff.support`, indexed by level) adds:

- `lean` [0,5,8,11] toward the staff and `hunch` [0,5,10,16] over it, the head following;
- `raise` [0,4,6,8]: the hand rides higher on the shaft, the weight on it;
- `foot_dx`: the staff planted further out on the walk;
- `walk_tempo` [1,0.9,0.75,0.6]: FolkRate.tempo_of slows the walk family only.

Tired extras stack on top as before.

## Moves (docs/folk/moves.md; recipes in docs/recipes/folk-moves/)

- **stab**: a straight thrust, one and a half hands.
- **pole_swing**: a wide sweep of a polearm.
- **throw**: wind-up and release. 90-moves.json `thrown {"throw": [3, 4]}` marks the drawings after the release, where the weapon
  layer is skipped (the javelin has left the hand).
- **chant**: eyes closed, mouth muttering, palms out, arms otherwise relaxed, head tilted down so the hair, hood or brim covers more of
  the face. `choose.chant` plays **chant.kneel** at support 3 and **chant.stand** otherwise.

In the game (Assets/parts/anims.json): a skill tagged `thrown` and offensive plays throw; one tagged `chant` plays chant. throw, stab and
pole_swing fall back to attacking, chant to cast.

## Garb

- Robe `wear` 0..3 (FolkGarb and Util/folk_garb.py, pixel for pixel): patches on the skirt cloth and moth holes. 0 draws as before.
- Hats: `witch-classic` (black, wide brim), `witch-wide`, `witch-reactive`. Robes: `witch-dress` (long cut), `cult-black`,
  `coven-worm`, `wearg-faded`, `hag-rags`. Brim, sleeves, pattern and colour come from the usual hat and robe keys.

## Reactive trim (docs/folk/materials.md)

A `reactive=#rrggbb` trim tag draws plain until the unit is buffed, then glows in that colour. Brightness is charge / 4 (55-effects.json
`materials.reactive`: full at 4 buff ranks, more changes nothing). The charge is the sum of the ranks of the unit's helpful effects, or of
one named buff with `reactive@haste=#...`. At run time Unit.charge_tags() feeds DollLook.dressed, and Unit._recharge redresses the doll
when the ranks change.

## Hair

`tail` 1..10 draws a ponytail in the back layer, so the hair's dangle swings it (the Lancin "tassel"). Ramp `platinum`.

## Units (docs/folk/looks.md)

Presets (`python3 Util/folk_looks.py presets`): lancin-soldier, lancin-javelin, wearg (support 3, gnarled staff, faded purple robe),
coven-witch, coven-warlock, coven-mage, coven-hag (worn robes, wands and staves), witch-classic (wide-brim hat, broomstick, long black
dress, green eyes, purple hair, reactive trim).

Kits: Assets/uv/folk/kits/lancin-soldier.json gives weights for each choice (sex female 0.8 / male 0.2, build, hair, skin, weapon ...).
`python3 Util/folk_looks.py kit lancin-soldier 16` writes 16 drawn units to Assets/uv/folk/looks-random/ (not committed).

## Tavern

Animation buttons Stab, Pole swing, Throw, Chant; a "Leans on it" picker when the main hand holds a ground item; a ponytail picker among
the hair rows.
