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

Code: `addons/paperdoll/folk_combat.gd` (`FolkCombat`). Data: `Assets/rigs/folk.d/74-combat.json` and `84-jump.json` (`combat`, `items.more_tags`,
`items.shine_rules`, the modifiers `alert`, `paranoid`, `relaxed`, `drowsy`, `float`). Tests: `Tests/folk_combat_test.gd`. Samples:
`FOLK_CAPTURE=/tmp/ccap godot --headless --path . -s Tests/run.gd -- folk_combat`, then `python3 Util/folk_combat_samples.py /tmp/ccap`
(`combat-*.png` strips and `combat-*.gif` at 8x, 24 fps, in screenshots/tavern). Attack phases and reels: below.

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
  the follow-up falls back to the attack (`DollLook.resolve`). Both start and stop on the end pose (below, "Attack phases"), so they
  join with no snap and either one returns to idle.

## Attack phases

Jackson, 2026-12-28: "for physical attack animations, start and end each part with low motion > high motion (blurred or smudged etc, the
"slash") > low motion (end position / inertia, physics bounce on hair and fabric rebalance if needed) / combo animation must seamlessly
transition from previous attack, transition frames OK".

All by composition (`FolkCombat.phased`, data `combat.phase` in 74-combat.json), no attack redrawn. Every attack table a unit plays
(`attack`, `thrust`, `slam`, `attacking`, `heavy`, `agile`, their `!` flourishes, `.combo`, `.combo!` and the raw `<act>_combo`) is
re-timed by its keys' stages, as sub-frame keys the timing track and the tree both read:

| phase | stages | dur (keys) | ease to the next key | draw (fewest drawings) |
|---|---|---|---|---|
| in (low) | lead, anticipation, wind-up | 1.0, 1.3, 1.6 | in (t squared: a small first step) | 2, 2, 1 |
| strike | swing, strike | 0.5, 0.5 | - (keys only, big steps) | 1 |
| out (low) | impact, follow-through, recoil, recover; a flourish's hold | 0.8, 1.1, 1.0, 0.8; 1.0 | out (small last steps) | 1, 2, 1, 1 |
| settle | three keys after the last | 0.7, 0.9, 0.6 | out into the end pose | 1, 2..4 (by the distance), 1 |

- **dur** is a key's length in keys at the table's fps; the whole is scaled to `length` (1.5) x the keys' own time, so an attack of 8 keys
  at 20 a second lasts 0.6 s (0.4 before). `FolkRuntime.clock` gives each blank frame its duration; `FolkTreePose.key_durs`,
  `table_schedule` and `FolkTree.host_steps` time drawings by it.
- **ease** (`FolkTreePose.ease_t`): where an in-between t of the way in time sits on the walked path (in, out, inout). **draw**: the fewest
  drawings the key gets whatever the draw rate (`FolkRate.steps(durs, loop, rate, mins)`): a slow phase's small eased steps are drawn
  even at 8 a second; the strike's keys come faster than any rate, so they are keys only.
- **The slash.** The strike's drawings smear the weapon (degree 2) and the weapon arm's forearm (degree 3) though nothing is tagged
  (`FolkCombat.fast` by sub `phase`); every other phase smears nothing, a figure's own `fast_motion` tags included (a flourish's spin keeps
  its own smear).
- **Settle.** After the last key: the weapon arm, the weapon and the lean carried on past it the way the last move went (`over`: 10, 12, 3
  degrees x 1, then x -0.5 back), the hair thrown on the way it was last thrown (degree 2, then the other way 1), curls swayed (pose
  `sway` 2, -1) and a robe's hem swung a pixel and back (pose `hem`: the skirt's lower end moved, `FolkTreePose._hemmed`), then eased out
  into the end pose and held. Capes: none in the folk kit yet.
- **Ends and combos.** Every phased table starts on the **end pose** (a lead key: the idle's first key, as the unit stands between blows,
  by state and float and all) and settles back into it. So attack > attack.combo > attack > ... joins with no snap (0 px at a boundary;
  from an idle frame mid-loop at most 1), either goes back to idle exactly (the attack's last drawing is the idle's first, pixel for
  pixel), and `Unit.animate`'s window still alternates the two (`FolkCombat.combo`).
- Drawings an attack makes now, at 8 a second (orc and starman): attacking 17 in 0.6 s, the combo 17 (before: 8 in 0.4 s). With the tempo
  (docs/folk/runtime.md "Tempo": 0.75, and attacks at most 14 drawings a second): attacking and its combo 15 in 1.07 s, the strike's keys
  still keys only and smeared, the slow phases drawn out; a target's reaction waits for the strike drawing.
- Tests: `Tests/folk_attack_phase_test.gd` (slow, fast, slow step sizes per phase for a sword, a greatsword, a dagger and a maul; smears
  only on strike drawings; the settle's bounce and its stillness on the idle's first key; combo boundaries; reels; the rate; the
  smoothness check). Samples: `godot --headless --path . -s Util/folk_attack_capture.gd -- out=/tmp/atk figs=... seq=attacking,attacking.combo,idle`
  then `python3 Util/folk_attack_gif.py /tmp/atk out.gif 8` (each drawing held its real time; a bar under each figure: blue in, red
  strike, green out, yellow settle): `r13-attacks.gif`.

## Jump attack

Jackson, 2026-12-28: "animation for 1.5h jump attack: unit tenses, crouches, smeared jump > unit in the air 1-2 hands above head with
weapon raised above, mouth open > then smeared landing attack with unit ending in near knelt position, weapon ending in front held low,
face tilted down such that hair covers it/face > recover / for 1h version use 1 hand with other adjusting for leverage / still holding
offhand".

- Code: `FolkCombat.with_jump` (from `UvFolk.played`, so every style and weapon set has `jump_attack`), `FolkCombat.jump_two`. Data:
  `Assets/rigs/folk.d/84-jump.json` (`combat.jump`: `two` and `one`, 13 keys each, whole poses; the jump's stages in
  `combat.phase.stages`; `phase.launch_smear`).
- **Which one**: the two-handed keys when the weapon set in use is held in two hands (`grips.sets`: a bastard sword taken in both hands,
  a claymore, maul, halberd), else the one-handed keys (`combat.jump.one_sets`: a bow jumps one-handed). A bastard sword with an off-hand
  item is one-handed, as it is everywhere (docs/folk/weapons.md).
- **Keys** (phased like every attack, "Attack phases" above, led in from and settled back into the idle's first key):

  | stage | phase | what |
  |---|---|---|
  | tense, tense_hold | in | weight forward, knees giving, the head sunk between drawn-up shoulders, a squint; held still a beat |
  | coil | in | the deep crouch, the weapon pulled back low behind |
  | launch | **launch** | legs straight, 3 px up, the weapon swung up: smeared (the weapon at 2, pelvis and knees at 1), keys only |
  | rise, peak | in (eased out, then in) | 6 then 7 px up (`air`), legs tucked, mouth open (`mouth: scream`, eyes wide), the head back (`roll` 8); two hands: both on the grip at the crown, the blade raised up and back; one hand: the sword arm overhead, the other arm thrown out behind for balance |
  | swing, strike | strike | the down-cut through the landing, smeared (as every strike); the blow lands on the strike drawing (`FolkRate.hit_key`) |
  | land, kneel, kneel_hold | out | near knelt (the front thigh level, the back shin along the ground), the weapon in front, point down and low; the head bowed (`roll` -15, `gaze` 12, eyes half) and the fringe let fall over the face (`veil` 2, then 3); the hair and curls bounce down and back, a robe's hem swings (`hair`, `sway`, `hem`); one hand: the other hand braced forward at the knee |
  | rise_up, recover | out | up through a crouch to the guard, then the settle |

- **One hand, the other arm**: its keys pose the near arm themselves (`own_hand`, and `palm_off` so a palm-up orb is gripped while it
  swings: `FolkHold.palm`), so a shield, lantern, orb or tome stays in that hand the whole way, out for balance in the air and braced low
  at the landing, never dropped.
- **The launch phase** (`FolkRate.QUICK`): like the strike, the density cap never draws it out and its keys have no in-betweens; unlike the
  strike, the blow doesn't land on it. `FolkCombat.fast` smears the parts in `phase.launch_smear` on its drawings.
- **The veil** (`FolkTreePose.veiled`, pose `veil`: n rows, after the roll): every face column whose hair rests on the face grows it down
  over the face, n rows (every other column a row shorter, so it hangs in strands; at least past an eye), its tip the hair's darkest tone,
  only on the face's own pixels, a layer `hair_veil` over the eyes. A hood, a helmet or a bald head gets none (the bow alone shows).
- **Battle**: an offensive skill tagged `jump` plays it (Assets/parts/anims.json `actions`; a figure without it plays its heavy attack:
  `fallbacks`). The Tavern's preview has a **Leap** button.
- Timing at the default tempo (0.75) and draw rate: 27 to 29 drawings in 2.17 s (tense and crouch about 0.6 s, the launch 63 ms, the air
  0.3 s, the strike 2 x 70 ms, the kneel held about 0.35 s, the recovery and settle 0.6 s).
- Tests: `Tests/folk_jump_test.gd` (built from the grip, stages and phases, the hit on the strike; the air's top 4 to 8 px off the ground,
  mouth open, two hands together over the head or the other arm out; the off-hand item drawn in every drawing; smears only on the launch
  and the strike; the near kneel, the weapon low in front, no eye pixel showing; the veil on the face only; back to idle pixel for pixel;
  the smoothness check). Samples: `godot --headless --path . -s Util/folk_jump_capture.gd -- out=/tmp/jmp figs=... seq=jump_attack
  [set=0:weapon=...]` (a tall canvas, so the leap and the raised blade aren't cut off), then `python3 Util/folk_jump_gif.py /tmp/jmp
  out.gif 8 "labels|..." keys.png`: `r14-jump.gif`, `r14-jump-keys.png`.

## Moves

The other moves every unit plays (jump, guard, duck, roll, cover, sneak, backstab, backflip, pirouette, twirl), authored through
Bioforge's verbs and timed by the same phases (with `quick` and `fast` phases of their own): docs/folk/moves.md.

## Look samples

Jackson, 2026-12-28: "samples for unit looking left, center, right, up, down". `godot --headless --path . -s Util/folk_look_capture.gd --
/tmp/look`, then `python3 Util/folk_look_samples.py /tmp/look`: the villager, the elf with pointy ears, the helmeted knight, the curly
fighter and the orc (hands empty) looking left (facing -3), center (0), right (3), up (gaze 4, roll 8, tilt 4) and down (gaze 12, roll -8,
tilt 12), labelled (`r14-look.png`), and turning through them (`r14-look.gif`). See docs/folk/facing.md for the facing model.

## Reels: the head tips

Jackson, 2026-12-28: "particularly noticable for hurt animations: head needs to tilt, not just move backwards and upwards. / decrease
extent head moves backwards". Hard hits still turn the face away as before.

- **Roll** (pose `roll`, degrees; + back: the face up, the crown back; - forward: the chin down): every layer on the head (hair, face,
  ears, hat, overlays) turned together about the chin's root by three whole-pixel shears (rows, columns, rows), so no pixel is lost and the
  layers stay in register; the features (eyes, the face's shading, brows, blood, dirt) keep their drawing and ride their anchor round the
  turn; a pixel the shears leave sticking out of the outline is dropped (`FolkTreePose.rolled`).
- **Reels** (`FolkCombat.reeled`, `combat.reel`): the table animations `hurt` (and `recoil`) in `UvFolk.pose_of`'s after hook, and the
  effects `hit_back`, `hit_front`, `hit_left`, `hit_right`, `flinch`, `spike`, `reeling` as FolkFx plays them (after their strength
  scaling, so a harder blow tips further): roll from the lean as written (1.4 degrees a degree, to the nearest of 0, 8, 15), the head's own
  move on the neck (head, look and the old tilt nudge together) held to a pixel back or forward and none up, the tilt nudge dropped, and
  the body's lean x 0.65.
- Numbers (the curly fighter, head against its idle place): hurt back 6 px and up 2 before, back 4 and up 0 now, rolled 8 at the jolt and 15 at the recoil;
  hit_front at strength 1.8: back 7 and up 1 before, 6 and 0 now, rolled 15. Sample: `Util/folk_hurt_capture.gd` (before: the reel taken
  out), `r13-hurt.gif`.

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
- `UvFolk.played`: `FolkCombat.with_jump(..., wset)`; `FolkTreePose.cut`: `veiled` after `rolled`; `FolkHold.palm`: a pose's `palm_off`
  leaves the near hand; `FolkRate.timed`: `QUICK` (strike, launch).
- `FolkBuild.postured` / `Util/folk_body.py postured`: `kneed`; `Assets/rigs/tables/folk.json` build key `knee`; `FolkBuildUi.KEYS`.

## Not yet

- The follow-up mirrors the attack's swing; there's no third distinct swing (a third attack plays the first again).
- Floating units have no shadow under them yet; the float's legs replace the style's, so a kick reads as a hang.
- The off hand doesn't flourish its own item (it shines with the main hand's flourish).
- The baked fallback (`UvFolk.frames`) gets the holds, the float and the follow-ups (through `pose_of`), but no glint (it draws `gleam`
  only).
- The jump attack is one set of keys for every style and body (no heavy-style variant); the two-handed hands reach the crown, not above
  it (32 px arms are shorter than the head is tall). Bioforge's pose editor doesn't list it (it edits a style's own animations); the
  Tavern previews it. No skill in the catalogue is both `jump` and offensive yet, so battle only plays it once one is.
- The veil needs hair resting on the face; a facing past 3/4 shows less face, so less of it.
