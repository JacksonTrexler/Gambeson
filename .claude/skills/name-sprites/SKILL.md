---
name: name-sprites
description: Give cut sprites readable names (unit-head-messy.png, weapon-wood-bow.png) from what each image shows - a Haiku first pass on labelled contact sheets, a Sonnet pass on the low-confidence rows - Util/sprites.py contact and name. Use after `sprites` cut, when a folder of <hex>-<colour>.png needs real names.
---

# Naming sprites

```
python3 Util/sprites.py contact <folder> [--csv names.csv --only low] [--cols 6] [--rows 4] [--zoom 8] [--out <dir>]
python3 Util/sprites.py name <folder> --csv names.csv [--to <dest>] [--dry-run]
```
0. Parts that touch by a pixel: `python3 Util/sprites.py split <part.png...> [--out <folder>] [--replace]` cuts each PNG at its one-pixel bridges and writes the pieces as <hex>-<colour>.png (fragments under --min-size 8 join their neighbour). Then name the pieces as below; a piece still a fragment is `<category>-part-N`.
1. Copy, never touch the source: write an identity CSV (`original,new,confidence`, new = original) and run `name <sheet> --csv id.csv --to Assets/sorted/<sheet>-auto`.
2. `contact <sheet>-auto` (needs Pillow): labelled, zoomed sheets plus index.txt in a temp dir (scratch, never Assets/). Haiku agent reads them and writes `names.csv` with `original,new,confidence` (low / medium / high).
3. Sonnet agent: `contact <folder> --csv names.csv --only low --zoom 16`, re-reads those sprite by sprite, fixes the rows.
4. `name <sheet>-auto --csv names.csv --source <sheet>` renames in place (validates first; re-running is a no-op), then `godot --headless --path . --import` and commit PNGs with their `.import`.

5. Review (a person, lightning round): `python3 Util/sprites.py review Assets/sorted/<sheet>-auto [--low-first]` writes `review.md` (images inline, for VS Code's Markdown preview), `review.html` (large, pixelated, side by side) and a blank `corrections.csv` (`file,new_name`). The person fills the rows they want changed; then `name <folder> --corrections <folder>/corrections.csv [--dry-run]` renames the png and .import, updates names.csv and `res://` references; re-run `review --force` and commit. A blank `new_name` keeps the file.

Scheme: lowercase kebab-case `category-kind-descriptor.png`, broad to specific: `unit-head-smooth`, `unit-head-messy`, `monster-penguin`, `weapon-mythril-shortsword`, `weapon-wood-bow`, `item-die-6`, `tile-purple-checker`, `icon-cross-yellow-2`, `misc-unknown-12`, `misc-fragment-3`.
A size tier may follow the category (`unit-sm-head-sandy`); optional.
Categories: unit-head, unit-body, monster, weapon, armor, shield, item, icon, effect, tile, misc (extend when a sheet needs it). Clashes take a number.

- A person's rename wins: a file in `-auto` whose name differs from both `original` and `new` is human-given. `name --source <cut folder>` finds it by pixels, keeps it, writes it into the CSV, and skips (never fails) a row it cannot find. Never overwrite it.
- Unsure is `misc-unknown-N`, not a wild guess; low confidence goes to the second pass.
- Armor and shield only for a clear wearable piece or held shield: glyphs, crests, teardrops and emblems are `icon-*` or `effect-*` (the astral sheet's first pass got this wrong).
- A sprite with floating parts may have been cut into pieces: name them `<category>-part-N` and move on. 20/80: one pass, a close look only at the near-misses.
- No ` ??` in a filename (names are paths). The `-auto` folder marks the names as AI-picked until a person reviews them; review is moving or renaming files into place.
- `name` writes `names.csv.import` as a `keep` import: Godot would otherwise import the CSV as a translation (`*.translation` files beside it). `check` fails a committed names.csv without it.
- `check` accepts the hex form or this kebab form in Assets/sorted.

Unit or monster (the user, 2026-12-07; check each unit-* / monster-* pick against these):
- Skin tone: take special care never to call a unit with a darker skin tone a monster.
- Eyes: a sprite whose eyes are not bright yellow is probably fully sapient, so `unit-*`; bright yellow eyes lean `monster-*` (still look at the body: a biped is a unit first).
- Void: void sprites trend monstrous, but many are standard biped units whose humanoid faction is Olent: name those `unit-olent-<kind>` (`unit-olent-knight-sword`). Winged, floating, many-eyed or shapeless ones stay `monster-void-*`.
- A name the user gave never changes, even if it breaks these rules (e.g. `monster-void-halfling`).
