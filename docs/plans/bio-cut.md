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

## Verbs (CutOps; `god cut words`)
import <png> [x,y,w,h] | guess | box <slot> x,y x,y | paint <slot> x,y... | erase x,y... | hole <slot> auto|none|x,y... |
fill <slot> mirror|continue|tone | brush <slot> #rrggbb x,y... | clear <slot> | tones own|ramp | save <slot|all> <name> [class].
Slots: head hair helmet torso arm_upper arm_fore thigh shin weapon offhand. Every edit verb is `each` (kept in order in a recipe). Save is a
file line (no event, as BioOps save/export): `doc.outs`, written by `BioforgeCut.write_outs` (screen and CLI alike).
CLI: `god build cut --say ... [--to dir]` / `--recipe docs/recipes/cut-example.json`; `god build cut` alone opens Bioforge (Cut tab).

## Calls
- [T1] A Cut tab in Bioforge (new file `Scripts/BioforgeCut.gd`, one line in `Bioforge._build`), with its own ForgeLog: Ctrl+Z on the tab
  takes back cuts, not poses (the cut doc is a separate thing from the animation edited).
- [T1] A gesture says its line on release (box: `box slot a b`; a stroke: one `paint`/`erase`/`hole`/`brush` line of its cells): one event;
  the live drag is drawn by the screen only. Pick takes the brush colour off the image (screen state, no event).
- [T1] A pixel belongs to one slot's mask at most (a box or paint takes it from the others); fills and the brush go in a slot's `over`.
- [T1] Hole: auto = the cells of the slots drawn over it (COVERS) inside its box, reaching up to the covers' top for head and hair (hair
  under a helmet); `hole slot x,y` marks cells by hand.
- [T1] Fill: mirror (head axis for what rides the head) -> continue (column then row; the run beyond the nearest shown pixel read as a
  period 1-3 pattern, carried back) -> tone (nearest ring of tones, fixed scatter). A head's hole is its skin (the tone between its eyes),
  as split-head's scalp.
- [T1] Tones default `own` (the sprite's own colours, at most four a material, declared as that material's tones: dyes still recolour),
  per the user's "unit heads should be 1 to 1 with originals" (2026-12-23); `tones ramp` snaps each colour group to the nearest ramp of the
  slot's materials (ramps.json) by brightness rank. Both pass uv.py check. *Reading of the brief's "snapped to the material ramps".*
- [T1] Materials: k-means groups (head 2, hair 1, others 2) each take the best-fitting unused material of the slot's list (CutPx.MATS).
- [T1] Snap: head/hair/helmet cropped, `joint` = the neck under the head's middle (shared, so they stack as cut); head `eye_at`/`eye_gap`
  found, eye pixels (and a 2-row eye's twin) become skin (the eye layer draws eyes); helmet `covers: hair`. No scaling of riding parts.
- [T1] Weapon: grip = the pixel touching the body most; turned by a lossless flip/quarter turn to its class's rest; class by its length on
  the canvas (<=8 dagger, <=14 blade, <=17 heavy, else polearm; offhand shield) unless `save weapon <name> <class>`; blade/dagger `ne` pose
  by a nearest-pixel 22.5 degree turn.
- [T1] Torso/arms/legs: the cut box resampled into the folk texture letters (t; u/U, a/A, i/I, k/K, the capital mirrored), as harvest-torso.
- [T1] Names: files `<name>-<slot>-ai.png` (weapons `<name>-<rest>-ai.png`), titles "<name> <slot> ??", `ai: true`, sidecar `cut` = source.
  A save that would overwrite a part the cut tool didn't write is refused (`locked`, near `<name>-cut`).
- [T1] `--to dir` is a staging copy laid out like the project: .tres name res:// paths; `Util/biocut.py check dir` runs uv/rig/parts rules
  there (uv.py check itself scans only the project).
- [T1] Guess: eyes (harvest-head's finder) find the face; forehead = up to 2 rows above the eyes with skin between them and no wider than the
  eye row; above = crown: helmet if it has a brim (>= face width + 2) or a colour unlike the side hair, else hair; beside the eyes, crown
  colours are the helmet's sides, others down to a row under the eyes hair; torso = head width + 1 each side, ~9/24 of the figure; weapon = the
  largest grey 8-connected run (sat <= 0.2) of length >= 5 reaching outside the torso's columns. Arms and legs are left to box/brush.
- [T2][taste] Tab layout: controls column, zoomed canvas (slot outlines in slot colours, unassigned pixels dimmed, hole cells as dots),
  previews of each part as it will save, at 4x.
- [T0] SKIN_TOL 0.07, GREY_SAT 0.2, WEAPON_MIN 5, ZOOM_MAX 16, groups per slot.

## As built
- Sample: `S/biocut/` (scratchpad): `before-after.png` (source; folk figure with cut head + filled hair; with helmet; two more frames),
  `parts-sheet.png` (source and the parts, 1x and 6x), `parts/` (the --to output, biocut check 6 parts 0 errors), `fig-*.json`.
  Recipe: docs/recipes/cut-example.json (import skirmisher, guess, paint the hood sides to helmet, fill hair continue, fill head, save all).
- Tests `Tests/biocut_test.gd`: gestures vs lines table (box, paint, erase, hole, brush, Fill button: same doc, one event, undo, redo; bad
  words offer near ones); fill (mirror on a symmetric image, continue on a period-2 checked one: exact pixels); save (CLI example under
  --to, biocut check clean, .tres res:// path, shipped name refused).
- Mutations (each failed, reverted): box gesture saying a 1-cell box; mirror reading the axis column; continue without the period; ride
  parts without joint.

## Not done
- Arms and legs aren't guessed (box/brush them). No live folk-figure preview in the tab (parts preview only). Weapon `ne` is a crude turn.
- Parts saved into res:// list in the Tavern after `god import` (the .tres links a PNG not yet imported, as Bioforge's Save piece).

## Checks
- Tool checks uv, rig, folk, parts: 0 errors; skill: ok. `biocut.py check S/biocut/parts`: 6 parts, 0 errors (warnings: weapon tone steps, ne length).
- ui_check bioforge, bioforge_paint, bioforge_cut (wide, four_three, portrait): errors only the Mac window-size one (before too); Cut tab
  warnings text-small/tap-small at portrait, as the other Bioforge tabs. Fixed on the way: part previews wrap (HFlowContainer), were spilling.
- Updated test: `bioforge_test.test_bioforge_ui` counts 4 follow-focus columns (Animate's two + Cut's two), was 2; Cut's columns follow focus.
- Full suite (final): 19444 checks, 1 failed (1918 tests): dress_test flooded load budget 75.9 ms vs 75 (timing under load; passes alone; not touched here). Earlier run: also bioforge_ui, fixed.
