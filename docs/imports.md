# Imports: the user's Aseprite files as layers

`Assets/imports/<File>/` holds every layer of every frame of the user's hand-made `.aseprite` files (from `Assets/arrivals/`, which stays untracked), read by `Util/ase.py` (no Aseprite needed). Plan, ground-truth results and calls: `docs/plans/ase-import.md`.

Per file: `<layer-slug>-<tag or f>-<n>.png` (full canvas, one layer, one frame; untagged frames are `f-<frame index>`), `_flat-<stem>.png` (the frame as Aseprite shows it: visible layers, opacity, blend), and `manifest.json`: `file`, `kind` (figure/tile/glyph), `size`, `source_sha1`, `aliases` (byte-identical copies, not imported again), `frames` [{index, duration, stem}], `layers` [{name, slug, group, visible, blend, opacity, slot, covers, tags, frames}], `animations` {tag: {frames, durations, direction}}, `palette`, `notes`.

## Slots (docs/sprite-components.md section 3)
`slot` is one of head, hair, helmet, torso, arms, legs, boots, gloves, back, weapon, offhand, fx, or `null`. `null` with `covers` is a **merged** layer (one layer drawn over several slots: the user's `body`, `top`, "Flattened"); `null` with none is unknown. `tags` are ids from `Assets/parts/sprite_tags.json` only.

| file | frames | layers (slot) |
|---|---|---|
| Wander2HanderBase / Shaded | 1 | Layer 1 merged head+legs; Layer 5 torso; Layer 2 (Base) / 3 (Shaded) arms; Layer 4 weapon; Base Layer 3 unknown |
| Wander2HanderGuard | 2 | Layer 1 merged head+torso+legs; Layer 3 arms; Layer 4 weapon |
| Wander2HanderSwing | 11 | body merged head+torso+legs; arms; sword weapon; Layer 5 fx (the slash, frames 0 to 2) |
| Wander2HanderTriumph | 4 | Layer 1 merged; Layer 3 arms; Layer 4 weapon (also an arm piece in frame 3); Layer 5 unknown (a stray pixel) |
| WanderLightRanger | 1 | Layer 2 merged head+helmet+torso+legs; Layer 1 weapon; Weapon Arm arms (+boots) |
| FeralMartialJester | 1 | Layer 1 legs; weapon (+boots); top merged head+hair+torso+gloves |
| Jestar, WanderWarlock, ClayRogue | 1 | one merged layer each |
| hotpot (monster) | 1 | Layer 1 merged head+torso; Layer 2 legs |
| mapCraggyBend (tile), Jesssence (glyph) | 1 | not figures; slot null |

Counts: 33 layers, 18 with one slot, 11 merged, 4 unknown. Splitting the merged layers is the hard part: use the covers list and the `_flat` PNGs to cut by hand or with a tool.

## Re-import
```
python3 Util/ase.py info <file>        # layers, tags, palette
python3 Util/ase.py sheet <file> out.png   # contact sheet: rows layers, columns frames, 4x
python3 Util/ase.py import             # Assets/imports/ from Assets/arrivals/ (--src DIR for another folder)
python3 Util/ase.py check              # manifests, PNGs, and the sources when present
python3 Util/ase.py slots              # the layer -> slot table
```
Slot calls are `SLOT_OVERRIDES` / `SLOT_RULES` in `Util/ase.py`; edit and re-import (the manifests are rewritten, the PNGs are not changed by a slot edit).
