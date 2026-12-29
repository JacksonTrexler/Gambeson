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
- Hooks also: `ArenaScreen.show_setup`. Calls: [T1] a binary scene's check in the test reads the file (CACHE_MODE_IGNORE): a full-suite run showed an earlier test had changed the cached museum scene (extra shallows).
### Numbers (driver S/driver-arenaload.gd: Flooded Ruins seed 7 on a 40x30 field, fresh process, no disk atlas, windowed M3; one GroundLayer.over after N prewarm frames; load ms here | x4)
| prewarm frame | file order (before) | warm_first(arena) (after) |
| 100 | 342 | 339 (the ~120 first frames only read Terrain files) |
| 200 | 337 (1346) | 98 (391) |
| 300 | 227 (909) | 93 (373) |
| 400 | 93 (370) | 96 (384) |
| to the end | 114 (457), 570 frames | 105 (418), 424 frames to finish (noise) |
- Pixels: 18 atlas page md5s identical after a full prewarm with and without warm_first. Cold (no prewarm) load not re-measured here (?979: 638 | 2553).
- Arena terrains: flooded_ruins -> flood, stone, shrine, pond, shallows, reeds. Nexus -> stone, astral_void, generator, stardust; Incursion -> stone, void_sky, void_pit.
### Tests
- `groundlayer_test.test_warm_first` extended (rows: ask order, scripts' run-time ground not Battle's, binary .scn == text, arena flood + pieces, Scenario with arena, dry arena none, Arena.chosen setter). Mutations, each failed its row: rank ignored; scripts not scanned; flood dropped; chosen setter off; Battle.gd not skipped (scripts row).
- Start 19332 checks (1895 tests, wt21-loadmem final).

## Task 2: w95-aisim-tether (?884)
- The load error was real: `Tests/sims/ai_sim.gd` `_grudge` loaded `res://Skills/grudge.tres`, renamed `enmity.tres` in edd88652 ("Rename skill Grudge to Enmity"). Fixed to enmity.tres (scenario key `grudge` kept so word filters and old logs line up). No AI tuning change.
- `ai_sim grudge tether n=8` now (no script errors):
  - grudge: lancin_hp_lost 1.25, starving_turns 1.00, grudge_blows 1.25, lancin_downed 0, foe_killed 8
  - tether_off: swarm_wins 1.00, swarm_left 0.50, legion_left 0.00, dazed 0/0
  - tether_on: swarm_wins 0.50, swarm_left 0.25, legion_left 0.25, swarm_dazed 5.00, legion_dazed 3.00
- Same as w79's as-built rank 3 line (0.50 (0.25/0.25), Dazed 5/3): the Trap and Rift fold did not move the tether. `sweep.sh` not rerun (no constant tuned).
- Suite: start 19332 checks (1895 tests); final 19341 checks, 0 failed (1895 tests). skill.py check ok; launch log only 'resources still in use'.
