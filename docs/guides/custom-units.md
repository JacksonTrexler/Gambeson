# Custom units, armor and monster variants

How a person makes a new unit's look, a new piece of armor or a new monster variant without editing JSON by hand. The contract behind it is
`docs/sprite-components.md` sections 10 to 13.

## The parts of a figure

- **Rig:** the body plan (`Assets/rigs/humanoid.json`, `Assets/rigs/canine.json`). `python3 Util/rig.py show canine` lists its slots, poses,
  body types and animations.
- **Pieces:** texture layers for a slot (a gambeson in torso, greaves in legs, a wolf's coat, a saddle blanket). They stack in the rig's
  slot order whatever order you pick them in.
- **Anchored parts:** a head, hair, helmet, weapon; on a canine a head, tail and horns that ride the head.
- **Body and colours:** a body type (small to large), and any colour per material (cloth, metal, fur...), from a named ramp or the colour
  wheel.

## Folk figures (the default for people)

People are folk figures now: posed from a skeleton, so arms bend at the elbow, legs at the knee, and the torso leans (`docs/sprite-components.md` section 14). Pick a build (small, stout, medium, tall, large) and how it moves (steady, nimble, heavy); every animation follows. To change how a style moves, edit its poses in `Assets/rigs/folk.json` and run `python3 Util/folk.py bake` and `python3 Util/folk.py sheet` to look. To take a torso or head from the unit art: `python3 Util/folk.py harvest-torso` or `harvest-head`.

## In the game: the Tavern

A door in Home's back wall leads to the Tavern. Pick who to dress at the top, a slot on the left of the grid, then a part in the grid: each is shown on
the figure as it stands. Colours sit under the grid: a swatch per ramp, the wheel for any colour (type a hex code there), `x` for the
part's own colours. The figure plays on the left (Idle, Walk, Attack, Cast, Hurt). **Save look** keeps it in the save: the unit wears it in
its next battle, with whatever it equips on top. In the editor the Tavern also offers new figures on each rig and **Save doll file**, which
writes `Dolls/tavern_<n>.tres` for a unit scene.

## In the editor: a UvDoll

Make a new resource of type UvDoll (or open one in `Dolls/`), point `figure` at a base spec (`Assets/uv/figures/t0-tavern-ai.json` for a
person, `w1-wolf-ai.json` for a canine), drag piece `.tres` files into `pieces`, pick `body`, add `colors`. With the paperdoll plugin on, the
Inspector shows it playing. A unit scene takes it as `doll`.

## From the command line

```
python3 Util/figure.py pieces --rig humanoid
python3 Util/figure.py new knight --piece journeyer --piece breastplate --piece greaves --piece sabatons --piece gauntlets \
    --helmet great-helm --weapon warhammer --head journeyer-head-medium --color cloth=#2e86c1 --doll
python3 Util/unit.py new knight --role fighter --doll knight
```

`figure.py new` writes `Assets/uv/figures/<id>-ai.json` and its strip (the Godot test's reference); `--doll` also writes `Dolls/<id>.tres`.

## A new piece of armor

```
python3 Util/figure.py template humanoid                     # docs/sprite-ref/humanoid-template.png: which texel is which part
python3 Util/figure.py new-piece surcoat --slot over --material cloth:wine
```

Paint `Assets/uv/pieces/humanoid/surcoat-ai.png` in any pixel editor: only the texels already filled (its slot's letters), in tones of the
materials its sidecar declares (add materials there to use more). `python3 Util/uv.py check` says if a pixel strays. To have an item show it:
`python3 Util/figure.py wear <item> surcoat`.

## A new monster variant

A variant is a figure on an existing rig with other parts: a head, a tail, horns, a coat or colours.

```
python3 Util/figure.py new horned_wolf --rig canine --piece coat-wolf --head wolf-head --tail wolf-tail --horns horns --ramp fur=snow --doll
```

A new head is a PNG in `Assets/uv/parts/canine/` with a sidecar (`slot: head`, `rig: canine`, `materials`, `joint`: the pixel that sits on
the neck, `points.crown`: where horns go). Its poses (bite, howl, low) are siblings named `<stem>-<pose>-ai.png`; a pose not drawn uses the
rest one. Then `python3 Util/figure.py tres`.

A new body plan (a cat, a boar) is a new rig file and its drawings: copy `canine.json`, change its letters, rest layout, anchors, seams and
animations, draw `stand-<rig>-ai.txt` and `walk-<rig>-ai.txt`, and `python3 Util/uv.py bake` them.

## Checks

`python3 Util/uv.py check` (it runs the rig checks), `python3 Util/figure.py check`, and in Godot `Tests/uv_walk_test.gd` and
`Tests/rig_test.gd`.
