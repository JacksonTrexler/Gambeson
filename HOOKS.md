# Hooks needed from bf3-hair (procedural hair and beards)

Four small insertions each in `Util/folk.py` and `addons/paperdoll/uv_folk.gd`. Everything they call lives in `Util/folk_hair.py` /
`addons/paperdoll/folk_hair.gd` (FolkHair). Verified on this branch: with exactly these edits applied (then reverted, uncommitted),
`Tests/run.gd -- folk_test folk_hair` passed 154 checks, 0 failed, including two scratch figures (a hair + beard pair, and
`hair_spec`/`beard_spec` with a hair ramp and a dye), drawn pixel for pixel alike by both runtimes. `python3 Util/folk_hair.py sample`
lays the same Python patch over folk.py in memory (`HOOK_PY`) until it is applied.

What it does:
- **hair_parts() from the sidecar instead of guessing.** A generated hair's sidecar carries `"loose": {"back": [[x, y], ...], "front":
  [...]}` (pixel coordinates in the part); every other pixel is the core. `folk_hair.prepare` sets `ctx["hair_parts"] = parts(hair_px,
  sidecar)` (core, back, front) and `ctx["hair_split"]`, overriding the guessed split for those parts only. Harvested hairs (no
  `"loose"`) keep `hair_parts()` as now. It also reads a figure's `"hair_spec"` (no `"hair"`, no covering helmet): a hair made on the
  spot for the figure's own face, recoloured by its ramps.
- **Stiffness.** The loose layers' jostle goes through `motion(j, sidecar)`: sidecar `"stiff"` >= 70 a degree less, <= 30 a degree more.
- **Beards.** A figure's `"beard"` (a part with a joint, like a split hair) or `"beard_spec"` goes into `ctx["beard"]`; the head stack
  draws it right after the face's shading (under the eyes and the hair core), its loose strands moved by `sway(pixels, pose, ctx)`:
  mostly horizontal, against a run's lean (`lean >= 6`) or a degree-2 sideways jostle, capped by the part's `"sway"` (1, at most 2), the
  tip moving most and the jaw holding. Up/down jostle never moves a beard.

## Util/folk.py

1. imports, after `import folk_face`:
```python
import folk_hair  # generated hair layers and beards (Util/folk_hair.py)
```
2. `prepare()`, just before `folk_face.prepare(fig, ctx)`:
```python
    folk_hair.prepare(fig, ctx)  # a generated hair's own layers, a beard (Util/folk_hair.py)
```
3. `frame()`, in the `if ctx["hair"] and ctx.get("hair_parts"):` block, after `hj = FM.hair_of(fig, ctx, pose, FM.HAIR)`:
```python
        if ctx.get("hair_side"):
            hj = folk_hair.motion(hj, ctx["hair_side"])  # its own stiffness
```
4. `frame()`, after `stack.append((folk_face.pixels(ctx, pose, hp), at, FM.HEAD))`:
```python
        if ctx.get("beard"):
            stack.append(folk_hair.beard_layer(ctx, pose, (nx, ny)))  # a beard on the jaw, its strands swaying
```

## addons/paperdoll/uv_folk.gd

1. `prepare()`, just before `UvFolkFace.prepare(fig, ctx)`:
```gdscript
	FolkHair.prepare(fig, ctx)  # a generated hair's own layers, a beard (folk_hair.gd)
```
2. `frame()`, after `var hj: Variant = FolkMaterials.hair_of(fig, ctx, pose, FolkMaterials.HAIR)`:
```gdscript
		if ctx.has("hair_side"):
			hj = FolkHair.motion(hj, ctx["hair_side"])  # its own stiffness
```
3. `frame()`, after `stack.append([UvFolkFace.pixels(ctx, pose, jostled), at, FolkMaterials.HEAD])`:
```gdscript
		if ctx.has("beard"):
			stack.append(FolkHair.beard_layer(ctx, pose, neck))  # a beard on the jaw, its strands swaying
```

## Optional follow-ups (not needed for the above)
- `Util/uv.py check` lists figure parts by key (`base, head, hair, helmet, ...`); add `"beard"` so a missing beard file is reported.
- A UvDoll / FolkBody / Tavern slot for `beard` (the generated beards' SpritePart `.tres` say `slot = &"beard"`), and passing
  `hair_spec`/`beard_spec` through the runtime unit builder's figure dict.
- `Tests/folk_hair_test.gd test_hooks_when_applied` checks the hooked path once applied (it passes as a no-op before).
