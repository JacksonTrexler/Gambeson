# w97-scenarios (forges L6; R7, R11, R30, R60, R66)

## Requirements
- R7: Journeyforge lists and chains scenarios; scenarios are data. User: "journeyforge (new campaigns / ways to play)".
- Entry lists the same six, same order: Museum, Astral Envoy, Gamut's Tower, Olentian Incursion, Bedlam, Arena (Museum picked).
- Player scenarios join through Content (`user://content/scenarios/`, kind `scenario`), after the game's.
- Combat digest unchanged: soak combat_test 1155142943 (before and after).
- `Entry.gd` edits stay on the scenario list (Stash card R67 edits the stash read).
- Keys files by scene name stay: stats scenario and Knowledge place keep `play`, `<map>_play` (saves, library).

## As built
- `Scripts/Scenario.gd` (name, scene, arena, icon, objective, rank; `all()`, `path()`, `prepare()`, `by_path()`), `Scenarios/*.tres` x6.
- `Scripts/Play.gd` + `Scenes/play.tscn`: one scene for every map (map scene + HUD on its Battle, built in `_init`); `Play.go(tree, scene)` opens a map through it, any other scene as is; `Play.is_map` = root has a `Battle` child; `Play.key_of` = the old wrapper name.
- Callers: Entry, Home._go, GamutsTower.enter, ArenaScreen.start use `Play.go`. Dungeons/*.tres name maps now.
- Seven wrappers deleted (arena, astral_nexus, bedlam, envoy, librarium, meadows, olentian_incursion); all were identical but for the map, so none kept.
- Tests: `Tests/scenarios_test.gd` (list + order, player joins, arena prepare, each opens, dungeon scenes exist, keys). Updated: `home_test` (path), `ui_check.gd` and `render_fight.gd` (PLAY = arena map via Play).

## Calls
- [T1] Roles stay on `Scenes/entry.tscn` (the card said role.py reads "where Entry gets it": Entry still gets roles there; the Starter tab, w98-entry-soulforge, moves them). `role.py check` unchanged and ok.
- [T1] Order by `Scenario.rank` then name; a player's after the game's whatever its rank (Content.all alone sorts by file name).
- [T1] Value of a start-screen choice stays a path string (Home.next_scene, tests unchanged); `Scenario.by_path` finds the resource for `prepare()`.
- [T1] `Scenario.arena` (ArenaSetup, played on `arena.tscn` through `Arena.chosen`) with no scene: the "or arena" of the card; none of the six uses it.
- [T1] Map-vs-screen decided by the scene (Battle child), not a Scenario flag, so Dungeons and tests need no flag.
- [T1] Touched outside my list, one line each: Stats.gd, Knowledge.gd (key_of), Home.gd, GamutsTower.gd, ArenaScreen.gd (Play.go), Dungeons/*.tres (map paths), ui_check.gd, render_fight.gd.
- [T1] Objective lines are plain AI-written text, not names; no ?? needed. Scenario names are the user's existing ones.
- [T2][taste] No icons yet (null): Entry showed none before.

## Done
- Suite: before 16654 checks, 1 failed (1663 tests; skills_test brood gist lint, pre-existing); after 16679 checks, 0 failed (1666 tests).
- Soak combat_test digest 1155142943 before and after.
- Mutations (each failed its test, reverted): arena rank -5 (list order), Museum key `museum_play` (keys), `./Battl` (is_map).
- UI check entry at 8 sizes: layout dumps and PNGs byte-identical before/after. Launch log: only "11 resources still in use".
## Undone
- No Scenario icons; no Journeyforge UI (w98); Entry's role list still on entry.tscn.
