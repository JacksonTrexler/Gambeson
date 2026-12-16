# w66-sprite-rules: the user's 12-16 sprite rules, built into the pipeline

Card: S/briefs/w66-sprite-rules.md. Spec: docs/sprite-components.md sections 2, 10, 11.

## Steps
1. tags table + soft-shoulder rule (parts.py check_part torso, uv.check bases) - 
2. redraw walk-medium shoulders, bake, derive lanky, refresh strips/sheet/GIFs -
3. monster eyes PNG + tag default (both composers) -
4. look tilt (both composers), figure spec in pixel-equal test -
5. dye_ramp (PartOps + recolor.py --dye), `#hex` ramp in figure specs, dyed figure spec -
6. flip past neutral (Unit facing setter) -
7. sprite_metrics.py (measure, md, score, check), parts.py check prints scores -
8. sheets: uv-walk, dye, tilt, monster-eyes -
9. tests + mutation checks; suite; launch log -

## Calls

## As built

## Mutation checks
