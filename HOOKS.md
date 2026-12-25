# HOOKS for bf3-magic (composed magic animations, docs/folk/magic.md)

Three small hooks in each runtime put the composition layer in. All are verified: with them applied, `python3 Util/folk.py bake`,
compose of every figure and `sheet` regenerated, `python3 Util/folk.py check` gave 0 errors (27 warnings, as before) and
`godot ... -s Tests/run.gd -- folk folk_magic` passed (331 checks, 0 failed, once folk_magic_test drew energy on a bare pose: fixed).
They were then reverted here, since these files are not mine.

## 1. anims(): "if folk.d has compose rules, return the style's animations composed"
- `Util/folk.py`, top imports, after `import folk_face`:
  `import folk_compose  # composed animations: magic casts, variants, weapon tweaks, energy (docs/folk/magic.md)`
- `Util/folk.py` `anims(style)`: the final `return out` becomes
  `return folk_compose.composed(style, out)  # the rig's composed animations after them (docs/folk/magic.md)`
- `addons/paperdoll/uv_folk.gd` `static func anims(style)`: the final `return out` becomes
  `return FolkCompose.composed(style, out)  # the rig's composed animations after them (docs/folk/magic.md)`
(composed() returns A untouched when there are no compose rules; a `like` style keeps the scaled copies it inherits.)

## 2. armed(): the weapon tweak (Godot only; Python has no armed())
- `addons/paperdoll/uv_folk.gd` `static func armed(A, wset)`, as its first line (before the early `return A`):
  `A = FolkCompose.tweaked(A, wset)  # composed animations fitted to the weapon without a set of their own (docs/folk/magic.md)`

## 3. frame(): the energy overlay, last thing before `return img` (after the gleam) in both
- `Util/folk.py` `frame()`: `folk_compose.energy(img, fig, ctx, fr, o, pose)  # a pose's magic energy over it (docs/folk/magic.md)`
- `addons/paperdoll/uv_folk.gd` `frame()`: `FolkCompose.energy(img, fig, ctx, fr, o, pose)  # a pose's magic energy over it (docs/folk/magic.md)`

## 4. (optional) check
- `Util/folk.py` `check(rep)`, after `folk_body.check(rep)`: `folk_compose.check(rep)`

## After applying
Rebake (`python3 Util/folk.py bake && for f in Assets/uv/folk/figures/*.json; do python3 Util/folk.py compose $f; done; python3 Util/folk.py sheet`):
every style strip and figure strip gains the composed animations (30 more, 132 -> 364 frames per strip; a strip is 11648 px wide,
under Godot's 16384 limit). UvFolk.frames() makes a texture per frame for every unit, so it makes ~230 more per unit; if that start-up
cost matters, a later gate (e.g. compose anims only for figures with a caster tag) can go in composed()/tables().

The exact diff:

```diff
diff --git a/Util/folk.py b/Util/folk.py
index c72030de..f2cfe6c5 100644
--- a/Util/folk.py
+++ b/Util/folk.py
@@ -25,6 +25,7 @@ import rig
 import folk_body  # builds, species, idioms and the secondary response (docs/folk/body.md)
 import folk_materials as FM
 import folk_face
+import folk_compose  # composed animations: magic casts, variants, weapon tweaks, energy (docs/folk/magic.md)
 
 RIG = "folk"
 OUT = "Assets/uv/folk"
@@ -116,7 +117,7 @@ def anims(style):
             out[n] = dict(a, frames=[scaled(p, st0, st1, amp) for p in a["frames"]])
     for n, a in S.get("anims", {}).items():
         out[n] = a
-    return out
+    return folk_compose.composed(style, out)  # the rig's composed animations after them (docs/folk/magic.md)
 
 
 def scaled(p, st0, st1, amp):
@@ -783,6 +784,7 @@ def frame(fig, ctx, pose, sub=None, pad=0):
         FM.apply(img, fig, ctx, pose, sub, own)
     if sub.get("gleam") or pose.get("gleam"):
         gleam(img, fig, ctx, fr, o, grip)
+    folk_compose.energy(img, fig, ctx, fr, o, pose)  # a pose's magic energy over it (docs/folk/magic.md)
     return img
 
 
@@ -1091,6 +1093,7 @@ def check(rep):
                 if not full_px:
                     rep("error", "%s frame %d: empty" % (rel(png), f))
     folk_body.check(rep)
+    folk_compose.check(rep)
     for p in figures():
         try:
             compose(rig.load(p))
diff --git a/addons/paperdoll/uv_folk.gd b/addons/paperdoll/uv_folk.gd
index 1257abd3..b97550fa 100644
--- a/addons/paperdoll/uv_folk.gd
+++ b/addons/paperdoll/uv_folk.gd
@@ -121,7 +121,7 @@ static func anims(style: String) -> Dictionary:
 	var own: Dictionary = S.get("anims", {})
 	for n: String in own:
 		out[n] = own[n]
-	return out
+	return FolkCompose.composed(style, out)  # the rig's composed animations after them (docs/folk/magic.md)
 
 
 static func _scaled(p: Dictionary, st0: Dictionary, st1: Dictionary, amp: float) -> Dictionary:
@@ -767,6 +767,7 @@ static func frame(fig: Dictionary, ctx: Dictionary, pose: Dictionary, sub := {},
 		FolkMaterials.apply(img, fig, ctx, pose, sub, own)
 	if sub.get("gleam", false) or pose.get("gleam", false):
 		_gleam(img, fig, ctx, fr, o, grip)
+	FolkCompose.energy(img, fig, ctx, fr, o, pose)  # a pose's magic energy over it (docs/folk/magic.md)
 	return img
 
 
@@ -969,6 +970,7 @@ static func weapon_set(fig: Dictionary, held: StringName = &"") -> String:
 # A style's animations with a weapon set over them: a set's animation either replaces the whole of one (frames: a bow's draw), or
 # lays its arms (al, ar, w, over, back and any other key it names) over each frame of the style's, frame for frame (arms).
 static func armed(A: Dictionary, wset: String) -> Dictionary:
+	A = FolkCompose.tweaked(A, wset)  # composed animations fitted to the weapon without a set of their own (docs/folk/magic.md)
 	var W: Dictionary = (R().get("weapons", {}) as Dictionary).get(wset, {}).get("anims", {})
 	if W.is_empty():
 		return A
```
