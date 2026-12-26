# ase-import (branch ase-import)

The user, 2026-12-25: "for remaining weeky usage, assist duet with composable unit animation system / expanding high quality shaded resources from dusted off imports, new assets etc. have delegates double check work to catch breaks and artifacting, breaking these into tagged components for reactive visual sprites is going to be difficult"

## Hard facts
- Sources: the user's untracked `/Users/jtrex/projects/Gambeson/Assets/arrivals/*.aseprite` (17 files, read only, never committed). No aseprite binary: `Util/ase.py` reads the format (PIL + zlib).
- Byte-identical sets (same sha1): ClayRogue = ClayRogueMove; FeralMartialJester = -Recovered; Jesssence = -Recovered; WanderLightRanger = -Recovered. Imported once; aliases in the manifest. 13 imports.
- Layers are named "Layer N" and mostly merge several slots (head+torso+legs in one). Only 18 of 33 layers map to one slot.
- Aseprite blends with C integer division (truncates toward zero): a black layer at alpha 129 over (2,9,57) gives (1,5,29), not rounded (1,4,28). `ase.blend` does the same.
- Out-of-palette index (indexed files) reads as transparent; the arrivals have none.

## Ground truth (flattened PNG beside the .aseprite, pixel for pixel)
| file | result |
|---|---|
| Jesssence.png | identical (16x16) |
| WanderLightRanger.png | identical (32x32, 3 layers) |
| FeralMartialJester.png | identical (64x64, 3 layers; one layer is alpha 129 black, so it proves the blend rounding: before the truncation fix 17 px were off by 1) |
| ClayRogue.png | 31 px differ: all pure black `0,0,0` in the PNG where the .aseprite has greys (119,114,122 etc.). Not a reader fault: the PNG is indexed (10 colours) and was saved 18:09:32, the .aseprite 18:14:12, 4m40s later, and the .aseprite is a single layer named "Flattened" (the user shaded over the black lines after exporting). Sheets show the black lines as a hard diagonal that the .aseprite no longer has. |

## Mutation proofs
- Cel zlib byte flipped (temp copy of Wander2HanderSwing): `ase: corrupt.aseprite frame 0 chunk 0x2005: layer 'body' frame 0: cel data is corrupt (stream not finished)`, exit 1. Truncated file: `frame 4 runs past the end of the file`. Bad magic: `not an Aseprite file`.
- One pixel edited in `Assets/imports/hotpot/_flat-f-0.png`: `ase.py check` reports `_flat-f-0.png differs from the source's pixels`; re-import fixes it.
- Reverting the truncation to rounding fails the FeralMartialJester comparison (17 px).

## Calls
- [T1] Identical-bytes files imported once (aliases listed): halves the PNGs, no information lost.
- [T1] Slots: the brief's list plus `fx` (it is a slot in section 3's table). `arms` = arm_l + arm_r. A layer spanning several slots is `slot: null` with `covers: [...]` (merged: a person or a split tool cuts it); `slot: null` with no covers is unknown. No slot or tag was invented.
- [T1] Overrides are a table in `Util/ase.py` (`SLOT_OVERRIDES`) read off the sheets: "Layer N" names carry no meaning, so the name rules (`SLOT_RULES`) only fire on the user's `body` -> null, `arms`, `sword`, `weapon`, `Weapon Arm`.
- [T1] Sprite tags: only ids in `Assets/parts/sprite_tags.json`; the one use is `monster` on hotpot (`FILE_TAGS`, a reading of the picture). `kind` (`figure`/`tile`/`glyph`) is a plain field: mapCraggyBend is a map tile, Jesssence a 16x16 glyph.
- [T0] File names `<layer-slug>-<tag or f>-<n>.png`: n is the place in the frame's first tag, or the absolute frame index when untagged (no arrival has tags, so all are `f-<frame>`); `_flat-<stem>.png` is the flattened frame. Layers with no cel on a frame get no PNG (manifest `frames` lists those that do).
- [T0] Non-normal blend modes (none in the arrivals) are applied for the simple ones and reported in `notes` otherwise.

## As built
- `Util/ase.py`: info, export, sheet, import, slots, check.
- `Assets/imports/<File>/`: PNGs + manifest.json (13 dirs, 105 PNGs).
- `docs/imports.md`.
