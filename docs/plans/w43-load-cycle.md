# w43-load-cycle

Goal: standalone sims (`-s Tests/sims/*.gd`) loaded cold hit a script load cycle (Effect/Partners/AI, illusion.gd). Fix at the root, drop workarounds, guard.

## Cause
A `const X: Effect = preload("res://Effects/x.tres")` (or a Skill/Terrain .tres, or unit.tscn) in a script that Effect.gd/Skill.gd/Unit.gd reach while compiling: loading the .tres needs its script (Effect.gd) which is mid-compile -> "referenced non-existent resource", "Failed to compile depended scripts". Only shows when something other than museum.tscn loads the scripts first (the suite loads the museum first, which hid it). `static var X = load(...)` initialisers are the same trap (run at compile end).

## Fix
Every such preload/eager load of a Resource or PackedScene in `Scripts/` is now a lazy getter, same name, same use sites:
`static var DISTURBED: Effect:` / `get: return load("res://Effects/disturbed.tres")` (load() is cached; read at use, never at compile).
Files: Unit (OVERCHARGE, FOLLOWING), Battle (SICKNESS, REFORMING, ASPHYXIA, IRE, WARY, UNIT, PLAIN, STARPANE, STARTILE, BRAINFOG, FLOOD, STONE), Partners, Arena, Incursion, AstralNexus, Meadows; Behaviours summon_per_rank, illusion, disturb.
Left alone (probed clean, not in the cycle): other Behaviours' Effect preloads, Entry, pet.gd, Tests/*.

## Workarounds removed
- `var _first: Test = null` in bedlam, busy_fight, hunt_10v10, meta_sim (named Test first to steer load order).
- run.gd, ai_sim.gd, field.gd: Save/KeyBinds set by `load()` as GDScript (`.set("PATH")`) now `Save.PATH = ...`, `KeyBinds.SAVE = ...`.
- auto_dungeon.gd stays a Test driven by `auto_battle_test` (it has `run()`, no `_initialize`): that is its design (AUTO_N), not a cycle workaround; w42's note is stale.

## Guard
`Tests/sims/load_only.gd` (loads the paths given, prints `LOAD ok|FAIL`) + `tooling_test.test_sims_load`: one cold `godot -s` process loads every `Tests/sims/*.gd`; any SCRIPT ERROR / Parse Error / failed load fails. ~4 s. Mutation: a `preload` of illusory.tres back in illusion.gd fails it ("Cannot assign a value of type Resource to constant"). (verify.sh is under .claude/, off limits; the suite runs it.)

## Calls (questions)
1. Lazy getters over moving constants to a leaf script: keeps every use site and name; cost one cached load() per read. Guess: fine.
2. Other Behaviours' Effect preloads left as consts (not in a cycle; guard catches regressions). Convert all for consistency?
3. Found, not fixed: `hunt_10v10` runs but AI._approach (AI.gd:2664) errors `Nil to Vector2i`: assault() hands it a Read of a foe the unit has not located (`r.cell` null). A runtime bug, not a load cycle.
