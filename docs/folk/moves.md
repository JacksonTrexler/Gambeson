# Folk moves: jump, guard, duck, roll, cover, sneak, backstab, backflip, pirouette, twirl ??

Jackson, 2026-12-29: "using bioforge animation system, bootstrap animation data for / unsmeared jump / - martial / Athletic flex skill
Jump: upgrade move / guard /w shield, weapon, arms / smeared backflip / pirouette / duck and roll / duck / duck and cover (block with
shield, weapon, or arms while crouched) / sneak (crouch walk) / sneak attack (backstab with 1h out of crouch) / smeared twirl".

Moves every folk unit plays, whatever its style or weapon set. The key poses are authored **through Bioforge's verbs** (the same lines a
person's clicks say), so a person can open any of them in Bioforge and change it; the timing, the smears and what the hands do are
composition on top.

- Key poses: the rig's `moves` (`{name: {fps, loop, frames: [whole pose]}}`) in `Assets/rigs/folk.d/50-bioforge.json`, the overlay
  Bioforge's Save writes. Written by replaying `docs/recipes/folk-moves/<move>.json` (`god build bioforge --recipe <file>`; a replay of a
  recipe the overlay already holds writes nothing and exits 0).
- Composition: `addons/paperdoll/folk_moves.gd` (`FolkMoves`), data `Assets/rigs/folk.d/90-moves.json` (`combat.moves`).
- Hooks: `UvFolk.played` (`FolkMoves.with_moves`), `UvFolk.tables` (`FolkMoves.tables`, after `FolkCombat.tables`), `UvFolk.MOVES` has
  `sneak` (its lead-in and lead-out, `sneak_in` / `sneak_out`), `FolkTreePose.cut` (`turned`, `_lone_hair`), `FolkTreePose.inbetween`
  (no way between two whole-drawing turns), `FolkCombat.phased` (a move's stages), `FolkCombat.fast` (phase `fast`), `FolkRate.QUICK`.
- Tests: `Tests/folk_moves_test.gd`. Samples: below.

## The moves

| move | keys (stages) | timing | notes |
|---|---|---|---|
| `jump` | crouch, spring, rise, peak, fall, touch, land, recover | the spring and the touch quick (keys only), **no smear** | the feet 6 to 8 px off the ground at the peak; hair thrown down on the way up, up on the way down |
| `guard` | raise, brace, hold, hold, lower | slow raise, quick brace, a long hold | `guard.shield` (the shield up at the chin, the sword cocked behind), `guard.weapon` (the blade diagonal across the body, hip to shoulder, over it), `guard.arms` (forearms up, fists at the chin) |
| `duck` | dip, low, up | quick dip | a squat (the head 4 px down), hair lifting as it drops |
| `duck_roll` | crouch, dive, roll x3, touch, recover | dive and roll quick, unsmeared | a forward roll: the whole drawing turned a quarter clockwise each key (spin 3, 2, 1) along the ground row, 7 px forward, then back to the idle |
| `duck_cover` | dip, brace, hold, hold, up | as guard | squatting behind a shield (`duck_cover.shield`), the blade held level over the head (`.weapon`), forearms over the head (`.arms`) |
| `sneak` | six crouched steps (lurk) | a loop at 6 keys a second | knees deep, leaning in, the head 3 to 4 px low and down; leads in (`sneak_in`) from standing and out (`sneak_out`) |
| `sneak_attack` | lurk, anticipation, wind-up, strike, impact, withdraw, lurk | phased as an attack, smeared on the strike, the blow lands on it | out of the sneak's crouch (led in from and settled back into the sneak's first key, `combat.moves.rest`), the arm overhead, the blade reversed, stabbed down |
| `backflip` | crouch, flip, tuck x3, fall, touch, land, recover | the flip and the tucks **fast**, smeared | arched back off the ground, then a tucked ball turned a quarter counterclockwise each key (spin 1, 2, 3) at 6 to 8 px, landing 1 px back |
| `pirouette` | crouch, turn, then four quick facings, pose, recover | unsmeared | on one foot, the other drawn up (passé), arms gathered: facing 3, the profile, the profile mirrored (the back of the turn), 3/4 the other way, the front, then arms up |
| `twirl` | coil, five whirls, touch, recover | the whirls fast, smeared | the same turn faster, arms flung out, the weapon smeared round (`main` 2) and the hair thrown, stopping on a lean |

Guard and duck_cover choose by what the hands hold (`combat.moves.choose`, the first rule whose words all hold): `off:shield` the shield
variant; a two-hander, a staff or a focus in the main hand (`main:two_hand`, `main:staff`, `main:focus`) the style's or set's own guard (`own`: a ward, a two-hander's drawn guard); anything else in a hand
(`main`, `off`) the weapon variant; empty hands the arms. `UvFolk.tables`' `guard` / `duck_cover` is the chosen one.

## Composition (90-moves.json)

- **Stages** (`combat.moves.stages`, over the attacks' `combat.phase.stages` for the moves only): each frame's `stage` gives its phase, its
  length in keys, its ease to the next key and its fewest drawings, as the attacks' (docs/folk/combat.md "Attack phases"). Two new phases:
  `quick` (keys only, faster than any draw rate, never drawn out by the density cap, **smearing nothing**: the jump's spring) and `fast`
  (the same, smearing the parts its frame names: pose `smear` `{part: degree}`, the flip's tucks, the twirl's whirls). Every one-shot move
  is led in from the idle's first key and settles back into it (the settle keys' hair, curls and hem); `sneak_attack` from and to the
  sneak's first key.
- **Hands**: every key poses the near arm itself (`own_hand`, `palm_off`: a shield, a lantern, an orb or a tome stays in that hand); for
  a set held in two hands (a claymore, a maul, a bastard sword in both) both hands go on the grip (`two`) unless a key says otherwise.
- **Whole-drawing turns** (`FolkTreePose.turned`): pose `mirror` flips the drawing about the pelvis's column (the folk heads have no back
  view, so a spin goes 3/4, profile, the other profile, 3/4 the other way, front); pose `spin` n turns it n quarter turns counterclockwise
  about the pelvis and sets it back on the lowest row it had (a roll on the ground, a flip at its height). Exact pixel moves, so nothing
  jags or comes apart; layers, joints and lights move together. No in-between is drawn across a turn (held, then the next), and the
  smoothness check doesn't trace a path across one.
- **Thrown hair**: a hair pixel left touching nothing (the jostle past the hair's edge) is dropped (`_lone_hair`), so a flip, a twirl
  or a landing leaves no speck.

## In the game

- `Assets/parts/anims.json` `actions`: a skill tagged `jump` plays `jump` (Hop; a figure without it plays `alert`), `ambush` and
  offensive plays `sneak_attack`, `guard` plays `guard`, `evade` and not offensive plays `duck`; `fallbacks` for every move.
- `anims.json` `moves` (`DollLook.walk_anim`, `DollLook.over_anim`, `Overlay.walk`): a hidden unit (a concealment status) walks as
  `sneak`; a unit that knows a skill tagged `jump` takes a step up or down a ledge (`Battle.heights` differing) as `jump`, the step lasting
  the jump (at most `Overlay.JUMP_TIME`, 0.9 s). **The martial / athletic flex skill "Jump"** (Jackson's "Athletic flex skill Jump:
  upgrade move") does not exist yet in the Athlete tree (`Trees/athlete.tres`): give it the tag `jump` and it upgrades its unit's ledge
  steps (and its use) to the jump with no other change.
- The Tavern plays them (Jump, Guard, Duck, Roll, Cover, Sneak, Backstab, Flip, Pirouette, Twirl), Bioforge opens them in its Animation
  list (every style), and `FolkSampler` with `moves = true` plays one per cell.

## Editing a move in Bioforge

Open any style, pick the move in Animation (the moves follow the style's own animations), edit frames with the joints and the
Moves controls, and Save frame: a move is saved whole into the rig's `moves`, for every style. The same as lines (BioOps; every control
says one, and `god build bioforge --say ...` takes them):

| verb | words | what |
|---|---|---|
| `move` | name [frames fps loop\|once] | open a move; with frames, make it anew of n stand frames |
| `pose` | joint:value ... | several joints set at once (the typed values of `angle`; `nudge` adds) |
| `copy` | n | frame n's pose onto the frame shown |
| `stage` | stage \| none | the frame's stage (its timing): `crouch`, `spring`, `rise`, `peak`, `fall`, `touch`, `land`, `recover`, `flip`, `tuck`, `spin`, `whirl`, `roll`, `dive`, `turn`, `turn_quick`, `pose`, `raise`, `brace`, `hold`, `lower`, `dip`, `low`, `up`, `lurk`, `lunge`, `withdraw`, and the attacks' |
| `smear` | part degree | a part smeared on this (fast) key, 1-3; 0 takes it off |
| `grip` | two\|own_hand\|palm_off\|over on\|off; hold x,y\|none; back ar\|al\|both\|none | the hands on what they hold, the arm drawn behind the body |
| `mirror` | on\|off | the frame drawn mirrored |
| `angle`, `bend`, `nudge` joints | `roll` (-15..15), `facing` (-4..4), `veil` (0..3), `squint` (0..2), `head_x`, `head_y` (-3..3), `spin` (0..3) | the head tipped, turned, veiled, squinting, moved on the neck; the whole drawing's quarter turns |

Bioforge's Moves box (`Scripts/BioforgeMoves.gd`): New move (a name and frames), Stage, Smear (part, degree), the grip and mirror checks,
the roll, facing, veil, squint, head and spin fields, Copy frame.

A recipe is those lines, e.g. `docs/recipes/folk-moves/jump.json`:

```
style steady / weapon none / move jump 8 12 once / frame 1 / stage crouch / pose lean:10 arm_l_upper:-50 ... head_y:1 / mouth closed / frame 2 ...
```

## Samples

```
godot --headless --path . -s Util/folk_jump_capture.gd -- out=/tmp/mvA top=12 side=10 \
    seq=jump,guard,duck,duck_roll,duck_cover,sneak,sneak_attack,backflip,pirouette,twirl figs=<curly fighter>,<tired villager>
godot --headless --path . -s Util/folk_jump_capture.gd -- out=/tmp/mvB top=12 side=10 seq=guard,duck_cover \
    figs=<curly fighter>,<curly fighter>,<tired villager>,<claymore> set=1:offhand=null
python3 Util/folk_moves_samples.py /tmp/mvA /tmp/mvB /mnt/project-files/screenshots/tavern 8
```

`r16-moves.gif` (every move on the curly fighter with sword and shield and the bare-handed villager, real timing), `r16-guards.png`
(standing, the held guard and the held cover with a shield, a sword, bare arms and a claymore), `r16-moves-keys.png` (each move's keys,
stage above, `*` smeared).

## Tests (Tests/folk_moves_test.gd)

Every move for every style and set; nothing in pieces (the audit's measure) on five figures; the jump's stages, its peak 5 to 9 px up and
no smear; the roll on the ground row and moving forward; the backflip's quarter turns 1, 2, 3; the pirouette and twirl through the
profile, mirrored, and the front, whole facings only; smears only on the smeared moves' fast keys and the backstab's strike; guard and
duck_cover by item tag (shield up, the cover 4 px down); the sneak 3 px or more low and looping, the backstab from and back to its crouch
with its blow on the strike; every recipe replays to the overlay with nothing to write (idempotent); the new verbs and their undo; the
audit (none detached or energy on the face, no flag over the baseline: the moves' flags as this round left them are in
`Util/folk_audit_baseline.json`); the smoothness survey clean; the wiring.

## Not yet

- The audit's `outside` flags a long blade or staff past the frame in the air (the jump, the flip, the roll), and `face_cover` a raised
  shield or a spun face: on the baseline, as the jump attack's are.
- `duck_cover` is one-shot (down, held about a second, up); no looping held cover yet.
- The roll travels 7 px and the settle slides the unit back to its place; in battle no move changes the unit's cell.
- The moves' keys are one set for every style and body (whole poses), not per-style variants.

## Round 24 ??

Ground items and support, the stab, pole swing, throw and chant, worn robes and witch hats, the reactive trim, the ponytail and the
Lancin, Wearg, Coven and witch units: docs/folk/support.md.
