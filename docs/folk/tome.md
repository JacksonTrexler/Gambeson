# Folk tome, 1.5-handed prayer, planted weapons ??

Jackson, 2026-12-27: "1.5 handed prayer (hands together), tome (chant, read head tilt towards tome) / for 2h weapons have units rest
them on the ground while chanting / praying / casting if they need to gesture with their other hand". His bar: a hand pixel animation
look, 8-frame loops, 2-frame leads, gentle head motion (a tilt of about 1 px), components firmly attached, no orphan pixels.

All of it is composition (docs/folk/magic.md): weapon tweaks, marks on the weapon set and composed animations. There are no new sets.

- Data: `Assets/rigs/folk.d/67-tome.json` (`compose.tweaks` plant, half, tome; `compose.tweak_of`; the tome's animations;
  `grips.plant`), written by `python3 Util/folk_tome.py build`. The same command rebuilds `65-cleric-casts.json` through
  `Util/folk_cleric.py`, which picks up the cleric casts' tome and half frames from `folk_tome.cleric_extras`. To change any of it, edit
  the tables in `Util/folk_tome.py` and rebuild. Don't edit the JSON by hand.
- Art: `python3 Util/folk_tome.py art` writes the open tome's pages (`Assets/parts/weapon/tome-page-{open,turn,turn2}-ai.png`, which
  are pose sidecars with no .tres) and the tome's sidecar keys `"reads": true` and `"pages"`.
- Code: `folk_grip.planted` / `FolkGrip.planted` (a frame's `plant`); `FolkCompose.marks_of`, `tweak_for`, and in `tweaked`: `needs`,
  `replaces`, `for`, `tw_from`, `tweak_keys`, `guard`; `offhand` draws a frame's `book` page. Python and Godot match pixel for pixel
  (`Tests/folk_tome_test.gd`).
- Figures: `s-tome-cleric-ai` (a mace and the tome), `s-tome-caster-ai` (bare hands and the tome), `s-cleric-bastard-ai` (a bastard
  sword in both hands), `s-caster-halberd-ai` (a halberd). `j-cleric-battle-ai` now rests its warhammer, and `j-caster-ai` (a staff and
  the tome) reads from its tome.
- Samples: `python3 Util/folk_tome.py sample` writes `tome-*.png` (8x strips) and `tome-*.gif` (each starts and ends on idle), plus
  `tome-overview.gif`, to `/mnt/project-files/screenshots/tavern/`. `python3 Util/folk_tome.py check` checks frame counts, that every
  grounded frame has the weapon on the ground, and that both hands are on the hilt.

## Planted weapons (tweak `plant`)

`compose.tweak_of` maps the two-handed sets (twohand, pole, maul, heavy, greatsword) to `plant`. The tweak applies to every composed
cast that takes `onehand` (`"for": ["onehand"]`): the cleric casts, the invocations, and the staff casts and the cleric ward through
`tweak_keys`. In those casts the near hand casts as it does for a one-handed weapon (each frame's `tw.onehand` is used: `tw_from`),
and the far hand rests the weapon on the ground:

| frames | the weapon |
|---|---|
| lift (in, 1 of 2) | `plant: {mid}`: held in both hands at the kind's mid turn, on its way down |
| gather ... follow | `plant`: resting on the ground, held by the far hand at the pommel or shaft |
| ease (out, 1 of 2) | `plant: {mid}`: lifted in both hands |
| settle (out, 2 of 2) | the weapon set's own idle arms (`guard`), so the cast ends in the two-handed guard |

`folk_grip.planted` solves the far arm so the weapon's lowest pixel at that turn stands on the ground row (`grips.plant.ground`, -1
in cell anchors, the feet's lowest row). It tries the kind's turns in order. At each turn it puts the hand `x` columns from the
shoulders' middle, or at the nearest offset in `grips.plant.dx` that lands exactly. The kinds (`grips.plant.kinds`; a class picks one
through `grips.plant.classes`, a sidecar through `"plant"`):

- `point`: a sword with its point down, a hammer or maul with its head down. The turn is sse (-67.5), then se. The hand is 6 columns
  out and the weapon is drawn behind the body (it stands on the far side).
- `butt`: a halberd or staff with its butt down. The turn is nne and the hand is 8 columns out, so the butt shows beside the front foot.
  On the way down and up it is held upright in both hands, behind the head, so it never crosses the face.

A frame with `plant` and `two` puts the near hand on the planted weapon's hilt as well. The two-handed solver leaves the planted far
hand where it is.

## The 1.5-handed prayer (tweak `half`)

The bastard set (a hand-and-a-half weapon in both hands) maps to `half`. So does the `+half` mark, which `marks_of` adds when such a
weapon is held in one hand with nothing in the other. `half` is `plant`, except that the cleric's prayer (`tw.half`, the held loop
too) stands the unit up for a vigil. The sword stands point down before the chest (`plant {x: 2, over: true, turn: -67.5}`), its
point on the ground, and both hands are together on the hilt (`two`, `hilt: 1`: the near hand just above the far one). The head is
not bowed, so the pommel stays clear of the chin. A soft light glows on the cross-guard.

## The tome (tweak `tome`, mark `+tome`)

An off-hand item whose sidecar says `"reads": true` (the tome) marks the set `+tome` (`staff+tome`, `standard+tome` or a bare
`+tome`). `tweak_for` gives `tome` for it. `plain_set` strips the marks, so `armed` still finds the weapon's own set.

- The tweak applies to the casts that list it (the cleric's) or `offhand` (the invocations). The near hand holds the tome open at the
  chest (`al` [41, 41] = (1, -10), `own_hand`, `book: open`). At lift and gather the head is bowed a pixel toward the tome and the eyes
  are on it (`tilt 12`, `gaze 14`): the unit reads, then the far hand gestures as written. The cleric's casts have their own `tw.tome`
  where the near hand did the work: the curse is done with the far hand, the heal's light is at the far hand, the blessing's motes stay
  near the far hand, and the prayer is kneeling with the light over the open page.
- `tome_chant` (8, loop): a murmured reading. The head is bowed to the tome and leans in a pixel (`tilt 14`) as the words come, the
  lips move, the thumb pushes a page over (`book: turn, turn2`, the hand a pixel down), and there is a blink.
- `tome_read` (8, loop, an idle): the eyes go down the page and back up (`gaze 14 / 12`), a page turns, a blink, the far hand breathes.
- `tome_in`, `tome_out` (2 each): the tome raised and opened, and closed and lowered.
- `tome_cast` replaces the style's `cast` (`"replaces": "cast"`). The unit reads the words off the page, then raises the far hand,
  gathers the light in it and sends it out.
- `"needs": "tome"` keeps these out of every figure without a tome. `"styles": ["cleric", "caster_general"]` keeps them out of other
  styles' bakes, so a figure of another style keeps its own cast and has no chant.

A frame's `book` picks one of the tome's `pages` drawings (`open`: both pages up, the gutter between; `turn`: the right page lifting;
`turn2`: standing over the gutter). Without it the tome's own drawing is used. `folk_qa.palette` counts the pages' tones as the
figure's.

## Look gate

`python3 Util/folk_qa.py check --gate` passes. The baseline was rewritten only for the six figures this work adds or changes
(`s-tome-cleric`, `s-tome-caster`, `s-cleric-bastard`, `s-caster-halberd`, `j-caster`, `j-cleric-battle`). Every other figure's errors
and warnings are as they were. What remains is the figures' own:

- a 1 px notch where a raised far sleeve meets the shoulder in the tome casts;
- the energy's floating sparks (SPECK of fx);
- eyelid tones in the charged squints (OFF_RAMP on the eyes);
- the battle cleric's coif.
