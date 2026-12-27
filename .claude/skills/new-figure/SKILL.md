---
name: new-figure
description: Make a unit's look, an armor piece or a monster variant from modular UV pieces (Util/figure.py), and wire armor items to show on UV figures.
---

# New figure, piece or variant

Read `docs/guides/custom-units.md` and `docs/sprite-components.md` section 13 first.

1. See what exists: `python3 Util/figure.py pieces [--rig humanoid|canine]` and `python3 Util/rig.py show <rig>`.
2. A look: `python3 Util/figure.py new <id> --rig <rig> --piece ... [--head/--hair/--helmet/--weapon/--tail/--horns ...] [--body] [--ramp m=name] [--color m=#hex] --doll`.
   A unit takes it: `python3 Util/unit.py new <id> ... --doll <id>`, or set `doll` on an existing scene.
3. A piece: `python3 Util/figure.py new-piece <id> --rig <rig> --slot <slot> --material <m:ramp>`, paint only the filled texels (`figure.py template <rig>`), keep tones declared in the sidecar.
4. Armor that shows when equipped: `python3 Util/figure.py wear <item> <piece or part> ...` (items keep their older w49 parts beside).
5. A monster variant: other head, tail, horns, coat or colours on the same rig. A new head or tail needs `joint` (and a head `points.crown`) in its sidecar; poses are `<stem>-<pose>-ai.png` siblings.
6. Every name an AI makes up gets ` ??` and files get `-ai` (the tools do it unless `--human`).
7. Run `python3 Util/uv.py check` and `python3 Util/figure.py check`; in Godot `Tests/uv_walk_test.gd` and `Tests/rig_test.gd`.

## People: folk figures

A new person is a folk figure (`docs/sprite-components.md` section 14): copy a preset from `Assets/uv/folk/presets/` (rig `folk`, a style, a body, textures from `Assets/uv/pieces/folk/`, a head), or dress one in the Tavern and save its doll file. New motion goes in `Assets/rigs/folk.json` as poses, then `python3 Util/folk.py bake` and `python3 Util/folk.py sheet`; a torso or head from the unit art comes from `python3 Util/folk.py harvest-torso` / `harvest-head`. `python3 Util/uv.py check` holds the strips to their poses.
