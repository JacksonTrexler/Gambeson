# Guard impact: one animation tuned by numbers, made of reusable pose layers ??

Jackson, 2026-12-30: "for guards want to see varying level of impact reaction / transitions: from standing, from movement / no impact,
little impact, medium impact, large impact / small stagger, medium stagger, large stagger / ideally not unique animations but parametrized
singular animation / animation component" and "use composition of what is being made, what parts can be reused later as components for
other animations?"

- Code: `addons/paperdoll/folk_layers.gd` (`FolkLayers`, the reusable part), `addons/paperdoll/folk_impact.gd` (`FolkImpact`, the guard
  impact built from it). Data: `Assets/rigs/folk.d/91-impact.json` (`combat.layers`, `combat.impact`).
- Hooks: `FolkCombat.before_grip` lays a sub-frame's `lay` over its key; `FolkTreePose.table_keys` builds a `guard_hit@...` name;
  `FolkMoves.tables` adds `guard_hit` at its everyday numbers; `Unit.hit` / `Unit.guard_hit` play it for a blow into a raised guard;
  `FolkHold.staff` leaves a staff alone on a key marked `staff_free`. The Tavern's Guard hit button with its Impact, Stagger and From
  pickers.
- Tests: `Tests/folk_impact_test.gd`. Samples: `Util/folk_impact_samples.py` (r17-guard-hit.gif, r17-guard-hit-kinds.gif,
  r17-guard-hit-keys.png).

## One animation, four numbers

`guard_hit@<impact>,<stagger>,<stand|move>[,<walk key>]` (a `/` works for the comma). `guard_hit` alone is a medium impact, no stagger,
standing.

| number | values | what it changes |
|---|---|---|
| impact | 0 no, 1 little, 2 medium, 3 large | the jolt's strength at contact (lean back, head tipped up, a pixel's skid at most, the guard arm pressed in); 0 is a clean block: a tense and a squint |
| stagger | 0 none, 1 small, 2 medium, 3 large | steps back (0 to 3), their length, the arms flung out for balance and the guard dropping (medium and large), then the steps back into place |
| from | stand, move | standing starts and ends on the guard's hold; moving starts on the walk's drawing where the blow lands, catches the guard with the feet planted, and takes the walk up again at the end |
| walk key | 0 to 7 | the walk's drawing a moving unit was on |

Every key is the unit's **own guard hold**: the guard it plays for what its hands hold (shield, weapon, bare arms, or a staff's or
two-hander's own guard). So the guard impact works for every style and weapon set without a drawing of its own. The keys, in order:

`lead` (the hold, or the walk's drawing) → `catch` (moving only) → `contact` → `recoil` → per stagger step `lift`, `plant` → `regain` →
per return step `return_lift`, `return_plant` → `settle` (hair, curls and hem past the hold and back) → `release` (moving only: the walk).
Their timing is `combat.impact.stages`, as the attacks' and moves' stages: phase, length in keys, ease, the fewest drawings.

## The reusable part: pose layers

A layer is a small named piece of motion laid over **any** key pose, scaled by a strength. A sub-frame's `lay`
(`[[name, strength], ...]`) lays them in order, before the grip solve and the holds, so a shield, a two-handed grip or an orb's palm stay
right. They are data, `combat.layers`:

- `add`: numbers (lean, x, roll, w, air) and limbs ([upper, fore] for al, ar, ll, lr; head [dx, dy]) added, times the strength
- `set`: keys put in place (squint, mouth, hair) once the strength reaches their `at`
- `ops`: `lift_front` (the front leg swung back: a step back), `lift_back` (the back leg swung forward: a step forward), `swap_legs`
  (the stance turned over: a foot planted on the other side)

| layer | what | other animations it fits |
|---|---|---|
| `jolt` | pushed back by a blow: lean back, head tipped up, guard arm pressed in, squint, mouth open when hard, hair thrown | hurt, being shoved, hit by a spell, a shield bash taken, an explosion nearby |
| `give` | the arms giving under a weight | parry, catching something heavy, a held block, carrying |
| `tense` | bracing for it: a squint, mouth shut, a lean in | waiting for a hit, aiming, lifting, fear |
| `brace` | knees bent, body low into the ground | landing, absorbing a jump or a fall, a stance, pushing |
| `flail` | arms flung out for balance, mouth open | slipping, a knockback, landing off balance, a near fall from a ledge, drunk |
| `drop` | the guard or the arms falling | exhaustion, a broken guard, being stunned, giving up, a disarm |
| `step_back`, `step_fore`, `plant` | one step either way, the stance turned over | knockback, a retreat, stepping in to strike, a shuffle, a recoil after a heavy swing, dodging |

A new animation can be made of these the same way `FolkImpact.table` makes the guard impact: pick a base key (a hold, an idle, a walk's
drawing), then list keys of `[stage, x, layers]`. A hurt with a stagger, a knockback or a landing on uneven ground are each a short list,
not new drawings. The `x` of a key is its place along the ground (the `_x` layer), and `_staff_free` keeps a staff as the key holds it.

## In the game

`Unit.hit`: a blow into a raised guard (Shields Up!, the `guard` tag) plays the guard impact on the attacker's strike drawing, even when
the guard took all of it. `FolkImpact.levels` picks the numbers from the blow before the guard as a share of the unit's max HP
(`combat.impact.levels`: impact at 4, 12 and 25 percent, none when nothing got through and it was light; stagger at 15, 25 and 40
percent, a bigger attacker a step more and a smaller one a step less). A unit walking when it's hit plays it from its walk. The numbers
are many, so a unit's timing track gains each one the first time it plays it (`FolkImpact.ensure`).

## Guard break and parried

Jackson, 2026-12-31: "guard break / parried / > forced kneel ala downed / > get up animation to idle".

`addons/paperdoll/folk_break.gd` (`FolkBreak`), data `combat.break` in `91-impact.json`. Built like the guard impact: the unit's own keys
with layers over them, no drawings of their own.

| name | from | keys |
|---|---|---|
| `guard_break`, `guard_break@move,<walk key>` | the guard's hold, or the walk's drawing (the guard caught) | contact (jolt, knock: the guard knocked open) → reel (arms flung: flail) → buckle (knees giving: buckle, drop) → fall and kneel (the downed animation's last two keys) |
| `parried` | the attack's strike (its attacking animation's strike key) | contact (thrown: the weapon arm knocked back) → reel → stumble past (step_fore) → buckle → fall and kneel |
| `knelt` | the downed kneel | a loop: the kneel breathing (breathe) |
| `get_up` | the downed kneel | push (a hand off the knee: push_up) → rise through a crouch (buckle, push_up) → stand → settle on the idle's first key |

New layers, as reusable as the rest: `knock` (a guard or the arms knocked open: a shield bash taken, a disarm), `thrown` (the weapon arm
knocked back: a parry, a riposte taken, a recoil off armour), `buckle` (the knees giving: exhaustion, a heavy load, fainting, a kneel or
bow), `push_up` (pushing off a knee or the ground: getting up from any fall, lifting), `breathe` (a slow rise and fall: any held pose,
tired idles, sleep).

In the game: a blow into a raised guard of at least half the unit's max HP (`combat.break.break_share`) breaks the guard (`Unit.guard_hit`):
the unit falls to its knees and kneels (`Unit.knelt`) until its side's turn begins (`Battle`, `Unit.rise`), then gets up. `Unit.parried()`
plays the parried fall; nothing in the rules parries yet, so a parry skill would call it. The Tavern has Guard break, Parried, Kneel and
Get up buttons (Guard break follows the From picker).

Samples: `Util/folk_break_samples.py` (r18-guard-break.gif, r18-guard-break-kinds.gif, r18-guard-break-keys.png).

## Round 19: hair, the wild guard break, heavy and light guards, the magic barrier

Jackson, 2026-12-31: "hair is sometimes resetting to far corner position from other extreme, animation / physics bug? / for guard break
would like to see guarding hand / weapon fly up and back: as if unit lost control of it briefly / tower shield samples: should be heavier
/ unit should stagger less with it in general / buckler / parry dagger samples, should be lighter / active magic barrier samples
(blocking with open hand with magic light blue barrier)".

- **The hair bug.** A key's hair push (pose `hair`: a way and 0 to 2 pixels) came from that key alone: an attack's settle threw it right
  2 then left 1, a run's stride left 2 then up 2, so the hair jumped from one far side to the other in a single drawing (1,762 such jumps
  across the runtime figures' animations). `FolkTreePose.hair_follow` now has the hair follow what each key asks by at most a pixel's push
  a key (`HAIR_STEP`), passing through hanging still, a loop carrying on across its seam; both the tree's own play (`table_keys`) and a
  unit's (`FolkTree._key_pose`) use it. A roll's or a flip's whole-drawing turn keeps its own. Pushing the back hair down could leave a
  small clump floating free of a bowed head: such islands of hair (8 pixels at most) are dropped as single specks were (`_hair_islands`).
- **The guard break** flings the guarding arm and its item up and back (`knock`: the upper arm turned up over 100 degrees, the weapon
  thrown back), held there a moment in the reel, out of control, before it drops with the buckle.
- **Heavy and light guards** (`combat.impact.weight`, by the guarding item's tags): a `tower` or `heavy` one jolts at 0.6, gives less,
  staggers a step less and plays 1.3 times as long; a `buckler`, `parry` or `light` one plays in 0.75 of the time with more give in the
  arm. New items: the tower shield (`tower-shield`) and the parry dagger (`parry-dagger`, an off-hand blade); the buckler is now tagged
  light.
- **The magic barrier** (a figure's `"guard": "ward"`; the Tavern's Barrier switch): the guard's keys with the `ward` layer, the near
  hand open toward the foe and a light blue barrier of light before it (energy kind `barrier`, tint `ward`: `92-ward.json`). The barrier
  flares as a blow lands (`ward_flare`) and shatters on a guard break (`ward_shatter`), gone through the fall and the kneel.

Samples: `Util/folk_r19_samples.py` (r19-hair.gif, r19-shields.gif, r19-barrier.gif, r19-guard-break.gif).

## Round 20: shields that turn in a guard break, a relaxed recovery

Jackson, 2026-12-31: "shields should tilt / even show side profile or back for guard breaks, and be held in an unguarded or relaxed
position (parametrize / optional) while recovering by default".

- **Shield views** (`FolkTreePose.shield_view`, pose `off_turn` in 16ths of a turn and `off_view`): any shield's drawing turned, seen
  edge-on (`side`: each row's outermost colour, two pixels wide) or from behind (`back`: mirrored, the face's inside darkened, a strap
  across the grip's row), all made from the shield's own face, so every shield has them with no new art. The guard break's keys: the
  contact knocks it askew (`shield_tilt`), the reel flings it round to show its back (`shield_back`), the buckle brings it down edge-on
  (`shield_side`).
- **Recovery hold** (`combat.break.recover.hold`, default `relaxed`; a figure's own `recover_hold` wins; the Tavern's Guard up switch): relaxed lets
  the guard go through the fall, the kneel and the get-up (`relaxed`: the near arm hanging, a shield lowered edge-on beside the leg),
  back to the idle's own hold at the end; `guarded` keeps the guard as the downed pose holds it.

Samples: r20-shield-break.gif, r20-shield-break-keys.png.

## Round 21: a lagging middle for the hair, a smeared roll, a quicker knockback

Jackson, 2026-12-31: "hair still looks a little stiff, lets add intermediary between core and child components that has limited
movement / smudge roll / nit: recovery speed on block hit is OK but unit should be knocked back *slightly*-faster / drop a frame /
smudge".

- **The hair's middle** (`UvFolk.jostle_lag`, live tree only; the baked frames keep `jostle`): along the hair's depth the core (the top
  30%) holds, the middle (to 65%) moves at most a pixel the way the hair was thrown a key ago (pose `hair_lag`, which `hair_follow` writes
  on each key), and the strands below it swing on with this key's push from where the middle is. A push that keeps its way reads as
  before; when it turns, the tips lead and the middle follows a key later, so a strand bends instead of tilting as one stiff piece.
- **The roll** (`duck_roll`): its three tumbles are fast keys that smear the knees and the weapon (the recipe's `smear` lines, replayed into
  the rig; `combat.moves.stages.roll` fast).
- **The block hit's knockback**: the knock in is shorter (`combat.impact.stages.lead` 0.5, a drawing fewer) and the contact is a fast key
  smearing the arms and the weapon (`contact_smear`; a smear shows where the parts move far enough, so the harder blows); the recoil and
  everything after are as they were.

Samples: r21-hair.gif (before and after), r21-roll-block.gif.

## Round 22: steadier hair ends, filled strands

Jackson, 2027-01-01: "hair parts need more redundancy / less movement at outer extremes for high movement".

The live hair's loose parts are thrown by `FolkFacing.dangle` (each pixel travels further the lower it hangs), and curls by
`FolkFacing.sway_curls`. Both read `dangle` in Assets/rigs/folk.d/79-facing.json:

- **hard:** at a push of `from` (2) or more, as on a run, a swing or a jump, the extra dangle at the tip goes (`percent` 0) and the outer
  ends, from `tip_from` (0.7) of the strand's length down, are held back up to `tip_hold` (1) px. A tip never travels further than the
  push itself; a push of 2 that used to throw the tip 3 px now throws it 1 to 2. A light push (1) still dangles as before.
- **throw:** curls are thrown at most 1 px further at motion intensity 2 and 3 (was 1 and 2).
- **fill (redundancy):** every cell a thrown pixel swings through stays filled with that pixel's colour, under whatever is already drawn,
  so a strand never shows a gap or tears into a loose bit mid-swing.

Tests: folk_facing_test `test_hard_throw_holds_tips_and_fills`. Sample: screenshots/tavern/r22-hair.gif (the curly fighter; the
barbarian's short spikes have no loose parts and are unchanged).
