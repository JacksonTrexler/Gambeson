# Hooks wanted by bf3-face (face accessories, soft eyes, eye artifacts)

One hook, the same in both renderers: the eye layer's placement moves out of `frame()` into the face module, which keeps the eyes on
the face (no old eye pixels showing, never under the hair's core, never on the mouth row) and softens lids into shading. Heads with no
skin tones get exactly the old placement (the old loop lives on in `folk_face.eyes` / `UvFolkFace.eyes`).

## 1. Util/folk.py, `frame()`: replace the eye loop

```python
        which = sub.get("eyes") or pose.get("eyes") or ctx["eye"]
        if which:  # the eye layer: placed on the face by the gaze and turn, its lids softened (Util/folk_face.py)
            moved = folk_face.eyes(ctx, which, pose, turn, hp)
            eyes_layer = (moved, (at[0] + ctx["eye_at"][0], at[1] + ctx["eye_at"][1]), FM.EYES)
```
(delete from `e = eyes_img(fig, ctx, which)` through the `for sh ...` loop; `eyes_img` and `gaze` stay, folk_face calls them.)

## 2. addons/paperdoll/uv_folk.gd, `frame()`: the same

```gdscript
		if which:  # the eye layer: placed on the face by the gaze and turn, its lids softened (folk_face.gd)
			var moved := UvFolkFace.eyes(ctx, String(which), pose, turn, jostled)
			eyes_layer = [moved, at + ctx["eye_at"], FolkMaterials.EYES]
```
(`_eyes` and `_gaze` stay; UvFolkFace calls them.)

## After applying
The figure strips and docs/sprite-ref/folk.png committed on this branch were composed WITH this hook (folk_test passes with it, 641
checks 0 failed for `folk bioforge`). Without it folk_test's strips differ. Recompose after merging the other helpers:
`python3 Util/folk.py bake && for f in Assets/uv/folk/figures/*.json; do python3 Util/folk.py compose $f; done; python3 Util/folk.py sheet`.

The exact diff:

```diff
diff --git a/Util/folk.py b/Util/folk.py
index c72030de..5a235f1a 100644
--- a/Util/folk.py
+++ b/Util/folk.py
@@ -728,23 +728,8 @@ def frame(fig, ctx, pose, sub=None, pad=0):
         stack.append((hp, at, FM.HEAD))
         stack.append((folk_face.pixels(ctx, pose, hp), at, FM.HEAD))  # the face's shading (Util/folk_face.py)
         which = sub.get("eyes") or pose.get("eyes") or ctx["eye"]
-        if which:  # the eye layer's two eyes, the right one moved to the head's own gap between them, both by the gaze
-            e = eyes_img(fig, ctx, which)
-            ep = e.load()
-            g = gaze(pose)
-            moved = {}
-            for sh in ((turn > 0) - (turn < 0), 0):  # turned: the eyes 1 px that way, or where they are if that leaves the face
-                for yy in range(e.height):
-                    for xx in range(e.width):
-                        if ep[xx, yy][3]:
-                            gg = g[1] if xx >= 2 else g[0]
-                            if abs(turn) == 2 and (xx >= 2) == (turn > 0):
-                                continue  # turned far: the eye on that side is round the head, out of sight
-                            q = (xx + (ctx["gap"] - 3 if xx >= 2 else 0) + gg[0] + sh, yy + gg[1])
-                            if (q[0] + ctx["eye_at"][0], q[1] + ctx["eye_at"][1]) in hp:  # an eye stays on its face
-                                moved[q] = ep[xx, yy]
-                if moved:
-                    break
+        if which:  # the eye layer: placed on the face by the gaze and turn, its lids softened (Util/folk_face.py)
+            moved = folk_face.eyes(ctx, which, pose, turn, hp)
             eyes_layer = (moved, (at[0] + ctx["eye_at"][0], at[1] + ctx["eye_at"][1]), FM.EYES)
     if hparts:  # the hair's core under the eyes, its loose strands in front over them
         stack.append((hparts[0], hparts[3], FM.HAIR))
diff --git a/addons/paperdoll/uv_folk.gd b/addons/paperdoll/uv_folk.gd
index 1257abd3..4a9b42c2 100644
--- a/addons/paperdoll/uv_folk.gd
+++ b/addons/paperdoll/uv_folk.gd
@@ -710,19 +710,8 @@ static func frame(fig: Dictionary, ctx: Dictionary, pose: Dictionary, sub := {},
 		stack.append([jostled, at, FolkMaterials.HEAD])
 		stack.append([UvFolkFace.pixels(ctx, pose, jostled), at, FolkMaterials.HEAD])  # the face's shading (folk_face.gd)
 		var which: Variant = sub.get("eyes") if sub.get("eyes") else (pose.get("eyes") if pose.get("eyes") else ctx["eye"])
-		if which:  # the eye layer's two eyes, the right one moved to the head's own gap between them, both by the gaze
-			var moved := {}
-			var e := _eyes(ctx, String(which))
-			var g := _gaze(pose)
-			for sh: int in [signi(turn), 0]:  # turned: the eyes 1 px that way, or where they are if that leaves the face
-				for k: Vector2i in e:
-					if absi(turn) == 2 and (k.x >= 2) == (turn > 0):
-						continue  # turned far: the eye on that side is round the head, out of sight
-					var q: Vector2i = k + Vector2i((int(ctx["gap"]) - 3 if k.x >= 2 else 0) + sh, 0) + (g[1] if k.x >= 2 else g[0])
-					if jostled.has(q + (ctx["eye_at"] as Vector2i)):  # an eye stays on its face
-						moved[q] = e[k]
-				if not moved.is_empty():
-					break
+		if which:  # the eye layer: placed on the face by the gaze and turn, its lids softened (folk_face.gd)
+			var moved := UvFolkFace.eyes(ctx, String(which), pose, turn, jostled)
 			eyes_layer = [moved, at + ctx["eye_at"], FolkMaterials.EYES]
 	if not hparts.is_empty():  # the hair's core under the eyes, its loose strands in front over them
 		stack.append([hparts[0], hparts[3], FolkMaterials.HAIR])
```
