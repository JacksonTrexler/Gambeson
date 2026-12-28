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
- [T1] Name "Starnest" as Jackson gave it (no ??). Objective "Defeat every foe" (the game's existing words; the rule is last side standing), no invented objective.
- [T1] Sides from existing factions, none invented: classic party Lancin (with_player: a starter's side takes them), randomized party + both villagers Wayfarers (beside the player), Spirits Starmen, death knight Unaligned.
- [T1] Roles: barbarian = berserker, death knight = paladin, random party by held item (Util/starnest_scene.gd BY_ITEM). Spirits are starman.tscn with nick "Spirit of Lightning" (a data field; the Duet's rename swaps the figure/nick).
- [T0] Levels: wizard 7 (the stand-in leader with no starter: HUD._stand_in takes the first highest), classic/random 6, death knight 7, villagers 1, spirits 6.
- [T0] Second villager at (8,5), sleep emote, the tired villager figure: HOOK for the Duet's kneeling drained pose (OpeningLooks "Villager2" + its doll figure in Util/starnest_scene.gd).
- [T1] Randomized party frozen at the demo's seed 7 into Assets/uv/folk/scenario/starnest-random-{1,2,3}.json (a doll names a file).
- [T1] Map baked from FolkDemoDark.space_map()+POWERED by Util/starnest_scene.gd (base terrains, as the demo; not the Nexus's overlay layers). starnest_test fails if the demo's layout drifts.
- [T2][taste] Full intel = Battle.full_intel(f): every unit/tile studied FULL_INTEL (9) and sight off. The powered tiles' light zones otherwise hide the units on them (a real rule, kept).
- [T2] BattleCamera.framed (export): the scene's camera position held through PREP; Starnest's is the demo's (240,135) at zoom 1. hud_panels() now uses is_visible_in_tree (a hidden HUD no longer narrows the view).
- [T1] ScenarioOps "map" takes a map scene's res:// path (scenes were only known once a scenario played them).
- [T1] Lit isolated trees lose the sprite's DESATURATE material (downed units don't grey on a lit map). Known, small.
- [T1] tile_light and the nest glints are copied into MapLight/LitProp, not moved: the demo is the Duet's. starnest_test holds MapLight.tile_light == FolkDemoDark.tile_light. Follow-up for the Duet: make the demo call MapLight/LitProp.

## Duet-file edits (minimal)
- addons/paperdoll/uv_doll.gd: `part_tags` export (+spec merge, signature, copy, to_dict/from_dict): a unit's doll carries the demo's auras/sparks.
- addons/paperdoll/folk_tree.gd `_show`: isolated parts take lit/glow materials when a rig set them (2 lines).

## Done
- Scenes/starnest.tscn, Scenarios/starnest.tres (+recipe via `god build scenario`), Scripts/MapLight.gd, LitProp.gd, OpeningLooks.gd, Battle.full_intel, BattleCamera.framed.
- Tests/starnest_test.gd (3 tests). Mutations: full_intel studied loop off -> fail; MapLight add_tree off -> fail; tile_light radius +1 -> fail. scenarios_test TODAY list + Starnest.
- Compare: S/starnest-scn/compare.png, compare.gif, crop-1x.png, crop-3x.png.
- Play check (S/starnest-play.gd): prep, Begin, 13 turns, AI moved 8 units, no errors.

## Deliberate differences (prep vs demo)
- Prep is idle: no scripted attack/cast loops; emotes loop (sleep, exhausted, squint).
- Units stand ~6 px lower (the battle's foot point vs the demo's FOOT -6); spirits float as their kit says.
- Second villager added (spec). Spirits' radiating robe lights pulse on a different phase.
- A starter from the entry screen adds the player's own unit at (2,3).

## Checks
- Full suite: 19592 checks, 0 failed (1929 tests). (t.sh's 450 s cap cut one run short; run direct.)
- Tool checks uv, rig, folk, parts, tile, skill, unit, mechanic: 0 errors (known_tags refreshed).
- ui_check quick sizes, entry/prep/prep_hidden: 3 errors, all the machine's portrait window (1170x2104), 94 warnings. Launch log clean.
- Merged origin/main twice (213cceaa, then 4eaa1782 wt9-hideui); the capture uses HUD.hide_ui(0).

## Next / undone
- Duet: kneeling drained pose for Villager2 (hook in Util/starnest_scene.gd + OpeningLooks), Spirit rename (nick/figure), demo to call MapLight.tile_light / LitProp.glint_texture.
- Prep uses the arena in ui_check; Starnest's own prep isn't a ui_check state.
