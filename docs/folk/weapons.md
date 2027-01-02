# Folk weapons: grips, two hands, off-hand trinkets ??

Now any item goes in either hand, chosen and moved by its tags (docs/folk/runtime.md "Hand items"): the weapon sets below are the tag
presets the main item's tags pick (`items.presets`), and the off-hand holds below are what the item's sidecar or tags pick
(`items.holds`, two more: `present`, a held-up focus before the chest, and `guard`, a weapon in the off hand). Wand and orb are new.

Jackson, 2026-12-25: "would love to see animation sets for two handers / bastard swords, twohanded weapons (or using 1.5 handed weapons
with two hands) and offhanded trinkets are mutually exclusive". His bar: a hand pixel animation look, 8-frame loops, 2-frame leads in and
out of idle, gentle head movement in attacks (a tilt of about 1 px), the sword arm the far arm (viewer right) behind the torso.

- Data: `Assets/rigs/folk.d/60-weapons.json` (an overlay over folk.json): the weapon sets `twohand`, `pole`, `maul`, `bastard`, the
  `grips` rules, and the `offhand` anchored slot. Written by `python3 Util/folk_grip.py build` from the tables in `Util/folk_grip.py`.
- Python reference: `Util/folk_grip.py`. Godot: `addons/paperdoll/folk_grip.gd` (`FolkGrip`). They match pixel for pixel
  (`Tests/folk_twohand_test.gd`; figures `Assets/uv/folk/figures/l-twohand-*-ai.json`).
- Art: `python3 Util/folk_grip.py art` draws the weapons and trinkets from pixel maps (`Assets/parts/weapon/*-ai.png`, sidecars, .tres).
- Samples: `python3 Util/folk_grip.py sample` writes `twohand-*.png` (8x strips) and `twohand-*.gif` to `/mnt/project-files/screenshots/tavern/`.

## Grips

A weapon's sidecar says how it may be held and what each grip plays:

| key | | example |
|---|---|---|
| `grip` | `one`, `two` or `hand_half` (one or two) | dagger one, claymore two, bastard sword hand_half |
| `grip_sets` | the weapon set each grip plays | bastard sword `{"one": "standard", "two": "bastard"}` |
| `hilt` | pixels from the grip toward the pommel where the near hand holds | claymore 2, bastard 2, maul 3, halberd 5 |

A weapon without `grip` takes its class's (`grips.classes`: heavy, polearm and bow two; blade, dagger, axe, staff one) or its set's
(`grips.sets`). The grip in use (`grip_of`): the figure's own `"grip"` if its weapon allows it, the only one allowed, else, for a
hand-and-a-half weapon, **one-handed when an off-hand item is held and two-handed otherwise**. `weapon_set(fig)` gives the set of the grip in
use (the hook puts it ahead of the sidecar's `folk_set` and the class's set in `UvFolk.weapon_set` / `folk_compose.weapon_set`).

## Mutual exclusivity

`offhand_free(fig)` is false while the grip in use is two-handed; then the off-hand item is not drawn at all (`offhand_drawn`). The
Tavern keeps the two apart: choosing a weapon or grip that needs both hands clears the off-hand item (`settled(spec, slot)` names what a
choice clears), and the off-hand grid greys out what can't go with the weapon held (`fits(spec, slot, path)`: nothing fits beside a
two-handed-only weapon; beside a bastard sword everything does, and taking one puts the sword in one hand).

## Two hands on the grip

A frame with `"two": true` has both hands on the weapon (`gripped(fig, pose)`, after the species and weight response):

1. `"hold": [dx, dy]` puts the far hand (the grip, `hand_r`) that many pixels from the middle of the shoulders; it moves toward them a
   pixel at a time until both hands reach. Without `hold` the far arm stays as written (the bastard sword's one-handed blows), unless the
   near hand can't reach, when it is brought in the same way.
2. The near hand (`hand_l`) is solved onto the hilt: the weapon's own drawn pixel behind the grip nearest `hilt` pixels away, so it lands
   on the hilt as drawn at that turn. The near arm reaches across the body toward the viewer, so it may be drawn up to `grips.stretch`
   (1.3) longer, in twentieths, only as much as it needs.

Both arms are solved as two bones aimed at the target (the elbow the lower way), then the nearest whole-degree pose by its drawn anchor, on
the figure's own body and build. The sword arm stays the far arm behind the torso (`back: ["ar"]`); the weapon draws over the body
(`over`) unless it is tilted back past upright, when it goes behind the head so it never crosses the face. Weapon turns stay on whole
22.5 degree steps off the cardinal points, which the drawings make without a substitute.

## The sets

Each set lays arms over the style's own frames (the legs, lean, head and stages stay the style's: steady, nimble and heavy each move as
they do), so every loop keeps 8 frames and every lead 2.

| set | weapon | idle | walk | run | ready | blows |
|---|---|---|---|---|---|---|
| `twohand` | claymore, greatsword | point up and forward, hilt at the chest | on the shoulder | blade up behind the head | high guard | cleave, sweep, thrust, slam |
| `pole` | halberd, poleaxe | upright before it | shouldered | as twohand | leveled point | chop, sweep, long thrust, slam |
| `maul` | maul | held low before it, the head forward | on the shoulder | head up behind | high | everything from overhead |
| `bastard` | bastard sword in two hands | as twohand | as twohand | as twohand | as twohand | the style's own blows, near hand on the hilt |

- `attack` is the overhead cleave (lifted, wound up behind the head, brought over, struck forward and down with a gleam, followed through,
  recoil, back to the guard); `sweep` (new, whole frames on the steady attack's legs) the horizontal one: drawn back past the hip, swept
  through at the waist, held out, carried low.
- `guard` is a block with the point up and forward; `hurt` knocks the blade up and back, then it settles to the guard.
- Every other animation (cast, flourish, dodge, triumph, ...) keeps the style's arms with `two` laid over it: both hands on the weapon.
- The bastard set is the composition idea (docs/folk/magic.md) applied to grips: no separate set of blows, the one-handed frames plus a
  weapon tweak (`two`) that puts the near hand on the hilt.

## Off-hand trinkets

Slot `offhand` (an anchored slot on the folk rig, so the Tavern lists it and `UvDoll.dress` puts it on the figure as `"offhand"`). Parts:
`lantern`, `holy-symbol` (class tome) and `buckler` (class shield), sidecar `"rig": "folk"`. Each draws in the near hand at its rest turn
(it hangs or stands as drawn), the near arm in a simple hold pose from its sidecar's `hold` (`grips.offhand.holds`: `hang` at the side,
`grip` low before the body, `cover` held forward) plus half the frame's own swing (`follow`). Drawn over the body with the hand's fingers
over its handle; a buckler (`cover`) over the hand; only where nothing is drawn while the near arm is behind the body.
A frame with `"own_hand": true` poses the near arm itself (a class's signature move: the fighter's shield bash, the martial brace, the
caster's study, the merchant's weigh): the hold pose is skipped and the item stays in the hand wherever the frame puts it. More trinkets
drawn by hand (not from `folk_grip.py art`'s pixel maps): `round-shield` (cover), `tome` (grip), `coin-pouch` (hang), the same format.

A frame's `plant` rests the weapon on the ground (point, head or butt down; `grips.plant`): docs/folk/tome.md.

## Either hand (runtime)

`FolkItems.fits` adds to `fits`: no two-handed item in the off hand. The Tavern's hand grids offer every item (`FolkItems.options`); one
put in the other hand keeps its hand through a save (`path#hand=weapon`). An item drawn for a taller body slides along its shaft on a
shorter one (`slide`). The live tree draws both hands; the Python reference draws the old ones as before.

## Grounded staffs ??

Jackson, 2026-12-28: "staff users should allow staff to rest on ground / bottom of staff anchored to ground for many animations, they may
rest weight on it". `FolkHold.staff` (`addons/paperdoll/folk_hold.gd`, rules `holds.staff` in `Assets/rigs/folk.d/82-holds.json`): any
item tagged `staff`, in any style, in the main hand (else in the near hand), laid over the pose last (`UvFolk.pose_of`'s hook).

- **Where.** `holds.staff.anims` (and their variants): idle, waiting, ready, guard, investigating, debuffed, dazed, downed (kneeling),
  hurt and hit, the walk and its leads, the staff chant, barrier and imbues, the invocations, cast, the cleric's and the tome's casts. A
  key whose staff would slide more than `max_slide` (6) rows along its shaft to reach the ground, or whose shaft leans further from
  upright than `steep`, keeps it raised: the staff raise and spiral, the release up, a guard, a swing, the run with both hands.
- **The foot on the ground.** A planted pose carries `staff_ground`; the live tree (`FolkHold.grounded`, in `FolkTreePose.cut`) moves the
  staff so its lowest pixel stands exactly on the ground row (the feet's lowest row, `grips.plant.ground`), at the column the pose gives
  while the hand still holds the shaft (a pixel from it), else slid along its shaft through the hand (the old slide for small bodies, in
  both directions). Every drawing, in-betweens too.
- **Leaning on it** (`fixed`: hurt, hit, downed): the foot stays where it rests in idle (`FolkHold.rest`), at idle's turn, and the hand is
  solved onto the shaft each key (`_reach_on`: the shaft pixel at the hand's own row, else the nearest it reaches): the unit recoils or
  kneels holding it.
- **The walking staff** (`walk`): planted on keys 0-4 as the far foot is (its column the far foot's plus `foot_dx`, in every drawing: as
  planted as the foot, which walks back under the body), lifted 1-2 rows and swung forward on keys 5-7, the hand on one shaft pixel the
  whole walk (`walk_plan`), the staff at one turn (no rotation pops).
- **Weight on the staff** (`weight`: idle, waiting, debuffed, dazed, downed): the body leans `lean` (4 degrees: a pixel at the shoulders)
  toward the staff and the hand climbs `raise` (2) rows up the shaft, the foot where it stood. `tired`: a figure with a drowsy, relaxed,
  exhausted, tired or winded modifier leans 6 degrees with the hand 3 rows up, in the ready stance, guard, investigating and the chant too
  (the drowsy hold's slack arm gives way to the staff).
- **Beside the body, not behind it** (2026-12-29, the casts showed only the crescent: `FolkHold.beside_body`, `holds.staff.beside`): a
  staff stood through the body (its foot's and the hand's columns within `margin` (2) of the torso's: a cast's hands before the chest)
  stands beside it on its hand's side instead, the nearest column out (up to `out` (4) more) the hand reaches on the shaft; one that
  would stay raised there (its slide too long) is stood straight up (turned to `w`, 90) beside the body if its drawing is steep. Not while
  leaning on it (`weight`, `tired`: where it rests). The live tree's facing model only (`FolkHold.staff_beside`, off for the samples'
  before). Checked by `Tests/folk_audit_test.gd` (the staff shows, 8 pixels and 40 % or more, in every drawing of every staff cast).
- Only the live tree stands the staff (the baked strips and the Python reference draw as before).

Tests: `Tests/folk_hold_test.gd` (the foot on the ground row in every planted drawing for a wizard, a halfling, the sun cleric and a
drowsy wizard; raised moments not grounded; the walking staff never sliding from the far foot, lifted, held throughout; the weight lean in
idle and harder when drowsy). Sample: `screenshots/tavern/r13-staff.gif` (wizard, halfling, tired wizard: idle, walk, chant, imbue,
hurt, kneeling; `r13-staff-before.gif` without).

## Hooks

HOOKS.md: `UvFolk.compose` / `pose_of` and `folk.compose` call `gripped` after `posed`; `UvFolk.frame` and `folk.frame` call `offhand`
after the weapon held over the body; `UvFolk._weapon_set` and `folk_compose.weapon_set` ask `FolkGrip.weapon_set` first; the Tavern
clears what a choice rules out and greys out what doesn't fit.

## Staff builder ??

Jackson, 2026-12-29: "more staff options / how about a wooden gnarled staff with a crescent at the end, and a ball of fire / casting
element for current spell in the center of the crescent? / staff should be mostly straight up and down to the ground in resting /
implement / expand such that it can be created by a player in forge".

- **Parts.** A staff is a spec `{shaft, head, foot, wood, metal, gem, core}`: shaft `straight`, `gnarled` (a one-pixel bow, bark tones,
  knots either side), `knotted`, `twisted` (two columns, a spiral of light), `shod` (metal bands); head `plain` (a knob), `crescent`,
  `cradle` (metal prongs round an orb), `fork` (a branch), `ring`, `crystal`; foot `plain`, `cap`, `spike`; tones by name (woods oak, ash,
  ebony, yew, bone; metals brass, iron, silver, gold, bronze; gems ruby, sapphire, emerald, amethyst, topaz). `core`: `spell` (the current
  spell's element in the head's socket, live), `gem` (a fixed gem there) or `none`.
- **Data and code.** The pixel maps (each head drawn three ways), shaft runs, feet, tones and cores: `Assets/rigs/folk.d/88-staffs.json`,
  written by `python3 Util/folk_staff.py build`. Python `Util/folk_staff.py` and Godot `addons/paperdoll/folk_staff.gd` (`FolkStaff`)
  build the same pixels (`Tests/folk_staff_test.gd` compares the named staffs' files).
- **Drawings.** Three per staff on a 24x28 canvas (the grip still at 12, 12; taller than the weapons' 24x24 so an upright staff stands
  over its wielder's shoulder): `n` (straight up), `nne` (the rest) and `ne`; `weapons.json` class staff now lists `drawn: ["ne", "n"]`, so
  every 22.5 degree turn is a flip of one of them (the old `staff-nne-ai` has neither file and draws as before).
- **Where a staff lives.** A built staff is a part at a path that is its spec, `garb://staff/<shaft>.<head>.<foot>.<wood>.<metal>.<gem>.<core>-nne-ai.png`:
  `UvFigure.part` and `UvDoll.part_at` build it on first use (FolkGarb holds it), `UvDoll.part_path` and `dress` name it by its sidecar's
  spec, so a save, a figure file and a word all bring back the same staff. The named staffs are files too (`python3 Util/folk_staff.py art`):
  `Assets/parts/weapon/staff-{gnarled-crescent,ash-cradle,yew-fork,ebony-ring,iron-crystal}-{n,nne,ne}-ai.png`, their sidecar's `staff`
  the spec, `socket` where the core sits.
- **Catalogue.** Its entry (FolkItems, from the sidecar): class staff's tags (`one_hand`, `reach`, `staff`, `focus`) and `slide`, so it
  plants, holds and casts like the old staff, in either hand, for any unit. `FolkItems.options` lists the named staffs and every staff
  built this session, so the hand grids and `hold` offer them.
- **The core** (`FolkStaff.core_layer`, drawn by the live tree with the staff): at the socket at the staff's turn, moved as the item was
  (slid, stood on the ground), the element's 5x5 frames (`cores`) in its tones (`compose.elements`): a ball of fire for embers (fire), a
  crackling spark for lightning (storm, sparking), a frost shard, a radiant mote (holy, buff), a shadow wisp, an arcane orb, a venom bead
  (nature, curse). It burns full (`lit`) while the pose has energy or the animation casts (cast, invoke_*, the staff chant, imbues and
  barrier, the cleric's casts, tome_cast), else a faint ember; the cast's own tint switches it, else the figure's element. Its pixels go
  only where the staff draws nothing (its centre aside). `FolkCompose.tip_of` (the `tip` anchor) is the socket for such a staff, so the
  cast's energy gathers in the crescent.
- **Upright resting** (`holds.staff.upright` in `82-holds.json`, `FolkHold.upright_at`): a staff with an upright drawing stands straight
  up and down in idle, waiting, ready (and its leads), investigating, debuffed, dazed, the staff chant, the cleric's prayer, the tome's
  reading and chant, and while leaning (hurt, hit, kneeling, where idle stands it): turned to `w` 90, its foot `out` (7) columns from the
  neck on its hand's side (brought in a column at a time until the hand reaches), the hand solved onto the shaft at its own row (the
  weight's and the tired lean's `raise` rows up it). The walk keeps its plant and swing, the staff upright the whole walk and planted
  `walk_dx` (5) past the far foot. A raised built staff never goes through the ground (`FolkStaff.above_ground`).
- **Builders.** The Tavern's weapon and off-hand slots show a row of choices under the grid (shaft, head, foot, wood, metal, gem, core:
  `Tavern._fill_staff`); a pick builds the staff from the one in that hand (else the default gnarled crescent) and puts it there. SoulOps'
  `staff` verb does the same from words: `staff main gnarled crescent oak brass spell`, `staff off head=ring`, `staff main ruby` (a gem
  word sets the core to gem); each word is placed by the key whose choices hold it, the rest kept (`FolkStaff.from_words`, the Tavern's
  `_put_staff`): the same staff whichever way it was made.
- Samples: `screenshots/tavern/r15-staffs.png` (every shaft x head, n | nne | ne), `r15-crescent.gif` (a fire wizard idle, walking,
  casting with the fireball in the crescent, then lightning and frost).

## Round 24 ??

Ground items and support, the stab, pole swing, throw and chant, worn robes and witch hats, the reactive trim, the ponytail and the
Lancin, Wearg, Coven and witch units: docs/folk/support.md.
