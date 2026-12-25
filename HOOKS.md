# Hooks wanted (bf4-fx: magic effect tags, dark orb)

## 1. Pass the sub-frame to the energy hook (both runtimes)

Why: a pulsing dark orb (and a cast's effect tags) move by the frame index. Composed casts carry it already (each frame's `beat`),
but an orb held in a style's own animation (a warlock's idle with `"energy": {"kind": "dark_orb", ...}`) only knows its frame
through `sub["k"]`. `energy()` already takes an optional `sub` in both runtimes, so this is the only change.

- `Util/folk.py`, `frame()`, the last line before `return img`:
  `folk_compose.energy(img, fig, ctx, fr, o, pose)` -> `folk_compose.energy(img, fig, ctx, fr, o, pose, sub)`
- `addons/paperdoll/uv_folk.gd`, `static func frame(...)`, the same line:
  `FolkCompose.energy(img, fig, ctx, fr, o, pose)` -> `FolkCompose.energy(img, fig, ctx, fr, o, pose, sub)`

No pixels change for existing figures (composed frames' `beat` equals `sub.k`; frames without energy return early).
