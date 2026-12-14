# w65-uv-walk: the Journeyer walk as a UV base plus anchored layers

Card: `S/briefs/w65-uv-walk.md`. Method: `docs/plans/animation-direction.md`. The user (12-14 16:56): "make sure journeyer walk is composable".

## Goal
One hand-drawn 4-frame UV walk (medium), two outfit textures, skin as a ramp, head/eyes/hair/helmet/weapon on per-frame anchors, a lanky base by seams, Python and Godot pixel-equal, a sheet and GIFs.

## Files
- `Assets/uv/walk-medium-ai.txt`: the drawing (part letters per frame) `Util/uv.py bake` turns into `walk-medium-ai.png` + `.json` (anchors).
- `Assets/uv/outfit/*-ai.png|json`, `Assets/uv/eyes/`, `Assets/uv/figures/*-ai.json` (figure specs) + `.png` (Python reference strip).
- `Util/uv.py` (bake, derive, compose, sheet, check), `addons/paperdoll/uv_figure.gd` (Godot compose), `PartOps.uv_lookup`.
- `Tests/uv_walk_test.gd`; `parts.py check` calls `uv.check`.

## Calls
(see "as built")

## Done / next
- [ ] plan
