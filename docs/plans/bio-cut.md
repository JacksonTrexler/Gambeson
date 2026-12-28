# bio-cut: Bioforge's import-and-cut tool

Branch `bio-cut` off origin/review-13 c5ea5795. Suite at start: 19408 checks.

## Hard requirements / facts
- The user, 2026-12-27: "Bioforge should have sprite import tool where different parts of a sprite can be painted / blocked out for cut into a head, hat etc. and then it makes a best guess / adjustments can be made to clean up any portion of the new smaller asset that were covered or not included / e.g. hair covered by a helmet can have the gaps filled in, pattern estimated with light effort (20/80 best effort fill tooling)".
- Duet spec M1 (origin/folk-starnest docs/agents/duet-asks-2026-12-27.md): import, paint/box to slots, best-guess snap to folk frames, cheap gap fill (mirror, row/column, nearest tone), brush; save as folk parts with sidecars, tones on ramps, `uv.py check` clean, Tavern and Soulforge see them; BioOps-style verbs.
- New files only; one-line hook in `Bioforge.gd` (the Duet edits it for a frame-rate control). Never modify Assets/arrivals, Assets/sorted, shipped parts, addons/paperdoll, folk_* files.
- Folk part places (read, not edited): head/hair/helmet ride the neck: `Assets/uv/parts/folk/<id>-ai.png` + sidecar `joint` (the pixel on the neck), head `eye_at`, `eye_gap`, `skin`; helmet `covers`. Weapons: `Assets/parts/weapon/<id>-<rest>-ai.png`, 24x24, grip at (12,12), `class` (weapons.json length band; blade/dagger also draw `ne`). Torso/arm/leg: pieces on the 16x24 folk texture (`Assets/uv/pieces/folk/`), letters t, u/U, a/A, i/I, k/K (folk.json rest).
- UvCatalog lists every SpritePart .tres under those folders: a saved part shows in the Tavern (and Soulforge, which reads the catalog) after `god import`.
- ForgeLog keeps packed arrays by reference: CutDoc never mutates a held array; every write is a fresh array.

## Files
- `Scripts/Forge/CutDoc.gd`: source image, per-slot `mask:`, `over:` (fills and brush), `hole:` (hidden cells) as ForgeLog paths.
- `Scripts/Forge/CutOps.gd` (extends Ops): the verbs.
- `Scripts/Forge/CutPx.gd`: pixels: guess, fill, tones, snap, write.
- `Scripts/BioforgeCut.gd`: the Cut tab (hook: one line in Bioforge._build).
- `Util/recipe.gd` kind `cut`; `Util/god` `build cut`, `cut words`; `Util/biocut.py check <dir>`.
- `Tests/biocut_test.gd`.

## Calls
(filled as built)
