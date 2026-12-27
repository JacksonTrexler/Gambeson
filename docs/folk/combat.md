# Folk combat motion: combos, flourishes, holds, knees, float ??

All composition and tags on the live tree (docs/folk/runtime.md), no per-weapon sets. Jackson, 2026-12-27:

- "its fine if godot draws as an image as long as players can swap weapons / get debuffed and animations adjust accordingly etc."
- "for consecutive light / heavy attacks animation should combo e.g. down swing, then independent upswing > either transitions back to idle"
- "inserted flourish on animations for crits or uncommon skill activation (smear dagger spin, point sword forward, some cast weapons already
  specified) relevant items should glint (sword, orb etc) or gleam (tome, symbol etc.) briefly as well."
- "units should have config for knee bend / hunching should bend knees somewhat right now legs are completely straight at high hunch"
- "alert / paranoid units should hold their weapons higher, relaxed/drowsy units should hold their weapons more relaxed / use modifiers if a
  unit is drowsy and paranoid, they'd hold their weapons somewhere in between"
- "float animation style, legs hanging in air knees slightly bent ^ starmen use this."

Code: `addons/paperdoll/folk_combat.gd` (`FolkCombat`). Data: `Assets/rigs/folk.d/74-combat.json` (`combat`, `items.more_tags`,
`items.shine_rules`, the modifiers `alert`, `paranoid`, `relaxed`, `drowsy`, `float`). Tests: `Tests/folk_combat_test.gd`. Samples:
`FOLK_CAPTURE=/tmp/ccap godot --headless --path . -s Tests/run.gd -- folk_combat`, then `python3 Util/folk_combat_samples.py /tmp/ccap`
(`combat-*.png` strips and `combat-*.gif` at 8x, 24 fps, in screenshots/tavern).

## Combos

- Every attack action (`attack`, `thrust`, `slam`) gets a follow-up in `UvFolk.played` (`FolkCombat.with_combos`): `<act>_combo`, built
  from the action's own frames after its weapon set: a lead-in (halfway from where the attack settles to the swing's start, the attack's
  first legs), the wind-up to follow-through **swung the other way** (the weapon arm's angles mirrored about the forward line, an angle a
  from straight down becoming 180 - a; the weapon's angle negated, no lower than 112.5 degrees below forward so a low blade trails back
  instead of through the ground; a two-handed hold's rows flipped), then its own lead-out: halfway back, and the attack's last frame. So
  the cleave's follow-up is a rising cut, the thrust's comes from high, the slam's is an upward heave. The near arm keeps the attack's
  balance; legs, lean, look and stages are the attack's.
- `UvFolk.tables` (`FolkCombat.tables`) adds `<name>.combo` and `<name>.combo!` for each attack a unit plays (`attacking`, `heavy`,
  `agile`, `attack`, `thrust`, `slam`), at the attack's pace.
- **Battle:** `Unit.animate` asks `FolkCombat.combo(_combo, named, msec)`: an attack (`combo.plays`) within `combo.window_ms` (2500) of
  the unit's last plays `.combo` every second time (down, up, down, up ...); other animations don't break the count. A figure without
  the follow-up falls back to the attack (`DollLook.resolve`). Each ends on its own lead-out, so either one returns to idle.

## Flourish inserts, glint and gleam

`<name>!` (a crit, an unlikely hit, a big rare skill: `DollLook.flourish`) is now a segment inserted by the main item's tags
(`combat.flourish.rules`, the first whose tags it has all; `cast!` for a figure that casts):

| kind | for | where | what |
|---|---|---|---|
| spin | `light` (dagger, wand) | after the wind-up | the item turned a full turn in four 90 degree steps with a smear (`smear`), then the glint |
| point | `blade`, `point` (swords, claymore) | after the follow-through | the arm brought out level, the point at the foe (`set: point`), held while it glints |
| heft | anything else (maul, axe-heavy) | after the wind-up | held high at the top of the swing while it glints |
| raise | a focus that stands upright, a staff; every `cast!` with a focus | after the wind-up or charge | the composed cast's own peak and flash frames (`staff_raise`, `invoke_raise`, `cleric_bless`, `invoke_coalesce`: the cast flourishes already in the tables), else the focus raised (`set: raise`), glinting or gleaming |

Segment frames are sub-frame keys: `grip` (adds turns to the main item), `smear` (FolkTree smears the main item at that degree though
the figure tags nothing: `FolkCombat.fast`), `shine` (a phase 0..2), `set` (a named pose in `flourish.poses`, laid on before the grip
solve so both hands stay on a two-hander; `hand` means the arm holding the focus).

**Shine** (`FolkCombat.shine`, layers `shine@main` / `shine@off` on the item's wrist): every hand item tagged `glint` or `gleam`, so the
orc's sword and orb glint together.

- `glint` (metal, crystal: blades, points, heavy and blunt heads, shields, the orb, the wand): a 1 px highlight on the item a third,
  then two thirds of the way from the hand to the tip, then a 5 px star at the tip; an upright item with a tip offset (the orb's glass)
  catches it beside the glass's middle, at it, then the star.
- `gleam` (the tome, the holy symbol, the staff, the lantern): a soft 1 px halo round the item, only where nothing else is drawn, at three
  steps of opacity (35, 70, 35 %), with a catch of light on its top pixel at the height.
- Item tags: `items.more_tags` by catalogue id, then `items.shine_rules` for an item with neither (`FolkItems.entry` hook:
  `FolkCombat.tagged_entry`).

## Knee bend

Build key `knee` (0..3, default 0: today's look) and posture past the usual 1 px hunch bend both knees: each thigh turned forward and
each shin back by `knee * 12 + max(0, posture - 1) * 10` degrees (`FolkBuild.kneed` / `Util/folk_body.py kneed`, both runtimes; no
figure the Python reference draws has either). The body sinks as the legs shorten (the lower foot stays on the ground). Bioforge's
Body tab and the build boxes have a **Knees** control. At 32 px the legs are 4 to 5 rows a bone, so the bend reads as the knee a pixel
forward and the body a row or two lower.

## Holding by state

Modifiers `alert` (1), `paranoid` (2), `relaxed` (-1), `drowsy` (-2) (`combat.hold.levels`); a figure's levels **add** (drowsy and
paranoid: in between, here exactly the plain hold), -3..3. In the loops (`hold.anims`: idle, walk, run, ready, guard and their leads),
never in blows:

- up, per level: the arm's [upper, fore] +[12, 26] degrees, the weapon's angle +10, a two-handed hold one row up (the grip solve moves
  both hands there);
- down, per level: each arm angle 25 % nearer hanging straight, the weapon's angle -15 (the point drops), a two-handed hold a row down,
  half a degree of lean.

The main hand before the grip solve, the off hand after the off hand's hold (`FolkCombat.before_grip`, `after`), so it works for any
item in either hand, and for bare fists. In battle a unit's live effects add the modifier (`hold.effects`: wary alert, unnerved and
panicked paranoid, winded relaxed, dazed drowsy; `DollLook.dressed`), so a debuffed unit's tree re-dresses and holds differently.

## Float

Modifier `float` (or a figure's `"float": true`; starmen): `air` 3 px off the ground plus a slow 1 px bob over 8 phases of each
animation, legs hanging with the knees a little bent (`float.legs`), swaying a degree or two; in the moves (`drift.anims`) the legs trail
and it leans 3 degrees in, so a walk drifts. Not while it falls, lies or dodges (`skip`).

## Hooks in shared files

- `UvFolk.played`: `FolkCombat.with_combos(...)`; `UvFolk.tables`: `FolkCombat.tables(out, fig, held)` before `default`;
  `UvFolk.pose_of`: `FolkCombat.before_grip` before `FolkGrip.gripped`, `FolkCombat.after` round the modifiers.
- `FolkTreePose.cut`: `FolkCombat.shine` after the gleam; `FolkTree.pose`: `FolkCombat.fast` (and the smear hidden when nothing smears);
  `FolkRuntime._part_px` skips `shine@` layers; `FolkItems.entry`: `FolkCombat.tagged_entry`.
- `Unit.animate`: `FolkCombat.combo`; `DollLook.dressed`: `FolkCombat.dressed`.
- `FolkBuild.postured` / `Util/folk_body.py postured`: `kneed`; `Assets/rigs/tables/folk.json` build key `knee`; `FolkBuildUi.KEYS`.

## Not yet

- The follow-up mirrors the attack's swing; there's no third distinct swing (a third attack plays the first again).
- Floating units have no shadow under them yet; the float's legs replace the style's, so a kick reads as a hang.
- The off hand doesn't flourish its own item (it shines with the main hand's flourish).
- The baked fallback (`UvFolk.frames`) gets the holds, the float and the follow-ups (through `pose_of`), but no glint (it draws `gleam`
  only).
