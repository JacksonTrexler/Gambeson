# w80-library-2 (queue card w80-library-2, F286): Library phase 2

Goal: the Library upgrades with more Libranium; a thin bestiary; configurable battle sims of saved builds against bestiary entries.
User's words: sheet 2026-12-21 F286 "Plan and save builds; once upgraded, run configurable battle simulations with saved builds against collected bestiary entries. A thin bestiary for now."; 2026-12-22 "libranium: a precious metal used to enhance libraries".

## As built
- Upgrade: `Game.library.level` (absent: `open` is level 1). `Builds.level()/sims()/upgrade_cost()/upgrade()`; `Builds._spend(n)` shared with `unlock()`. `LibraryTuning.upgrades: Array[int] = [2]` (Libranium per level past 1: one level now, more entries = more levels), `sim_level = 2` opens the sim desk. Desk tab row: Bestiary, Sims (disabled until level), `Upgrade n / cost` with the Libranium icon (gone at the top).
- Bestiary (`Scripts/Bestiary.gd`): nothing in Knowledge counted foes (it keeps only "seen" ids per place), so `Knowledge.watch()` now also calls `Bestiary.note(unit, &"seen"|&"beaten")` (met; killed). Counts: `Game.library.bestiary {id: {scene, seen, beaten}}`, in the save (no version bump). `entries()` also lists foes Knowledge learned before counting (0 / 0). Page `LibraryBestiary.gd`: picture, name, Seen, Beaten.
- Sims (`Scripts/BuildSim.gd`, a Node; page `LibrarySims.gd`): N units of a saved build (class, level, learned/ranks/trees/picks/bar, the class's starting outfit) vs M of each chosen entry (the scene's own unit, on Nemes), S seeded fights (seeds first_seed..), on open grass (`BuildSim.empty()`, lifted out of `Tests/sims/field.gd`, which now calls it). Each fight is a museum Battle in an undrawn SubViewport; a side's turn a frame (UI stays live); `sim_ms` cap stops it and reports the finished fights (`capped`, "n of m"). Tally: wins/fights, win rate, mean share of the build side's HP left (dead 0), mean rounds. Statics it switches (`Exhaustion.on`, `Stats.enabled`: no Stats written) are put back, also on free mid-run. Nothing of the roster or save is touched.
- Knobs in `Tuning/library.tres` (`LibraryTuning`): upgrades, sim_level, sim_seeds 6, sim_seeds_max 20, sim_side_max 6, sim_rounds 30, sim_field 24x14, sim_gap 8, sim_ms 25000.
- Shots: `docs/agents/img/w80-library/` (desk-upgrade, desk-level2, bestiary, sims, sim-result; seen).
- Tests (`Tests/library_test.gd`): test_upgrade, test_bestiary, test_sim (BuildSim twice for determinism + the page's Run). 

## Calls
- [T0] upgrade cost 2 (the card's "e.g. 2 more"), sim knobs above.
- [T1] The upgrade ladder is `upgrades[]` (index = level - 1), one level now; sims open at level 2. `open` kept as level 1 so v2 saves load unchanged.
- [T1] Nothing recorded foes by count: added a minimal record on `met`/`killed` (the card allows it). "Beaten" = killed (not downed). Counts live in `Game.library`, not Knowledge's per-place tables (a bestiary is across places; Knowledge unpack drops unknown keys).
- [T1] Sim foes all fight as Nemes whatever their scene's side (an aloof/neutral Olent still fights); build units use the class's starting outfit (a build holds no items). Build level is the build's own, not a roster member's.
- [T1] Sim runs in-process, chunked per side-turn (`await process_frame`), not a thread: Battle/Unit nodes are not thread-safe.
- [T1] Bestiary page lists entries by most beaten; no filtering or "???" silhouettes (thin).
- [T2][taste] Spin boxes with `x` / `fights` affixes for counts, no sentences; HP as a percent.
- [T3] ASK: none.

## Mutation spot-checks
- `_spend` not erasing: test_upgrade (and test_unlock) fail.
- `upgrade()` not raising the level: test_upgrade fails (level, sims, save).
- Killed foes noted as seen not beaten: test_bestiary fails (beaten; the save).
- `b.rng.seed = seed` replaced by a random seed in BuildSim: test_sim fails ("same seeds, same tally").

## Follow-ups
- [ ] Sim foes' levels (a scene's own today), hand-set; per-entry level knob.
- [ ] Sim on a chosen arena (terrain, modifiers); mixed builds on the build side.
- [ ] Bestiary entries with details (skills, tags) and silhouettes for the unmet.
- [ ] Make `Tests/sims/field.gd`'s unit placement use `Battle.bring()` too.
