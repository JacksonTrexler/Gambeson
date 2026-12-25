# Hooks wanted by bf5-wire

## 1. A tattered hem leaves see-through holes in the baked frame (Util/folk.py frame, addons/paperdoll/uv_folk.gd frame)

Found by `Tests/folk_wire_test.gd` (the live tree against the baked frames): on k-warlock-horned and k-warlock-violet (hem "tattered")
about 2 px a frame under the hem show nothing in the baked frame: `skin()` keeps one texel per pixel, the skirt's texel wins over the
shin's, and `frame()` then skips a skirt texel whose cloth pixel is empty (`continue`), so the shin and the staff behind it vanish and
the background shows through the legs. The live tree (FolkTree) draws each part on its own layer, so it shows the shin there (it looks
right); the test skips those pixels and reports their count. Suggested fix, both runtimes alike (tree parity then needs no skip):

- `frame()`: when it sets `pose["skirt_tex"]`, also set `pose["skirt_holes"]` to the cloth's empty texels, e.g. in GDScript
  `ctx["skirt_holes"]` built once in `FolkGarb.skirt_of` as a sorted list of `[u, v]` where `skirt_img` has alpha 0, passed as
  `pose["skirt_holes"] = ctx["skirt_holes"]` (Python: `pose["skirt_holes"] = ctx["skirt_holes"]`).
- `skin()`: build a set from `pose.get("skirt_holes", [])`; when merging a bone's pixels into `out`, a pixel whose texel has the SKIRT
  flag and whose (u, v) is in the set does not replace a texel already there (`if fl & SKIRT and (u, v) in holes and k in out: continue`;
  GDScript the same over `Vector2i(u, v)`).
- `FolkTreePose` (mine) needs nothing: once the frame shows the shin there the test's skip finds no difference.
