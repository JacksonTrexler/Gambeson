# Folk magic: composed animations ??

Magic casts for folk units, built by composition rather than as separate animation sets (Jackson, 2026-12-25: "create weapon style for
magic element invocation ... () has optional "charged" component animation variant using extended or interjected animation data.
implement in composition mindset not as fully separate animation sets for charged/uncharged. compatible with off-hand / staff").

- Rules: `Assets/rigs/folk.d/50-magic.json`, the rig's `compose` block (an overlay merged over folk.json).
- Python reference: `Util/folk_compose.py`. Godot: `addons/paperdoll/folk_compose.gd` (`FolkCompose`). They match pixel for pixel
  (`Tests/folk_magic_test.gd`, numbers from `python3 Util/folk_compose.py sig`).
- Samples: `python3 Util/folk_compose.py sample` writes `magic-<cast>.png` (8x strips) and `magic-<cast>[_<variant>].gif` (in from idle
  and back) to `/mnt/project-files/screenshots/tavern/`; `python3 Util/folk_compose.py fxsample` the effect tags and the dark orb
  (`fx-*.png`, `fx-*.gif`); `fxsig` the numbers `Tests/folk_magic_test.gd` checks them by.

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
  `aura` (a ring rising up the body; phased), `dark_orb` (pulsing by itself: The dark orb, below).
- anchors: `hand_l`, `hand_r`, `between` (the hands' middle), `tip` (the held weapon's far end), `between_tip`, `body`, `head`.
- colour: the energy's `tint`, else the figure's `element`, else `compose.element` (arcane). Elements: arcane, fire, frost, storm,
  nature, holy, shadow, curse, buff, void.

## Effect tags on the casting hand ??

`compose.fx`: at the stages it names (gather, charge, peak, flash), each energy anchored at a hand or the staff's tip lays its element's
material effect tags (docs/folk/materials.md "Magic effects") on the pixels drawn within `radius` of that anchor, as drawn before the
energy goes over them: fire embers, frost frost, storm sparks gathering then lightning at the charge, nature venom, holy radiant, shadow
and void shadow, curse shadow and sickly venom, buff gold radiance and sparks, arcane runes. `elements.<el>` is a list (every stage) or
`{stage: [tags]}`. A frame's own `"fx": [{"at": "hand_l", "tags": ["lightning=#ffffff"]}]` adds more at any stage. Composed frames
carry their index as `beat`, so an effect moves frame by frame whatever plays them. An anchor in the air (`compose.fx.on_energy`: `between`, the
coalesce's spot between the hands) lays its tags on the energy drawn there, read after it is drawn (there is no hand to tag).

## Who gets the casts (load time)

Composed casts are 319 of a strip's 467 frames, so only figures that cast get them (`compose.gate`): a figure's own `"casts": true/false`
decides; else a weapon of a casting set (`staff`), an `element`, or a caster's tag (caster, mage, wizard, sorcerer, witch, cleric,
priest, druid, shaman, warlock). `FolkCompose.casting_set(fig, wset)` marks anyone else's weapon set (`/plain`), `tweaked` then leaves
the composed animations out, and `plain_set` takes the mark off for the weapon's own animations: 148 frames. HOOKS.md puts it in
`UvFolk.weapon_set` / `folk.compose` and `armed`.

## The dark orb ??

The `dark_orb` kind (Jackson: "pulsing dark orb"; stamps in `folk.d/55-effects.json`): a near-black core in a purple and indigo rim,
in the `void` element's tones. It pulses on its own over an 8-frame loop (`compose.pulse`: small, swelling, full, a bright rim pixel on
the beat, back), whatever phase the energy says, by the pose's tick, else its frame (`energy(..., sub)`), else its `beat`. Its light
pulls what's beside it toward a near-black (`compose.glow.void`), strongest on the beat (`compose.light_of`). Sizes: 1 held (3-5 px),
2 thrown (5-7), 3 a charged throw (5-9).

- Held: any frame's `"energy": {"kind": "dark_orb", "size": 1, "at": "hand_r", "dx": 2, "dy": -2, "tint": "void"}` (a warlock's idle).
- Cast: the `void` variant on the invocations turns every energy into the orb, gathered, held and thrown (`invoke_*_void`,
  `_void_charged`, `_void_held`); a figure with `"element": "void"` colours the rest the same way.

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
- `void`: every energy the pulsing dark orb (above), the follow-through flung further.
- `curse`: a sickly tint, hunched, eyes narrowed, a clawed hand. `buff`: a warm tint, upright, a smile, an open palm.

## Weapon tweaks

A held weapon changes the composed animations that allow it (an animation's `"tweaks"`) without a set of its own:
`compose.tweak_of` maps a weapon set to a tweak, and `compose.tweaks.<t>` says what it does: `swap` (the casting hand moves to the other
arm, its energy with it), `set` (keys over every frame), `ops` (as a variant's), then each frame's own `tw.<t>`.

- bare hands: the invocations cast with the far arm (`ar`, on the side it faces: a hand reaching forward reads clear of the face).
- `staff` and `onehand`: the weapon stays in the far hand (upright at the side; low and forward), the near hand casts, kept lower in
  the release so it stays off the face; the coalesce gathers in one hand.
- `offhand` (a shield or tome in the near hand: a figure's `weapon_set: "offhand"`): the far hand casts as written, the near one low.

The staff casts (`staff_*`) are written for a staff in the far hand and take no tweak, except `plant`/`half`.

Two-handed weapons rest on the ground (`plant`, `half`) and an open tome marks the set `+tome` (tweak `tome`, with its chant, read and cast): docs/folk/tome.md. A tweak can apply to the casts of another (`for`), take a frame's tw of another (`tw_from`), differ per cast (`tweak_keys`) and end on the weapon set's own idle arms (`guard`); a composed animation can need a mark (`needs`) or take another's place (`replaces`).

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

The cleric style has its own composed casts (pray, bless, heal, smite, curse, ward, turn undead; `"styles": ["cleric"]`):
docs/folk/cleric.md.

Head movement stays gentle: a `look` of 1 px at the peak at most, the eyes (`gaze`) doing the rest.

## Palm-up holds ??

Jackson, 2026-12-28: "if a wizard holds lightning, flame etc, arm should face open palm upwards as if managing it / holding an orb".
Composition, no new sets: `FolkHold.palm` (`addons/paperdoll/folk_hold.gd`, rules `holds.palm` in `Assets/rigs/folk.d/82-holds.json`)
is laid over every pose last (`UvFolk.pose_of`'s hook), keyed by the frame's stage and its energies:

- **When.** An energy of a held kind (`orb`, `mote`, `dark_orb`) at a hand at a held stage (gather, charge, peak, raise, the staff
  chant's stages, or no stage at all: a style's own held flame, a warlock's dark orb) turns that hand palm-up, if the hand is empty or
  holds a palm item (`holds.palm.items`: the orb). An energy `between` the hands is held over the forward (far) hand unless it holds
  something. The release, follow-through and leads keep the cast's own hand (a burst, a bolt, a flash). `skip`: the imbue's finger gesture.
- **The arm.** A level or slightly raised hold (forearm under `raised`, 140 degrees from hanging) brings the forearm to `fore` (85-95:
  level) and the upper arm to `upper` (0-15: the elbow at the side); an arm raised overhead (the invoke raise, the coalesce's raise)
  keeps its angles and the palm is drawn flat on top of it.
- **The palm** (the live tree, `FolkHold.palm_px`): the hand's own pixels redrawn as an open palm, flat and cupped: its lightest tone on
  the palm's row (a hand's length plus its width less one: 4 px on a medium body), its darkest on the row under it (a pixel shorter), its
  middle tone on the fingertips curled up at the front. It starts at the wrist, joined to the forearm, and keeps the hand's materials
  (a gauntlet's palm is steel).
- **The energy** sits just above the palm: its bottom row on the row over the palm's top, centred on the palm (dx, dy set on the
  energy; `gap` rows more by element, none now). On a level palm it is no bigger than `max_size` (near hand 1, far hand 2): the near
  hand holds in front of the chest, and a bigger stamp would cover the face. A raised palm keeps the cast's sizes.
- **The orb** rests in the open palm whenever it is held: lifted (`palm_lift_l`) so its globe's lowest row sits in the palm's row, its
  handle (the rows at and below its grip) left out, the palm's cup drawn over it (`hand_l:fingers`). Its energy follows it (the cut
  passes how far an item moved, `item_d_<hand>`, to `FolkCompose.anchor` and `tip_of`; a staff stood on the ground and a shaft slid on
  a small body move their tip's energy too).
- Only the live tree draws the palm (as attachments): `UvFolk.compose` and the Python reference don't take the hook, so the baked strips
  and their parity tests are as they were.

Tests: `Tests/folk_hold_test.gd` (a palm, attached to the forearm, under every held key of the three invocations for a staff caster and
bare hands; the energy just above it; none at the release; the orb in the palm in idle, walk and casts). Samples:
`screenshots/tavern/r13-palm.gif` (flame, lightning, frost, an orb, bare hands; `r13-palm-before.gif` without the holds), made by
`Util/folk_hold_capture.gd` and `Util/folk_hold_gif.py`.

## Hooks

Three one-line hooks (HOOKS.md) put this in the runtimes: `UvFolk.anims`/`folk.anims` return `composed(style, out)`, `UvFolk.armed`
starts with `A = FolkCompose.tweaked(A, wset)`, and `UvFolk.frame`/`folk.frame` end with `energy(img, fig, ctx, fr, o, pose)`
(HOOKS.md asks for `sub` to be passed too, so an orb held in a style's own animation pulses by its frame).
