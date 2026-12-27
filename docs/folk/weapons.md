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

## Hooks

HOOKS.md: `UvFolk.compose` / `pose_of` and `folk.compose` call `gripped` after `posed`; `UvFolk.frame` and `folk.frame` call `offhand`
after the weapon held over the body; `UvFolk._weapon_set` and `folk_compose.weapon_set` ask `FolkGrip.weapon_set` first; the Tavern
clears what a choice rules out and greys out what doesn't fit.
