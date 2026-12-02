# w29-spawn-luck (F137)
Built: Scripts/SpawnTuning.gd + Tuning/spawn.tres; Formation.count(d, luck)/roster(d, luck)/seeking()/seeks(); Squad.of(..., luck); Meadows.party_luck() (mean, rounded) passed by spawn() and muster().
Calls (guesses, for ?-questions): luck_step 0.25/pt, luck_max 1, unlucky adds (up to 1) on, seek_raise 1 (instead of luck cut), seek_share 0.5 of units; seekers = behaviour/also aggressive, brave, power_hungry; tag `predator` (no such tag exists yet: knob only, no glossary term); adjective "Predatory"; luck = party mean; trim/raise applied after difficulty scaling, then clamped to least/most. Rift formation (Battle rift) untouched (caster-made, not a spawn). Meadows dogs (opportunistic) are not seekers.
Test: meadows_test.test_spawn_luck (one rule).
