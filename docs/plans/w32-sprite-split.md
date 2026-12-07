# w32-sprite-split (card 1)

## Goal
Split monster-part-1..4 and misc-chest-part-1 (-auto sheet) into single sprites; reusable tool; names.csv must not
generate translations.

## Done
- `Util/sprites.py split <png...> [--out] [--min-size 8] [--replace] [--dry-run]`: cuts at one-pixel bridges. Islands use
  edge (4) connectivity, so a corner touch is already a cut; a bridge pixel is one whose removal leaves >=2 parts of
  min-size+; the pixel joins the part it touches most; fragments under min-size join their neighbour.
- `find` refactored into `islands` + `sprite_of` (behaviour unchanged).
- Split results: part-1 -> 3 units; part-2 -> 2 units + 1 fragment joined; part-3 -> 2 units, bow, 2 small items;
  part-4 -> 2 units + 3 small fragments; misc-chest-part-1 -> box + orb.
- names.csv: 5 part rows dropped; 18 piece rows added (hex original -> name). Sources removed with their .import.
- `names.csv.import` now `importer="keep"` (no *.translation generated; import re-run confirmed); `name` writes it
  itself; `check` fails a committed names.csv without it. name-sprites SKILL.md updated.

## Calls (questions for the keeper)
- Min piece size 8 px (guess) for a bridge cut; fragments under 8 px join neighbour.
- Piece names are my visual guesses, medium/low confidence (see names.csv rows for the 18 hex originals):
  monster-void-shade-blue, monster-void-robed-mage-staff, monster-void-knight-sword, monster-soldier-gray-helm,
  monster-cultist-red-blade, monster-brawler-brown-spear, monster-archer-brown-bow, monster-void-knight-purple-shield,
  monster-wildling-red, weapon-wood-bow-2, item-box-gray, icon-orb-orange.
- Floating fragments with no unit (bag, bolts, small gray bits) named misc-part-1..6 rather than monster-part-N.
- Part-3 bow/quiver piece kept as its own sprite.

## Tests
- `sprites.py check`: new split case (two 3x3 blocks + 1-px bridge -> 2 pieces, all 19 px kept).
- Full suite: 12638 checks, 0 failed (1182 tests). No GDScript changed.
- Launch log: only the known "resources still in use" line.

## Undone
- Not run: `skill.py`/`godot` untouched beyond checks. Piece names need the user's review (the -auto folder marks them AI-picked).
