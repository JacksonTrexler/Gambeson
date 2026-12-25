# Hooks needed by bf3-garb (wizard hats, robes, hoods: Util/folk_garb.py, addons/paperdoll/folk_garb.gd)

Apply with `git apply HOOKS-garb.patch` (made against 6f5e786a; it touches Util/folk.py, addons/paperdoll/uv_folk.gd,
addons/paperdoll/uv_figure.gd, about 60 changed lines). Tested: with it, `-- folk` runs 293 checks, 0 failed (folk_test's dressed-figure
parity includes the two wizards), `folk.py check` and `uv.py check` 0 errors. **Without it** the two wizard figures' PNGs (composed with
the hook) fail folk_test (skirt and hat sway differ) and 3 checks of folk_garb_test fail. If the patch doesn't apply over other helpers'
changes, here is each hook by hand (Python first; Godot is the same in the same place):

1. **Expand a figure's garb** (folk.py `prepare`, uv_folk.gd `prepare`, first line): `folk_garb.expand(fig)` / `FolkGarb.expand(fig)`.
   Mutates the dict in place (sets helmet, adds the robe to textures, the components' tags to material_tags); idempotent. Python needs
   `import folk_garb` at the top.
2. **Garb parts held in memory** (Godot only): `UvFigure.part(path)` starts with
   `if path.begins_with("garb://"): return FolkGarb.part(path)`; and in `UvFolk.prepare` the texture size line uses
   `UvFigure.part(t).texture.get_size()` instead of `(load(UvFigure.res(t)) as Texture2D).get_size()`.
3. **The robe's skirt cloth** (why: the hip rows are 2 texels, so a pattern or a hem on the skirt stretched into streaks; the skirt now reads
   a 16x12 cloth by whole pixels: rows up from the hem, columns out from its middle, so marks never slide or flicker as it widens):
   - `prepare`, after the skirt_i loop: `if ctx["skirt_i"] >= 0: folk_garb.skirt_of(ctx, <that texture's sidecar>)` (sets skirt_img,
     skirt_size, skirt_len, skirt_w).
   - `frame`, where the skirt goes on the pose: also `skirt_len`, `skirt_w`, and `skirt_tex = [w, h]` when ctx has skirt_size.
   - `bones`: a "shin" length (ends halfway down the shins, +0.5) when `pose.skirt_len == "shin"`, and `+ pose.skirt_w` on both the
     skirt's minimum and maximum hem width (the robe's width config).
   - `skin` texel: for a SKIRT bone with `pose.skirt_tex`: `u = clamp(W // 2 + floor(dd), 0, W - 1)`,
     `v = H - 1 - min(floor((1 - tt) * |dy|), H - 1)` (Godot: two optional args on `_texel`, `skv, absf(dy)`, at its 4 calls).
   - `frame` body loop: a SKIRT pixel reads `ctx.skirt_img` instead of the texture when ctx has one, and its letter is "s" (rank 1).
4. **Hat tip sway** (prepare's end: `folk_garb.sway_prepare(fig, ctx)`; frame's helmet line takes
   `ctx.helm_sway.get(folk_garb.sway_of(fig, pose, sub), (ctx.helm, (0, 0)))` and adds its offset to helm_at). A garb hat's tip swings
   one flop step against the motion (folk.json materials speed by animation, or the pose's vel): walking/running it trails back, still it
   rests. The brim never moves (same seat); the pattern's marks stay put (a swung hat keeps its own flop's marks).

## Wanted from the folk_materials owner (not applied; garb works without them)
- Sidecar `material_tags` as a dict `{"*": [..], "<material>": [..]}` (parse a list as `{"*": list}`): a component's own tags could then
  live in the part's sidecar instead of the figure's material_tags (expand writes them there today; sidecar `components` lists them).
- `fabric`'s "never over arms" test reads `rest[v][u]` of a pixel's owner texel; a hooked skirt pixel's (u, v) is on the skirt cloth, so
  a few skirt pixels read as arm letters and don't take the trail. Owners could carry a skirt flag (or treat owner rows < 12 with a
  SKIRT flag as hips). Minor.
- A renderer layer "behind the head, over the body" would allow a fuller lowered hood; today a lowered hood is a cowl painted on the
  robe's shoulder texels and a raised hood is a helmet-slot part with a joint (no new layer needed).
