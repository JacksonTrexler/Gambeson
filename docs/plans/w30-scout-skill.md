# w30-scout-skill
Plan: Departure.gd (generic away state, Battle.depart/tick), Behaviours/scout.gd (tile cast, rank squads in a cone, travel_time, report FORCE recalls both tiers), Tuning/scout.tres (ScoutTuning), Skills/scout.tres on Trees/scout.tres tier 2, Tests/scout_test.gd (travel-time rule).

## As built
- Scripts/Departure.gd (generic away state; Battle.away, ticked in end_turn after _tick_pockets; stow/bring), Scripts/ScoutTuning.gd + Tuning/scout.tres, Behaviours/scout.gd, Skills/scout.tres (human name, no ??; tile-aimed, radius 6 only aims), on Trees/scout.tres tier 3 after Surveyor; Memories.keep_long.
- Calls (guesses, for questions): cone 60 deg half-angle; squads visited = rank x 1; detail = rank x 1; min 1 turn; round trip counted in tiles; "dex total" = dexterity stat, "dex mod" = its mod; speed floor 1; away n full own turns (back at end of nth, acts next); only unexploded Meadows squads of non-friends are visited; report goes to the scout alone (not allies), snapshot as at cast; short tier trims to the scout's force slots at turn end, long stays till a rest; cost "moderate ap, low cost"; tags specialist,wis,survey; no new Skill.gd field.
- Test: Tests/scout_test.gd one test (travel-time rule + cast/return/report); mutation (return one tick early) fails it.
