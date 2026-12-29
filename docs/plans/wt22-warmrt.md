# wt22-warmrt
Goal: (1) wt-warm-runtime-terrains (?979): order the prewarm by ground a map adds at run time, generated arenas, binary scenes. (2) w95-aisim-tether (?884): rerun ai_sim tether lines, find the `grudge.tres` load error.

## Task 1 as built
- One entry: `Scenario.terrains_in(what: Variant)` -> Terrain paths, most wanted first. `what` = a Scenario (its scene's, then its arena's), a scene path, or an ArenaSetup.
- Scene: `ResourceLoader.get_dependencies` (no text scan, nothing loaded; same on .tscn, binary .scn, exported): Terrain files the tile set / locales name, then those its scripts' source names (Starnest: generator, stardust; Incursion: void_sky, void_pit), except Battle.gd (every battle's flood/fog/star panes).
- ArenaSetup.terrains(): painted ground's key, flood.tres if flood_level > 0, then `SetPieces.terrains_for(modifiers)` (answering pieces' locale key and scatter terrain). User arenas are plain ArenaSetups (user://content/arenas), so the same.
- Hooks: `Arena.chosen` setter (every way into an arena: ArenaScreen.start, Journey, Scenario.prepare, Builder.play), `ArenaScreen.show_setup` (a preset looked at), Entry (by_path -> Scenario). 
- `GroundLayer.warm_first` now keeps the order asked (`_first`: path -> rank); `_next_warm` takes Grass, then the lowest rank, else file order.
## Calls
- [T1] get_dependencies over text scan: one call for text/binary/exported, ~220 us vs 33 us text scan, once per pick.
- [T1] Script source scan stays (exports with compiled scripts may read empty: then only the scene's own terrains, as before). Battle.gd skipped.
- [T1] Arena.chosen setter nulls ignored (Arena._ready's `chosen = null` must not clear the ask).
- [T0] No knobs.
