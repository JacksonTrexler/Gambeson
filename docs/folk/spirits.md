# Spirits: the "Spirit of <X>" template, the Starman on the folk skeleton, glow by power, the siphon's look ??

Jackson, 2026-12-27:

- "i dont dislike the starmen you composed, keep the template and rename them as "Spirit of" "Lightning" / love to see a sample of other
  spirit types / use starman sprite as base before ripping it apart and creating a composed version"
- "starmen should have a subtle yellow fiery glow / magical glow. intensity should be based on their power / there is a subtle tether
  from them to nearby siphoned units: small glowing yellow glitter / twinkling particles float away from siphoned unit towards siphoning
  starmen. / siphoned units become pale the more health and energy they lose, they move slower too"
- "another nearby villager in demo scene unconscious, have them kneel and use sleep, full drain"
- (Starnest style guide) "use starman sprite for starmen in this scenario."

Code: `addons/paperdoll/folk_spirit.gd` (`FolkSpirit`: template, line figure, glow, tether, pallor, the game's siphon),
`addons/paperdoll/folk_spirit_fx.gd` (`FolkSpiritFx`: the run-time node), the `pallor` uniform in `shaders/folk_lit.gdshader`. Data:
`spirits` in `Assets/rigs/folk.d/78-demo.json` (written by `python3 Util/folk_demo.py build`; `python3 Util/folk_demo.py spirits`
writes the presets). Tests: `Tests/folk_spirit_test.gd`. Samples: `godot --headless --path . -s Util/folk_spirit_samples.gd`.

## The template

A spirit is the shared base (`spirits.base`: the composed starman: small, `float`, a stiff wild crown, a short robe, the body light's
radius) merged with its type's fragment (`spirits.types.<kind>`; dicts merge, anything else replaces): its title `Spirit of <Word> ??`,
colours (skin, eyes, crown, robe, trim, pants, body light), its effect tag (on the robe's pattern as a material tag, so the pattern
shines and gives off that colour), the crown glowing with a halo, glowing eyes, and small part swaps (the crown's spikes or style, the
robe's pattern), plus `spirit: {word, tag, line: {color, glow}}`. `FolkSpirit.figure(kind)` builds it; the presets
`Assets/uv/folk/runtime/u-spirit-<kind>-ai.json` are the same merge written out (the test checks they agree), for Bioforge.

| kind | title | effect tag | swaps |
|---|---|---|---|
| lightning | Spirit of Lightning ?? | radiating (+ `sparking!` on the free hand) | the composed starman as it was (renamed from `u-starman-ai`) |
| embers | Spirit of Embers ?? | embers | 4 long flame spikes, sun pattern |
| frost | Spirit of Frost ?? | frost | 6 short icicle spikes, runes |
| radiant | Spirit of Radiance ?? | radiant | 7 short sunburst spikes, circle |
| shadow | Spirit of Shadow ?? | arcane (+ `shadow` on the unit: darkens round it) | long dark hair, moons, violet eyes |
| venom | Spirit of Venom ?? | venom | green curls, eyes |

## The Starman first: the line figure

`FolkSpirit.line_px(joints)` / `line_image(cut, colour)` draw `Units/Starman.png`'s figure on the folk skeleton of any pose: its hollow
ring head (5 x 5, corners off) centred over the head's column, three rows over the head joint, joined to the neck; the spine neck to
pelvis; each arm from the spine two rows under its shoulder to the wrist (straight when the elbow is within a pixel of that line, as the
Starman's arms are; else through the elbow); each leg pelvis, knee, ankle. Bresenham lines, one pixel thick, one colour (the type's
`line.color`; Lightning's is the Starman's own `#e1f0ff`). The modifier `star_arms` raises the arms in the Starman's V in the resting
loops (al -135, ar 135 from straight down). So the original survives (the game's art is untouched) and walks, casts and idles as any
folk unit; the composed spirit is the next step. `spirit-lightning.gif` shows the art, the line figure and the composed Spirit of
Lightning side by side; `spirit-types.gif` every type's line figure over its composed one.

## Glow by power

`FolkSpirit.level(power, most)`: 0 without power, else 1..4 (power x 4 / most, rounded up). `halo(on, level, tick)` round a drawing's
pixels: a 1 px ring where nothing is drawn (side neighbours at `glow.ring[level]` alpha, corners two thirds and only from level 3), the
alpha breathing by `glow.flicker`, a few pixels dropping out each tick (`glow.drop`: fewer the stronger); from level 3 a faint outer
ring (`outer_ring`), each pixel on two ticks of three; `embers[level]` sparks rising off the top, a pixel a tick, fading inner to outer
(`#ffd84a` to `#ff9a30`). Ticks at `glow.fps` (8). `light(level)`: the body light (radius, power by level). `FolkSpiritFx.add_glow`
draws it under a unit (a FolkTree's render or a Sprite2D's texture, flipped with it), **additively** (a CanvasItemMaterial in add mode,
unlit): a glow brightens what's under it instead of tinting it olive. `spirit-glow.png`: levels 0..4.

## The siphon

- **The game's state.** The Starman's siphon is Starsap (`Skills/starsap.tres`: stat `sap`; `Battle._sap` drains Energy, then HP, from
  each unit of another side in `sap_reach` as its side's turn ends; `Battle.sapped(u, drained)`). `FolkSpirit.links(battle)` gives
  `[[holder, target]]` by the same reach and sides; `pallor_of(unit)` its pallor from `hp/max_hp`, `energy/max_energy`. Battle units
  don't draw these effects yet (below).
- **Tethers.** `FolkSpirit.motes(src, dst, tick)`: `tether.motes` (5) glitter motes, each drifting from the siphoned unit (src) to the
  siphoning one (dst) over `tether.life` (2.4 s at 12 ticks a second), starting spread round src and gathering into the line, wobbling up
  to 2 px off it (none at the ends), easing in (slow off the siphoned unit, quicker toward the siphoner), fading in over 15 % of its life
  and out over 30 %; one tick in seven a mote twinkles (`#fff8d8`, with a faint cross). Whole pixels, stepped per tick, drawn
  additively by `FolkSpiritFx` (`add_tether(src, dst)`, shown while its `on`).
- **Pallor.** `FolkSpirit.pallor(hp, max_hp, energy, max_energy)`: 0..4 steps by the share lost (half HP, half Energy), rounded. The
  shader's `pallor` uniform (`FolkSpiritFx.set_pallor` sets it on the unit's own lit and glow materials) moves each colour that far
  toward its own grey, lifted and cooled (`pallor.pale` 18 % a step; `FolkSpirit.pale` is the same maths on the CPU).
- **Slowing.** `FolkSpirit.speed(steps)`: 1 - 12 % a step (0.52 drained): the factor its owner plays it at (the demo advances the tree
  and its emote by dt x speed). Movement rules are untouched.

`siphon.gif`: a starman (level 4) draining five villagers at pallor 0..4, left to right, each slower than the last.

## Not yet

- Battle units (`Unit`) don't draw the glow, tethers or pallor: `FolkSpirit.links` / `pallor_of` read the game's state, but hooking a
  `FolkSpiritFx` into the battle view (and a unit's playback speed into its sprite or tree) is for the battle view's owner. The Starman
  unit's Power (`Unit.powered`) would feed `level`.
- The composed spirits glow by their own tags (crown, aura, robe); the halo by power is shown on the Starman art and the line figures.
- The Python reference draws none of this (live tree only).
