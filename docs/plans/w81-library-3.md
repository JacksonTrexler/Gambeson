# w81-library-3 (queue card w80-library-3, ?834): Library follow-ups

Goal: foe level knob, chosen sim arena, bestiary details + silhouettes, WalkHall menu guard test.

## As built
- Foe level: `BuildSim.foe_level` (0 = scene's own; raised by `level_up()` so skills/stats follow, lowered by setting level + `refit()`). Sim page `FoeLevel` spin ("Foe Lv"), set to the build's level on picking a build (default the first's).
- Arena: `BuildSim.ARENAS` [open, choke, water], `BuildSim.ground(b, name, w, h, seed)` lifted from `Tests/sims/skill_use.gd`'s `_ground` (choke, water; scaled off w/h, 24x20 lays exactly the old cells; fog/stars stay there, they need its scenario state). skill_use now calls it; outputs diffed identical (choke, water; n=3). Page `Arena` OptionButton. Fight record gains `foe_level`, `ground` (floor cells).
- Bestiary: `note()` keeps `lo`/`hi` level met at; `Bestiary.catalog()` = entries then unmet foes from `Dungeons/*.tres` enemies (`met=false`). Page: 6 columns Pic, Name, Seen, Beaten, HP, Lv; unmet = sprite modulated `KnowledgeTuning.silhouette`, name `unknown` ("???"), no numbers. HP/level from the bare scene instance; Knowledge-only entries show the scene's level.
- Test: WalkHall `step` menu guard in `library_test.test_desk`.
- Shots: `docs/agents/img/w81-library/`.

## Calls
- [T1] foe_level 0 = scene's own in BuildSim (old callers/tests unchanged); the desk defaults it to the build's level (the card).
- [T1] Arenas: open, choke, water only; "fog" needs hidden-start sim state, "stars" a lattice: not lifted.
- [T1] Silhouette list = enemies of the dungeons (the only foe catalogue); sim page still lists met foes only.
- [T2][taste] Headers "HP" / "Lv" as muted words over number columns; no sentences.
- [T3] ASK: none.

## Mutation spot-checks (all failed their test, reverted)
- ground(b, &"open") for the chosen arena -> test_sim "arena asked".
- foe_level branch off -> test_sim "foe level asked".
- silhouette modulate white -> test_bestiary.
- WalkHall.step without `menu` -> test_desk "desk open holds the walker".
