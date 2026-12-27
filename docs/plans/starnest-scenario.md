# starnest-scenario (M3, docs/agents/duet-asks-2026-12-27.md)

Jackson, 2026-12-27: "turn demo scene into a scenario: what I see should be what the preparation screen looks like at full intel no UI".

## Hard facts
- Demo: Scenes/folk_demo_dark.tscn, Scripts/FolkDemoDark.gd (Duet's; not edited). Viewport 480x270 (project), demo has no camera: world (0,0)-(480,270).
- Battle units draw folk figures as isolated FolkTrees (Unit._live_tree), parts use_parent_material (the sprite's DESATURATE).
- Battle composes the ground itself (GroundLayer.over in Battle._ready); a map scene = root with Battle/Map/Units (Play.is_map).
- Full intel = Battle.sight off (no fog, no range limit on making out appearances).
- ScenarioOps "map" only knew scenes already in a scenario: chicken-and-egg for a new map scene.
- wt9-hideui not on origin/main at 213cceaa: capture hides the HUD itself.

## Plan
1. UvDoll.part_tags (Duet file, minimal): a unit's doll carries the demo's auras / sparks.
2. FolkTree._show: isolated parts take lit/glow materials when a rig set them (Duet file, 2 lines).
3. MapLight (Scripts/MapLight.gd): the demo's FolkLightRig in a battle: map + ground material, tile lights, every unit's tree, props.
4. LitProp (Scripts/LitProp.gd): the star nest (back, front over the sitter, glints full-bright, its light).
5. OpeningLooks (Scripts/OpeningLooks.gd): per-unit emote / injury / nudge at the opening (data in the scene).
6. Util/starnest_scene.gd writes Scenes/starnest.tscn from FolkDemoDark.space_map() + POWERED + cast(), and the frozen random party.
7. Scenarios/starnest.tres via god build scenario.

## Calls

## Done

## Next
