# Folk magic: composed animations ??

Magic casts for folk units, built by composition rather than as separate animation sets (Jackson, 2026-12-25: "create weapon style for
magic element invocation ... () has optional "charged" component animation variant using extended or interjected animation data.
implement in composition mindset not as fully separate animation sets for charged/uncharged. compatible with off-hand / staff").

- Rules: `Assets/rigs/folk.d/50-magic.json`, the rig's `compose` block (an overlay merged over folk.json).
- Python reference: `Util/folk_compose.py`. Godot: `addons/paperdoll/folk_compose.gd` (`FolkCompose`). They match pixel for pixel
  (`Tests/folk_magic_test.gd`, numbers from `python3 Util/folk_compose.py sig`).
- Samples: `python3 Util/folk_compose.py sample` writes `magic-<cast>.png` (8x strips) and `magic-<cast>[_<variant>].gif` (in from idle
  and back) to `/mnt/project-files/screenshots/tavern/`.

## Making an animation

An animation in `compose.anims` is 8 frames, each a pose (as a style's anims: `al`, `ar`, `ll`, `lr`, `lean`, `look`, `gaze`, `eyes`,
`mouth`, `w`, `hair` ...) with a `stage`. The casts all use the same stages, so variants fit any of them:

| stage | | stage | |
|---|---|---|---|
| lift | in from idle (1 of 2) | release | the cast lets go |
| gather | in from idle (2 of 2), the energy gathers | follow | its follow-through |
| charge | holding it (charged variants lengthen this) | ease | out to idle (1 of 2) |
| peak | the moment before (flash) | settle | out to idle (2 of 2) |

The coalesce invocation names its 5th frame `raise` (the energy lifted overhead before the release).

**Gestures** (`compose.gestures`) are named partial poses: a frame's `"use": ["up", "al_back", "brace"]` merges them in order, then its
own keys go over them. New casts are mostly gestures plus an energy per frame. Every limb is written out when a cast is built, so
variants and tweaks can add to them.

**Energy** is a pose key: `{"kind", "size", "at", "dx", "dy", "phase", "tint"}` or a list of them. A stamp (`compose.stamps`,
`<kind><size>[_<phase>]`) is drawn centred on the anchor in the element's four tones (core, light, mid, edge; lower-case `a-d` only
where nothing is drawn: behind the body), then the drawn pixels beside it are lit toward the light tone, 1 px then 2 px away, by
`compose.light[size]` (as the `radiating` material tag lights its neighbours). A size with no stamp falls back to the largest drawn.

- kinds: `mote` (sparks closing in, phased), `orb`, `flash` (star), `burst` (a blast, opening right), `flare` (a release upward),
  `bolt` (a streak sent out), `spread` (a barrier's arc), `spiral` (two streaks round the body, the far half behind; phased),
  `aura` (a ring rising up the body; phased).
- anchors: `hand_l`, `hand_r`, `between` (the hands' middle), `tip` (the held weapon's far end), `between_tip`, `body`, `head`.
- colour: the energy's `tint`, else the figure's `element`, else `compose.element` (arcane). Elements: arcane, fire, frost, storm,
  nature, holy, shadow, curse, buff.

## Variants

`compose.variants.<v>.ops`, plus an animation's own `variant_ops.<v>`, applied in order. An animation lists the variants it ships
(`"variants": ["charged", "held"]`); each comes out of `anims()` as `<name>_<v>`. Any other combination is made at run time:
`FolkCompose.make(style, name, ["curse", "charged"])`.

| op | does |
|---|---|
| `extend {at, frames}` | adds frames after the stage's last frame, each a delta from it (a longer charge) |
| `interject {at, frames, from}` | puts frames in before the stage's first frame; `from`: the stage (or `prev`, the frame before) they are made from |
| `over {at, ...delta}` | lays a delta over every frame at those stages (`*`: all) |
| `loop {at, frames}` | the animation becomes a loop of frames made from the stage's frame |
| `anim {set}` | the animation's own fps or loop |

A delta: `use` (gestures), `set`, `add` (numbers add; limbs per angle; `energy: n` grows each energy's size), `energy {keys}` (laid into
each energy: a kind, tint, phase, offset), `energy_one` (only the first energy kept), `drop`, `stage`.

- `charged`: 4 more charge frames (the energy growing 1 then 2 sizes, a squint, a grimace), a flash put in before the release (made from
  the frame before it), and a release one size stronger: 13 frames.
- `held`: the charge as an 8-frame loop, to play until the cast is let go.
- `curse`: a sickly tint, hunched, eyes narrowed, a clawed hand. `buff`: a warm tint, upright, a smile, an open palm.

## Weapon tweaks

A held weapon changes the composed animations that allow it (an animation's `"tweaks"`) without a set of its own:
`compose.tweak_of` maps a weapon set to a tweak, and `compose.tweaks.<t>` says what it does: `swap` (the casting hand moves to the other
arm, its energy with it), `set` (keys over every frame), `ops` (as a variant's), then each frame's own `tw.<t>`.

- bare hands: the invocations cast with the far arm (`ar`, on the side it faces: a hand reaching forward reads clear of the face).
- `staff` and `onehand`: the weapon stays in the far hand (upright at the side; low and forward), the near hand casts, kept lower in
  the release so it stays off the face; the coalesce gathers in one hand.
- `offhand` (a shield or tome in the near hand: a figure's `weapon_set: "offhand"`): the far hand casts as written, the near one low.

The staff casts (`staff_*`) are written for a staff in the far hand and take no tweak.

## The casts

| animation | what | variants |
|---|---|---|
| invoke_raise | a hand raised (charge, flash), then swept down to call it | charged, held |
| invoke_blast | a hand drawn back (charge), then blasted out | charged, held |
| invoke_coalesce | gathered between the hands, raised, let go above | charged, held |
| staff_raise | the staff raised, its head flashing and glowing | charged |
| staff_chant | a loop: the staff before it, the free hand at its chest, the staff's head pulsing | |
| staff_imbue_self | a finger gesture beside the head, then a ring rising up the body | curse, buff, charged |
| staff_imbue_other | the same gesture, then pointed: a bolt sent out | curse, buff, charged |
| staff_attack | the energy spiralled round the body, then cast from the staff's head | charged |
| staff_barrier | the staff planted, then a barrier spread from the free hand | charged |

Head movement stays gentle: a `look` of 1 px at the peak at most, the eyes (`gaze`) doing the rest.

## Hooks

Three one-line hooks (HOOKS.md) put this in the runtimes: `UvFolk.anims`/`folk.anims` return `composed(style, out)`, `UvFolk.armed`
starts with `A = FolkCompose.tweaked(A, wset)`, and `UvFolk.frame`/`folk.frame` end with `energy(img, fig, ctx, fr, o, pose)`.
