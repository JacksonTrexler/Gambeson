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
- **Clear of the face** (2026-12-29: the fireball in the palm covered part of the face, the small orc's orb sat at its chin;
  `FolkHold.clear_of_face`, `holds.palm.clear`): when the palm, its orb or its energy would cover the face's pixels (the face and the eyes
  as the rest drawing shows them, `FolkHold.face_rel`, with a pixel's margin at a tenth of the cost), the upper arm is turned (`upper`, up
  to 30 degrees either way) and the forearm lowered (`fore`, up to 60) by the least total that clears it; the energy stays just above the
  palm. Every body size (a small orc holds its orb at the hip). The same goes for a small item held up in the near hand that isn't on a
  palm (a holy symbol, a wand: `FolkHold.held_up`) and a main item carried held up. Then, as a last guard, the cut moves any energy stamp still on the face
  forward (up to 3 px) and down (2) by the least that clears it (`FolkCompose.clear_of`, `compose.fx.clear`). The live tree's facing model
  only (`FolkHold.clear_face`). The hand itself draws over the beard by depth (docs/folk/tree.md "Draw order by depth").
- Only the live tree draws the palm (as attachments): `UvFolk.compose` and the Python reference don't take the hook, so the baked strips
  and their parity tests are as they were.

Tests: `Tests/folk_hold_test.gd` (a palm, attached to the forearm, under every held key of the three invocations for a staff caster and
bare hands; the energy just above it; none at the release; the orb in the palm in idle, walk and casts). Samples:
`screenshots/tavern/r13-palm.gif` (flame, lightning, frost, an orb, bare hands; `r13-palm-before.gif` without the holds), made by
`Util/folk_hold_capture.gd` and `Util/folk_hold_gif.py`.

## Light orbs ??

Jackson, 2026-12-29: "offhand "weapon" holding magic light / element ball to illuminate "magic lightsource"". A small ball of magic light,
or of an element, held floating just above the open palm, in either hand, by any unit, with a real light of its own.

- **Items.** Eight catalogue entries (`Util/folk_items.py`, `72-items.json` `catalogue` and `light_orbs`; art `python3 Util/folk_items.py
  orbs`: `Assets/parts/weapon/light-orb[-<element>]-nne-ai.png`, frame 0, with sidecars and `.tres`): `light-orb` (a pale wisp of magic
  light), `-flame` (a ball of fire, a tongue licking up and guttering), `-spark` (a white point in a yellow cross, blue arcs jumping round
  it), `-frost` (a pale faceted light, a glint turning round its rim), `-radiant` (a white mote, four rays pulsing out), `-shadow` (a dark
  knot, a curl of smoke rising: its light darkens), `-arcane` (a violet glow, a bright fleck circling it), `-venom` (a green bead, a drip
  gathering and falling). Tags `one_hand focus held_up light upright`: it holds like a focus (the casting gate; the off hand's present hold;
  carried before the body in the main hand), any style. `palm: true` makes it a palm item (`FolkHold.palm_item`: the hand opens palm-up
  under it whenever it's held), held lower than a palm-up energy (`palm_upper` 10-20, `palm_fore` 55-65: before the chest, under the face).
- **Drawing** (`FolkLightOrb.cut_hook`, `addons/paperdoll/folk_light_orb.gd`; one line in `FolkTreePose.cut` after the hand items): the
  item's pixels redrawn from its element's 8 frames (5 x 5, tones core, light, mid, edge) by the pose's tick (a loop's key), `float` (2) rows
  over the palm, bobbing a pixel in place (`bob`; not in the walk and run, whose bodies bob already). A cast's energy at the orb moves with
  it. Its **glint**: the pixels under and beside it (never above its middle: not the face) lifted toward its light tone, 35 % one pixel away,
  15 % two (a shadow orb's darkened toward its edge tone), so it lights its palm on any map, the bright default one too.
- **Light.** A catalogue entry's `part_tags` are now the item's own (`FolkItems.tagged`, `FolkTreePose.cut`'s first step: under the figure's
  own tags for `main`/`off`, so a figure's `"offhand": ["light_radius=12"]` wins): `glow=<colour>`, `light_radius`, `light_power`,
  `flicker` by element (flame 34 px, 95 %, flicker 3; frost steady; shadow -75 %). FolkLight marks the orb shining and gives off its light
  from its pixels' middle, so it lights its holder (at the rig's `self` share, from that side), its neighbours (their edges facing it) and
  the ground, through the rig's shader and `FolkLight.shade` alike, and moves with the hand as the unit walks and casts.
- **Words and the Tavern.** `hold off light <element>` (any of its words: `fire`, `lightning`, `holy` ...; `hold main light` the plain
  one), refused with the elements offered for an unknown word; the hand grids list all eight (`FolkItems.options`); saved with the unit as
  any part. The baked strips and the Python reference draw frame 0 at the hand (no palm, no light).
- Tests `Tests/folk_lightorb_test.gd`: catalogue, words, save; every element in either hand on four styles (in its tones, whole, floating
  clear of an open palm); its light coloured by element; a neighbour lit on the side facing it and the holder most where it holds it; the
  light following the hand across a walk; the shadow orb darkening; the rig's uniforms and a port of the shader's maths against
  `FolkLight.shade`; the demo's orbs and walk. Samples: `screenshots/tavern/r16-lightorb.gif` (each orb carried by a hooded rogue walking
  past a villager on a dark floor, 4x, 24 fps, shaded on the CPU as the shader shades: `Util/folk_lightorb_capture.gd`,
  `Util/folk_lightorb_gif.py`), `r16-demo.gif` (the Starnest demo with the orbs).

## Arms ??

Jackson, 2026-12-28: "caster animation arms (particularly off-hand) are a little floppy, units should move their arms to facilitate movement
when possible ... a fully able wizard should still look dramatic / striking when he struts in and casts a spell to turn the tide of battle".

**Why they read floppy** (measured on the classic and fire wizards, the sun cleric and the tome caster: each arm's key-to-key travel in
degrees, and how much of it the motion response's drag gave). Drag gave nothing in any cast or loop (`FolkBuild.responded` swings arms only
on a push: walk_in/out, dodge, hurt), so the floppiness was in the keys: in the invocations a staff caster's staff arm didn't move at all
(0 degrees over 8 keys); in the staff casts the free hand hung at its idle angle and was swung back loose on the release (-30, -20: a
straight arm trailing behind); the idle swung the free arm 70 degrees as a pendulum; the steady style's run held both arms still.

`FolkArms` (`addons/paperdoll/folk_arms.gd`, rules `arms` in `Assets/rigs/folk.d/86-ability.json`) lays purposeful keys over the live
tree's poses (`UvFolk.pose_of`, before the grip solve and the holds, so a staff still stands on the ground and a palm still opens):

- **Roles.** A cast's casting arm is the one its energies sit at (`hand_l`, `hand_r`; `tip`: the hand holding the main item; `between`:
  both, no support); the other is its support arm, by what it holds: `empty`, `staff`, `item`. Stages map to phases (`arms.phases`: lift,
  in, hold, peak, out, follow, back, settle), so the cleric, tome and staff casts and the style casts (call, focus, thrust ...) all fit.
- **Support, empty hand** (set where the cast leaves the arm slack: a straight arm between -70 and 34 degrees): brought forward clear of the
  body on the gather (48, 72), drawn in on the peak, a straight counter-sweep held back on a forward release (-50, -60), thrown back and up
  behind on an overhead one (-112, -128: with the staff raised, a V; a hand raised in front would sit behind the head), lowered to the
  side on the ease. Authored gestures (a hand at the chest) are kept. Lift and settle keep the cast's own keys, which meet the idle.
- **Support, staff** (added): braced on the gather, lifted a little on the peak, driven forward and down on the release (+12, +18; FolkHold
  slides the staff so its foot stays on the ground), settling: 76 degrees of its own in each invocation, was 0. **Item** (a tome, an orb):
  presented, pushed out on the release.
- **Accent, the casting arm:** its peak drawn 14 % further back from the release (at most 14 degrees), a forward release straightened (45 %
  of the elbow's bend out), carried 8 % further in the follow-through; the body rears back 2 degrees on the peak and drives 2 into the release.
- **Idle:** a caster's empty hand keeps 30 % of its swing about the idle's first key (70 degrees of travel became 22; the first key, where
  every animation meets the idle, is unchanged). **Stride:** a slack walking arm swings 15 % wider with the elbow bent (fore = upper + 10
  + 45 % of the forward swing), so it drives instead of dangling; a run whose arm the style holds still pumps it with the legs (24, 30
  degrees at full stride, opposite its own side's leg): 0 degrees became 192.
- **Drag:** on an able arm only a quarter of the motion response's swing is kept, a small settle at the end of a move; a limp arm keeps it all.

## Ability: how much will an arm has ??

The reference table is `ability` in `Assets/rigs/folk.d/86-ability.json`. `FolkArms.control(fig)` gives each arm segment a control 0..1:
`[upper, fore]` for `al` and `ar`, the product of the arm's part tags (the shoulder's for the upper arm, the elbow's for the forearm;
tags inherit down the arm as part tags do, so `"arm_l": ["injured"]` reaches the forearm, the hand and what it holds) and the figure's
states (its modifiers). Within 0.05 of 1 or 0 it is taken as 1 or 0.

| part tag | control | state (modifier) | control | from (a unit, `DollLook.ability_states`) |
|---|---|---|---|---|
| injured | 0.4 | weak | 0.55 | health at or under 30 % (or the dazed_str or asphyxia effect) |
| numb | 0.3 | very_weak | 0.2 | health at or under 15 % |
| broken | 0.1 | exhausted | 0.5 | winded, strained, sprint_debt |
| paralyzed, limp | 0 | drained, drained_dry | 0.4, 0.12 | health at or under 30 % and energy at or under 20 % (12 %: dry) |
| | | stunned, dazed | 0.15, 0.4 | the stunned or dazed effect, a helpless stat |
| | | dozing, asleep | 0.3, 0 | a drowsy or sleep status |

At 1 an arm plays its purposeful keys; at 0 it hangs (`FolkArms.hang`): straight down under gravity, swung after the body (9 and 15 degrees
a unit of the motion's push, 1.2 and 2 degrees against each degree the trunk turned since the last key, and in the loops 40 % of its own
swing one key late, the forearm trailing the upper arm by half the upper arm's last move): the old floppy arm. Between, the keys and the
hang blend the short way round. A hand under 0.5 drops a palm-up hold, and the energy a weak arm holds is drawn a size smaller under 0.5
and again under 0.2 (never under 1): a drained caster casts a spark, not a sun before its face. Weakened hold levels (`drowsy`,
`relaxed`: docs/folk/combat.md "Holding by state") stay the hold system's.

In battle `DollLook.dressed` puts the unit's states among its doll's modifiers (`ability_dressed`), and `Unit._ability_check` (on a health
change, a new effect, each animation) dresses the unit anew when they change, so a unit brought to its last hit points casts with sagging
arms. A figure's own `part_tags` and `modifiers` set them in the Tavern and in samples.

## Action and reaction ??

Jackson, 2026-12-28: "need to minimize dissonance between a units action in one part and the effect / reaction another has". The battle
works a cast out at once, before the caster's animation plays; every look it brings on another unit now starts on the drawing the action
lands on: an attack's strike (the last key of its first strike run) or a cast's release (the first key whose stage is in
`FolkRate.HIT_STAGES`: release, flash, thrust, slam ...), at the tempo, on the timing track the caster's sprite plays (`Unit.hit_time`).

| what | where | waits for |
|---|---|---|
| a blow's wince, red flash, blood; the target's hit animation | `Unit._winced`, `Unit.hit` | the attacker's strike or release (round 13) |
| a buff's cheer, a debuff's fright | `Unit._felt` (afflict) | the caster's release: `Unit.cause`, set by `Battle._apply` round a cast's steps |
| a heal's relief or thanks | `Unit._felt_heal` | the healer's release (`healed_by`) |
| a cleanse's relief | `Unit._felt_relief` | the caster's release (`cause`) |
| the caster's own energy (burst, bolt, flare, spread, aura) | the composed cast's release key | drawn on that key itself |

**The hook for new skills:** `target.react_to(by, callable)`: on `by`'s strike or release drawing when `by` is a folk unit on the live tree,
else at once. `Unit.on_strike` now also serves a reaction asked after the action began (a reaction worked out later): on the strike drawing
still to come (`_strike_due`), at once if it has shown and the action still plays (`_strike_end`), else after `STRIKE_WAIT` (0.3 s) for an
action that never plays. The HP bar and floating numbers still change when the battle works the cast out (not yet moved to the release).
Siphon tethers are continuous (FolkSpiritFx), not tied to a release.

Tests: `Tests/folk_arm_test.gd` (the support arm keys its own moves in every cast, staff and bare-handed; the accent; driven strides, a
pumping run, a still idle hand; drag on an able arm at most a quarter; the table's controls and products; a paralyzed arm at the hang, an
injured one between, a very weak caster's arms near it, nothing detached, a limp hand without its palm; a unit's states from its health and
effects; a buff's, a heal's and a late reaction all on the cast's release, within a drawing of the tree's release key). Samples:
`screenshots/tavern/r14-arms.gif` (the fire wizard walking in, casting a charged staff raise and a staff attack, idling: before, after, an
injured off arm, a drained caster) from `Util/folk_arm_capture.gd` (`arms=off` for before) and `Util/folk_hold_gif.py`;
`r14-sync.gif` (an invoke blast and its target's reel at once, as before, and on the release) from `Util/folk_sync_capture.gd`.

## Hooks

Three one-line hooks (HOOKS.md) put this in the runtimes: `UvFolk.anims`/`folk.anims` return `composed(style, out)`, `UvFolk.armed`
starts with `A = FolkCompose.tweaked(A, wset)`, and `UvFolk.frame`/`folk.frame` end with `energy(img, fig, ctx, fr, o, pose)`
(HOOKS.md asks for `sub` to be passed too, so an orb held in a style's own animation pulses by its frame). `UvFolk.pose_of` calls
`FolkArms.purposeful` before the grip solve and `FolkArms.limp` last (live tree only; the baked strips and the Python reference don't).
