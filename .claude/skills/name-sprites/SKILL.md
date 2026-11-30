---
name: name-sprites
description: Give cut sprites readable names (unit-head-messy.png, weapon-wood-bow.png) from what each image shows - a Haiku first pass on labelled contact sheets, a Sonnet pass on the low-confidence rows - Util/sprites.py contact and name. Use after `sprites` cut, when a folder of <hex>-<colour>.png needs real names.
---

# Naming sprites

```
python3 Util/sprites.py contact <folder> [--csv names.csv --only low] [--cols 6] [--rows 4] [--zoom 8] [--out <dir>]
python3 Util/sprites.py name <folder> --csv names.csv [--to <dest>] [--dry-run]
```
1. Copy, never touch the source: write an identity CSV (`original,new,confidence`, new = original) and run `name <sheet> --csv id.csv --to Assets/sorted/<sheet>-auto`.
2. `contact <sheet>-auto` (needs Pillow): labelled, zoomed sheets plus index.txt in a temp dir (scratch, never Assets/). Haiku agent reads them and writes `names.csv` with `original,new,confidence` (low / medium / high).
3. Sonnet agent: `contact <folder> --csv names.csv --only low --zoom 16`, re-reads those sprite by sprite, fixes the rows.
4. `name <sheet>-auto --csv names.csv` renames in place (validates first; re-running is a no-op), then `godot --headless --path . --import` and commit PNGs with their `.import`.

Scheme: lowercase kebab-case `category-kind-descriptor.png`, broad to specific: `unit-head-smooth`, `unit-head-messy`, `monster-penguin`, `weapon-mythril-shortsword`, `weapon-wood-bow`, `item-die-6`, `tile-purple-checker`, `icon-cross-yellow-2`, `misc-unknown-12`, `misc-fragment-3`.
Categories: unit-head, unit-body, monster, weapon, armor, shield, item, icon, effect, tile, misc (extend when a sheet needs it). Clashes take a number.

- Unsure is `misc-unknown-N`, not a wild guess; low confidence goes to the second pass.
- No ` ??` in a filename (names are paths). The `-auto` folder marks the names as AI-picked until a person reviews them; review is moving or renaming files into place.
- `check` accepts the hex form or this kebab form in Assets/sorted.
