# w59-sprites (track G; F241, F267 default: wire the doll into Unit.look)

## Goal
Paperdoll figures render at runtime for units that name a doll, dressed by what they equip; a quadruped part set; wolves and the Garbulon priest recomposed from dolls.

## Calls (for the coordinator's questions)
1. **Where the doll lives:** `Unit.doll: Paperdoll` (export, next to `look`), not a `Bio` field: equipment is on Unit and `look` stays as the icon/portrait fallback (GamutsTower, cards read `look`). `Unit._show_look()` takes `DollLook.frames(self)` when a doll is set; a unit without one takes the old path untouched. Alt: `Bio.doll`.
2. **Equipment to part:** `Item.parts: Array[SpritePart]` (data on the item, composable: any item can dress any slot, a plate shows five parts, a blade an accessory) over a table in code. `Paperdoll.wearing(parts)` (addon, generic) puts them over the doll's own: a part for a slot beats the doll's, accessories stack, a slot they fill is no longer bare. Glue in `Scripts/DollLook.gd` only (armor, weapon, trinket and plating items).
3. **Re-dressing:** setters on `Unit.armor/weapon/trinket` and `_set()` for plating call `_dress()` (frames rebuilt, animation kept); a direct assignment dresses too, not only `equip()`.
4. **Addon stays generic:** `Paperdoll.slots` (z-order) and `rig` (pose offsets) exports, empty = the humanoid defaults. A quadruped is data: slots tail, legs, body, head; rig left = coil (hit reel, attack wind-up), right = lunge (head +2, body +1), idle2 breath.
5. **Quadruped set:** body, legs, tail drawn by rule (`rect`, `legs`, `tail` in Util/paperdoll.py, a size is a row of `QUAD`), heads by hand. Three kinds at the three existing cells (wolf medium 24x32, wolfdark large 32x32, wolfpup small 16x20) so feet and bars stay where they were.
6. **Renames:** Wolf, GarbulonPriest were AI placeholders without `-ai`: baked as `Wolf-ai`, `GarbulonPriest-ai` (old files `git rm`ed, scenes wolf, ranger_wolf, garbulon_priest repointed). WolfAlpha-ai, WolfPup-ai rebaked in place. Wolves stay baked (no runtime doll: five composes a pack for no gain); Demonologist and Garbulon priest wear runtime dolls (`doll =` in their scenes), their baked `look` kept as the icon.
7. **New parts (all `-ai`, " ??"):** human_ashen face, hood_garbulon, robe_garbulon, plate_harness, blade_steel; set `garbulon`. Item mapping (`ITEM_PARTS`): gambeson tunic, robe scholar's robe, habergeon hauberk, brigandine hauberk+chausses+boots, half plate harness+chausses+gauntlets, plate adds boots+helm, staff ember staff, broadsword/rapier/dagger steel blade (one blade for all three: placeholder).
8. **Tooling:** `python3 Util/paperdoll.py parts` now also writes `Dolls/*.tres` (DOLLS) and `Item.parts` (ITEM_PARTS, idempotent); `bake` unchanged.

## Done
- addon: `slots`, `rig`, `wearing()`; README line.
- Unit.doll, `_dress()`, DollLook, Item.parts.
- 25 quadruped part files (3 kinds x tail/legs/body/head), 4 dolls, 4 sprites baked with anim .tres.
- Tests (Tests/paperdoll_test.gd): quadruped slots/rig/wearing; doll unit follows equip (equip, unequip, direct set); non-doll unit's frames untouched. Mutations: dropped `_dress()` in the armor setter fails the doll test (2 checks); dropped the `not doll` guard fails the non-doll test (crash caught).
- Looked at a real battle frame (driver-w59): plate dresses the Demonologist, robe the priest, wolves lunge (head forward); fixed floating tails (anchor moved to the rump).

## Undone / next
- Alpha has no ruff/scar to set it apart beyond colour and size; pup is one tone plus belly.
- A quadruped item part (barding, collar) would be a slot on the quad slots; none drawn.
- Humanoid sword is one hand-fixed position (x 17-19); a left-handed doll or a small-folk body is a later set.
