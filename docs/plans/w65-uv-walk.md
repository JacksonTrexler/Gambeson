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
1. **Composer: `PartOps` Image pass, not a shader.** The same reasons as the ramp recolor (section 4): exact and pixel-checkable, cached per figure, and Python can mirror it 1:1 (the test). A shader can come later for live swaps; the data (R u, G v, B region) is already shader-ready.
2. **Region id is a property of the base** (what the body is there), and the outfit texture decides the colour. Bare skin is drawn in tan tones and recolored by the figure's `skin` ramp, so skin is a ramp choice. Regions are used for the gloves-over-grip redraw, the overlay coverage rule and the checker. A texture-less "body" layer was considered and dropped: one texture plus a ramp is simpler.
3. **Texture layout = the rest figure** (16x24, u = x + 8, v = y + 16, row 17 bent knees): an artist reads it as the outfit laid flat.
4. **Frames are drawn as part letters** (`Assets/uv/walk-medium-ai.txt`), and `uv.py bake` assigns UVs row for row and pixel for pixel, spread. The silhouettes, arm swing, foreshortening, heel lift and knee are drawn per frame; only the texel bookkeeping is automatic. The anchors come from the letters, so they can't drift from the art.
5. **Walk:** contact-l, pass-r, contact-r, pass-l. Passing frames are 1 px up; the lifted foot is 2 px up with a bent-knee texel row; the rear heel is 1 px up at contact; the arms counter-swing (the forward arm is a row shorter with the hand in 1 px, the back arm swings out 1 px).
6. **Boots are a texture overlay, not an anchored sprite.** A boot wraps a foot whose shape changes every frame (heel up, lifted), so a fixed sprite on a foot anchor would slip. The foot anchors still exist for effects and dust. Gloves can work the same way.
7. **Weapon under the body by default, grip on the hand's outer top pixel:** the blade rises beside the arm and the fist covers the grip, as on the duelist reference. A frame may say `"weapon": "over"`.
8. **The grip turn is relative to the class's rest** (0 in the walk), so the walk data stays weapon-agnostic.
9. **Eyes:** a 4x2 layer on the head's eye pixel (`bodies.json` medium eyes), with lids in skin tones so the skin ramp recolors them. A `full` helmet hides the head and its eyes (the visor slits are the helm's own).
10. **Lanky, not stout:** height seams only (torso +2, legs +2 at per-frame seam rows; neck -16 to -20 as in the rig). The spec's width -1 is skipped, since a 5 px torso loses the shirt's centre shading. Arms grow +2 with the torso rows (spec +3).
11. **New art:** a bow (`Assets/parts/weapon/bow-n-ai.png`, class bow, left hand; limbs bow outward so the wood shows beside the arm). The duelist outfit has metal knee guards on the bent-knee row.
12. **Files:** `Assets/uv/` sits outside `Assets/parts/` (whose check wants part sidecars); `parts.py check` runs `uv.check` when run with no paths.

## Noticed (not this card)
- `parts.py new --material a --material b` keeps only the last material (the bow's sidecar was fixed by hand).

## As built
- `Util/uv.py` (bake, derive, compose, sheet, check), `addons/paperdoll/uv_figure.gd` (`UvFigure`), `PartOps.uv_lookup` (new function only), `Util/parts.py` (`cmd_check` calls `uv.check`).
- `Assets/uv/walk-medium-ai.{txt,png,json}`, `walk-lanky-ai.{png,json}`; `outfit/journeyer-ai`, `outfit/duelist-ai`, `outfit/boots-tall-ai`; `eyes/eyes-{open,half,closed}-ai`; `figures/*-ai.{json,png}` (13 figures, (a)-(f) plus g1 duelist armor with the Journeyer head, pale, bow, and g2 tall boots).
- `docs/sprite-ref/uv-walk.png` (false-colour bases, then every figure at 1x and 4x) and `docs/sprite-ref/uv-walk/<figure>[-4x]-ai.gif`.
- Test `Tests/uv_walk_test.gd`: Godot strip == Python strip for every figure. Mutation checks: the texture stacking reversed fails g2 (96 px); the eyes 1 row lower fails 9 figures. Coverage rule mutation: a blanked duelist texel fails `parts.py check`.
