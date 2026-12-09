# w36-sprite-review
Goal (F166): let the user check sprite names in a lightning round.
## Built
- `Util/sprites.py review <folder> [--size N] [--low-first] [--force]`: review.md (inline images), review.html (pixelated cards, low/medium outlined), blank corrections.csv (`file,new_name`, keep-imported so Godot ignores it).
- `Util/sprites.py name <folder> --corrections corrections.csv [--dry-run]`: renames png + .import, updates names.csv `new` and `res://Assets/sorted/<folder>/<file>` references in text files; validates names, clashes, missing files first.
- Generated for the three -auto folders; SKILL.md step 5.
## Calls
- Order by name by default (`--low-first` optional); card size 160 px (guess).
- ".png" is added if the user omits it in new_name.
- No Godot test (tool script; `sprites.py check` still passes).
