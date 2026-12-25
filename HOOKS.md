# HOOKS for bf6-twohand (two-handed weapons, grips, off-hand trinkets; docs/folk/weapons.md)

Seven small hooks put FolkGrip into the runtimes and the Tavern. Without them the branch's own files are inert (the overlay's sets are
playable by name, nothing calls FolkGrip), and `Tests/folk_twohand_test.gd` / `Tests/folk_test.gd` fail on the l-twohand figures, whose
committed strips were composed with these hooks in. With them: `folk` tests 1245+ checks, 0 failed; `folk_twohand` 43/0; `tavern` 57/0.

1. `Util/folk.py`, imports (next to `import folk_hair`): `import folk_grip  # grips: two hands on a weapon, the off-hand item (docs/folk/weapons.md)`
2. `Util/folk.py` `compose()`, right after `pose = folk_body.posed(...)`:
   `pose = folk_grip.gripped(fig, pose)  # both hands on a two-handed weapon, or the off-hand item held (docs/folk/weapons.md)`
   Why: the near hand is solved onto the hilt on the figure's own body; an off-hand item's hold pose.
3. `Util/folk.py` `frame()`, after the `if fig.get("weapon") and over:` block, before `if own is not None:  # material tags`:
   `folk_grip.offhand(img, fig, ctx, fr, o, pose, hands)  # the off-hand item in the near hand (docs/folk/weapons.md)`
4. `Util/folk_compose.py` `weapon_set()`, after the `fig.get("weapon_set")` check:
   ```python
   import folk_grip
   gs = folk_grip.weapon_set(fig)  # the set its grip in use plays (docs/folk/weapons.md)
   if gs:
       return gs
   ```
5. `addons/paperdoll/uv_folk.gd`: the same three as 2-4: in `compose()` after `var pose := FolkBuild.posed(...)`:
   `pose = FolkGrip.gripped(fig, pose)`; in `pose_of()` after `var p := FolkBuild.posed(...)`: `p = FolkGrip.gripped(fig, p)`; in
   `frame()` after the `if fig.get("weapon") and over:` block: `FolkGrip.offhand(img, fig, ctx, fr, o, pose, hands)`; in `_weapon_set()`
   after the `fig.get("weapon_set")` check:
   ```gdscript
   var gs := FolkGrip.weapon_set(fig)  # the set its grip in use plays (docs/folk/weapons.md)
   if gs != "":
       return gs
   ```
6. `Scripts/Tavern.gd` `pick()`, between the status line and `_changed()` (choosing a two-handed weapon clears the off-hand item; an off-hand
   item takes away a two-handed-only weapon):
   ```gdscript
   if rig == UvFolk.RIG:  # two hands on a weapon and an off-hand item don't go together (docs/folk/weapons.md)
       for s: String in FolkGrip.settled(doll.spec(), slot):
           if s in ["weapon", "offhand"]:
               _put(doll, s, null)
               status.text += " (off hand cleared: both hands on the weapon)" if s == "offhand" else " (weapon cleared: it needs both hands)"
   ```
7. `Scripts/Tavern.gd` `show_slot()`, in the `for p: SpritePart in UvCatalog.options(rig, slot):` loop after `b.pressed.connect(...)` (the
   off-hand grid greys out beside a two-handed-only weapon):
   ```gdscript
   if rig == UvFolk.RIG and slot == "offhand" and not FolkGrip.fits(doll.spec(), slot, p.texture.resource_path.trim_prefix("res://")):
       b.disabled = true  # greyed out: both hands are on the weapon (docs/folk/weapons.md)
       b.tooltip_text = "Both hands are on the weapon"
   ```

The Tavern lists the Offhand slot with no hook: the overlay adds `anchored.offhand` to the folk rig, and the trinkets' sidecars say
`"rig": "folk"`, so UvCatalog and UvDoll.dress take them.

The exact diffs as applied and tested in this worktree:

```diff
diff --git a/Util/folk.py b/Util/folk.py
index c66c0c6d..0b61b3fd 100644
--- a/Util/folk.py
+++ b/Util/folk.py
@@ -28,6 +28,7 @@ import folk_face
 import folk_tables  # constant tables shared with the GDScript runtime (Assets/rigs/tables/folk.json)
 import folk_compose  # composed animations: magic casts, variants, weapon tweaks, energy (docs/folk/magic.md)
 import folk_hair  # generated hair layers and beards (Util/folk_hair.py)
+import folk_grip  # grips: two hands on a weapon, the off-hand item (docs/folk/weapons.md)
 import folk_garb  # wizard hats, robes and hoods made from a figure's "garb" (docs/folk/garb.md)
 
 RIG = "folk"
@@ -786,6 +787,7 @@ def frame(fig, ctx, pose, sub=None, pad=0):
             img.putpixel((X, Y), c)
             if own is not None:
                 own[(X, Y)] = hown[(X, Y)]
+    folk_grip.offhand(img, fig, ctx, fr, o, pose, hands)  # the off-hand item in the near hand (docs/folk/weapons.md)
     if own is not None:  # material tags change their parts' pixels (Util/folk_materials.py)
         FM.apply(img, fig, ctx, pose, sub, own)
     if sub.get("gleam") or pose.get("gleam"):
@@ -834,6 +836,7 @@ def compose(fig, pad=0):
     for n, a in armed(anims(style), folk_compose.casting_set(fig)).items():  # only casters get the composed casts (folk_compose gate)
         for k, p in enumerate(a["frames"]):
             pose = folk_body.posed(fig, full(style, p), st, n, k)  # its species and the response to the frame's motion (folk_body)
+            pose = folk_grip.gripped(fig, pose)  # both hands on a two-handed weapon, or the off-hand item held (docs/folk/weapons.md)
             out.append(frame(fig, ctx, pose_plus(pose, fx[i]) if i in fx else pose, {"a": n, "k": k}, pad))  # a, k: the animation and frame (material tags' motion)
             i += 1
     return out
diff --git a/Util/folk_compose.py b/Util/folk_compose.py
index 790672af..3ef6a8e3 100644
--- a/Util/folk_compose.py
+++ b/Util/folk_compose.py
@@ -330,6 +330,10 @@ def weapon_set(fig):
     """The figure's weapon set (UvFolk.weapon_set): its own, its weapon's folk_set, else its weapon class's."""
     if fig.get("weapon_set"):
         return fig["weapon_set"]
+    import folk_grip
+    gs = folk_grip.weapon_set(fig)  # the set its grip in use plays (docs/folk/weapons.md)
+    if gs:
+        return gs
     if fig.get("weapon"):
         side = rig.load(rig.side_of(fig["weapon"]))
         if "folk_set" in side:  # as UvFolk.weapon_set: a sidecar's own set, even none
diff --git a/addons/paperdoll/uv_folk.gd b/addons/paperdoll/uv_folk.gd
index 65eda2c5..88329dac 100644
--- a/addons/paperdoll/uv_folk.gd
+++ b/addons/paperdoll/uv_folk.gd
@@ -826,6 +826,7 @@ static func frame(fig: Dictionary, ctx: Dictionary, pose: Dictionary, sub := {},
 		if own != null:
 			for k: Vector2i in hands:
 				own[k] = hown[k]
+	FolkGrip.offhand(img, fig, ctx, fr, o, pose, hands)  # the off-hand item in the near hand (docs/folk/weapons.md)
 	if own != null:  # material tags change their parts' pixels (folk_materials.gd)
 		FolkMaterials.apply(img, fig, ctx, pose, sub, own)
 	if sub.get("gleam", false) or pose.get("gleam", false):
@@ -964,6 +965,7 @@ static func compose(fig: Dictionary, pad := 0) -> Array[Image]:
 		var k := 0
 		for p: Dictionary in A[n]["frames"]:
 			var pose := FolkBuild.posed(fig, full(style, p), st, n, k)  # its species and the response to the frame's motion (FolkBuild)
+			pose = FolkGrip.gripped(fig, pose)  # both hands on a two-handed weapon, or the off-hand item held (docs/folk/weapons.md)
 			if fx.has(str(i)):
 				pose = pose_plus(pose, fx[str(i)])
 			out.append(frame(fig, ctx, pose, {"a": n, "k": k}, pad))  # a, k: the animation and frame (material tags' motion)
@@ -1042,6 +1044,7 @@ static func pose_of(fig: Dictionary, sub: Dictionary) -> Dictionary:
 	var k := clampi(int(sub.get("k", 0)), 0, fr.size() - 1)
 	var st := stand(style)
 	var p := FolkBuild.posed(fig, full(style, fr[k]), st, n, k)  # its species and the response to the frame's motion (FolkBuild)
+	p = FolkGrip.gripped(fig, p)  # both hands on a two-handed weapon, or the off-hand item held (docs/folk/weapons.md)
 	return modified(winded(p, fig.get("wind"), k), fig.get("modifiers", []), n, k, st)
 
 
@@ -1064,6 +1067,9 @@ static func weapon_set(fig: Dictionary, held: StringName = &"") -> String:
 static func _weapon_set(fig: Dictionary, held: StringName = &"") -> String:
 	if fig.get("weapon_set"):
 		return String(fig["weapon_set"])
+	var gs := FolkGrip.weapon_set(fig)  # the set its grip in use plays (docs/folk/weapons.md)
+	if gs != "":
+		return gs
 	if fig.get("weapon"):
 		var info := UvFigure.part(fig["weapon"]).info()
 		if info.has("folk_set"):
diff --git a/Scripts/Tavern.gd b/Scripts/Tavern.gd
index ca43b563..a034c86d 100644
--- a/Scripts/Tavern.gd
+++ b/Scripts/Tavern.gd
@@ -513,6 +513,9 @@ func show_slot(slot: String) -> void:
 		var b := _cell(p.shown() if p.title != "" else p.texture.resource_path.get_file().get_basename(), _thumb(slot, p), group)
 		b.button_pressed = now == p if is_piece else p.texture.resource_path.trim_prefix("res://") == cur
 		b.pressed.connect(pick.bind(slot, p))
+		if rig == UvFolk.RIG and slot == "offhand" and not FolkGrip.fits(doll.spec(), slot, p.texture.resource_path.trim_prefix("res://")):
+			b.disabled = true  # greyed out: both hands are on the weapon (docs/folk/weapons.md)
+			b.tooltip_text = "Both hands are on the weapon"
 	if rig == UvFolk.RIG and slot in ["hair", "beard"]:  # made on the spot for this face, in its hair colour (FolkHair)
 		var mine: Dictionary = doll.spec().get(slot + "_spec", {}) if doll.spec().get(slot + "_spec") is Dictionary else {}
 		for v: String in (HAIR_STYLES if slot == "hair" else BEARD_LENGTHS):
@@ -588,6 +591,11 @@ static func _put(d: UvDoll, slot: String, p: SpritePart) -> void:
 func pick(slot: String, p: SpritePart) -> void:
 	_put(doll, slot, p)
 	status.text = "%s: %s" % [slot.capitalize(), p.shown() if p else "none"]
+	if rig == UvFolk.RIG:  # two hands on a weapon and an off-hand item don't go together (docs/folk/weapons.md)
+		for s: String in FolkGrip.settled(doll.spec(), slot):
+			if s in ["weapon", "offhand"]:
+				_put(doll, s, null)
+				status.text += " (off hand cleared: both hands on the weapon)" if s == "offhand" else " (weapon cleared: it needs both hands)"
 	_changed()
 
 
```
