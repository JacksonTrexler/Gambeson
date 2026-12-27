# wt2-tileqa: `Util/tile_qa.py` (card in docs/plans/tileparts.md 2.8, wave 2)

## Hard requirements and facts
- The user, 2026-12-25 (standing, art work): delegates "double check work to catch breaks and artifacting". Spec 2.8: renders through `tileforge.py`, every threshold a named knob; `check [--only] [--godot]`, `sheet`, `selftest`.
- Shape: `folk_qa.py` (check, --gate, baseline, selftest, sheet, --godot). Meets R10 (dev tool), R11 (knobs).
- Hands off: GroundLayer/TileCompose/Overlay, TerrainBuilder, TileOps, folk, Soulforge.
- Base suite (origin/main 4ac6aa2f): see As built.

## Files
- new `Util/tile_qa.py`, `Util/tile_qa_dump.gd` (+ .uid), `Util/tile_qa_baseline.json`, `docs/tile-qa.md`; `Util/tile.py` check calls the gate when any terrain has art.

## Calls
- [T1] SPECK reads patches from the edge masks laid out in a 6x6 field (6 seeds, 50% corners), not per-tile or in composed colours: a patch crossing a tile seam is one patch, so the "1-3 px near edges" case shows. Shipped looks: none (despeckle holds), so the check is a guard; its selftest drops a 1 px island.
- [T1] REPEAT excludes lags of a whole macro period: the macro texture is periodic by design (MACRO 4 tiles), so those always correlate ~1; flagged lags are half-tile steps under one period, where `variation` folding shows.
- [T1] CONTRAST is mean luma over the 16 windows for every terrain pair (all can meet), warn. Spec says luma, so hue-separated pairs (grass/stone) flag; baselined 4 pairs; reading logged in docs/tile-qa.md.
- [T1] OFFRAMP allows a glow part's blend of each ramp tone at 0..256 weight; cliff rim/shadow not rendered. No shipped glow.
- [T1] TAGS dresser half: reads tiles.json merged `dresser` (or `dress`) as tag -> part id(s); absent today (wt2-dress writes `tiles.d/20-dress.json`: if its shape differs, adjust `dresser()`).
- [T1] TRAP: a concealed terrain with no art passes (GroundLayer draws its looks_like terrain); with art it must equal the target's key, priority and pixels.
- [T1] Gate counts per terrain (or `a+b`) per code; errors gated, warnings only with --strict (folk_qa's rule). Baseline: 4 CONTRAST warnings, 0 errors.
- [T1] PARITY dump writes ref_sheet's layout so the compare reuses `tileforge.ref_sheet`, per-tile cells reported.
- [T0] knobs: SEAM_MACRO_ABS 14, RATIO 2.5, SPECK_MIN 4, FIELD 6, FIELD_SEEDS 6, CONTRAST_MIN 14, BUSY_STD 38, BUSY_GRAD 22, REPEAT_MAX .80.
- [T1] No Godot test added: the rule lives in the Python tool and its selftest; `tilecompose_test` already holds PARITY in the suite.

## As built
- `selftest`: 18 of 18 (11 check mutations incl. two each for SEAM/TAGS/TRAP, PARITY 1 px, 6 gate cases). `check`: 0 errors, 4 CONTRAST warnings; `--gate` 0 new; `--godot` PARITY 0 (6 looks). ~3 s each.
- Sheet S/shot_wt2-tileqa/sheet.png (2176x6048) looked at (grass, stone, wet_rock rows read closely): flags are the 4 CONTRAST boxes only; fields have no specks or seams; stone/grass border reads despite the luma flag (real only for rough+stone, near-identical luma).
- Suite: 18669 checks, 0 failed (1833 tests) (start = same tree minus new tools; no test files touched). tile.py, skill.py checks ok.
